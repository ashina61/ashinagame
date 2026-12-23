extends "res://scripts/ui/iznik_surface.gd"
## Illustrated foreground. Details stay available via the existing dialog and its live controls.
const GOODS = ["kereste","mermer","kahve","cini","guherchile"]
var page = ""
var tab = ""
var pick = 0
var amount = 100
var armor = false
var actions = []
var selected_id = ""
var busy = false
var confirm = ""
var tip = ""
var expiry = 0
var background = ""
var paint_count = 0

static func route(d):
	match d._mode:
		"market","iskele","pirate","tophane": return d._mode
		"tasks":
			if d._tasks_tab == "basari": return "medals"
		"alliance":
			if d._alliance.tab == "gorev" and not Alliance.mine().is_empty(): return "guild"
		"army":
			if d._army_building == "hafiyehane": return "agent"
		"diplomacy":
			if not GameState.spies_at(d._raid.island,d._raid.spot).is_empty(): return "spy"
		"missions":
			if not GameState.missions.is_empty(): return "routes"
		"report":
			for r in GameState.reports:
				if r.id == d._report_id and r.get("kind","") in ["raid","defense"] and (r.get("land",{}).has("attacker") or r.get("sea",{}).has("attacker")):
					return "report"
	return ""

func open(d, screen):
	page = screen
	setup(d)
	change(page)

func change(next):
	tab = next
	pick = 2 if tab == "market" else 0
	confirm = ""
	tip = ""
	if tab == "guild":
		var rows = Alliance.tasks().get("list",[])
		for i in rows.size():
			if rows[i].key == "trained": pick = i
	if tab == "pirate":
		var cr = GameState.pirate.get("cruise",{}).get("id","")
		for i in GameData.piracy.cruises.size():
			if GameData.piracy.cruises[i].id == cr: pick = i
	if tab == "spy": pick = 1
	queue_redraw()

func drag(diff, ending):
	if ending and abs(diff.x)>55 and abs(diff.x)>abs(diff.y):
		cycle(1 if diff.x<0 else -1)

func cycle(delta):
	pick += delta
	selected_id = ""
	confirm = ""
	queue_redraw()

func tap(p):
	if busy: return
	for entry in actions:
		if entry[0].has_point(p):
			Audio.play("open",-10)
			entry[1].call()
			return

func area(x,y,w,h,cb):
	actions.append([Rect2(x-w/2.0,y-h/2.0,w,h),cb])

func say(s):
	tip = s
	expiry = Time.get_ticks_msec()+2400
	queue_redraw()

func plate(x,y,w,h,t="",fs=25,tint=white,hot=false):
	var b = StyleBoxFlat.new()
	b.bg_color = Color("075c66") if hot else Color("091b32")
	b.border_color = Color("d7ac5e")
	b.set_border_width_all(2)
	b.set_corner_radius_all(mini(22,int(h/3)))
	b.shadow_size = 3
	b.shadow_color = Color("00000085")
	draw_style_box(b,Rect2(x-w/2.0,y-h/2.0,w,h))
	if t!="": fitted(t,Vector2(x,y),w-14,fs,tint,true)

func button(x,y,w,t,cb,hot=true):
	if w < 130:
		plate(x,y,w,60,t,31,white,hot)
	else:
		draw_texture_rect(art("iznik/eylem" if hot else "iznik/unvan"),Rect2(x-w/2.0,y-35,w,70),false)
		fitted(t,Vector2(x,y),w*0.77,26,white,true)
	area(x,y,w,66,cb)

func band(y,h):
	draw_rect(Rect2(0,y,1280,h),navy)
	var cloth=art("iznik/zemin")
	var src=Rect2(cloth.get_size()*0.12,cloth.get_size()*Vector2(0.76,0.17))
	draw_texture_rect_region(cloth,Rect2(0,y,1280,h),src,Color("ffffffbb"))
	for j in [y+2,y+h-3]:
		draw_line(Vector2(0,j),Vector2(1280,j),gold,2)
		for x in [16,1264]: jewel(Vector2(x,j),5,gold)

