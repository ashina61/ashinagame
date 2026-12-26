extends RefCounted
## What a building gives once it has its next level, in words a player understands:
## [{"text", "icon" or "unit", "fresh": something that was not there before}].

const Akin := preload("res://scripts/core/akin.gd")
const Wall := preload("res://scripts/city_wall.gd")
const Chain := preload("res://scripts/city_chain.gd")
const MOAT := ["Surun önüne kazıklı bir hendek kazılır: içinden geçen yavaşlar, merdiven daha geç dayanır",
	"Hendeğe su verilir: düşman suda ağır yürür, lağımcının barutu ıslanır"]
const GOODS := {"kereste": "kereste", "mermer": "mermer", "cini": "çini", "guherchile": "güherçile"}

static func lines(gs: Node, id: String, level: int) -> Array:
	var out: Array = []
	var def := GameData.building(id)
	if level >= int(def.get("max_level", 20)):
		return out
	var up := level + 1
	for unit_id in GameData.units_of(id):
		var u := GameData.unit(unit_id)
		if int(u.get("min_level", 1)) == up:
			var study := "" if not u.has("research") or gs.has_research(u["research"]) else " (%s araştırması da gerekir)" % GameData.research_def(u["research"]).get("name", "")
			out.append({"unit": unit_id, "fresh": true, "text": "Yeni birlik: %s%s" % [GameData.unit_name(unit_id), study]})
	var effects: Dictionary = def.get("effects", {})
	for key in effects:
		var was := GameData.effect(id, key, level)
		var will := GameData.effect(id, key, up)
		if roundi(was) == roundi(will):
			continue
		out.append(_effect(gs, id, key, was, will))
	match id:
		"kisla", "tersane":
			out.append({"icon": "sure", "text": "%s %%%d daha kısa sürer" % ["Asker yetişmesi" if id == "kisla" else "Gemi yapımı", mini(60, 3 * level)]})
		"bedesten":
			out.append({"icon": "iktisat", "text": "Bir seferde %s mal alıp satarsın (şimdi %s)" % [gs.format_amount(gs.market_limit(up)), gs.format_amount(gs.market_limit(level))]})
		"tophane":
			var step := int(gs._forge_rule().get("tophane_level_per_step", 6))
			var top := int(gs._forge_rule().get("max_level", 3))
			if 1 + (up - 1) / step > 1 + (level - 1) / step and 1 + (up - 1) / step <= top:
				out.append({"icon": "saldir", "fresh": true, "text": "Silah ve zırhta %d. kademe açılır" % (1 + (up - 1) / step)})
			elif 1 + (level - 1) / step < top:
				out.append({"icon": "saldir", "text": "Silah ve zırhta %d. kademe %d. seviyede açılır" % [2 + (level - 1) / step, (1 + (level - 1) / step) * step + 1]})
			out.append({"icon": "sure", "text": "Döküm işleri %%%d daha kısa sürer" % mini(60, 3 * level)})
		"surlar":
			var hp := int(GameData.army.get("battle", {}).get("wall_hp_per_level", 350))
			var cover := float(GameData.army.get("battle", {}).get("wall_cover_pct_per_level", 6))
			var most := float(GameData.army.get("battle", {}).get("wall_cover_max_pct", 60))
			out.append({"icon": "harp", "text": "Dayanıklılık %s (şimdi %s)" % [gs.format_amount(up * hp), gs.format_amount(level * hp)]})
			if minf(up * cover, most) > minf(level * cover, most):
				out.append({"icon": "destek", "text": "Surdaki askerin %%%d daha az kayıp verir" % int(minf(up * cover, most))})
			if Wall.look_of(up) > Wall.look_of(level) and Wall.look_of(up) == Chain.LOOK:
				out.append({"icon": "gemi", "fresh": true, "text": "Surlar yükselir, limanın ağzına zincir gerilir"})
			if Akin.moat_of(up) > Akin.moat_of(level):
				out.append({"icon": "destek", "fresh": true, "text": MOAT[Akin.moat_of(up) - 1]})
			if Akin.works_of(up).size() > Akin.works_of(level).size():
				out.append({"icon": "destek", "fresh": true, "text": "Sur içine bir savunma kulesi daha kurabilirsin"})
			if up == int(GameData.akin["town"]["tower"]["kinds"]["tabya"]["wall"]):
				out.append({"icon": "topcu", "fresh": true, "text": "Top tabyası kurulabilir"})
			for w in GameData.akin["town"]["works"]:
				if int(w[3]) > up:
					out.append({"icon": "destek", "text": "Yeni kule yeri %d. seviyede" % int(w[3])})
					break
			for i in MOAT.size():
				var at := int(GameData.akin["town"]["moat"]["levels"][i])
				if at > up:
					out.append({"icon": "destek", "text": "%s %d. seviyede" % [["Kuru hendek", "Su dolu hendek"][i], at]})
					break
		"ambar":
			for other in GameData.buildings:
				if int(GameData.building(other).get("needs", {}).get("ambar", 0)) == up:
					out.append({"icon": "insa", "fresh": true, "text": "%s kurulabilir" % GameData.building_name(other)})
		"divan":
			if up == gs.shield_divan() and gs.shielded():
				out.append({"icon": "destek", "fresh": true, "text": "Dikkat: Sultan'ın himayesi kalkar"})
			for r in gs.realm.rules.get("guilds", {}).get("list", []):
				if int(r.get("divan", 0)) == up:
					out.append({"icon": "iktisat", "fresh": true, "text": "%s loncası açılır" % r["name"]})
			var per_point := int(GameData.econ("actions", {}).get("divan_levels_per_point", 4))
			if up / per_point > level / per_point:
				out.append({"icon": "saldir", "fresh": true, "text": "Aynı anda bir sefer daha gönderirsin"})
		"hafiyehane":
			out.append({"icon": "hafiye", "text": "Hafiyelerin %4 daha usta olur"})
		"korsan_kalesi":
			if up == int(GameData.piracy.get("raid", {}).get("min_level", 3)):
				out.append({"icon": "saldir", "fresh": true, "text": "Korsan reislerine baskın yapabilirsin"})
			for c in GameData.piracy.get("cruises", []):
				if int(c.get("level", 0)) == up:
					out.append({"icon": "gemi", "fresh": true, "text": "Yeni korsan seferi: %s" % c.get("name", "")})
		"palace":
			var hold: int = gs.settle.held_by(up)
			if hold > gs.settle.held_by(level):
				out.append({"icon": "sancak", "fresh": true, "text": "%d. sancağını kurabilirsin" % hold})
			elif hold < gs.settle.most_colonies():
				out.append({"icon": "sancak", "text": "%d. sancak %d. seviyede açılır" % [hold + 1, int(gs.settle.palace_levels()[hold])]})
	if GameData.tier_for_level(up) > GameData.tier_for_level(level):
		out.append({"icon": "yukselt", "fresh": true, "text": "Bina yeni bir görünüm kazanır"})
	return out

