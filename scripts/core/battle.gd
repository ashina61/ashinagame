extends RefCounted
## Round-based battle between two armies (land or sea). Pure: it reads only
## GameData, so the same armies always give the same result.
##
## The battlefield has room for only so many men: each line (front, flank,
## ranged, artillery, fleet) holds a number of slots that grows with the size of
## the town fought over. Units that do not fit wait in reserve and step in as the
## line thins. Damage goes to the enemy's front line first, then flank, ranged
## and artillery (units.json "target_order"), so archers and guns are safe while
## the line holds; blows beyond the men on the field are wasted.
##
## Archers, grenadiers and guns carry a few rounds of shot ("ammo"); after that
## they fight hand to hand with their weak "melee" attack. Each side has morale:
## it falls with the share of its men lost each round and when the wall falls;
## at zero the attacker flees, or the town gives in. Defenders behind their own
## walls lose heart more slowly. A standing wall shields the defender; guns and
## sappers break it. Tophane upgrades ({unit_id: {"attack": level, "armor": level}})
## raise a side's attack by a share and its armour by points.
##
## The battle can be played all at once (fight) or one round at a time (start,
## step), so a siege can last over real time. The state is plain data and can be saved.

## Fights the whole battle. Returns:
## {"won": attacker won, "rounds": [{"attacker_lost", "defender_lost", "wall", "morale": [a, d]}],
##  "attacker": {"start", "end", "lost", "healed"}, "defender": {...},
##  "wall_start", "wall_end", "fled": "attacker" | "defender" | "", "width"}
static func fight(attacker: Dictionary, defender: Dictionary, wall_level := 0, att_up := {}, def_up := {}, town_level := -1) -> Dictionary:
	var state := start(attacker, defender, wall_level, town_level, att_up, def_up)
	while not state["over"]:
		step(state, att_up, def_up)
	return result(state)

## A fresh battle. town_level sets the width of the field (-1: from the armies' size).
## att_up / def_up may carry "_bonus" (research): {"morale": starting morale above 100, ...}.
static func start(attacker: Dictionary, defender: Dictionary, wall_level := 0, town_level := -1, att_up := {}, def_up := {}) -> Dictionary:
	var att := _clean(attacker)
	var def := _clean(defender)
	var wall := float(wall_level) * float(_rule("wall_hp_per_level", 350))
	if town_level < 0:
		town_level = clampi(ceili(maxf(count(att), count(def)) / 40.0), 1, 30)
	var state := {
		"att": att, "def": def, "att_start": att.duplicate(), "def_start": def.duplicate(),
		"att_wounds": {}, "def_wounds": {}, "wall": wall, "wall_start": wall,
		"cover": minf(wall_level * float(_rule("wall_cover_pct_per_level", 6)), float(_rule("wall_cover_max_pct", 60))),
		"width": width_for(town_level),
		"morale": [100.0 + float(att_up.get("_bonus", {}).get("morale", 0)), 100.0 + float(def_up.get("_bonus", {}).get("morale", 0))],
		"ammo": [_ammo_of(att), _ammo_of(def)], "rounds": [], "over": false, "won": false, "fled": "", "mercy": [mercy(att_up), mercy(def_up)],
	}
	_check_end(state)
	return state

## Plays one round. Does nothing once the battle is over.
static func step(state: Dictionary, att_up := {}, def_up := {}) -> void:
	if state["over"]:
		return
	var att: Dictionary = state["att"]
	var def: Dictionary = state["def"]
	var width := int(state["width"])
	var att_field := field(att, width)
	var def_field := field(def, width)
	var att_damage := _field_damage(att_field, state["ammo"][0], att_up)
	var def_damage := _field_damage(def_field, state["ammo"][1], def_up)
	var wall_before := float(state["wall"])
	state["wall"] = maxf(0.0, wall_before - _wall_damage(att, att_field, state["ammo"][0]) * (1.0 + float(att_up.get("_bonus", {}).get("wall_damage_pct", 0)) / 100.0))
	_spend_ammo(att_field, state["ammo"][0])
	_spend_ammo(def_field, state["ammo"][1])
	# Morale weighs losses against the whole army: fresh reserves keep spirits up.
	var att_men := count(att)
	var def_men := count(def)
	var shield := float(state["cover"]) / 100.0 if float(state["wall"]) > 0.0 else 0.0
	var def_lost := _strike(def, def_field, att_damage * (1.0 - shield), state["def_wounds"], def_up)
	var att_lost := _strike(att, att_field, def_damage, state["att_wounds"], att_up)
	# Morale: the share of the army lost this round, weighed.
	var loss_factor := float(_rule("morale_loss_factor", 1.6))
	var morale: Array = state["morale"]
	morale[0] -= (_share(att_lost, att_men) * 100.0 * loss_factor + float(_rule("morale_per_round", 4))) * _steadiness(att)
	morale[1] -= _share(def_lost, def_men) * 100.0 * loss_factor * float(_rule("defender_morale_factor", 0.5)) * _steadiness(def)
	if wall_before > 0.0 and float(state["wall"]) <= 0.0:
		morale[1] -= float(_rule("morale_wall_fall", 20))
	morale[0] = maxf(morale[0], 0.0)
	morale[1] = maxf(morale[1], 0.0)
	state["rounds"].append({"attacker_lost": att_lost, "defender_lost": def_lost, "wall": roundi(float(state["wall"])),
		"morale": [roundi(morale[0]), roundi(morale[1])], "field": [count(att_field), count(def_field)]})
	_check_end(state)