func scene(id,title,back=""):
	if background!=id:
		tex.clear()
		background=id
	var texture=art("iznik23/"+id)
	draw_texture_rect(texture,Rect2(0,0,1280,576),false)
	band(0,81)
	band(455,121)
	fitted(title,Vector2(205,40),392,32,gold,true)
	if back!="":
		button(1072,40,199,"‹ "+back,func(): change(page),false)
	else:
		button(1072,40,199,"Ayrıntılar",func(): dialog.show_details(),false)
	icon("iznik/kapat_iznik",Vector2(1232,40),66)

func arrows(x,w,t,cb=null):
	button(x-w/2.0+39,40,74,"‹",func(): cycle(-1),false)
	button(x+w/2.0-39,40,74,"›",func(): cycle(1),false)
	fitted(t,Vector2(x,40),w-162,25)
	if cb!=null: area(x,40,w-158,68,cb)

func money(cost,x,w,y=515):
	var keys=cost.keys().filter(func(k): return cost[k]>0)
	if keys.is_empty():
		label("—",Vector2(x+w/2.0,y),28,gold)
		return
	var dx=float(w)/keys.size()
	for i in keys.size():
		var k=keys[i]
		var pos=x+dx*(i+0.5)
		var pic=UI.resource_icon(k)
		if pic:
			draw_texture_rect(pic,Rect2(pos-57,y-22,44,44),false)
		fitted(GameState.format_amount(cost[k]),Vector2(pos+22,y),maxf(43,dx-48),25,gold)

func _draw():
	actions.clear()
	paint_count+=1
	match tab:
		"market": market()
		"iskele": port()
		"tophane": forge()
		"medals": medals()
		"routes": routes()
		"report": report()
		"pirate","crew","raid": pirates()
		"agent","spy": spies()
		"guild","chest": guild()
	if Time.get_ticks_msec()<expiry and tip!="":
		plate(640,413,810,62,tip,24,gold)

func market():
	scene("Bedesten","Bedesten")
	pick=posmod(pick,GOODS.size())
	var res=GOODS[pick]
	var limit=GameState.market_limit()
	amount=clampi(amount,1,maxi(1,limit))
	money({"akce":GameState.amount("akce")},758,202,40)
	fitted("Stok %d  ·  Sınır %d" % [GameState.amount(res),limit],Vector2(575,40),354,24)
	for i in GOODS.size():
		var x=[143,390,638,879,1126][i]
		plate(x,362,238,66,GameData.resource_name(GOODS[i]),27,white,i==pick)
		area(x,270,240,350,func(): pick=i)
		if pick==i: jewel(Vector2(x,409),12,jade)
	button(203,515,359,"Satın al · %d" % (amount*GameState.buy_price(res)),func(): trade(res,amount))
	button(1077,515,359,"Sat · %d" % floori(amount*GameState.sell_price(res)),func(): trade(res,-amount))
	button(455,515,91,"−",func(): amount=maxi(1,amount-10),false)
	button(825,515,91,"+",func(): amount=mini(limit,amount+10),false)
	button(640,515,235,str(amount),func(): amount=1 if amount==limit else limit,false)

func trade(res,n):
	say("İşlem tamamlandı" if GameState.trade(res,n) else "Bedesten seviyeni, akçeni ve stoklarını kontrol et")

func port():
	scene("01-Iskele","İskele")
	button(534,40,224,"Seferler",dialog.open_missions)
	money({"akce":GameState.amount("akce")},706,235,40)
	label("Limanda %d / %d" % [GameState.ships_free(),GameState.ships],Vector2(202,514),29)
	label("Kapasite %d" % GameState.ship_capacity(),Vector2(600,514),28,gold)
	button(1030,514,420,"Şayka al · %d akçe" % GameState.ship_price(),func():
		say("Yeni şayka limanda" if GameState.buy_ship() else "İskele ve yeterli akçe gerekiyor"))

