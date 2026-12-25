extends SceneTree
## People keep to the streets: no lane leads through a building, and whoever walks behind a
## house is hidden by it (behind_houses.gdshader with a picture for every stage of the town).

var Growth: GDScript
var Ground: GDScript
var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	Growth = load("res://scripts/city_growth.gd")
	Ground = load("res://scripts/town_ground.gd")
	var data: Node = root.get_node("GameData")
	var inside := 0
	for raw in data.city_life["streets"]:
		for i in raw.size() - 1:
			var a := Vector2(raw[i][0], raw[i][1])
			var b := Vector2(raw[i + 1][0], raw[i + 1][1])
			for s in 12:
				var at := a.lerp(b, s / 12.0)
				for p in data.plots:
					if p["kind"] in ["wall", "coast"]:
						continue
					var off: Vector2 = (at - p["pos"]) / (Vector2(132.0, 76.5) * float(p.get("size", 1.0)))
					if absf(off.x) + absf(off.y) < 1.0:
						inside += 1
	check(inside == 0, "no lane leads through a building (%d)" % inside)
	for stage in range(1, 7):
		var c: Texture2D = Ground.cover(stage)
		check(c != null and c.get_size() == Vector2(1240, 1120), "the town of stage %d tells what it hides" % stage)
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_folk.json"
	gs.new_game()
	gs.plots["slot_02"] = {"building": "kisla", "level": 12}
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for i in 4:
		await process_frame
	var life: Node = game.find_child("CityLife", true, false)
	check(life._walkers.size() >= life.MIN_WALKERS, "people are out")
	check(life._walkers.all(func(w): return w["node"].material == Growth.behind), "houses hide them")
	check(Growth.behind.get_shader_parameter("cover") == Ground.cover(data.ground_stage(1) + 1), "the houses of today")
	var troop: Node = game.find_child("CityTroop", true, false)
	check(troop.files.size() > 0 and troop.files.all(func(f): return f["men"].all(func(m): return m.material == Growth.behind)), "and the garrison on its rounds")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_folk.json"))
	print("FAILURES: %d" % errors)
	quit(1 if errors > 0 else 0)

func check(cond: bool, what: String) -> void:
	if not cond:
		errors += 1
		print("FAIL: " + what)
