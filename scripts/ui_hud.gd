extends Control

signal selection_closed
signal view_requested(view: String)

const PLOT_PREVIEW: Texture2D = preload("res://assets/ui/plot.svg")
const CityDialog := preload("res://scripts/ui/city_dialog.gd")
const ART_THUMBNAIL := Rect2(28, 84, 200, 160)
const RESOURCE_NODES := {
	"wood": "Wood", "marble": "Marble", "gold": "Gold", "population": "Population"
}
const C_COST := Color(0.78, 0.66, 0.51, 1)
const C_WARN := Color(0.88, 0.54, 0.42, 1)

@onready var bottom_panel: PanelContainer = $BottomPanel
@onready var resource_row: HBoxContainer = $TopBar/Margin/HBox
@onready var title_label: Label = $BottomPanel/Margin/HBox/InfoVBox/TitleLabel
@onready var meta_label: Label = $BottomPanel/Margin/HBox/InfoVBox/MetaLabel
@onready var cost_label: Label = $BottomPanel/Margin/HBox/InfoVBox/CostLabel
@onready var preview: TextureRect = $BottomPanel/Margin/HBox/Portrait/Inset/Preview
@onready var upgrade_btn: Button = $BottomPanel/Margin/HBox/ActionsHBox/UpgradeButton
@onready var manage_btn: Button = $BottomPanel/Margin/HBox/ActionsHBox/ManageButton
@onready var cancel_btn: Button = $BottomPanel/Margin/HBox/ActionsHBox/CancelButton
@onready var close_btn: Button = $BottomPanel/Margin/HBox/ActionsHBox/CloseButton

var dialog: Control
var view_btn: Button
var _active_slot: Node2D = null
var _island_info: Dictionary = {}
var _view := "city"

func _ready() -> void:
	bottom_panel.hide()
	view_btn = CityDialog._button("Ada", true)
	view_btn.name = "ViewButton"
	view_btn.custom_minimum_size = Vector2(132, 64)
	view_btn.position = Vector2(14, 72)
	view_btn.pressed.connect(func(): view_requested.emit("city" if _view == "island" else "island"))
	add_child(view_btn)
	dialog = CityDialog.new()
	dialog.name = "Dialog"
	add_child(dialog)
	upgrade_btn.pressed.connect(_on_upgrade_pressed)
	manage_btn.pressed.connect(_on_manage_pressed)
	cancel_btn.pressed.connect(_on_cancel_pressed)
	close_btn.pressed.connect(_on_close_pressed)
	GameState.plot_changed.connect(_on_plot_changed)
	GameState.resources_changed.connect(_refresh_resources)
	_refresh_resources()

func _process(_delta: float) -> void:
	if bottom_panel.visible:
		_refresh_actions()

# Only display values supplied by the economy. A real zero must not look unknown.
func set_resource_amounts(snapshot: Dictionary) -> void:
	for key in RESOURCE_NODES:
		var amount: Variant = snapshot.get(key)
		var value: Label = resource_row.get_node(RESOURCE_NODES[key] + "/Margin/Row/Value")
		value.text = "—" if amount == null else str(amount)

func _refresh_resources() -> void:
	var cap := int(GameState.storage_cap())
	var fmt := func(res: String) -> String:
		return GameState.format_amount(GameState.amount(res))
	set_resource_amounts({
		"wood": fmt.call("kereste"), "marble": fmt.call("mermer"), "gold": fmt.call("akce"),
		"population": "%s/%s" % [fmt.call("nufus"), GameState.format_amount(int(GameState.housing_cap()))],
	})
	# Goods at the Ambar limit turn amber so the player knows production is wasted.
	for pair in [["Wood", "kereste"], ["Marble", "mermer"]]:
		var value: Label = resource_row.get_node(pair[0] + "/Margin/Row/Value")
		var full: bool = GameState.amount(pair[1]) >= cap
		value.add_theme_color_override("font_color", C_WARN if full else Color(0.9529, 0.8941, 0.8, 1))

func set_view(view: String) -> void:
	_view = view
	view_btn.text = "Şehir" if view == "island" else "Ada"

func close_panel() -> void:
	_on_close_pressed()
	dialog.close()

## Bottom panel for something tapped on the island.
func show_island_info(info: Dictionary) -> void:
	_active_slot = null
	_island_info = info
	title_label.text = info.get("name", "")
	manage_btn.visible = false
	cancel_btn.visible = false
	upgrade_btn.visible = true
	upgrade_btn.disabled = false
	cost_label.text = ""
	cost_label.add_theme_color_override("font_color", C_COST)
	preview.texture = PLOT_PREVIEW
	match info.get("kind"):
		"player":
			meta_label.text = "Senin şehrin  ·  %d bina" % _building_count()
			upgrade_btn.text = "Şehre git"
		"neighbor":
			meta_label.text = "%s  ·  Seviye %d" % [info["owner"], info["level"]]
			cost_label.text = "Komşu şehir. Ticaret ve diplomasi ileride açılacak."
			upgrade_btn.visible = false
		"site":
			var res: String = info["resource"]
			meta_label.text = "Ada ocağı  ·  Seviye %d  ·  %d işçi" % [GameState.site_level(res), int(GameState.workers[res])]
			cost_label.text = "%s %s / saat" % [GameState.format_amount(roundi(GameState.rate_per_hour(res))), GameData.resource_name(res).to_lower()]
			upgrade_btn.text = "Yönet"
		"monument":
			meta_label.text = "Ada abidesi"
			cost_label.text = "Abide bağışları araştırmayla birlikte açılacak."
			upgrade_btn.visible = false
		_:
			meta_label.text = "Boş şehir yeri"
			cost_label.text = "Yeni şehir (sancak) kurmak ileride mümkün olacak."
			upgrade_btn.visible = false
	bottom_panel.show()

