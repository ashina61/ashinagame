extends "res://scripts/ui/iznik_surface.gd"

var section = 0
var ids = []
var first = 0
var quantity = 1
var armed = ""
var busy = false
var note = ""


func open(owner_dialog, screen):
	page = screen
	setup(owner_dialog)
	if page in ["army", "sea"]:
		ids = GameData.units_of(dialog._army_building)
		choose(0)


func choose(index):
	pick = index
	quantity = clampi(GameState.max_trainable(ids[pick]), 1, 2 if page == "sea" else 10)
	dialog._recruit = ids[pick]
	first = clampi(first, maxi(0, pick - 5), pick)
	queue_redraw()


var page = "profile"
var pick = 0


func unit(id, p, d, shade = Color.WHITE):
	if not tex.has(id):
		tex[id] = load("res://assets/units/" + id + ".webp")
	draw_texture_rect(tex[id], Rect2(p - Vector2.ONE * d / 2, Vector2.ONE * d), false, shade)


func bar(x, y, w):
	draw_line(Vector2(x, y), Vector2(x + w, y), Color("aa8344"), 1.3, true)
	jewel(Vector2(x + w / 2, y), 5, gold)


func btn(text, x, y, w = 300, h = 68, hot = true):
	draw_texture_rect(art("iznik/eylem" if hot else "iznik/unvan"), Rect2(x - w / 2, y - h / 2, w, h), false)
	fitted(text, Vector2(x, y - 1), w - 46, 26, white)


func insignia(x, y):
	var c = GameState.flag_color()
	var pts = PackedVector2Array()
	for a in [
		Vector2(-125, 0),
		Vector2(125, 0),
		Vector2(125, 257),
		Vector2(0, 333),
		Vector2(-125, 257),
		Vector2(-125, 0)
	]:
		pts.append(a + Vector2(x, y))
	draw_colored_polygon(pts, c)
	for i in 125:
		var u = i * 2 - 124
		draw_line(
			Vector2(x + u, y),
			Vector2(x + u, y + 332 - abs(u) * 0.608),
			Color(0.01, 0.03, 0.1, 0.20 + 0.1 * cos(u * 0.13) + 0.12 * cos(u * 0.06)),
			2.1
		)
	draw_polyline(pts, gold, 5, true)
	var inner = PackedVector2Array()
	for v in pts:
		inner.append((v - Vector2(x, y + 135)) * 0.91 + Vector2(x, y + 135))
	draw_polyline(inner, Color("d0ac6a"), 2, true)
	for j in range(-1, 2):
		var p = Vector2(x + 125 * j, y + 332 - 75 * abs(j))
		draw_line(p, p + Vector2(0, 28), gold, 3)
		jewel(p + Vector2(0, 32), 10, gold)
	for j in [-1, 1]:
		var p = Vector2(x + 162 * j, y)
		jewel(p, 13, gold)
		draw_line(p, Vector2(x, y), gold, 8)
	icon("emblems/" + GameState.profile.emblem, Vector2(x, y + 152), 183)


func sky(id):
	var r = Rect2(0, 0, 1280, 576)
	draw_texture_rect_region(art("iznik/zemin"), r, Rect2(50, 115, 1180, 624))
	if id != "":
		var panorama = art(id)
		var h = 502.0
		var w = panorama.get_width() * h / panorama.get_height()
		draw_texture_rect(panorama, Rect2(0, 74, w, h), false)
		for i in 320:
			var a = smoothstep(235, 625, i * 4)
			draw_rect(Rect2(4 * i, 74, 4.01, h), Color(0.025, 0.08, 0.145, 0.14 + 0.86 * a))
		draw_texture_rect_region(
			art("iznik/zemin"), Rect2(0, 74, 1280, 502), Rect2(50, 115, 1180, 624), Color(1, 1, 1, 0.24)
		)