func forge():
	scene("Tophane","Tophane · Sv. %d" % GameState.building_level("tophane"))
	var units=GameState.forgeable_units()
	if units.is_empty(): return
	pick=posmod(pick,units.size())
	var u=units[pick]
	arrows(675,528,GameData.unit_name(u))
	var kind="armor" if armor else "attack"
	for row in 2:
		var y=167+row*174
		var lv=GameState.upgrade_level(u,["attack","armor"][row])
		plate(456,y,189,69,"Saldırı" if row==0 else "Zırh",26,white,armor==(row==1))
		area(456,y,189,95,func(): armor=row==1)
		for j in 3:
			var x=632+j*209
			var active=j==lv and j<GameState.forge_cap()
			plate(x,y+33,144,62,["I","II","III"][j]+(" ✓" if j<lv else "  •" if active else "  ×"),25,jade if j<lv else white,active)
			area(x,y,190,148,func(): armor=row==1)
	if not GameState.forge_job.is_empty():
		var job=GameState.forge_job
		label("%s · %s · %s" % [GameData.unit_name(job.unit),"Zırh" if job.kind=="armor" else "Saldırı",GameState.format_duration(GameState.forge_seconds_left())],Vector2(458,516),27)
		button(1080,515,305,"Durdur",func(): dialog.show_details("ForgeStop"),false)
		return
	var result=GameState.check_forge(u,kind)
	label("Zırh +1" if armor else "Saldırı +%10",Vector2(166,515),28)
	if result in [GameState.Forge.MAX,GameState.Forge.LEVEL_LOW]:
		fitted(dialog.forge_text(result) if result==GameState.Forge.MAX else "Tophane %d gerekli" % (1+GameState.upgrade_level(u,kind)*6),Vector2(787,515),760,27,gold)
		return
	money(GameState.forge_cost(u,kind),332,365)
	label(GameState.format_duration(GameState.forge_seconds(u,kind)),Vector2(817,515),23)
	button(1090,515,314,"Geliştir",func():
		var r=GameState.start_forge(u,kind)
		say("Geliştirme başladı" if r==GameState.Forge.OK else dialog.forge_text(r)))

const KINDS={"transport":"Kaynak taşıma","raid":"Yağma","occupy":"İşgal","blockade":"Abluka","spy":"Hafiye","recall":"Hafiye dönüşü","deploy":"Konuşlandırma","gift":"Hediye","colonize":"Sancak kurma","attack_in":"Düşman saldırısı"}

func city_name(id,fallback):
	var i=GameState.city_index(id)
	return GameState.cities[i].name if i>=0 else fallback

func destination(m):
	var island=GameData.island_data(m.island).get("name","Ada")
	return city_name(m.get("to",""),GameState.neighbor_at(m.island,m.spot).get("city",island))

func remaining(t):
	return GameState.format_duration(maxi(0,ceili(t-GameState.now())))

