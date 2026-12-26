extends "res://scripts/ui/ask_card.gd"
## "Bir talim yapalım mı?": once, some advices into the game, the Serasker invites the player to a
## raid that costs nothing. Later is a full answer: the way stays open in Menü › Savaş provası.

func _ready() -> void:
	name = "PracticeCard"
	super()

func _fill(v: VBoxContainer) -> void:
	_head(v, "res://assets/ui/advisor_serasker.svg", "Talim akını", "Serasker seni talim meydanına çağırıyor.")
	_line(v, "Bir akını baştan sona sen yönet: otağını kur, orduyu diz, hücum emrini ver. Askerler ödünç; kimse ölmez, şehrin himayesi sürer.", 22, Paper.INK, UiTheme.bold_font())
	var gift := HBoxContainer.new()
	gift.alignment = BoxContainer.ALIGNMENT_CENTER
	gift.add_theme_constant_override("separation", 8)
	v.add_child(gift)
	_line(gift, "Kazanırsan", 21, Paper.MUTED, UiTheme.bold_font(), false)
	for res in GameState.PRACTICE_GIFT:
		gift.add_child(_pic(UiTheme.resource_icon(res), Vector2(36, 36)))
		_line(gift, str(GameState.PRACTICE_GIFT[res]), 23, Paper.INK, UiTheme.bold_font(), false)
	_answers(v, "Sonra", "Talime çık")