func head(title, k):
	draw_rect(Rect2(0, 0, 1280, 81), Color("091c30"))
	draw_texture_rect_region(
		art("iznik/lale"), Rect2(0, 0, 1280, 6), Rect2(0, 320, 1500, 14), Color("ffffff90")
	)
	draw_line(Vector2(0, 81), Vector2(1280, 81), Color("b7894a"), 1.6)
	icon("frames/medallion_dark", Vector2(57, 43), 68)
	icon(k, Vector2(57, 43), 52)
	label(title, Vector2(111 + UI.title_font().get_string_size(title, 0, -1, 34).x / 2, 40), 34, white, true)
	icon("iznik/kapat_iznik", Vector2(1225, 42), 63)
	draw_texture_rect_region(
		art("iznik/lale"), Rect2(0, 571, 1280, 5), Rect2(0, 322, 1500, 13), Color("ffffff88")
	)


func profile():
	sky("iznik_08/safak")
	head("Profil", "icons/sancak")
	icon("icons/ayarlar", Vector2(1010, 42), 49)
	label("Ayarlar", Vector2(1100, 42), 26)
	insignia(300, 109)
	btn("Sancağı Düzenle", 300, 514, 316, 67, false)
	var lv = GameState.player_level()
	fitted(GameState.profile.name, Vector2(872, 141), 410, 44, white, true)
	icon("icons/kalem", Vector2(1110, 140), 44)
	fitted("%s    ·    Seviye %d" % [GameState.city.name, lv.level], Vector2(875, 194), 546, 27, gold)
	bar(589, 229, 572)
	for i in 3:
		var x = 660 + i * 216
		icon(["icons/kupa", "iznik_07/muhur", "icons/sehir"][i], Vector2(x, 288), 79)
		label(
			[str(lv.have) + " puan", str(GameState.tugra()) + " Tuğra", str(GameState.cities.size()) + " şehir"][i],
			Vector2(x, 356),
			27
		)
	bar(589, 392, 572)
	label(
		"En yüksek seviye" if lv.level >= 99 else "Sonraki seviyeye %d puan kaldı." % (lv.need - lv.have),
		Vector2(875, 433),
		25,
		jade
	)
	btn(
		(
			"Ödülü Al  ·  %d Tuğra" % GameState.pending_tugra()
			if GameState.pending_tugra() > 0
			else "Puan ve şehir bilgileri"
		),
		875,
		509,
		403,
		76
	)


func crest():
	sky("iznik_08/safak")
	head("Sancak", "icons/sancak")
	label("Profilime dön", Vector2(1064, 41), 26, gold)
	insignia(300, 109)
	btn(GameState.EMBLEM_NAMES[GameState.profile.emblem], 300, 513, 265, 65, false)
	label("Armanı seç", Vector2(880, 122), 29, white, true)
	for i in 10:
		var p = Vector2(636 + (i % 5) * 122, 208 + int(i / 5) * 110)
		var id = GameState.EMBLEMS[i]
		icon("frames/medallion_dark", p, 100)
		if id == GameState.profile.emblem:
			draw_circle(p, 41, GameState.flag_color())
			draw_arc(p, 49, 0, TAU, 64, jade, 3, true)
		icon("emblems/" + id, p, 70)
	bar(587, 390, 586)
	label("Sancak rengi", Vector2(880, 425), 28, white, true)
	for i in 6:
		var p = Vector2(619 + i * 104, 503)
		draw_circle(p, 34, Color(GameState.FLAG_COLORS[i]))
		draw_arc(p, 35, 0, TAU, 64, gold, 2, true)
		if i == GameState.profile.flag:
			icon("icons/onay", p, 44)


