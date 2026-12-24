extends SceneTree
## Sound effects load, settings persist and the settings screen toggles them.

var errors := 0
const SOUNDS := ["tap", "open", "close", "build", "build_done", "coins", "research", "train",
	"victory", "defeat", "alert", "notify", "ship", "reward", "error"]

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var audio: Node = root.get_node("Audio")
	gs.save_path = "user://test_audio.json"
	gs.new_game()
	for s in SOUNDS:
		check(audio._stream(audio.SFX_DIR + s + ".wav") != null, "sound exists: " + s)
	var amb: AudioStream = audio._ambient.stream
	check(amb is AudioStreamOggVorbis and amb.loop and amb.get_length() > 30.0, "the harbour goes on and on")
	check(audio._tracks.size() == 3, "three pieces of music")
	var heard := {}
	for i in 3:
		audio._next_track()
		heard[audio._music.stream.resource_path] = true
	check(heard.size() == 3 or audio._queue.size() > 0, "every piece has its turn")
	audio.play("nope")   # a missing sound is skipped quietly
	audio.set_sfx(true)
	audio.play("tap")
	check(audio._players.any(func(p): return p.playing), "a voice plays")
	var played: int = audio._next
	audio.play("tap")
	check(audio._next == played, "same sound too soon is dropped")

	# Game events make sounds.
	gs.resources["kereste"] = 5000.0
	var before: int = audio._next
	await create_timer(0.1).timeout
	gs.start_upgrade("slot_01")
	check(audio._next != before, "construction makes a sound")

	# Settings screen and persistence.
	audio.set_music(true)  # Start from a known state even after a previous session.
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var hud: Control = game.get_node("UI/UiHud")
	var nav_btn: Button = hud.profile_btn
	check(root.get_visible_rect().encloses(nav_btn.get_global_rect()), "settings button on screen")
	nav_btn.pressed.emit()
	await process_frame
	var dialog: Control = hud.dialog
	dialog.open_settings("options")
	await process_frame
	check(dialog._profile_tab == "options" and audio.sfx_on, "sound toggle shown")
	dialog.body.find_child("Sfx", true, false).pressed.emit()
	await process_frame
	check(not audio.sfx_on, "sound switched off")
	var cfg := ConfigFile.new()
	check(cfg.load(audio.SETTINGS) == OK and cfg.get_value("audio", "sfx") == false, "setting saved")
	dialog.body.find_child("Music", true, false).pressed.emit()
	await process_frame
	check(not audio.music_on and not audio._ambient.playing, "music and ambience off")
	audio.set_sfx(true)
	audio.set_music(true)
	check(audio._ambient.playing, "ambience back on")

	gs.delete_save()
	print("Audio: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
