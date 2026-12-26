extends "res://scripts/ui/ask_card.gd"
## The alarm over the map: an enemy has set out for one of our towns ("coming"), stands before
## its gate or port ("here"), or has taken it ("fallen"). Says who, where, what for and how long
## is left; the wide button leads to what can be done about it.

const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const WHY := {"loot": "Yağmaya geliyor", "occupy": "Şehrini işgale geliyor", "blockade": "Limanını ablukaya geliyor"}

## {"kind", "city" (index), "who", "goal", "until", "mission", "from"}
var word := {}
var _clock: Label

func _ready() -> void:
	name = "AlarmCard"
	super()

func _fill(v: VBoxContainer) -> void:
	v.get_parent().get_theme_stylebox("panel").border_color = Paper.RED
	var town: String = GameState.cities[word["city"]]["name"]
	var sea: bool = word["goal"] == "blockade"
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	h.add_child(Hanging.make(GameState.banner_of(word["who"]), Vector2(92, 128)))
	var c := VBoxContainer.new()
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(c)
	_line(c, {"coming": "Düşman geliyor!", "here": "Düşman limanda!" if sea else "Düşman kapıda!", "fallen": "Limanın ablukada!" if sea else "Şehrin işgal edildi!"}[word["kind"]], 36, Paper.RED, UiTheme.title_font())
	_line(c, "%s · %s" % [word["who"], word["from"]] if word["from"] != "" else word["who"], 23, Paper.INK, UiTheme.bold_font())
	_line(c, {"coming": WHY.get(word["goal"], WHY["loot"]), "here": "Savunmayı sen yönetebilirsin", "fallen": "Gemilerin çıkamaz" if sea else "Verginin bir kısmı ona gider"}[word["kind"]], 21, Paper.MUTED, UiTheme.bold_font())
	var box := PanelContainer.new()
	var look := UiTheme.box(Color("f7dcc6"), Paper.RED, 2, 14)
	look.set_content_margin_all(12)
	box.add_theme_stylebox_override("panel", look)
	v.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	row.add_child(_pic(UiTheme.icon("gemi" if sea else "sehir"), Vector2(46, 46)))
	_line(row, town, 25, Paper.INK, UiTheme.title_font()).size_flags_horizontal = SIZE_EXPAND_FILL
	_clock = _line(row, "", 30, Paper.RED, UiTheme.bold_font(), false)
	_tick()
	if word["kind"] == "coming":
		var men := 0
		var have: Dictionary = GameState.units_home(word["city"])
		for id in have:
			if (GameData.unit(id).get("building", "") == "tersane") == sea:
				men += int(have[id])
		var wall: int = GameState.building_level("surlar", word["city"])
		_line(v, "Limanda bekleyen gemin: %s" % (GameState.format_amount(men) if men > 0 else "yok") if sea else "Surun: %s · Şehirdeki askerin: %s" % ["%d. seviye" % wall if wall > 0 else "yok", GameState.format_amount(men) if men > 0 else "yok"],
			22, Paper.INK if men > 0 else Paper.RED, UiTheme.bold_font())
	_answers(v, "Tamam", {"coming": "Hazırlan", "here": "Savunmayı yönet", "fallen": "Kurtarma yolları"}[word["kind"]], Paper.RED)

func _process(_delta: float) -> void:
	_tick()

func _tick() -> void:
	if _clock:
		var left := maxi(0, ceili(float(word["until"]) - GameState.now()))
		_clock.text = GameState.format_duration(left)
		if left <= 0 and word["kind"] != "fallen":
			answer.call_deferred(false)      # he has arrived: the next word is on its way
