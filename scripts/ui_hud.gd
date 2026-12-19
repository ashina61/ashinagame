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
	GameState.plot_changed.connect(_on_plot_changed)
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

func _process(_delta: float) -> void:
	if bottom_panel.visible:
		_refresh_actions()

func _refresh_panel() -> void:
	if not is_instance_valid(_active_slot):
		return
	var level: int = _active_slot.building_level
	title_label.text = _active_slot.building_name
	meta_label.text = "%s  ·  %s" % [_active_slot.category, "Boş yuva" if level == 0 else "Seviye %d" % level]
	_refresh_actions()
	preview.texture = PLOT_PREVIEW
	if _active_slot.art_texture:
		var thumb := AtlasTexture.new()
		thumb.atlas = _active_slot.art_texture
		thumb.region = ART_THUMBNAIL
		thumb.filter_clip = true
		preview.texture = thumb

## Button text and state follow GameState: duration, running job, queue, max level.
func _refresh_actions() -> void:
	if not is_instance_valid(_active_slot):
		return
	var plot_id: String = _active_slot.slot_id
	var job := GameState.job_for(plot_id)
	var text := ""
	if not job.is_empty():
		text = "İnşa ediliyor · %s" % GameState.format_duration(GameState.seconds_left(job))
	elif _active_slot.building_id == "":
		text = "Kurulacak bina yok"
	else:
		match GameState.check_upgrade(plot_id):
			GameState.Result.OK:
				var seconds := GameData.build_seconds(_active_slot.building_id, _active_slot.building_level + 1)
				text = "Yükselt · %s" % GameState.format_duration(seconds)
			GameState.Result.BUSY:
				text = "İnşaat sırası dolu"
			GameState.Result.MAX_LEVEL:
				text = "En üst seviye"
			_:
				text = "Yükseltilemez"
	upgrade_btn.text = text
	upgrade_btn.disabled = not job.is_empty() or _active_slot.building_id == "" \
		or GameState.check_upgrade(plot_id) != GameState.Result.OK

func _on_plot_changed(plot_id: String) -> void:
	if is_instance_valid(_active_slot) and _active_slot.slot_id == plot_id:
		_refresh_panel()

func _on_upgrade_pressed() -> void:
	if is_instance_valid(_active_slot):
		GameState.start_upgrade(_active_slot.slot_id)
		_refresh_actions()

func _on_close_pressed() -> void:
	if is_instance_valid(_active_slot):
		selection_closed.emit()
	_active_slot = null
	preview.texture = null
	bottom_panel.hide()