func routes():
	var rows=GameState.missions
	if rows.is_empty(): return
	for i in rows.size():
		if rows[i].id==selected_id: pick=i
	pick=posmod(pick,rows.size())
	var m=rows[pick]
	selected_id=m.id
	var siege=m.phase=="siege"
	var stay=m.phase=="station"
	var sea=stay and m.kind=="blockade"
	var id="03-Kusatma" if siege else ("05-Abluka" if sea else "04-Isgal") if stay else "02-Tasima"
	scene(id,"Seferler · Boş hamle %d/%d" % [GameState.actions_free(),GameState.action_points()])
	arrows(578,340,"%d / %d" % [pick+1,rows.size()])
	button(856,40,195,"Raporlar",dialog.open_reports,false)
	var source=city_name(m.get("from",""),m.get("town",""))
	var target=destination(m)
	var kind=KINDS.get(m.kind,"Sefer")
	if stay or siege:
		plate(202,312,291,64,source)
		plate(1039,415,318,66,target,28,gold,true)
		var other=-1
		for j in rows.size():
			if j!=pick and rows[j].get("from","")==m.get("from",""):
				other=j
				break
		plate(869,190,284,60,destination(rows[other]) if other>=0 else "Açık deniz")
		if siege:
			plate(538,119,253,65,"Diğer sefer" if other>=0 else "Deniz yolu",21)
		if other>=0:
			area(737,172,580,180,func(): selected_id=rows[other].id)
		area(1050,382,400,130,func(): go_island(m.island))
		if siege:
			var b=m.battle
			fitted("Kuşatma · Tur %d/%d" % [b.rounds.size(),GameData.battle_rule("max_rounds",12)],Vector2(179,515),345,27)
			label("Moral %d / %d" % [roundi(b.morale[0]),roundi(b.morale[1])],Vector2(489,515),24,gold)
			fitted("Sonraki tur "+remaining(m.next_round),Vector2(805,515),346,24)
		else:
			fitted(kind+" · "+target,Vector2(193,515),370,28)
			label("%d gemi" % GameState.Battle.count(m.fleet) if sea else "%d asker" % GameState.Battle.count(m.units),Vector2(507,515),26)
			fitted("Liman kapalı" if sea else "Haraç %d akçe" % GameState.tribute_of(m),Vector2(797,515),327,26,gold)
		var key=m.id
		button(1124,515,288,"Onayla" if confirm==key and Time.get_ticks_msec()<expiry else ("Geri çekil" if siege else "Geri çağır"),func():
			if confirm!=key or Time.get_ticks_msec()>=expiry:
				confirm=key
				say(target+" · Dönüş için tekrar dokun")
			else:
				confirm=""
				var ok=GameState.retreat_battle(key) if siege else GameState.recall_station(key)
				say("Dönüş başladı" if ok else "Görev durumu değişti"))
		return
	plate(193,312,290,62,source)
	plate(1117,245,295,62,target)
	var out=m.phase=="out"
	var begin=m.depart if out else m.arrive
	var finish=m.arrive if out else m.back
	var fraction=clampf((GameState.now()-begin)/maxf(1.0,finish-begin),0.0,1.0)
	var track=Rect2(336,392,605,12)
	draw_rect(track,navy)
	var dx=track.size.x*fraction
	var start=track.position.x if out else track.end.x
	var end=start+dx if out else start-dx
	draw_line(Vector2(start,398),Vector2(end,398),jade,7)
	jewel(Vector2(end,398),12,gold)
	var clock=("Varış " if out else "Dönüş ")+remaining(m.arrive if out else m.back)
	plate(664,182,278,65,clock,26,jade)
	area(1096,244,351,168,func(): go_island(m.island))
	fitted(kind,Vector2(164,513),304,26)
	if m.kind=="attack_in":
		fitted("%d asker" % GameState.Battle.count(m.units),Vector2(618,515),580,28,gold)
	else:
		label("%d şayka" % m.get("ships",0),Vector2(418,515),22)
		if not m.get("cargo",{}).is_empty(): money(m.cargo,521,458)
		else: fitted(target,Vector2(755,515),420,23,gold)
	button(1126,515,262,"Adaya git",func(): go_island(m.island))

func go_island(id):
	dialog.close()
	dialog.map_target.emit(id)

func report():
	for r in GameState.reports:
		if r.id!=dialog._report_id: continue
		var defense=r.kind=="defense"
		var sea=r.get("land",{}).is_empty()
		var f=r.sea if sea else r.land
		scene("01-Zafer" if r.won else "02-Yenilgi","")
		button(151,40,267,"‹ Raporlar",dialog.open_reports,false)
		fitted(dialog.report_title(r),Vector2(623,40),620,28,gold,true)
		for i in 2:
			var friendly=i==0
			var side=f.attacker if friendly!=defense else f.defender
			var x=399 if friendly else 873
			plate(x,131,210,119)
			label("Kaybımız" if friendly else "Düşman kaybı",Vector2(x,105),22,gold)
			label("%d %s" % [GameState.Battle.count(side.lost),"gemi" if sea else "asker"],Vector2(x,150),26)
		if not r.get("loot",{}).is_empty():
			label("Kayıp" if defense else "Ganimet",Vector2(105,514),25)
			money(r.loot,201,705)
		else:
			fitted("Donanma geçit vermedi" if not r.get("landed",true) else dialog.report_title(r),Vector2(462,516),861,26)
		button(1090,514,327,"%d tur · İzle" % f.rounds.size(),func():
			var replay=dialog.body.find_child("SeaReplay" if sea else "LandReplay",true,false)
			if replay: replay.pressed.emit()
			else: dialog.show_details())
		return

