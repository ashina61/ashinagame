extends RefCounted
## Diplomacy with one city: both sancaks face to face, what is known of the town,
## then letters, gifts, treaty, spies and war. And the desk where a letter is written.
## Drawn with the parts of tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const OPENINGS := [
	["Selam", "Selam ve hürmetle. Komşuluğumuz hayırlı, yolumuz açık olsun."],
	["Barış", "Aramıza kılıç değil sulh yaraşır. Dostluk elimi uzatıyorum."],
	["Ticaret", "Bedesten'im mallarınıza açıktır. Kereste, mermer, kahve; konuşalım."],
	["Tehdit", "Ordum hazır, gemilerim denizde. Haracını yolla ya da surlarının ardında bekle."],
]
const SEAL := preload("res://assets/ui/iznik_07/muhur.webp")
const UNKNOWN := "Bilinmiyor"

var p: RefCounted   # tall_pages.gd
var draft := ""
var _to := ""

func _init(pages: RefCounted) -> void:
	p = pages

# --- Diplomacy ---------------------------------------------------------------------

func relations(body: Control) -> void:
	var d: Control = p.d
	var isl: String = d._raid["island"]
	var spot: String = d._raid["spot"]
	var n: Dictionary = GameState.neighbor_at(isl, spot)
	var owner: String = n.get("owner", "")
	d.title_label.text = "Diplomasi · %s" % n.get("city", "")
	_faces(body, owner, n.get("city", ""), int(n.get("level", 1)))
	_known(body, isl, spot)
	p._link(body, "WriteLetter", UiTheme.icon("mektup"), "Mektup yaz", "Selam, barış teklifi ya da gözdağı", func():
		d.open_letter({"name": n.get("city", ""), "owner": owner, "island": isl, "id": spot, "kind": "neighbor"}))
	p._link(body, "SendGift", UiTheme.icon("odul"), "Hediye gönder", "Kırgınlığı yatıştırır", func(): d.open_gift(isl, spot))
	_treaty(body, owner, n.get("city", ""))
	_spies(body, isl, spot)
	_war(body, isl, spot)

