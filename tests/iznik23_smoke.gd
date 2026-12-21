extends SceneTree
var d
var fails=0

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		fails+=1
		push_error(msg)

func frames():
	for i in 5: await process_frame

func page(key):
	await frames()
	check(d.folio!=null and d.folio.tab==key and d.folio.paint_count>0,"Visible artwork: "+key)
	if d.folio:
		print(key," ",d.folio.background," ",d.folio.actions.size())
		check(d.folio.actions.size()>=2,"Tap targets: "+key)
		check(root.get_visible_rect().grow(1).encloses(d.folio.get_global_rect()),"Safe area: "+key)

func touch(x,y):
	var pos=d.folio.get_global_transform()*Vector2(x,y)
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=pos
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)
	await frames()

func run():
	var gs=root.get_node("GameState")
	var al=root.get_node("Alliance")
	al.force_local=true
	gs.save_path="user://test23.json"
	gs.new_game()
	var buildings=["bedesten","tophane","iskele","korsan_kalesi","kervansaray","hafiyehane","kisla"]
	for i in buildings.size(): gs.plots["slot_%02d" % (i+2)]={"building":buildings[i],"level":3}
	gs.population=70
	gs.resources.akce=10000
	gs.resources.guherchile=500
	gs.pirate.points=180
	root.size=Vector2i(873,393)
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames()
	d=game.get_node("UI/UiHud").dialog
	d.open_market()
	await page("market")
	await touch(825,515)
	await touch(203,515)
	check(gs.amount("kahve")==110,"Trade quantity")
	await touch(1077,515)
	check(gs.amount("kahve")==0,"Sell")
	await touch(1072,40)
	check(not d.folio and d._center.visible,"Details")
	d.open_iskele()
	await page("iskele")
	await touch(1040,515)
	check(gs.ships==1,"Buy ship")
	d.open_tophane()
	await page("tophane")
	await touch(1090,515)
	check(not gs.forge_job.is_empty(),"Forge started")
	d.open_tasks("basari")
	await page("medals")
	d.open_army("hafiyehane")
	await page("agent")
	await touch(1040,515)
	check(not gs.training_in("hafiyehane").is_empty(),"Train")
	gs.spies.append({"id":"agent","from":gs.city.id,"island":"zeytinli","spot":"spot_05","task":"","since":gs.now(),"task_end":0.0,"chance":0.0})
	d.open_diplomacy("zeytinli","spot_05")
	await page("spy")
	await touch(1040,515)
	check(gs.spies[0].task=="garnizon","Spy task")
	d.open_pirate()
	await page("pirate")
	await touch(514,40)
	await page("crew")
	await touch(550,515)
	check(not gs.pirate.get("convert",{}).is_empty(),"Crew conversion")
	await touch(779,40)
	await page("raid")
	d.close()
	for a in al.listing():
		if a.open:
			check(await al.join(a.id)=="","Join")
			break
	d.open_alliance("gorev")
	await page("guild")
	await touch(1056,364)
	await page("chest")
	d.close()
	root.size=Vector2i(1280,720)
	gs._launch("transport","zeytinli","spot_05",{"kereste":3},1,"")
	var m=gs.missions[0]
	d.open_missions()
	await page("routes")
	m.phase="station"
	m.kind="occupy"
	m.units={"azap":10}
	m.station_at=gs.now()
	d._rebuild()
	await page("routes")
	m.kind="blockade"
	m.fleet={"kadirga":2}
	d._rebuild()
	await page("routes")
	await touch(1124,515)
	check(m.phase=="station","Confirm before recall")
	await touch(1124,515)
	check(m.phase=="back","Fleet returning")
	d.close()
	gs.missions.clear()
	for win in [true,false]:
		var battle=gs.Battle.fight({"azap":100 if win else 2},{"azap":2 if win else 100})
		var report=gs._new_report("raid",gs.now(),{"from":"Payitaht","target":"Kayalar","won":battle.won,"land":battle,"sea":{},"loot":{}})
		gs.reports.push_front(report)
		d.open_report(report.id)
		await page("report")
		check(d.folio.background==("01-Zafer" if win else "02-Yenilgi"),"Correct battle outcome")
		await touch(1090,515)
		check(is_instance_valid(d._replay),"Battle replay")
		d.close()
	gs.delete_save()
	print("Iznik23 failures ",fails)
	quit(fails)
