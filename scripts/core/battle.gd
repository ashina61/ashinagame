extends RefCounted
## Round-based battle between two armies (land or sea). Pure: it reads only
## GameData, so the same armies always give the same result.
##
## Each round both sides strike at once. Damage goes to the enemy's front line
## first, then flank, ranged, artillery and support (units.json "target_order"),
## so archers and guns are safe while the line holds. Armour shrinks the damage
## a unit takes. A standing wall shields the defender; guns and sappers break it.
## Tophane upgrades ({unit_id: {"attack": level, "armor": level}}) raise a
## side's attack by a share and its armour by points.

## Fights up to "max_rounds" rounds. Returns:
## {"won": attacker won, "rounds": [{"attacker_lost", "defender_lost", "wall"}],
##  "attacker": {"start", "end", "lost", "healed"}, "defender": {...},
##  "wall_start", "wall_end"}
static func fight(attacker: Dictionary, defender: Dictionary, wall_level := 0, att_up := {}, def_up := {}) -> Dictionary:
	var att := _clean(attacker)
	var def := _clean(defender)
	var att_start := att.duplicate()
	var def_start := def.duplicate()
	var att_wounds := {}
	var def_wounds := {}
	var wall_start := float(wall_level) * float(_gd().battle_rule("wall_hp_per_level", 350))
	var wall := wall_start
	var cover_pct := minf(wall_level * float(_gd().battle_rule("wall_cover_pct_per_level", 6)), float(_gd().battle_rule("wall_cover_max_pct", 60)))
	var rounds: Array = []
	for _i in range(int(_gd().battle_rule("max_rounds", 8))):
		if not can_fight(att) or not can_fight(def):
			break
		var att_damage := damage(att, att_up)
		var def_damage := damage(def, def_up)
		wall = maxf(0.0, wall - wall_damage(att))
		var shield := cover_pct / 100.0 if wall > 0.0 else 0.0
		var def_lost := _apply(def, att_damage * (1.0 - shield), def_wounds, def_up)
		var att_lost := _apply(att, def_damage, att_wounds, att_up)
		rounds.append({"attacker_lost": att_lost, "defender_lost": def_lost, "wall": roundi(wall)})
	var won := can_fight(att) and not can_fight(def)
	return {
		"won": won, "rounds": rounds,
		"attacker": _side(att_start, att), "defender": _side(def_start, def),
		"wall_start": roundi(wall_start), "wall_end": roundi(wall),
	}

## True while the army has a unit that can strike (support units cannot hold a field).
static func can_fight(army: Dictionary) -> bool:
	for unit_id in army:
		if int(army[unit_id]) > 0 and _gd().unit(unit_id).get("role", "") != "support":
			return true
	return false

static func damage(army: Dictionary, up := {}) -> float:
	var total := 0.0
	for unit_id in army:
		total += int(army[unit_id]) * attack_of(unit_id, up)
	return total

## A unit's attack after its Tophane level.
static func attack_of(unit_id: String, up := {}) -> float:
	var level := int(up.get(unit_id, {}).get("attack", 0))
	return float(_gd().unit(unit_id).get("attack", 0)) * (1.0 + level * float(_gd().battle_rule("upgrade_attack_pct", 10)) / 100.0)

static func armor_of(unit_id: String, up := {}) -> float:
	var level := int(up.get(unit_id, {}).get("armor", 0))
	return float(_gd().unit(unit_id).get("armor", 0)) + level * float(_gd().battle_rule("upgrade_armor", 1))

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
	var scale := float(_gd().battle_rule("armor_scale", 10))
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
static func _side(start: Dictionary, end: Dictionary) -> Dictionary:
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
	var budget := mini(healers * int(_gd().battle_rule("heal_per_cerrah", 3)), floori(fallen * float(_gd().battle_rule("heal_max_share", 0.5))))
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

## The GameData autoload, looked up at run time so this file also loads in tools and tests.
static func _gd() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("GameData")
