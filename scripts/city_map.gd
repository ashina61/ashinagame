extends Node2D

signal active_slot_changed(slot: Node2D)

const BUILDING_SLOT_SCENE: PackedScene = preload("res://scenes/building_slot.tscn")

@export var palace_art: Texture2D
@export var palace_anchor: Vector2 = Vector2(128, 186)
@export var palace_footprint_width: float = 180.0
@onready var island_art: Sprite2D = $IslandArt
@onready var slots_container: Node2D = $Slots
var _current_selected: Node2D = null

# 24 adet izometrik hissi veren yerleşim koordinatı ve başlangıç verisi
const INITIAL_SLOTS: Array[Dictionary] = [
	{"id": "slot_01", "name": "Payitaht Sarayı", "level": 1, "cat": "Yönetim", "pos": Vector2(0, -40)},
	{"id": "slot_02", "name": "Divan-ı Hümayun", "level": 1, "cat": "Yönetim", "pos": Vector2(-180, -110)},
	{"id": "slot_03", "name": "Bedesten", "level": 1, "cat": "Ekonomi", "pos": Vector2(180, -110)},
	{"id": "slot_04", "name": "Tersane", "level": 1, "cat": "Liman", "pos": Vector2(360, 140)},
	{"id": "slot_05", "name": "Kışla", "level": 1, "cat": "Askeri", "pos": Vector2(-210, 70)},
	{"id": "slot_06", "name": "Medrese", "level": 1, "cat": "Bilim", "pos": Vector2(190, 60)},
	{"id": "slot_07", "name": "Ambar", "level": 1, "cat": "Ekonomi", "pos": Vector2(0, 120)},
	{"id": "slot_08", "name": "Surlar", "level": 1, "cat": "Savunma", "pos": Vector2(-380, -10)},
	{"id": "slot_09", "name": "Boş Arsa", "level": 0, "cat": "Genel", "pos": Vector2(-360, -180)},
	{"id": "slot_10", "name": "Boş Arsa", "level": 0, "cat": "Genel", "pos": Vector2(-180, -260)},
	{"id": "slot_11", "name": "Boş Arsa", "level": 0, "cat": "Genel", "pos": Vector2(0, -210)},
	{"id": "slot_12", "name": "Boş Arsa", "level": 0, "cat": "Genel", "pos": Vector2(180, -260)},
	{"id": "slot_13", "name": "Boş Arsa", "level": 0, "cat": "Genel", "pos": Vector2(360, -180)},
	{"id": "slot_14", "name": "Boş Arsa", "level": 0, "cat": "Genel", "pos": Vector2(390, -20)},
	{"id": "slot_15", "name": "Boş Arsa", "level": 0, "cat": "Genel", "pos": Vector2(-390, 160)},
	{"id": "slot_16", "name": "Boş Arsa", "level": 0, "cat": "Genel", "pos": Vector2(-210, 230)},
	{"id": "slot_17", "name": "Boş Arsa", "level": 0, "cat": "Genel", "pos": Vector2(0, 280)},
	{"id": "slot_18", "name": "Boş Arsa", "level": 0, "cat": "Genel", "pos": Vector2(190, 230)},
	{"id": "slot_19", "name": "Boş Arsa", "level": 0, "cat": "Genel", "pos": Vector2(-540, -100)},
	{"id": "slot_20", "name": "Boş Arsa", "level": 0, "cat": "Genel", "pos": Vector2(-540, 80)},
	{"id": "slot_21", "name": "Boş Arsa", "level": 0, "cat": "Genel", "pos": Vector2(540, -100)},
	{"id": "slot_22", "name": "Boş Arsa", "level": 0, "cat": "Genel", "pos": Vector2(540, 80)},
	{"id": "slot_23", "name": "Boş Arsa", "level": 0, "cat": "Liman", "pos": Vector2(-110, -390)},
	{"id": "slot_24", "name": "Boş Arsa", "level": 0, "cat": "Liman", "pos": Vector2(110, -390)}
]

func _ready() -> void:
	if "--greybox" in OS.get_cmdline_user_args():
		island_art.hide()
	$IslandGround.visible = not island_art.visible
	_spawn_slots()

func _spawn_slots() -> void:
	for data in INITIAL_SLOTS:
		var slot: Area2D = BUILDING_SLOT_SCENE.instantiate()
		slot.slot_id = data["id"]
		slot.building_name = data["name"]
		slot.building_level = data["level"]
		slot.category = data["cat"]
		slot.position = data["pos"]
		if slot.slot_id == "slot_01" and island_art.visible:
			slot.art_texture = palace_art
			slot.art_anchor = palace_anchor
			slot.art_footprint_width = palace_footprint_width
		slots_container.add_child(slot)

func _on_slot_selected(slot: Node2D) -> void:
	if _current_selected and _current_selected != slot:
		_current_selected.set_selected(false)
	_current_selected = slot
	_current_selected.set_selected(true)
	active_slot_changed.emit(slot)


func select_at(viewport_point: Vector2) -> void:
	# Give other plots' real footprints priority over a protruding roof.
	for slot in slots_container.get_children():
		if slot.hit_base(viewport_point):
			_on_slot_selected(slot)
			return
	for slot in slots_container.get_children():
		if slot.hit_art(viewport_point):
			_on_slot_selected(slot)
			return


func clear_selection() -> void:
	if is_instance_valid(_current_selected):
		_current_selected.set_selected(false)
	_current_selected = null