func settings():
	sky("")
	head("Ayarlar", "icons/ayarlar")
	label("Profilime dön", Vector2(1064, 41), 26, gold)
	for i in 4:
		var p = Vector2(92, 160 + i * 105)
		if i == section:
			draw_texture_rect(art("iznik/eylem"), Rect2(31, p.y - 42, 341, 84), false)
		icon(["iznik_07/ud", "icons/bildirim", "icons/kalem", "icons/bilgi"][i], p, 56)
		label(["Ses", "Bildirimler", "Oyun kaydı", "Yardım"][i], p + Vector2(135, 0), 28)
	draw_line(Vector2(398, 118), Vector2(398, 531), Color("9a7951"), 2)
	if section == 1:
		label("Bildirim tercihleri", Vector2(814, 150), 32, gold, true)
		for i in 3:
			var key = ["build", "attack", "daily"][i]
			var on = GameState.profile.notify[key]
			var y = 236 + i * 94
			icon(["icons/insa", "icons/harp", "icons/odul"][i], Vector2(500, y), 53)
			label(["İnşaat ve talim", "Şehre saldırı", "Günlük ödül"][i], Vector2(725, y), 27)
			btn("Açık" if on else "Kapalı", 1041, y, 188, 68, on)
		label("Tercihler saklanır. Telefon bildirimi henüz kapalı.", Vector2(823, 516), 23, jade)
		return
	if section == 2:
		icon("iznik_09/defter", Vector2(814, 184), 143)
		label("Oyun kaydı", Vector2(814, 285), 32, gold, true)
		label("Yerel kayıt bu cihazda saklanır.", Vector2(814, 336), 25)
		btn("Şimdi Kaydet", 814, 417, 371)
		btn("Hesap, sıfırlama ve yakında", 814, 509, 438, 68, false)
		return
	icon("iznik_07/ud", Vector2(815, 184), 147)
	label("Ses ve müzik", Vector2(815, 284), 32, white, true)
	bar(488, 330, 657)
	for i in 2:
		var y = 393 + i * 99
		var on = [Audio.music_on, Audio.sfx_on][i]
		icon(["iznik_07/ud", "icons/ses"][i], Vector2(539, y), 60)
		label(["Müzik ve liman sesi", "Ses efektleri"][i], Vector2(741, y), 27)
		btn("Açık" if on else "Kapalı", 1041, y, 188, 62, on)


func army(sea):
	var id = ids[pick]
	var n = quantity
	var u = GameData.unit(id)
	sky("iznik_10/deniz" if sea else "iznik_10/meydan")
	head("Tersane" if sea else "Kışla", "icons/gemi" if sea else "icons/harp")
	label("Seviye %d" % GameState.building_level(u.building), Vector2(325, 43), 25, gold)
	icon("population", Vector2(978, 41), 47)
	label("%d boşta" % GameState.citizens(), Vector2(1086, 42), 25)
	label("Ayrıntılar", Vector2(654, 42), 24, gold)
	var pt = Vector2(293, 260)
	icon("frames/medallion_dark", pt, 340)
	unit(id, pt, 288)
	label(u.name, Vector2(848, 132), 41, white, true)
	fitted(
		(
			GameData.role_name(u.role)
			+ "    ·    %d saldırı    ·    %d zırh    ·    %d can" % [u.attack, u.armor, u.hp]
		),
		Vector2(847, 187),
		730,
		25,
		gold
	)
	bar(502, 226, 691)
	var row = []
	var costs = GameState.unit_cost(id, n)
	for key in costs:
		row.append([UI.resource_icon(key), GameState.format_amount(costs[key])])
	row.append([UI.resource_icon("nufus"), str(int(n * u.people))])
	row.append([art("icons/sure"), GameState.format_span(GameState.train_seconds(id, n))])
	for i in row.size():
		var span = 768.0 / row.size()
		var x = 474 + i * span
		draw_texture_rect(row[i][0], Rect2(x, 254, 43, 43), false)
		fitted(row[i][1], Vector2(x + span / 2 + 21, 277), span - 45, 24)
	var batch = GameState.training_in(u.building)
	var status = GameState.check_train(id, n)
	if not batch.is_empty():
		var remain = GameState.format_span(maxi(0, ceili(batch.finish - GameState.now())))
		fitted(
			"%d %s   ·   %s" % [batch.count, GameData.unit_name(batch.unit), remain], Vector2(722, 371), 439, 27
		)
		btn("Kuyruk", 1090, 372, 237)
	elif GameState.unit_available(id) != GameState.Army.OK:
		fitted(dialog.army_text(status, id), Vector2(858, 370), 702, 27, gold)
	else:
		btn("−", 548, 372, 87, 72, false)
		fitted(str(n), Vector2(644, 370), 94, 33)
		btn("+", 742, 372, 87, 72, false)
		var action = ("%d %s " % [n, u.name]) + ("İnşa Et" if sea else "Yetiştir")
		btn(
			action if status == GameState.Army.OK else dialog.army_text(status, id),
			1009,
			372,
			397,
			80,
			status == GameState.Army.OK
		)
	draw_rect(Rect2(0, 445, 1280, 126), Color("091c30f7"))
	bar(0, 445, 1280)
	for i in range(first, mini(ids.size(), first + 6)):
		var p = Vector2(141 + (i - first) * 199, 495)
		var locked = GameState.unit_available(ids[i]) != GameState.Army.OK
		if i == pick:
			draw_circle(p, 47, Color("225657"))
		icon("frames/medallion_teal" if i == pick else "frames/medallion_dark", p, 96)
		unit(ids[i], p, 75, Color("999999") if locked else Color.WHITE)
		if locked:
			icon("icons/kilit", p + Vector2(34, 20), 39)
		label(GameData.unit_name(ids[i]), p + Vector2(0, 54), 21, gold if i == pick else white)
	if first > 0:
		label("‹", Vector2(32, 502), 53, gold)
	if first + 6 < ids.size():
		label("›", Vector2(1248, 502), 53, gold)