## The attacker gives up: the battle ends as a loss, survivors keep their lives.
static func retreat(state: Dictionary) -> void:
	if state["over"]:
		return
	state["over"] = true
	state["won"] = false
	state["fled"] = "attacker"

## Report of a finished (or abandoned) battle, in the shape fight() returns.
static func result(state: Dictionary) -> Dictionary:
	return {
		"won": state["won"], "rounds": state["rounds"], "fled": state["fled"], "width": state["width"],
		"attacker": _side(state["att_start"], state["att"].duplicate(), state.get("mercy", [0.0, 0.0])[0]), "defender": _side(state["def_start"], state["def"].duplicate(), state.get("mercy", [0.0, 0.0])[1]),
		"wall_start": roundi(float(state["wall_start"])), "wall_end": roundi(float(state["wall"])),
	}

## Losses of one side, the healed taken off, for a battle fought elsewhere (akin.gd).
static func ledger(start_: Dictionary, end: Dictionary, up := {}) -> Dictionary:
	return _side(start_, end.duplicate(), mercy(up))

## Percent of the fallen a healers' tent brings back.
static func mercy(up: Dictionary) -> float:
	return float(up.get("_bonus", {}).get("mercy_pct", 0))

static func _check_end(state: Dictionary) -> void:
	var att_ok := can_fight(state["att"])
	var def_ok := can_fight(state["def"])
	var morale: Array = state["morale"]
	if not att_ok or not def_ok:
		state["over"] = true
		state["won"] = att_ok and not def_ok
	elif morale[0] <= 0.0:
		state["over"] = true
		state["fled"] = "attacker"
	elif morale[1] <= 0.0:
		state["over"] = true
		state["won"] = true
		state["fled"] = "defender"
	elif state["rounds"].size() >= int(_rule("max_rounds", 12)):
		# Nobody broke: the attacker cannot stay forever and pulls back.
		state["over"] = true
		state["fled"] = "attacker"

## Slots per line for a town of this size: wider fields in bigger towns.
static func width_for(town_level: int) -> int:
	var w := int(_rule("field_base_width", 3)) + floori(maxi(town_level, 1) / float(_rule("field_levels_per_slot", 4)))
	return clampi(w, int(_rule("field_base_width", 3)), int(_rule("field_max_width", 7)))

## Units that fit on the field this round, line by line, filled in a fixed order.
static func field(army: Dictionary, width: int) -> Dictionary:
	var out := {}
	var lines: Dictionary = _rule("field_lines", {})
	for role in lines:
		var line: Dictionary = lines[role]
		var room := int(line.get("size", 30)) * maxi(1, ceili(width * float(line.get("share", 1.0))))
		var ids: Array = army.keys()
		ids.sort()
		for unit_id in ids:
			if room <= 0:
				break
			if _gd().unit(unit_id).get("role", "") != role or int(army[unit_id]) <= 0:
				continue
			# Big units (cavalry, guns) take more room.
			var size := maxi(1, int(_gd().unit(unit_id).get("size", 1))) if role != "fleet" else 1
			var n := mini(int(army[unit_id]), floori(room / float(size)))
			if n > 0:
				out[unit_id] = n
				room -= n * size
	return out

