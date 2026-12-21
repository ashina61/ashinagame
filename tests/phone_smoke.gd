extends SceneTree
## Phone comfort: at a small landscape phone (873x393 dp) every window keeps
## the town visible around it, the close button is reachable and text is big enough.

var errors := 0
var shots := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_phone.json"
	gs.clock_offset = 0.0
	gs.new_game()
	var capture := "--capture" in OS.get_cmdline_user_args()
	# Picture buttons: every icon exists, and a delivered PNG beats its SVG placeholder.
	var UiTheme = load("res://scripts/ui/ui_theme.gd")
	for id in ["ada", "sehir", "dunya", "divan", "medrese", "seferler", "raporlar", "ayarlar", "kapat", "bilgi", "yukselt", "insa", "yonet", "iptal", "git", "saldir"]:
		check(UiTheme.icon(id) != null, "icon " + id)
	check(UiTheme.art_path("res://assets/buildings/palace_lvl1.svg") == "res://assets/buildings/palace_lvl1.png", "PNG wins over SVG of the same name")
	check(UiTheme.art_path("res://assets/ui/icons/kapat.svg") == "res://assets/ui/icons/kapat.webp", "painted WebP replaces the close icon")
	check(UiTheme.art_path("res://assets/icon.svg") == "res://assets/icon.svg", "SVG fallback remains available")
	for size in [Vector2i(873, 393), Vector2i(740, 340)]:
		root.size = size
		var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(game)
		await frames()
		var hud: Control = game.get_node("UI/UiHud")
		var view := hud.get_viewport_rect().size
		if capture and size.x == 873:
			await snap("Telefon-Sehir")
		var opens := {
			"medrese": func(): hud.dialog.open_medrese(),
			"settings": func(): hud.dialog.open_settings(),
			"help": func(): hud.dialog.open_help("guide"),
			"advisor": func(): hud.dialog.open_advisor("kethuda"),
			"empire": func(): hud.dialog.open_empire(),
			"army": func(): hud.dialog.open_army("kisla"),
		}
		for key in opens:
			opens[key].call()
			await frames()
			if hud.dialog.mobile:
				var face: Control = hud.dialog.mobile
				check(Rect2(Vector2.ZERO,view).grow(1).encloses(face.get_global_rect()), "new screen fits")
				if capture and size.x == 873:await snap("Mobil-"+key)
				hud.dialog.show_details()
				await frames()
			var card: Control = hud.dialog.card
			var r := card.get_global_rect()
			# A page fills the screen beside its speaker; it must not spill over the edges.
			check(Rect2(Vector2.ZERO, view).grow(1.0).encloses(r), "%s page fits the screen at %s (%s)" % [key, size, r])
			check(hud.dialog.is_page(), "%s is a full page" % key)
			var close: Control = hud.dialog.find_child("CloseButton", true, false)
			check(close != null and Rect2(Vector2.ZERO, view).encloses(close.get_global_rect()), "%s close button on screen" % key)
			check(close.size.y >= 56.0, "%s close button is thumb sized" % key)
			check(close.icon != null, "%s close button is a picture" % key)
			if key == "medrese":
				var tab: Button = hud.dialog.body.find_child("Branch_iktisat", true, false)
				check(tab != null and tab.icon != null, "research tabs have pictures")
				var row: Control = hud.dialog.body.find_child("Research_olcu_tarti", true, false)
				check(row != null and row.find_child("Thumb", true, false) != null, "research rows have a picture")
				var rb: Button = row.find_child("Research", true, false)
				check(rb.icon != null, "row button has a picture")
			if key == "army":
				var unit_row: Control = hud.dialog.body.find_child("Unit_azap", true, false)
				check(unit_row != null and unit_row.find_child("Thumb", true, false) != null, "unit rows have a picture")
			if key == "settings":
				var reset: Button = hud.dialog.body.find_child("Reset", true, false)
				check(reset == null or reset.icon != null, "settings buttons have pictures")
			if capture and size.x == 873:
				await snap("Telefon-" + key)
			hud.dialog.close()
			await frames()
		game.queue_free()
		await frames()
	gs.delete_save()
	print("Phone: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/Payitaht-%s.png" % name)

func frames() -> void:
	for i in 4:
		await process_frame

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
