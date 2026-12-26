extends RefCounted
## The sea battles the player leads (core/deniz.gd) in the course of the game: a fleet that waits
## before a harbour (mission phase "sea"), the warships that sail out against a blockade, and the
## exercise. When the wait is over the Serasker fights the battle with the usual rules (battle.gd).

const Battle := preload("res://scripts/core/battle.gd")
const Deniz := preload("res://scripts/core/deniz.gd")

var gs: Node

func _init(state: Node) -> void:
	gs = state

## Loaded when it is asked for: it speaks of GameState itself.
func _towns() -> GDScript:
	return load("res://scripts/town_view.gd")

func word(m: Dictionary) -> String:
	return "Düşman donanması limanda" if m["kind"] == "attack_in" else "Donanman limanın önünde"

## The fleet drops anchor in sight of the enemy and waits for its admiral.
func wait(m: Dictionary, t: float, foe: Dictionary) -> void:
	m["phase"] = "sea"
	m["foe"] = foe.duplicate()
	m["next_round"] = t + Deniz.rule("wait_seconds")
	gs.add_news("serasker", "Donanman %s açıklarında. Deniz cengini sen yönet: %s bekler, sonra savaşı ben başlatırım." % [
		gs.neighbor_at(m["island"], m["spot"]).get("city", ""), gs.format_duration(int(Deniz.rule("wait_seconds")))], t, gs.city_index(m["from"]))

## An enemy fleet that came to shut the harbour lies off the mole for a while. False when no
## warship is at home to meet it.
func meet(m: Dictionary) -> bool:
	var i: int = gs.city_index(m["to"])
	if i < 0 or m.get("goal", "") != "blockade" or gs.siege.port_shut(i) or gs.siege.occupied(i) or gs.allies.is_ally(m.get("owner", "")):
		return false
	if not Battle.can_fight(gs.siege._home(i, "sea")) or not Battle.can_fight(m["fleet"]):
		return false
	m["phase"] = "sea"
	m["next_round"] = float(m["arrive"]) + Deniz.rule("gate_seconds")
	gs.add_news("serasker", "%s donanması %s limanının ağzında! Gemilerini sen yönet; %s sonra cenk sensiz başlar." % [
		m.get("owner", ""), gs.cities[i]["name"], gs.format_duration(int(Deniz.rule("gate_seconds")))], float(m["arrive"]), i)
	return true

func open(m: Dictionary) -> Deniz:
	var d := Deniz.new()
	var dice := hash(m["id"]) % 100000
	if m["kind"] == "attack_in":
		var i: int = gs.city_index(m["to"])
		m["stood"] = gs.siege._home(i, "sea")
		if not Battle.can_fight(m["stood"]):
			return null
		d.setup(m["fleet"], m["stood"], gs.battle_bonus(gs.pashas.seated(gs.city_index(m["to"])), true), dice, {"mine": 1, "foe": m.get("owner", ""), "town": _towns().for_home(i, m.get("owner", ""))})
	else:
		d.setup(m["fleet"], m["foe"], gs.battle_bonus(gs.pashas.leader(m)), dice, {"foe": gs.neighbor_at(m["island"], m["spot"]).get("owner", ""), "town": _towns().for_akin(m["island"], m["spot"])})
	return d

## The battle is over: led by the player (fight), or nobody came and the Serasker fought it.
func settle(m: Dictionary, t: float, fight := {}) -> void:
	m.erase("akin_begun")
	if m["kind"] == "attack_in":
		gs.siege.resolve_blockade(m, t, fight)
		m.erase("stood")
		m["phase"] = "back"
		m["back"] = t
		return
	var foe: Dictionary = m["foe"]
	m.erase("foe")
	if fight.is_empty():
		gs.add_news("serasker", "Donanma seni bekledi; vakit dolunca deniz cengini ben başlattım.", t, gs.city_index(m["from"]))
		fight = Battle.fight(m["fleet"], foe, 0, gs.battle_bonus(gs.pashas.leader(m)))
	if m["kind"] == "blockade":
		gs._blockade_fought(m, t, fight)
	else:
		gs._sea_fought(m, t, fight)

## Our warships against those that shut the harbour; {} seconds to wait, it is fought at once.
func open_strike() -> Deniz:
	gs.advance()
	if gs.siege.check_strike("port") != "":
		return null
	var d := Deniz.new()
	d.setup(gs.siege._home(gs.current, "sea"), gs.siege.force("port"), gs.battle_bonus(gs.pashas.seated(gs.current)), randi() % 100000, {"top": 0, "foe": gs.siege.holder("port"), "town": _towns().for_home(gs.current, gs.siege.holder("port"))})
	return d

## An exercise with lent ships before the player's own harbour: nobody is lost.
func practice() -> Deniz:
	var d := Deniz.new()
	var t: Dictionary = Deniz.rules()["talim"]
	d.setup(t["theirs"], t["ours"], {}, randi() % 100000, {"mine": 1, "town": _towns().for_home(gs.current)})
	return d