func spies():
	if tab=="agent":
		scene("03-Hafiyehane","Hafiyehane · Sv. %d" % GameState.building_level("hafiyehane"))
		button(809,40,255,"Raporlar",dialog.open_reports)
		label("Hazır %d" % GameState.unit_count("hafiye"),Vector2(494,40),25)
		var job=GameState.training_in("hafiyehane")
		if not job.is_empty():
			label("Eğitim · "+remaining(job.finish),Vector2(405,515),28)
			button(1050,515,347,"Eğitim sırası",func(): dialog.show_details())
			return
		money(GameState.unit_cost("hafiye",1),23,265)
		label("1 kişi",Vector2(421,515),26)
		label(GameState.format_duration(GameState.train_seconds("hafiye",1)),Vector2(705,515),27,gold)
		button(1041,515,408,"Hafiye yetiştir",func():
			var r=GameState.train("hafiye",1)
			say("Eğitim başladı" if r==GameState.Army.OK else dialog.army_text(r,"hafiye")))
		return
	var a=dialog._raid.island
	var s=dialog._raid.spot
	scene("04-Gizli-Gorev",GameState.neighbor_at(a,s).get("city","")+" · Gizli görev")
	button(805,40,280,"Geri çağır",func():
		if GameState.recall_spy(a,s): dialog.notice.emit("Hafiye dönüyor",false)
		else: say("Görevdeki hafiye geri çağrılamaz"),false)
	var ids=["ambar","garnizon","donanma","niyet"]
	pick=posmod(pick,4)
	for i in 4:
		var x=382+i*240
		plate(x,352,230,72,["Ambar","Garnizon","Donanma","Vali"][i],25,white,i==pick)
		area(x,352,228,72,func(): pick=i)
		area(x,227,230,195,func(): pick=i)
	var task=ids[pick]
	var rule=GameState.spy_tasks()[task]
	if not GameState.spy_on_task(a,s).is_empty():
		plate(532,40,240,58,GameState.format_duration(GameState.spy_task_left(a,s)),23)
	money(rule.cost,7,250)
	label(GameState.format_duration(rule.seconds),Vector2(367,516),24)
	label("Başarı %%%d" % roundi(GameState.spy_task_chance(a,s,task)*100),Vector2(665,516),26,gold)
	button(1040,515,414,rule.name,func():
		var r=GameState.start_spy_task(a,s,task)
		say("Görev başladı" if r==GameState.SpyTask.OK else dialog.spy_task_text(r)))

func pirate_result(r):
	say("Emir verildi" if r==GameState.Pirate.OK else dialog.pirate_text(r))

