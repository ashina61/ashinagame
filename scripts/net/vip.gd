extends Node
## Tuğra and VIP, one set of calls for both worlds.
##
## Offline, GameState keeps the wallet and its rules (GameState.SHOP, buy, speed_up).
## Online, the wallet lives on the server (supabase/migrations/0003_wallet.sql): every
## purchase and reward goes there first, and the server's answer replaces the balance
## on the phone. Real-money packs are credited only by a server function after the
## store confirms the receipt; until that is set up the shop shows them as "yakında".
##
## Every action returns "" on success or a message for the player. Use with await.

signal changed

## Real-money packs, shown but not sold yet: Tuğra and price label.
const PACKS := [
	{"id": "kese_60", "tugra": 60, "name": "Bir kese Tuğra"},
	{"id": "kese_200", "tugra": 200, "name": "Bir sandık Tuğra", "extra": "+%10"},
	{"id": "kese_650", "tugra": 650, "name": "Hazine", "extra": "+%30"},
]
const ERRORS := {
	"not enough tugra": "Yetersiz Tuğra.",
	"already active": "Bu zaten açık.",
	"chest already opened": "Bugünün sandığı açıldı.",
	"no such item": "Böyle bir şey satılmıyor.",
	"already owned": "Bu süs zaten senin.",
	"feast already paid": "Bu etkinliğin ödülü alındı.",
}

var force_local := false

func _ready() -> void:
	var online := get_node_or_null("/root/Online")
	if online:
		online.status_changed.connect(func(_s):
			if remote():
				sync())

func remote() -> bool:
	var online := get_node_or_null("/root/Online")
	return not force_local and online != null and online.is_online()

func _gs() -> Node:
	return get_node("/root/GameState")

## Buys an item from GameState.SHOP.
func buy(item: String) -> String:
	var gs := _gs()
	var err: String = gs.shop_check(item)
	if err != "":
		return err
	if remote():
		err = await _call("wallet_buy", {"p_item": item})
		if err == "" and item == "fener":
			gs.apply_item(item)   # burns in the town's own save, not in the wallet
		elif err == "" and item.begins_with("sus_"):
			gs.wear_ornament(item.trim_prefix("sus_"))
	else:
		err = gs.buy(item)
	if err == "":
		changed.emit()
	return err

## Finishes the building on a plot now; the price follows GameState.speedup_cost.
func speed_up(plot_id: String) -> String:
	var gs := _gs()
	var job: Dictionary = gs.job_for(plot_id)
	if job.is_empty():
		return "Bu arsada süren bir inşaat yok."
	var cost: int = gs.speedup_cost(job)
	if remote() and cost > 0:
		if gs.tugra() < cost:
			return "Yetersiz Tuğra: %d gerekiyor." % cost
		var err := await _call("wallet_speedup", {"p_cost": cost})
		if err != "":
			return err
		gs.finish_now(plot_id)
		changed.emit()
		return ""
	var done: String = gs.speed_up(plot_id)
	if done == "":
		changed.emit()
	return done

## The Tuğra for new levels.
func claim_level() -> String:
	var gs := _gs()
	if gs.pending_tugra() <= 0:
		return "Seviye ödülleri alındı."
	if remote():
		return await _call("wallet_claim_level", {"p_level": int(gs.player_level()["level"])})
	return "" if gs.claim_level_reward() else "Ödül kaydedilemedi."

## Called after the day's chest opens: online, the server pays its Tuğra.
func chest_opened() -> void:
	if remote():
		await _call("wallet_claim_chest", {})

## Called after the prize of a feast is taken: online, the server pays its Tuğra.
func feast_prize(id: String) -> void:
	if remote():
		await _call("wallet_claim_feast", {"p_feast": id})

## Online: the server's wallet and history replace the phone's.
func sync() -> String:
	if not remote():
		return ""
	var err := await _call("wallet_state", {})
	if err != "":
		return err
	var online := get_node("/root/Online")
	var r: Dictionary = await online._request("GET", "/rest/v1/wallet_log?select=amount,why,at&order=id.desc&limit=30", null)
	if r["code"] < 300 and typeof(r["data"]) == TYPE_ARRAY:
		var lines: Array = []
		for x in r["data"]:
			lines.append({"amount": int(x["amount"]), "why": String(x["why"]), "at": int(Time.get_unix_time_from_datetime_string(String(x["at"]).left(19)))})
		_gs().profile["tugra_log"] = lines
	changed.emit()
	return ""

func _call(fn: String, args: Dictionary) -> String:
	var r: Dictionary = await get_node("/root/Online").call_rpc(fn, args)
	if r["code"] >= 300 or typeof(r["data"]) != TYPE_DICTIONARY:
		var msg := ""
		if typeof(r.get("data")) == TYPE_DICTIONARY:
			msg = String(r["data"].get("message", ""))
		for key in ERRORS:
			if msg.contains(key):
				return ERRORS[key]
		return "Sunucuya ulaşılamadı, biraz sonra yine dene." if int(r.get("code", 0)) == 0 else "Olmadı: " + msg
	_gs().set_wallet(r["data"])
	return ""
