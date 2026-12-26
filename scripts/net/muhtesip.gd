extends RefCounted
## Who watches over the manners of the players: complaints come to the Muhtesip and his helpers, they
## warn, take a foul name away, silence or ban, and whoever complained hears that it was looked at.
## The rules and the books are on the server (supabase/migrations/0027_muhtesip.sql); this side
## asks and shows. The desk is drawn by scripts/ui/muhtesip_page.gd.
## In trial builds the admin panel can open the desk with made-up cases (start_trial).

const Sohbet := preload("res://scripts/core/sohbet.gd")
const CHIEF := "muhtesip"
const RANKS := {"muhtesip": "Muhtesip", "yardimci": "Muhtesip yardımcısı"}
const PLACES := {"dunya": "Dünya sohbeti", "ada": "Ada sohbeti", "mektup": "Mektup", "ittifak": "İttifak sohbeti", "meydan": "Ada meydanı"}
## [verdict, hours (0: without an end), name, picture, only for the Muhtesip himself]
const VERDICTS := [
	["temiz", 0, "Kusuru yok", "terazi", false], ["uyari", 0, "Uyar", "nazar", false], ["ad", 0, "Adını al", "kavuk", false],
	["sus", 1, "1 saat sus", "kumsaati", false], ["sus", 24, "1 gün sus", "kandil", false], ["sus", 168, "7 gün sus", "kilic", false],
	["yasak", 72, "3 gün yasak", "anahtar", true], ["yasak", 720, "30 gün yasak", "kule", true], ["yasak", 0, "Süresiz yasak", "gurz", true],
]

signal changed

var rank := ""
var waiting := 0
var silenced := 0.0       # until when he may not write; 0: he may
var banned := {}          # {"until": 0 without an end, "reason"} when the account is closed
var trial := {}           # {"box", "penalties", "book", "men"} while the desk is tried without a server

func _online() -> Node:
	return Social._online_node()

func chief() -> bool:
	return rank == CHIEF

func at_desk() -> bool:
	return rank != ""

## Asks the server how the player stands. News comes as letters, each only once.
func ask() -> void:
	if not Social._online():
		return
	var r: Dictionary = await _online().call_rpc("my_standing", {})
	if r["code"] < 300 and r["data"] is Dictionary:
		take(r["data"])

func take(x: Dictionary) -> void:
	rank = String(x.get("rank", ""))
	waiting = int(x.get("waiting", 0))
	silenced = _num(x.get("silenced"))
	banned = {"until": _num(x.get("banned_until")), "reason": _str(x.get("reason"))} if x.get("banned", false) else {}
	for n in x.get("news", []):
		_tell(n)
		if n["kind"] == "ad" and _str(x.get("name")) != "":
			GameState.set_player_name(String(x["name"]))
	for a in x.get("answers", []):
		_answer(a)
	changed.emit()

static func _num(x: Variant) -> float:
	return float(x) if x != null else 0.0

static func _str(x: Variant) -> String:
	return String(x) if x != null else ""

func _tell(n: Dictionary) -> void:
	var why := _str(n.get("reason"))
	var end := _num(n.get("until"))
	var text: String = {
		"uyari": "Hakkında şikâyet geldi, baktık ve seni uyarıyoruz. Bir dahakine ceza gelir.",
		"ad": "Adın uygunsuz bulundu ve değiştirildi. Profilinden yeni bir ad seçebilirsin.",
		"sus": "Bir süre sohbete, meydana ve mektuplara yazamazsın. Oyunun geri kalanı açık.",
		"yasak": "Hesabın kapatıldı."}.get(n["kind"], "")
	if end > 0.0:
		text += " Bitişine %s var." % GameState.format_span(maxi(0, int(end - GameState.now())))
	GameState._letter("Muhtesip", "Uyarı" if n["kind"] == "uyari" else "Ceza", "%s Sebep: %s." % [text, why.to_lower() if why != "" else "oyun kuralları"])

func _answer(a: Dictionary) -> void:
	GameState._letter("Muhtesip", "Şikâyetine bakıldı", ("%s hakkındaki şikâyetin haklı bulundu, gereği yapıldı. Sağ ol." if a.get("fault", false)
		else "%s hakkındaki şikâyetine bakıldı, ceza gerektiren bir şey bulunmadı. Onu yine de engelli tutabilirsin.") % _str(a.get("name")))

# --- The desk -----------------------------------------------------------------------------------

## [{"id", "name", "count", "since", "reasons", "by", "words": [{"where", "text", "at"}], "told", "past"}]
func box() -> Array:
	return await _list("keeper_box", "box")

func penalties() -> Array:
	return await _list("keeper_penalties", "penalties")

func book() -> Array:
	return await _list("keeper_book", "book")

func men() -> Array:
	return await _list("keeper_men", "men")

func _list(fn: String, key: String) -> Array:
	if not trial.is_empty():
		return trial[key].duplicate(true)
	if not Social._online():
		return []
	var r: Dictionary = await _online().call_rpc(fn, {})
	return r["data"] if r["code"] < 300 and r["data"] is Array else []

func _do(fn: String, args: Dictionary) -> String:
	if not Social._online():
		return Social.OFFLINE_TEXT
	var r: Dictionary = await _online().call_rpc(fn, args)
	if r["code"] >= 300:
		return Social._error_text(r)
	await ask()
	return ""