func _building_count() -> int:
	var count := 0
	for plot_id in GameState.plots:
		if GameState.building_of(plot_id) != "":
			count += 1
	return count

func show_slot_info(slot: Node2D) -> void:
	_island_info = {}
	upgrade_btn.visible = true
	_active_slot = slot
	_refresh_panel()
	bottom_panel.show()

func _refresh_panel() -> void:
	if not is_instance_valid(_active_slot):
		return
	var level: int = _active_slot.building_level
	title_label.text = _active_slot.building_name
	meta_label.text = "%s  ·  %s" % [_active_slot.category, "Boş yuva" if level == 0 else "Seviye %d" % level]
	var effect := _effect_text(_active_slot.building_id, level)
	if effect != "":
		meta_label.text += "  ·  " + effect
	_refresh_actions()
	preview.texture = PLOT_PREVIEW
	if _active_slot.art_texture:
		var thumb := AtlasTexture.new()
		var tex: Texture2D = _active_slot.art_texture
		thumb.atlas = tex
		thumb.region = Rect2(ART_THUMBNAIL.position * tex.get_size() / 256.0, ART_THUMBNAIL.size * tex.get_size() / 256.0)
		thumb.filter_clip = true
		preview.texture = thumb

func _effect_text(building_id: String, level: int) -> String:
	match building_id:
		"divan":
			return "Nüfus sınırı %s" % GameState.format_amount(int(GameData.effect("divan", "housing", level)))
		"ambar":
			return "Depo %s" % GameState.format_amount(int(GameState.storage_cap()))
		"palace", "kahvehane", "hamam":
			return "Memnuniyet +%d" % int(GameData.effect(building_id, "happiness", level))
		"medrese":
			return "%d âlim yeri" % int(GameData.effect("medrese", "scholars", level))
	return ""

## Button text and state follow GameState: cost, duration, running job, queue, max level.
func _refresh_actions() -> void:
	if not is_instance_valid(_active_slot):
		return
	var plot_id: String = _active_slot.slot_id
	var building_id: String = _active_slot.building_id
	var job := GameState.job_for(plot_id)
	manage_btn.visible = building_id in ["divan", "medrese"] and _active_slot.building_level > 0
	cancel_btn.visible = not job.is_empty()
	cost_label.text = ""
	cost_label.add_theme_color_override("font_color", C_COST)
	if not job.is_empty():
		upgrade_btn.text = "İnşa ediliyor · %s" % GameState.format_duration(GameState.seconds_left(job))
		upgrade_btn.disabled = true
		cost_label.text = "%s, seviye %d oluyor" % [GameData.building_name(job["building"]), job["target_level"]]
		return
	if building_id == "":
		var options := GameState.buildable_on(plot_id)
		upgrade_btn.text = "İnşa Et" if not options.is_empty() else "Kurulacak bina yok"
		upgrade_btn.disabled = options.is_empty()
		if not options.is_empty():
			cost_label.text = "%d bina kurulabilir" % options.size()
		return
	var result := GameState.check_upgrade(plot_id)
	var cost := GameState.next_level_cost(plot_id)
	if result != GameState.Result.MAX_LEVEL:
		cost_label.text = "Gerekli: " + CityDialog.cost_text(cost)
		if not GameState.can_afford(cost):
			cost_label.add_theme_color_override("font_color", C_WARN)
	match result:
		GameState.Result.OK, GameState.Result.NOT_ENOUGH:
			var seconds := GameState.build_time(building_id, _active_slot.building_level + 1)
			upgrade_btn.text = "Yükselt · %s" % GameState.format_duration(seconds)
		GameState.Result.BUSY:
			upgrade_btn.text = "İnşaat sırası dolu"
		GameState.Result.MAX_LEVEL:
			upgrade_btn.text = "En üst seviye"
		_:
			upgrade_btn.text = "Yükseltilemez"
	upgrade_btn.disabled = result != GameState.Result.OK

func _on_plot_changed(plot_id: String) -> void:
	if is_instance_valid(_active_slot) and _active_slot.slot_id == plot_id:
		_refresh_panel()

func _on_upgrade_pressed() -> void:
	if not _island_info.is_empty():
		match _island_info.get("kind"):
			"player":
				view_requested.emit("city")
			"site":
				dialog.open_site(_island_info["resource"])
		return
	if not is_instance_valid(_active_slot):
		return
	if _active_slot.building_id == "":
		dialog.open_build_menu(_active_slot.slot_id)
	else:
		GameState.start_upgrade(_active_slot.slot_id)
	_refresh_actions()

func _on_manage_pressed() -> void:
	if is_instance_valid(_active_slot) and _active_slot.building_id == "medrese":
		dialog.open_medrese()
	else:
		dialog.open_divan()

func _on_cancel_pressed() -> void:
	if is_instance_valid(_active_slot):
		GameState.cancel_job(_active_slot.slot_id)
		_refresh_actions()

func _on_close_pressed() -> void:
	if is_instance_valid(_active_slot) or not _island_info.is_empty():
		selection_closed.emit()
	_active_slot = null
	_island_info = {}
	preview.texture = null
	bottom_panel.hide()
