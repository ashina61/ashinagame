extends "res://scripts/ui/ask_card.gd"
## The Sultan's protection and the Divan level that ends it. Before the work starts the Vezir asks
## (over = false); when the Divan stands he says that the town can now be attacked (over = true).
## Both show what would meet an enemy: the walls and the men at home.

var over := false

func _ready() -> void:
	name = "ShieldCard"
	super()

func _fill(v: VBoxContainer) -> void:
	var level: int = GameState.shield_divan()
	if over:
		_head(v, "res://assets/ui/vezir.svg", "Himaye sona erdi", "Divanhane %d. seviyede; şehrin artık kendi kılıcınla ayakta." % level, Paper.RED)
		_line(v, "Bundan sonra şehrin yağmalanabilir, limanın ablukaya alınabilir, şehrin işgal edilebilir.", 22, Paper.INK, UiTheme.bold_font())
	else:
		_head(v, "res://assets/ui/vezir.svg", "Paşam, bir düşün!", "Divanhane %d. seviyeye çıkınca Sultan'ın himayesi biter." % level, Paper.RED)
		_line(v, "O andan sonra şehrin saldırılara açık olur: yağma, abluka, işgal. Himaye bir daha geri gelmez.", 22, Paper.INK, UiTheme.bold_font())
	var wall: int = GameState.building_level("surlar", 0)
	var men := 0
	for id in GameState.units_home(0):
		men += int(GameState.units_home(0)[id])
	var list := VBoxContainer.new()
	list.name = "Ready"
	list.add_theme_constant_override("separation", 6)
	v.add_child(list)
	_state(list, "surlar", "Surların", "%d. seviye" % wall if wall > 0 else "Yok", wall > 0)
	_state(list, "saldir", "Şehirdeki askerin", GameState.format_amount(men) if men > 0 else "Yok", men > 0)
	if over:
		_answers(v, "Tamam", "Surlara bak" if wall > 0 else "Sur çek")
	else:
		_answers(v, "Vazgeç", "Yine de yükselt", Paper.RED)

func _state(to: Control, icon: String, what: String, how: String, good: bool) -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Paper.card())
	to.add_child(box)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	box.add_child(h)
	h.add_child(_pic(GameData.building_texture(icon, maxi(1, GameState.building_level(icon, 0))) if icon == "surlar" else UiTheme.icon(icon), Vector2(44, 44)))
	_line(h, what, 22, Paper.INK, UiTheme.bold_font()).size_flags_horizontal = SIZE_EXPAND_FILL
	_line(h, how, 23, Paper.GREEN if good else Paper.RED, UiTheme.bold_font(), false)
