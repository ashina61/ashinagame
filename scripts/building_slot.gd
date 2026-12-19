extends Area2D


@export var slot_id: String = "slot_01"
@export var building_name: String = "Boş Arsa"
@export var building_level: int = 0
@export var category: String = "Merkez"

@onready var box: ColorRect = $Box
@onready var border: ReferenceRect = $Border
@onready var label: Label = $Label

var is_selected: bool = false

func _ready() -> void:
	_update_visual()

func set_selected(selected: bool) -> void:
	is_selected = selected
	_update_visual()

func upgrade_demo() -> void:
	building_level += 1
	_update_visual()

func _update_visual() -> void:
	if label:
		label.text = "%s\nSv. %d" % [building_name, building_level]
	if box:
		if is_selected:
			# Seçili slot: sıcak bronz/amber ton
			box.color = Color(0.55, 0.37, 0.21, 0.95)
		elif building_level > 0:
			# Dolu slot: koyu espresso/toprak
			box.color = Color(0.28, 0.20, 0.14, 0.92)
		else:
			# Boş arsa: koyu nötr gri-kahve
			box.color = Color(0.18, 0.15, 0.13, 0.85)
	if border:
		border.border_color = Color(0.88, 0.69, 0.38, 1.0) if is_selected else Color(0.45, 0.35, 0.25, 0.7)
		border.border_width = 3.0 if is_selected else 1.5
