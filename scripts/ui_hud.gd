extends Control

signal selection_closed

const PLOT_PREVIEW: Texture2D = preload("res://assets/ui/plot.svg")
const ART_THUMBNAIL := Rect2(28, 84, 200, 160)
const RESOURCE_NODES := {
	"wood": "Wood", "marble": "Marble", "gold": "Gold", "population": "Population"
}

@onready var bottom_panel: PanelContainer = $BottomPanel
@onready var resource_row: HBoxContainer = $TopBar/Margin/HBox
@onready var title_label: Label = $BottomPanel/Margin/HBox/InfoVBox/TitleLabel
@onready var meta_label: Label = $BottomPanel/Margin/HBox/InfoVBox/MetaLabel
@onready var preview: TextureRect = $BottomPanel/Margin/HBox/Portrait/Inset/Preview
@onready var upgrade_btn: Button = $BottomPanel/Margin/HBox/ActionsHBox/UpgradeButton
@onready var close_btn: Button = $BottomPanel/Margin/HBox/ActionsHBox/CloseButton

var _active_slot: Node2D = null

func _ready() -> void:
	bottom_panel.hide()
	upgrade_btn.pressed.connect(_on_upgrade_pressed)
	close_btn.pressed.connect(_on_close_pressed)
	set_resource_amounts({})

# Only display values supplied by the economy. A real zero must not look unknown.
func set_resource_amounts(snapshot: Dictionary) -> void:
	for key in RESOURCE_NODES:
		var amount: Variant = snapshot.get(key)
		var value: Label = resource_row.get_node(RESOURCE_NODES[key] + "/Margin/Row/Value")
		value.text = "—" if amount == null else str(amount)

func show_slot_info(slot: Node2D) -> void:
	_active_slot = slot
	_refresh_panel()
	bottom_panel.show()

func _refresh_panel() -> void:
	if not is_instance_valid(_active_slot):
		return
	var level: int = _active_slot.building_level
	title_label.text = _active_slot.building_name
	meta_label.text = "%s  ·  %s" % [_active_slot.category, "Boş yuva" if level == 0 else "Seviye %d" % level]
	upgrade_btn.text = "İnşa Et (Demo)" if level == 0 else "Yükselt (Demo)"
	preview.texture = PLOT_PREVIEW
	if _active_slot.art_texture:
		var thumb := AtlasTexture.new()
		thumb.atlas = _active_slot.art_texture
		thumb.region = ART_THUMBNAIL
		thumb.filter_clip = true
		preview.texture = thumb

func _on_upgrade_pressed() -> void:
	if is_instance_valid(_active_slot) and _active_slot.has_method("upgrade_demo"):
		_active_slot.upgrade_demo()
		_refresh_panel()

func _on_close_pressed() -> void:
	if is_instance_valid(_active_slot):
		selection_closed.emit()
	_active_slot = null
	preview.texture = null
	bottom_panel.hide()