func _draw():
	match page:
		"profile":
			profile()
		"crest":
			crest()
		"settings":
			settings()
		"army":
			army(false)
		"sea":
			army(true)
		"berat":
			berat()


func berat():
	sky("iznik_08/safak")
	head("Hazine", "iznik_07/hazine")
	label("Hazine menüsü", Vector2(655, 42), 24, gold)
	icon("iznik_07/muhur", Vector2(973, 42), 54)
	label("%d Tuğra" % GameState.tugra(), Vector2(1080, 42), 26, gold)
	icon("frames/medallion_dark", Vector2(290, 263), 320)
	icon("iznik_07/muhur", Vector2(290, 260), 224)
	btn("Tüm Ayrıcalıklar", 290, 487, 315, 68, false)
	label("Hünkâr Beratı", Vector2(865, 147), 42, white, true)
	label(
		(
			"Etkin  ·  " + GameState.format_span(GameState.berat_left()) + " kaldı"
			if GameState.berat_active()
			else "Her şehirde aynı anda iki inşaat"
		),
		Vector2(865, 205),
		27,
		gold
	)
	bar(552, 248, 626)
	for i in 3:
		var x = 657 + i * 212
		icon(["icons/sure", "icons/kaynaklar", "gold"][i], Vector2(x, 307), 76)
		label(["Süre −%10", "Üretim +%10", "Vergi +%10"][i], Vector2(x, 374), 24)
	bar(552, 411, 626)
	for i in 2:
		var option = GameState.SHOP[["berat_7", "berat_30"][i]]
		btn(
			(
				"Onayla · %d Tuğra" % option.cost
				if armed == "berat_" + str(option.days)
				else "%d gün  ·  %d Tuğra" % [option.days, option.cost]
			),
			698 + i * 335,
			477,
			311,
			74,
			i == 0
		)
	label(
		note if note != "" else "Fermanlar   ·   Rütbe   ·   Cüzdan   ·   Defter", Vector2(865, 539), 20, jade
	)


func drag(diff, ending):
	if ending and page in ["army", "sea"] and origin.y >= 435 and absf(diff.x) > 37:
		first = clampi(first - roundi(signf(diff.x) * maxf(1, absf(diff.x) / 155)), 0, maxi(0, ids.size() - 6))
		queue_redraw()