func judge(case: Dictionary, verdict: String, hours: int, reason: String) -> String:
	if trial.is_empty():
		return await _do("keeper_judge", {"p_target": case["id"], "p_verdict": verdict, "p_hours": hours if hours > 0 else null, "p_reason": reason if verdict != "temiz" else ""})
	trial["box"] = trial["box"].filter(func(c): return c["id"] != case["id"])
	if verdict in ["sus", "yasak"]:
		trial["n"] += 1
		trial["penalties"].push_front({"id": trial["n"], "name": case["name"], "kind": verdict, "reason": reason, "until": GameState.now() + hours * 3600.0 if hours > 0 else null})
	_note(verdict + (":%d" % hours if hours > 0 else ""), case["name"], reason if verdict != "temiz" else "")
	if case["by"].has(GameState.profile["name"]):
		_answer({"name": case["name"], "fault": verdict != "temiz"})
	return ""

func lift(p: Dictionary) -> String:
	if trial.is_empty():
		return await _do("keeper_lift", {"p_id": p["id"]})
	trial["penalties"] = trial["penalties"].filter(func(x): return x["id"] != p["id"])
	_note("af", p["name"], p["kind"])
	return ""

func appoint(who: String, yes: bool) -> String:
	who = who.strip_edges()
	if who == "":
		return "Bir ad yaz."
	if trial.is_empty():
		return await _do("keeper_appoint", {"p_name": who, "p_on": yes})
	trial["men"] = trial["men"].filter(func(m): return m["name"] != who)
	if yes:
		trial["men"].append({"name": who, "rank": "yardimci"})
	_note("atama" if yes else "azil", who, "")
	return ""

## What a line of the book says.
static func act_text(act: String) -> String:
	var kind := act.get_slice(":", 0)
	var hours := int(act.get_slice(":", 1)) if ":" in act else 0
	var span := "" if hours == 0 else ("%d gün " % (hours / 24) if hours >= 24 else "%d saat " % hours)
	return {"temiz": "kusursuz buldu", "uyari": "uyardı", "ad": "adını aldı", "sus": span + "susturdu", "yasak": (span if span != "" else "süresiz ") + "yasakladı",
		"af": "cezasını kaldırdı", "atama": "yardımcı yaptı", "azil": "görevden aldı", "muhtesip": "Muhtesip yaptı"}.get(kind, kind)

# --- The trial -----------------------------------------------------------------------------------

func _note(act: String, target: String, note: String) -> void:
	trial["book"].push_front({"keeper": GameState.profile["name"], "act": act, "target": target, "note": note, "at": GameState.now()})
	waiting = trial["box"].size()
	changed.emit()

## A desk with made-up cases about the computers' governors, for the admin panel.
func start_trial() -> void:
	var people := []
	for isl in GameData.near_islands(String(GameState.city.get("island", "")), 4):
		for n in GameData.island_data(isl).get("neighbors", []):
			if not n.get("camp", false) and not people.has(n["owner"]):
				people.append(n["owner"])
	var t: float = GameState.now()
	var reasons: Array = GameData.talk["reasons"]
	var cases := [
		[[reasons[0]], 5, [["dunya", "Sen kimsin de bana laf atıyorsun, ••• herif!", 900], ["dunya", "Hepiniz •••, bu oyunda adam yok.", 1500], ["mektup", "Seni bulursam görürsün.", 5400]], {"uyari": 1}],
		[[reasons[2]], 3, [["dunya", "Ucuz Tuğra bende, bana yazın, hesabınızı verin yükleyeyim", 2600], ["ada", "Tuğra isteyen? Bedava, sadece şifren lazım", 4100]], {}],
		[[reasons[1], reasons[0]], 2, [["mektup", "Neden cevap vermiyorsun? Cevap ver. Cevap ver!", 7000], ["mektup", "Yine mi susuyorsun", 9000]], {"uyari": 1, "sus": 1}],
		[[reasons[3]], 1, [["ada", "Selamün aleyküm komşular", 12000]], {}],
	]
	trial = {"n": 1, "box": [], "book": [], "men": [{"name": GameState.profile["name"], "rank": CHIEF}], "penalties": []}
	for i in cases.size():
		var c: Array = cases[i]
		var by: Array = range(c[1]).map(func(k): return people[(i * 7 + k + 5) % people.size()])
		trial["box"].append({"id": "d%d" % i, "name": people[i], "count": c[1], "since": t - 9000.0 - i * 3000.0, "reasons": c[0], "by": by, "told": "",
			"words": c[2].map(func(w): return {"where": w[0], "text": w[1], "at": t - w[2]}), "past": c[3]})
	rank = CHIEF
	waiting = trial["box"].size()
	changed.emit()

## The player's own complaint while the desk is tried: he can judge it himself.
func file(line: Dictionary, reason: String) -> void:
	var who := String(line["name"])
	var word := {"where": "dunya", "text": String(line["text"]), "at": float(line.get("at", GameState.now()))}
	var me: String = GameState.profile["name"]
	for c in trial["box"]:
		if c["name"] == who:
			c["words"].push_front(word)
			if not c["by"].has(me):
				c["by"].append(me)
				c["count"] += 1
			if not c["reasons"].has(reason):
				c["reasons"].append(reason)
			return
	trial["n"] += 1
	trial["box"].append({"id": "s%d" % trial["n"], "name": who, "count": 1, "since": GameState.now(), "reasons": [reason], "by": [me], "told": "", "words": [word], "past": {}})
	waiting = trial["box"].size()
	changed.emit()

## While the desk is tried, those silenced at it say no more in the offline talk.
func hushed(who: String) -> bool:
	return not trial.is_empty() and trial["penalties"].any(func(p): return p["name"] == who and (p["until"] == null or float(p["until"]) > GameState.now()))