## True while the army has a unit that can strike (support units cannot hold a field).
static func can_fight(army: Dictionary) -> bool:
	for unit_id in army:
		if int(army[unit_id]) > 0 and _gd().unit(unit_id).get("role", "") != "support":
			return true
	return false

## Full attack of an army, all units with shot left (used by the UI and simple checks).
static func damage(army: Dictionary, up := {}) -> float:
	var total := 0.0
	for unit_id in army:
		total += int(army[unit_id]) * attack_of(unit_id, up)
	return total

## A unit's attack after its Tophane level and research ("_bonus": attack_pct / naval_attack_pct;
## powder_pct for those who shoot with gunpowder, units.json "powder").
static func attack_of(unit_id: String, up := {}, melee := false) -> float:
	var level := int(up.get(unit_id, {}).get("attack", 0))
	var u: Dictionary = _gd().unit(unit_id)
	var base := float(u.get("melee", u.get("attack", 0))) if melee else float(u.get("attack", 0))
	var extra := float(up.get("_bonus", {}).get("naval_attack_pct" if u.get("kind", "") == "sea" else "attack_pct", 0))
	if u.get("powder", false):
		extra += float(up.get("_bonus", {}).get("powder_pct", 0))   # Fişekhane
	return base * (1.0 + (level * float(_rule("upgrade_attack_pct", 10)) + extra) / 100.0)

static func armor_of(unit_id: String, up := {}) -> float:
	var level := int(up.get(unit_id, {}).get("armor", 0))
	var u: Dictionary = _gd().unit(unit_id)
	var extra := float(up.get("_bonus", {}).get("naval_armor" if u.get("kind", "") == "sea" else "armor", 0))
	return float(u.get("armor", 0)) + level * float(_rule("upgrade_armor", 1)) + extra

## Share of morale loss an army still feels: aşçılar keep spirits up.
static func _steadiness(army: Dictionary) -> float:
	var pct := 0.0
	for unit_id in army:
		pct += int(army[unit_id]) * float(_gd().unit(unit_id).get("morale", 0))
	return 1.0 - minf(pct, float(_rule("cook_max_pct", 50))) / 100.0

static func wall_damage(army: Dictionary) -> float:
	var total := 0.0
	for unit_id in army:
		total += int(army[unit_id]) * float(_gd().unit(unit_id).get("wall_damage", 0))
	return total

## Sum of attack and hit points: a rough strength figure for the UI.
static func strength(army: Dictionary) -> int:
	var total := 0.0
	for unit_id in army:
		var u: Dictionary = _gd().unit(unit_id)
		total += int(army[unit_id]) * (float(u.get("attack", 0)) * 2.0 + float(u.get("hp", 0)) / 10.0)
	return roundi(total)

static func count(army: Dictionary) -> int:
	var total := 0
	for unit_id in army:
		total += int(army[unit_id])
	return total

static func _field_damage(on_field: Dictionary, ammo: Dictionary, up: Dictionary) -> float:
	var total := 0.0
	for unit_id in on_field:
		var out_of_shot := ammo.has(unit_id) and int(ammo[unit_id]) <= 0
		total += int(on_field[unit_id]) * attack_of(unit_id, up, out_of_shot)
	return total

## Sappers dig wherever they stand; guns batter the wall only while they have shot.
static func _wall_damage(army: Dictionary, on_field: Dictionary, ammo: Dictionary) -> float:
	var total := 0.0
	for unit_id in army:
		var u: Dictionary = _gd().unit(unit_id)
		if float(u.get("wall_damage", 0)) <= 0.0:
			continue
		if u.get("role", "") == "support":
			total += int(army[unit_id]) * float(u["wall_damage"])
		elif on_field.has(unit_id) and int(ammo.get(unit_id, 1)) > 0:
			total += int(on_field[unit_id]) * float(u["wall_damage"])
	return total

static func _ammo_of(army: Dictionary) -> Dictionary:
	var out := {}
	for unit_id in army:
		var n := int(_gd().unit(unit_id).get("ammo", 0))
		if n > 0:
			out[unit_id] = n
	return out

static func _spend_ammo(on_field: Dictionary, ammo: Dictionary) -> void:
	for unit_id in on_field:
		if ammo.has(unit_id):
			ammo[unit_id] = maxi(0, int(ammo[unit_id]) - 1)

static func _share(lost: Dictionary, men: int) -> float:
	return 0.0 if men <= 0 else float(count(lost)) / men

