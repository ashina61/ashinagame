extends Control
signal selection_closed

@onready var bottom_panel: PanelContainer = $BottomPanel
@onready var title_label: Label = $BottomPanel/Margin/HBox/InfoVBox/TitleLabel
@onready var meta_label: Label = $BottomPanel/Margin/HBox/InfoVBox/MetaLabel
@onready var upgrade_btn: Button = $BottomPanel/Margin/HBox/ActionsHBox/UpgradeButton
@onready var close_btn: Button = $BottomPanel/Margin/HBox/ActionsHBox/CloseButton

var _active_slot: Node2D = null

func _ready() -> void:
	bottom_panel.visible = false
	upgrade_btn.pressed.connect(_on_upgrade_pressed)
	close_btn.pressed.connect(_on_close_pressed)

func show_slot_info(slot: Node2D) -> void:
	_active_slot = slot
	_refresh_panel()
	bottom_panel.visible = true

func _refresh_panel() -> void:
	if not _active_slot:
		return
	title_label.text = "%s (Sv. %d)" % [_active_slot.building_name, _active_slot.building_level]
	meta_label.text = "Slot: %s  |  Tür: %s" % [_active_slot.slot_id, _active_slot.category]
	upgrade_btn.text = "İnşa Et (Demo)" if _active_slot.building_level == 0 else "Yükselt (Demo)"

func _on_upgrade_pressed() -> void:
	if _active_slot and _active_slot.has_method("upgrade_demo"):
		_active_slot.upgrade_demo()
		_refresh_panel()

func _on_close_pressed() -> void:
	if _active_slot:
		selection_closed.emit()
		_active_slot = null
	bottom_panel.visible = false
