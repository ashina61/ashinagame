extends Node
## The first scene. It is light, so the cover is on screen at once; the game itself
## (scenes/main.tscn) loads behind it and the bar on the cover shows how far it is.

const MAIN := "res://scenes/main.tscn"
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Opening := preload("res://scripts/ui/opening.gd")

var opening: Control
var main: Node
var _layer: CanvasLayer
var _asleep: Array = []

func _ready() -> void:
	get_tree().quit_on_go_back = false
	UiTheme.apply_phone_scale(get_window())
	get_window().size_changed.connect(_refit)
	_layer = CanvasLayer.new()
	_layer.name = "Opening"
	_layer.layer = 50
	add_child(_layer)
	# The keyboard strip and finger scrolling of the game, for the pages of the cover.
	add_child(preload("res://scripts/ui/writing_strip.gd").new())
	add_child(preload("res://scripts/ui/touch_scroll.gd").new())
	opening = Opening.new()
	opening.driven = true
	_layer.add_child(opening)
	opening.leaving.connect(_wake)
	opening.finished.connect(_done)
	_load.call_deferred()

## Android's back button on the cover: closes a page, else leaves the game.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(opening) and not opening.go_back():
		GameState.save_game()
		get_tree().quit()

func _refit() -> void:
	UiTheme.apply_phone_scale(get_window())

func _load() -> void:
	opening.load_to("Oyun açılıyor", 0.04)
	await get_tree().process_frame
	var scene: PackedScene
	if ResourceLoader.load_threaded_request(MAIN) == OK:
		var how := []
		while ResourceLoader.load_threaded_get_status(MAIN, how) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			opening.load_to("Şehir resimleri yükleniyor", 0.05 + 0.65 * float(how[0]))
			await get_tree().process_frame
		scene = ResourceLoader.load_threaded_get(MAIN)
	if scene == null:
		scene = load(MAIN)
	opening.load_to("Şehir kuruluyor", 0.74)
	await opening.caught_up()
	main = scene.instantiate()
	main.opening = opening
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	opening.load_to("Halk uyanıyor", 0.9)
	# Every page finds its size once; then the town sleeps until the cover leaves.
	for i in 4:
		await get_tree().process_frame
	_sleep()
	opening.load_to("Hazır", 1.0)

func _sleep() -> void:
	main.process_mode = Node.PROCESS_MODE_DISABLED
	main.hide()
	for child in main.get_children():
		if child is CanvasLayer and child.visible:
			child.hide()
			_asleep.append(child)

func _wake() -> void:
	main.process_mode = Node.PROCESS_MODE_INHERIT
	main.show()
	for child in _asleep:
		child.show()
	_asleep.clear()
	main.arrive()

func _done() -> void:
	main.opening = null
	main.start_lesson()
	queue_free()