func pirates():
	if tab=="crew":
		scene("05-Tayfa","Tayfa · %d puan" % GameState.pirate_points(),"Kale")
		button(779,40,238,"Baskın",func(): change("raid"))
		plate(1103,209,325,132)
		label("Kalede %d tayfa" % GameState.pirate_crew(),Vector2(1103,184),26)
		label("Toplam %d / %d" % [GameState.crew_total(),GameState.crew_cap()],Vector2(1103,233),23,gold)
		var batch=GameState.pirate.get("convert",{})
		if batch.is_empty():
			label("1 tayfa · %d puan" % GameData.piracy.crew.point_cost,Vector2(208,513),25,gold)
			for i in 3:
				var n=[5,20,GameState.max_convert()][i]
				button(550+i*287,515,264,["+5 tayfa","+20 tayfa","En çok"][i],func(): pirate_result(GameState.start_convert(n)))
		else:
			fitted(dialog._live_labels.p_crew.text,Vector2(463,515),862,24)
			button(1090,515,301,"Durdur",func(): GameState.cancel_convert(),false)
		return
	if tab=="raid":
		scene("06-Baskin","Reislere baskın","Kale")
		var list=GameData.piracy.captains
		pick=posmod(pick,list.size())
		var cap=list[pick]
		var state=GameState.captain_state(cap.id)
		button(764,40,325,"Sıralama · %d." % GameState.pirate_rank(),func(): dialog.show_details("PirateStats"),false)
		area(300,227,391,274,func(): cycle(-1))
		area(981,227,391,274,func(): cycle(1))
		plate(645,349,545,119)
		label(cap.name,Vector2(645,324),29,white,true)
		label("%d puan · Yaklaşık %d tayfa" % [int(state.points),roundi(state.crew/5.0)*5],Vector2(645,377),23,gold)
		if not GameState.pirate.get("raid",{}).is_empty():
			fitted(dialog._live_labels.p_raid.text,Vector2(640,515),1160,26)
			return
		label("%d tayfanın tamamı" % GameState.pirate_crew(),Vector2(260,515),26)
		label(GameState.format_duration(GameData.piracy.raid.seconds),Vector2(673,515),25,gold)
		var wait=GameState.raid_cooldown_left(cap.id)
		button(1040,515,413,GameState.format_duration(wait) if wait>0 else "Baskın yap",func(): pirate_result(GameState.send_pirate_raid(cap.id)),wait<=0)
		return
	scene("Korsan-Kalesi","Korsan Kalesi · Sv. %d" % GameState.pirate_level())
	button(514,40,202,"Tayfa",func(): change("crew"))
	button(784,40,298,"Reislere baskın",func(): change("raid"))
	var cruises=GameData.piracy.cruises
	pick=posmod(pick,cruises.size())
	var c=cruises[pick]
	button(577,275,92,"‹",func(): cycle(-1),false)
	plate(830,276,395,69,c.name,24)
	button(1081,275,92,"›",func(): cycle(1),false)
	plate(816,369,322,55,"%d / %d · Kale %d" % [pick+1,cruises.size(),c.level],23)
	if not GameState.pirate.get("cruise",{}).is_empty():
		fitted(dialog._live_labels.p_cruise.text,Vector2(640,515),1180,27)
		return
	fitted("Bedel · %s" % GameState.format_duration(c.seconds),Vector2(196,487),360,21)
	money(c.cost,32,329,537)
	label("Ganimet · +%d puan" % c.points,Vector2(635,486),22,gold)
	money(c.loot,403,461,537)
	button(1082,515,339,"Yelken aç",func(): pirate_result(GameState.start_cruise(c.id)))

func medals():
	var rows=GameState.achievement_list()
	var done=rows.filter(func(t): return t.done).size()
	scene("Basarilar","Başarılar · %d / %d" % [done,rows.size()])
	button(622,40,270,"Günlük",func(): dialog.open_tasks("gunluk"),false)
	pick=posmod(pick,rows.size())
	var a=rows[pick]
	for i in range(-2,3):
		var v=rows[posmod(pick+i,rows.size())]
		var x=640+i*196
		var y=213
		var d=173 if i==0 else 135
		icon("frames/medallion_teal" if i==0 else "frames/medallion_dark",Vector2(x,y),d)
		draw_texture_rect(dialog._medal(v.id),Rect2(x-d*.33,y-d*.33,d*.66,d*.66),false)
		plate(x,292,108,50,"✓" if v.claimed else ("Ödül" if v.done else "%d/%d" % [v.have,v.need]),21,gold,v.done)
		area(x,y,189,226,func(): cycle(i))
	area(115,222,92,205,func(): cycle(-1))
	area(1165,222,92,205,func(): cycle(1))
	plate(640,383,902,128,a.text,29)
	label("Ödül",Vector2(144,515),28,gold)
	money(a.reward,268,562)
	button(1065,515,367,"Alındı" if a.claimed else ("Ödülü al" if a.done else "Kilitli"),func():
		if a.done and not a.claimed:
			if not GameState.claim_achievement(a.id).is_empty():
				Audio.play("reward")
				say("Ödül alındı")
		else: say(a.text),a.done and not a.claimed)