static func _effect(gs: Node, id: String, key: String, was: float, will: float) -> Dictionary:
	var a := roundi(was)
	var b := roundi(will)
	var def := GameData.building(id)
	match key:
		"discount_pct":
			var good: String = def.get("discounts", "")
			var what: String = {"guherchile": "İnşaat, asker, gemi ve Tophane işlerinde güherçile", "cini": "İnşaat ve tecrübelerde çini"}.get(good, "İnşaatlarda " + GOODS.get(good, good))
			return {"icon": "kaynaklar", "text": "%s masrafı %%%d azalır (şimdi %%%d)" % [what, b, a]}
		"powder_pct":
			return {"icon": "topcu", "text": "Tüfekçi, humbaracı, top ve toplu gemiler %%%d daha sert vurur (şimdi %%%d)" % [b, a]}
		"prod_pct":
			return {"icon": "kaynaklar", "text": "%s üretimi %%%d artar (şimdi %%%d)" % [GameData.resource_name(def.get("boosts", "")), b, a]}
		"coffee_save_pct":
			return {"icon": "kaynaklar", "text": "Kahvehane %%%d daha az kahve harcar (şimdi %%%d)" % [b, a]}
		"travel_cut":
			return {"icon": "gemi", "text": "Bütün gemilerin yolu %%%d kısalır (şimdi %%%d)" % [b, a]}
		"growth_pct":
			return {"icon": "memnuniyet", "text": "Nüfus %%%d daha hızlı artar (şimdi %%%d)" % [b, a]}
		"wall":
			return {"icon": "harp", "text": "Sur gücü %d olur" % b}
	var words: Dictionary = {
		"storage": ["kaynaklar", "Depo %s olur (şimdi %s)"], "safe": ["destek", "%s mal yağmadan korunur (şimdi %s)"],
		"housing": ["memnuniyet", "Evler %s kişi alır (şimdi %s)"], "happiness": ["memnuniyet", "Memnuniyet katkısı %s olur (şimdi %s)"],
		"mercenaries": ["harp", "Günde %s paralı asker (şimdi %s)"], "charity_hours": ["sure", "Hayır işi %s saat sürer (şimdi %s)"],
		"scholars": ["ilim", "%s âlim çalışabilir (şimdi %s)"], "treaties": ["mektup", "%s anlaşma yapabilirsin (şimdi %s)"],
		"spies": ["hafiye", "%s hafiye besleyebilirsin (şimdi %s)"], "crew_cap": ["gemi", "%s tayfa besleyebilirsin (şimdi %s)"],
		"imams": ["memnuniyet", "%s imam görev alır (şimdi %s)"], "governance": ["sancak", "%s sancağa kadar rüşvet olmaz (şimdi %s)"],
		"loading": ["gemi", "Dakikada %s mal yüklenir (şimdi %s)"], "ship_load": ["gemi", "Her şayka %s mal taşır (şimdi %s)"],
		"troop_load": ["harp", "Her şaykaya %s asker sığar (şimdi %s)"]}
	var w: Array = words.get(key, ["yukselt", key + " %s (şimdi %s)"])
	return {"icon": w[0], "text": w[1] % [gs.format_amount(b), gs.format_amount(a)]}