## His sancak and mine, with the state of things between them.
func _faces(body: Control, owner: String, town: String, level: int) -> void:
	var v: VBoxContainer = p._card(body, "Faces")
	var h: HBoxContainer = p._line(v, 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_ruler(h, GameState.my_banner(), GameState.full_name(), String(GameState.city.get("name", "")))
	var mid: VBoxContainer = p._column(h, 4)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(0, 84)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mid.add_child(pic)
	var state: Label = p._text("", 24, Paper.HEAD, true)
	state.name = "Relation"
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(state)
	var why: Label = p._text("", 18, Paper.MUTED)
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(why)
	_ruler(h, GameState.banner_of(owner), owner, "%s · Sv. %d" % [town, level])
	p._live(func():
		var grudge := GameState.grudge_left(owner)
		if GameState.has_treaty(owner):
			pic.texture = UiTheme.icon("anlasma")
			state.text = "Dost"
			why.text = "Anlaşma sürüyor"
		elif grudge > 0:
			pic.texture = UiTheme.icon("harp")
			state.text = "Kinli"
			why.text = "%s sonra unutur" % GameState.format_span(grudge)
		else:
			pic.texture = UiTheme.icon("mektup")
			state.text = "Tarafsız"
			why.text = "Ne dost ne düşman"
		state.add_theme_color_override("font_color", Paper.RED if grudge > 0 else Paper.GREEN if GameState.has_treaty(owner) else Paper.HEAD))

func _ruler(to: Control, banner: Dictionary, who: String, town: String) -> void:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 168
	v.add_theme_constant_override("separation", 1)
	to.add_child(v)
	var cloth := Hanging.make(banner, Vector2(112, 164))
	cloth.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(cloth)
	for part in [[who, 20, Paper.INK, true], [town, 17, Paper.MUTED, false]]:
		var l: Label = p._text(part[0], part[1], part[2], part[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)

## Only what a spy has seen; the rest stays in the dark.
func _known(body: Control, isl: String, spot: String) -> void:
	var seen := GameState.intel(isl, spot)
	p._section(body, "Hafiyenin gördükleri")
	p._stats(body, "Known", [
		[UiTheme.icon("harp"), "Asker", func(): return count_of(seen, "units")],
		[UiTheme.icon("insa"), "Sur", func(): return "Seviye %d" % int(seen["wall"]) if seen.has("wall") else UNKNOWN],
		[UiTheme.icon("gemi"), "Donanma", func(): return count_of(seen, "fleet")],
		[UiTheme.icon("kaynaklar"), "Ambar", func(): return "Biliniyor" if seen.has("stock") else UNKNOWN],
	], 2)
	if seen.has("stock") or seen.has("intent") or not seen.get("units", {}).is_empty():
		p._add(body, p._text(p.d._intel_text(seen), 19, Paper.INK))
	else:
		p._add(body, p._text("Surların ardını dışarıdan kimse göremez. Şehre hafiye sok, görev ver; asker, donanma ve ambar bir bir aydınlansın.", 18, Paper.MUTED))

static func count_of(seen: Dictionary, key: String) -> String:
	if not seen.has(key):
		return UNKNOWN
	var n: int = GameState.Battle.count(seen[key])
	return "Yok" if n == 0 else GameState.format_amount(n)

func _treaty(body: Control, owner: String, town: String) -> void:
	var d: Control = p.d
	var v: VBoxContainer = p._card(body, "TreatyCard")
	var h: HBoxContainer = p._line(v)
	h.add_child(p._pic(UiTheme.icon("anlasma"), 62))
	var c: VBoxContainer = p._column(h, 0)
	p._head(c, "Kültür anlaşması", 24)
	c.add_child(p._text("Bütün şehirlerinde memnuniyet +%d" % int(GameData.econ("diplomacy", {}).get("treaty_happiness", 12)), 19, Paper.MUTED))
	var state: Label = p._text("", 18, Paper.MUTED)
	c.add_child(state)
	var b: Button = p._btn("Treaty", "", true, func():
		if GameState.has_treaty(owner):
			GameState.cancel_treaty(owner)
			d.notice.emit("Anlaşma bozuldu", true)
		else:
			var result := GameState.propose_treaty(owner, town)
			d.notice.emit("Anlaşma imzalandı" if result == GameState.Diplo.OK else d.diplo_text(result), result != GameState.Diplo.OK)
		d._rebuild())
	v.add_child(b)
	p._live(func():
		var has := GameState.has_treaty(owner)
		var result := GameState.check_treaty(owner)
		b.text = "Anlaşmayı boz" if has else "Anlaşma öner"
		b.disabled = not has and result != GameState.Diplo.OK and result != GameState.Diplo.GRUDGE
		state.text = "Anlaşma yürürlükte" if has else "Boş yer: %d / %d" % [GameState.max_treaties() - GameState.treaties.size(), GameState.max_treaties()] if result == GameState.Diplo.OK else d.diplo_text(result)
		if has:
			Paper.paint(b, Paper.RED))

func _spies(body: Control, isl: String, spot: String) -> void:
	var d: Control = p.d
	var v: VBoxContainer = p._card(body, "SpyCard")
	var h: HBoxContainer = p._line(v)
	h.add_child(p._pic(UiTheme.icon("hafiye"), 62))
	var c: VBoxContainer = p._column(h, 0)
	p._head(c, "Hafiye", 24)
	var state: Label = p._text("", 19, Paper.MUTED)
	c.add_child(state)
	var send: Button = p._btn("Spy", "Hafiye gönder", true, func():
		var result := GameState.send_spy(isl, spot)
		if result == GameState.Mission.OK:
			d.notice.emit("Hafiye yola çıktı", false)
			d.close()
		else:
			d.notice.emit("Önce Hafiyehane'de hafiye yetiştir" if result == GameState.Mission.NO_TROOPS else d.mission_text(result), true))
	v.add_child(send)
	var here := GameState.spies_at(isl, spot).size()
	p._live(func():
		send.disabled = GameState.unit_count("hafiye") < 1
		var busy := GameState.spy_on_task(isl, spot)
		state.text = "Hafiyehane gerekir" if GameState.building_level("hafiyehane") < 1 and here == 0 \
			else "Elde %d hafiye · başarı %%%d · yol %s" % [GameState.unit_count("hafiye"), roundi(GameState.spy_chance(isl, spot) * 100.0),
				GameState.format_span(GameState.travel_seconds(GameState.city["island"], isl))] if here == 0 \
			else "İçeride %d hafiyen var, görev bekliyor" % here if busy.is_empty() \
			else "Görevde: %s · %s" % [GameState.spy_tasks().get(busy["task"], {}).get("name", ""), GameState.format_duration(GameState.spy_task_left(isl, spot))])
	if here == 0:
		return
	var tasks := GameState.spy_tasks()
	for task in tasks:
		var rule: Dictionary = tasks[task]
		var row: HBoxContainer = p._line(v, 10)
		var words: VBoxContainer = p._column(row, -2)
		words.add_child(p._text(rule.get("text", ""), 18, Paper.INK))
		words.add_child(p._text("%s · %s · şans %%%d" % [d.cost_text(rule.get("cost", {})), GameState.format_duration(int(rule.get("seconds", 300))),
			roundi(GameState.spy_task_chance(isl, spot, task) * 100.0)], 17, Paper.MUTED))
		var b: Button = p._btn("Task_" + task, rule.get("name", task), false, func():
			var result := GameState.start_spy_task(isl, spot, task)
			d.notice.emit("Hafiye işe koyuldu" if result == GameState.SpyTask.OK else d.spy_task_text(result), result != GameState.SpyTask.OK), 56)
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.custom_minimum_size.x = 216
		b.add_theme_font_size_override("font_size", 19)
		row.add_child(b)
		p._live(func(): b.disabled = GameState.check_spy_task(isl, spot, task) != GameState.SpyTask.OK)
	var back: Button = p._btn("Recall", "Hafiyeyi geri çağır", false, func():
		var ok := GameState.recall_spy(isl, spot)
		d.notice.emit("Hafiye eve dönüyor" if ok else "Görevdeki hafiye geri çağrılamaz", not ok), 54)
	v.add_child(back)
	p._live(func(): back.disabled = not GameState.spy_on_task(isl, spot).is_empty() and here <= 1)

func _war(body: Control, isl: String, spot: String) -> void:
	var owner: String = GameState.neighbor_at(isl, spot).get("owner", "")
	if GameState.allies.is_ally(owner):
		p._link(body, "AllyOpen", UiTheme.icon("anlasma"), "Müttefik sayfası", "Destek, mal, takas ve asker isteme", func(): p.d.open_ally(owner))
		return
	p._section(body, "Sefer")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p._add(body, h)
	for o in [["RaidOpen", "Yağma", "raid"], ["OccupyOpen", "İşgal", "occupy"], ["BlockadeOpen", "Abluka", "blockade"]]:
		var b: Button = p._btn(o[0], o[1], true, func(): p.d.open_raid(isl, spot, o[2]))
		Paper.paint(b, Paper.RED)
		h.add_child(b)

# --- A letter -----------------------------------------------------------------------

func desk(body: Control, to: Dictionary) -> void:
	var d: Control = p.d
	var owner: String = to.get("owner", "")
	var player: bool = to.get("kind", "") == "remote"
	if _to != owner:
		_to = owner
		draft = ""
	d.title_label.text = "Mektup"
	var head: VBoxContainer = p._card(body, "LetterTo")
	var h: HBoxContainer = p._line(head, 14)
	h.add_child(Hanging.make(GameState.banner_of(owner), Vector2(84, 116)))
	var c: VBoxContainer = p._column(h, 2)
	c.add_child(p._text("Kime", 18, Paper.MUTED))
	p._head(c, owner, 27)
	c.add_child(p._text(" · ".join([to.get("name", ""), "Oyuncu" if player else "Vali"].filter(func(w): return w != "")), 20, Paper.INK))
	var shut: String = Social.why_closed("mail") if player else ""
	if shut != "":
		p._add(body, p._text("Oyunculara mektup, oyun çevrimiçi açılınca yola çıkacak. Mektubunu şimdiden yazabilirsin.", 19, Paper.RED))
	var chips: HFlowContainer = p._flow(p._card(body, "Openings"), 8)
	var v: VBoxContainer = p._card(body, "Paper")
	var edit := TextEdit.new()
	edit.name = "LetterEdit"
	edit.text = draft
	edit.placeholder_text = "Selam ile başla…"
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.custom_minimum_size = Vector2(0, 300)
	edit.add_theme_font_size_override("font_size", 23)
	edit.add_theme_color_override("font_color", Paper.INK)
	edit.add_theme_color_override("font_placeholder_color", Paper.MUTED)
	edit.add_theme_color_override("caret_color", Paper.HEAD)
	for state in ["normal", "focus"]:
		var look := UiTheme.box(Color("fbf3dc"), Paper.CARD_EDGE, 1, 10)
		look.set_content_margin_all(14)
		edit.add_theme_stylebox_override(state, look)
	v.add_child(edit)
	# The foot of the letter: the writer's name, and the tuğra once it is pressed on.
	var foot: HBoxContainer = p._line(v, 12)
	var stamp: TextureRect = p._pic(SEAL, 76)
	stamp.name = "Stamp"
	stamp.modulate = Color(1, 1, 1, 0.22)
	stamp.pivot_offset = Vector2(38, 38)
	var by: VBoxContainer = p._column(foot, 0)
	by.add_child(p._text(String(GameState.profile.get("name", "Bey")), 23, Paper.HEAD, true))
	by.add_child(p._text(String(GameState.city.get("name", "")), 18, Paper.MUTED))
	foot.add_child(stamp)
	var left: Label = p._text("", 17, Paper.MUTED)
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(left)
	var send: Button = p._btn("SendLetter", "Tuğranı bas, gönder", true, func(): pass, 66)
	var count := func():
		draft = edit.text
		left.text = "%d / %d" % [draft.length(), GameState.LETTER_MAX]
		send.disabled = shut != "" or draft.strip_edges() == "" or draft.length() > GameState.LETTER_MAX
	edit.text_changed.connect(count)
	for o in OPENINGS:
		var b: Button = p._btn("Opening_" + o[0], o[0], false, func():
			edit.text = o[1]
			count.call(), 52)
		b.custom_minimum_size.x = 118
		chips.add_child(b)
	send.pressed.connect(func():
		send.disabled = true
		var err: String = await Social.mail_send(owner, "Mektup · %s" % GameState.city.get("name", ""), draft) if player \
			else GameState.write_letter(owner, to.get("name", ""), draft, to)
		if err != "":
			d.notice.emit(err, true)
			count.call()
			return
		if player:
			GameState.talk.keep(to, draft, true, GameState.now())
		draft = ""
		# The tuğra comes down on the paper, then the letter goes to its place among the private talks.
		Audio.play("build", -4.0)
		stamp.modulate.a = 0.0
		stamp.scale = Vector2.ONE * 2.2
		stamp.rotation = -0.35
		var press := stamp.create_tween().set_parallel()
		press.tween_property(stamp, "modulate:a", 1.0, 0.12)
		press.tween_property(stamp, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		press.tween_property(stamp, "rotation", 0.0, 0.2)
		await d.get_tree().create_timer(0.75).timeout
		if d.visible and d._mode == "letter":
			d.notice.emit("Mektubun yola çıktı", false)
			d.close()
			d.talk_wanted.emit(GameState.talk.with(owner)))
	p._add(body, send)
	count.call()
