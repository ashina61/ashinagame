extends Node2D

signal active_slot_changed(slot: Node2D)

const BUILDING_SLOT_SCENE: PackedScene = preload("res://scenes/building_slot.tscn")

# Artwork is selected by building type, never by the lot coordinate.
const BUILDING_ART := {
	"tersane": preload("res://assets/buildings/tersane_lvl1.png"),
	"surlar": preload("res://assets/buildings/surlar_lvl1.png"),
	"palace": preload("res://assets/buildings/palace_lvl1.png"),
	"divan": preload("res://assets/buildings/divan_lvl1.png"),
	"bedesten": preload("res://assets/buildings/bedesten_lvl1.png"),
	"kisla": preload("res://assets/buildings/kisla_lvl1.png"),
	"medrese": preload("res://assets/buildings/medrese_lvl1.png"),
	"ambar": preload("res://assets/buildings/ambar_lvl1.png"),
}
@onready var island_art: Sprite2D = $IslandArt
@onready var slots_container: Node2D = $Slots
var _current_selected: Node2D = null

# 24 adet izometrik hissi veren yerleşim koordinatı ve başlangıç verisi
const INITIAL_SLOTS: Array[Dictionary] = [
	{"id": "slot_01", "name": "Payitaht Sarayı", "art": "palace", "level": 1, "cat": "Yönetim", "pos": Vector2(0, -40)},
	{"id": "slot_02", "name": "Divan-ı Hümayun", "art": "divan", "level": 1, "cat": "Yönetim", "pos": Vector2(-180, -110)},
	{"id": "slot_03", "name": "Bedesten", "art": "bedesten", "level": 1, "cat": "Ekonomi", "pos": Vector2(180, -110)},
	{"id": "slot_04", "name": "Tersane", "art": "tersane", "art_position": Vector2(545, 303), "level": 1, "cat": "Liman", "pos": Vector2(360, 140)},
	{"id": "slot_05", "name": "Kışla", "art": "kisla", "level": 1, "cat": "Askeri", "pos": Vector2(-210, 70)},
	{"id": "slot_06", "name": "Medrese", "art": "medrese", "level": 1, "cat": "Bilim", "pos": Vector2(190, 60)},
	{"id": "slot_07", "name": "Ambar", "art": "ambar", "level": 1, "cat": "Ekonomi", "pos": Vector2(0, 120)},
	{"id": "slot_08", "name": "Surlar", "art": "surlar", "art_position": Vector2(-535, 226), "level": 1, "cat": "Savunma", "pos": Vector2(-380, -10)},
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
		slot.show_empty_footprint = island_art.visible
		if island_art.visible:
			slot.position = data.get("art_position", slot.position)
			slot.art_texture = BUILDING_ART.get(data.get("art", ""))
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