## Deals damage to the men on the field and takes the dead from the whole army.
static func _strike(army: Dictionary, on_field: Dictionary, raw: float, wounds: Dictionary, up: Dictionary) -> Dictionary:
	var hit := on_field.duplicate()
	var lost := _apply(hit, raw, wounds, up)
	for unit_id in lost:
		army[unit_id] = int(army[unit_id]) - int(lost[unit_id])
	return lost

## Known units with a positive count, as ints.
static func _clean(army: Dictionary) -> Dictionary:
	var out := {}
	var ids: Array = army.keys()
	ids.sort()
	for unit_id in ids:
		if _gd().units.has(unit_id) and int(army[unit_id]) > 0:
			out[unit_id] = int(army[unit_id])
	return out

## Deals raw damage to the army line by line and returns the units killed.
## wounds keeps damage on a hurt but living unit between rounds.
static func _apply(army: Dictionary, raw: float, wounds: Dictionary, up := {}) -> Dictionary:
	var lost := {}
	var scale := float(_rule("armor_scale", 10))
	for role in _gd().army.get("target_order", []):
		if raw <= 0.0:
			break
		var group: Array = army.keys().filter(func(u): return _gd().unit(u).get("role", "") == role and int(army[u]) > 0)
		if group.is_empty():
			continue
		# Raw damage this line can soak before it is wiped out.
		var soak := 0.0
		var pool := 0.0
		for unit_id in group:
			var u: Dictionary = _gd().unit(unit_id)
			var left := int(army[unit_id]) * float(u["hp"]) - float(wounds.get(unit_id, 0.0))
			soak += left * (scale + armor_of(unit_id, up)) / scale
			pool += int(army[unit_id]) * float(u["hp"])
		if raw >= soak:
			for unit_id in group:
				lost[unit_id] = int(army[unit_id])
				army[unit_id] = 0
				wounds.erase(unit_id)
			raw -= soak
			continue
		# The line holds: share the blow by size.
		for unit_id in group:
			var u: Dictionary = _gd().unit(unit_id)
			var hp := float(u["hp"])
			var share := raw * int(army[unit_id]) * hp / pool
			var hurt := share * scale / (scale + armor_of(unit_id, up)) + float(wounds.get(unit_id, 0.0))
			var dead := mini(int(army[unit_id]), floori(hurt / hp))
			if dead > 0:
				lost[unit_id] = dead
				army[unit_id] = int(army[unit_id]) - dead
			wounds[unit_id] = hurt - dead * hp if int(army[unit_id]) > 0 else 0.0
		raw = 0.0
	return lost

## Start, end and losses of one side; surviving cerrahs bring some of the fallen back.
static func _side(start: Dictionary, end: Dictionary, more := 0.0) -> Dictionary:
	var lost := {}
	var fallen := 0
	for unit_id in start:
		var n := int(start[unit_id]) - int(end.get(unit_id, 0))
		if n > 0:
			lost[unit_id] = n
			if _gd().unit(unit_id).get("role", "") != "support":
				fallen += n
	var healers := 0
	for unit_id in end:
		if _gd().unit(unit_id).get("heal", false):
			healers += int(end[unit_id])
	var budget := mini(healers * int(_rule("heal_per_cerrah", 3)), floori(fallen * float(_rule("heal_max_share", 0.5)))) + floori(fallen * more / 100.0)
	var healed := {}
	if budget > 0:
		for role in _gd().army.get("target_order", []):
			for unit_id in lost:
				if budget <= 0 or _gd().unit(unit_id).get("role", "") != role or role == "support":
					continue
				var back := mini(budget, int(lost[unit_id]))
				healed[unit_id] = back
				end[unit_id] = int(end.get(unit_id, 0)) + back
				lost[unit_id] = int(lost[unit_id]) - back
				budget -= back
		for unit_id in lost.keys():
			if int(lost[unit_id]) <= 0:
				lost.erase(unit_id)
	var final := {}
	for unit_id in end:
		if int(end[unit_id]) > 0:
			final[unit_id] = int(end[unit_id])
	return {"start": start, "end": final, "lost": lost, "healed": healed}

static func _rule(key: String, fallback: Variant) -> Variant:
	return _gd().battle_rule(key, fallback)

## The GameData autoload, looked up at run time so this file also loads in tools and tests.
static func _gd() -> Node:
	if not is_instance_valid(_data):
		_data = (Engine.get_main_loop() as SceneTree).root.get_node("GameData")
	return _data

static var _data: Node