func tap(p):
	if busy:
		return
	match page:
		"profile":
			if p.y < 85 and p.x > 950:
				dialog.open_settings("options")
			elif p.x < 510 and p.y > 90:
				dialog.open_settings("crest")
			elif p.x > 532 and p.y >= 467 and GameState.pending_tugra() > 0:
				busy = true
				var err = await Vip.claim_level()
				if not is_inside_tree():
					return
				busy = false
				if err == "":
					Audio.play("reward")
				dialog.notice.emit(err if err != "" else "Seviye ödülü alındı.", err != "")
			elif Rect2(775, 235, 202, 150).has_point(p):
				dialog.open_vip("berat")
			elif Rect2(982, 235, 205, 150).has_point(p):
				dialog.open_cities()
			elif p.x > 527 and p.y >= 85:
				dialog.show_details("PlayerName" if p.y < 222 else "")
		"crest":
			if (p.y < 84 and p.x > 920) or (p.x < 500 and p.y > 459):
				dialog.open_settings()
				return
			for i in GameState.EMBLEMS.size():
				if p.distance_to(Vector2(636 + (i % 5) * 122, 208 + int(i / 5) * 110)) <= 55:
					GameState.set_emblem(GameState.EMBLEMS[i])
					return
			for i in GameState.FLAG_COLORS.size():
				if p.distance_to(Vector2(619 + i * 104, 503)) < 49:
					GameState.set_flag(i)
					return
		"settings":
			if p.y < 84 and p.x > 920:
				dialog.open_settings()
			elif p.x < 397 and p.y >= 110 and p.y <= 524:
				section = int((p.y - 108) / 105)
				if section == 3:
					dialog.open_help("guide")
			elif p.x > 430:
				if section == 0:
					if absf(p.y - 393) < 43:
						Audio.set_music(not Audio.music_on)
					if absf(p.y - 492) < 43:
						Audio.set_sfx(not Audio.sfx_on)
				elif section == 1:
					for i in 3:
						if absf(p.y - (236 + i * 94)) < 43:
							var key = ["build", "attack", "daily"][i]
							GameState.set_notify(key, not GameState.profile.notify[key])
				elif section == 2:
					if absf(p.y - 417) < 42:
						var ok = GameState.save_game()
						dialog.notice.emit("Kaydedildi." if ok else "Kayıt başarısız.", not ok)
					elif absf(p.y - 509) < 40:
						dialog.show_details("Privacy")
		"army", "sea":
			if p.y >= 445:
				if p.x < 62:
					first = maxi(0, first - 1)
				elif p.x > 1210:
					first = mini(maxi(0, ids.size() - 6), first + 1)
				else:
					var index = first + roundi((p.x - 141) / 199)
					if index >= 0 and index < ids.size():
						choose(index)
				return
			var id = ids[pick]
			if (p.y < 85 and p.x > 514 and p.x < 804) or (p.x < 458 and p.y > 85):
				dialog._train_counts[id] = quantity
				dialog.show_details()
			elif absf(p.y - 372) < 49:
				if not GameState.training_in(dialog._army_building).is_empty():
					dialog.show_details("Batch")
				elif GameState.unit_available(id) == GameState.Army.OK:
					if absf(p.x - 548) < 50:
						quantity = maxi(1, quantity - 1)
					elif absf(p.x - 742) < 50:
						quantity = mini(maxi(1, GameState.max_trainable(id)), quantity + 1)
					elif absf(p.x - 644) < 45:
						quantity = maxi(1, GameState.max_trainable(id))
					elif p.x >= 810 and p.x <= 1204:
						var result = GameState.train(id, quantity)
						if result == GameState.Army.OK:
							Audio.play("muster")
						else:
							dialog.notice.emit(dialog.army_text(result, id), true)
		"berat":
			if p.y < 83 and p.x > 900:
				dialog.open_vip("cuzdan")
			elif p.y < 83 and p.x > 510:
				dialog.open_vip("ferman")
			elif p.x < 492 and p.y > 420:
				dialog.show_details()
				var perks = dialog.body.find_child("PerksToggle", true, false)
				if perks:
					perks.pressed.emit()
			elif p.y > 516:
				dialog.show_details()
			elif absf(p.y - 477) < 38 and p.x > 543 and p.x < 1190:
				var item = "berat_7" if p.x < 864 else "berat_30"
				note = GameState.shop_check(item)
				if note != "":
					armed = ""
					return
				if armed != item:
					armed = item
					note = "Satın almak için tekrar dokun."
					return
				armed = ""
				busy = true
				var err = await Vip.buy(item)
				if not is_inside_tree():
					return
				busy = false
				note = err if err != "" else "Hünkâr Beratı etkin."
				if err == "":
					Audio.play("reward")
				queue_redraw()