func claim(key):
	if busy: return
	busy=true
	var err=""
	if key=="bonus": err=await Alliance.claim_bonus()
	else: err=await Alliance.claim_task(key)
	busy=false
	if not is_inside_tree(): return
	if err=="": Audio.play("reward")
	say("Ödül alındı" if err=="" else err)

func guild():
	var t=Alliance.tasks()
	if t.is_empty(): return
	var count=t.list.filter(func(r): return r.state=="claimed").size()
	if tab=="chest":
		scene("08-Haftanin-Sandigi","Haftanın Sandığı","Görevler")
		plate(668,40,355,56,"%d / 3 ödül alındı" % count)
		money(t.bonus.reward,35,823)
		var ready=t.bonus.state=="ready"
		button(1061,515,370,"Ödülü al" if ready else ("Alındı" if t.bonus.state=="claimed" else "Görevlere dön"),func():
			if ready: claim("bonus")
			else: change("guild"),ready)
		return
	scene("07-Ortak-Talim" if t.list.any(func(q):return q.key=="trained") else "Ittifak-Gorevleri","İttifak Görevleri")
	button(506,40,202,"Sıralama",func(): dialog.show_details("Board"),false)
	fitted(dialog._alliance._short_left(t.left),Vector2(779,40),320,25,gold)
	pick=posmod(pick,t.list.size())
	var row=t.list[pick]
	for i in [-1,1]:
		var side=t.list[posmod(pick+i,t.list.size())]
		var x=451+255*i
		plate(x,249,195,265)
		draw_texture_rect(dialog._alliance._task_icon(side.icon),Rect2(x-41,156,82,82),false)
		fitted(side.unit.capitalize(),Vector2(x,274),177,23)
		label("✓" if side.state=="claimed" else ("Ödül" if side.state=="ready" else "‹" if i==-1 else "›"),Vector2(x,324),29,jade)
		area(x,246,201,335,func(): cycle(i))
	plate(451,274,347,337)
	draw_texture_rect(dialog._alliance._task_icon(row.icon),Rect2(401,117,100,100),false)
	fitted(row.title,Vector2(451,241),323,27,gold,true)
	fitted("%d / %d %s" % [row.total,row.goal,row.unit],Vector2(451,305),324,24)
	fitted("Katkın %d · En az %d" % [row.mine,row.need],Vector2(451,367),330,23,jade if row.mine>=row.need else gold)
	plate(1056,370,330,84,"Sandık · %d/3" % count,26,white,true)
	area(1056,370,330,84,func(): change("chest"))
	area(1056,224,329,200,func(): change("chest"))
	var left=maxi(0,row.goal-row.total)
	if row.state=="short": left=row.need-row.mine
	fitted("%d %s kaldı" % [left,row.unit] if left>0 else "Tamamlandı",Vector2(218,515),405,25)
	money(row.reward,443,433)
	var caption={"ready":"Ödülü al","claimed":"Alındı"}.get(row.state,{"trained":"Kışlaya git","hazine":"Bağış yap","trades":"Bedesten","researched":"Medrese"}.get(row.key,"Görevi gör"))
	button(1077,515,355,caption,func():
		if row.state=="ready": claim(row.key)
		elif row.state=="claimed": change("chest")
		elif row.key=="trained": dialog.open_army("kisla")
		elif row.key=="trades": dialog.open_market()
		elif row.key=="researched": dialog.open_medrese()
		else: dialog.show_details("Task_"+row.key))
