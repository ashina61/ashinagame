extends Node
## Supabase connection: anonymous account, cloud save and the shared island map.
##
## The game keeps running on GameState locally; this node mirrors it to the server
## (save every minute and on pause) and fetches other players' cities for the islands
## the player looks at. With no URL in data/online.json the game stays offline.
##
## Server side: supabase/migrations/*.sql and supabase/seed_world.sql.

signal status_changed(status: int)
signal remote_cities_changed(island_id: String)

enum Status { OFFLINE, CONNECTING, ONLINE, ERROR }

const CONFIG_PATH := "res://data/online.json"
## A local file can point a build at another project (testing); it wins over CONFIG_PATH.
const LOCAL_CONFIG_PATH := "user://online_config.json"
const SESSION_PATH := "user://payitaht_online.json"
const SYNC_SECONDS := 60.0
const MAP_SECONDS := 30.0
## Without a connection it is tried again by itself, ever more seldom.
const RETRY_FIRST := 20.0
const RETRY_LONGEST := 300.0

var url := ""
var anon_key := ""
var status := Status.OFFLINE
var last_error := ""
var user_id := ""
var player_name := ""
var access_token := ""
var refresh_token := ""
var expires_at := 0.0
## Sends one HTTP request; tests replace it with a fake server.
## Called as transport.call(method: String, path: String, body: Variant, headers: PackedStringArray)
## and must return {"code": int, "data": Variant}, directly or after an await.
var transport: Callable = _http
var session_path := SESSION_PATH
## The game this connection mirrors; tests point a second client at its own GameState.
var game_state: Node
var _banners := {}      # player -> [colour index, emblem]
var _banner_sent := []
## island_id -> {"at": unix time, "cities": {spot -> {"name", "level", "owner", "user_id"}}}
var _map: Dictionary = {}
var _sync_timer := 0.0
var _busy := false
var _retry_in := 0.0
var _retry_wait := RETRY_FIRST
## The mark in the cloud save this phone last sent or took: another one there means
## that another phone has played on since.
var _mark := ""

func _ready() -> void:
	_load_config()
	_gs().profile_changed.connect(func():
		if status == Status.ONLINE:
			send_name())
	if enabled():
		connect_and_sync.call_deferred()

func _process(delta: float) -> void:
	if status == Status.ERROR and not _busy:
		_retry_in -= delta
		if _retry_in <= 0.0:
			_retry_wait = minf(_retry_wait * 2.0, RETRY_LONGEST)
			_retry_in = _retry_wait
			connect_and_sync()
	if status != Status.ONLINE:
		return
	_sync_timer += delta
	if _sync_timer >= SYNC_SECONDS:
		_sync_timer = 0.0
		push_state()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and status == Status.ONLINE:
		push_state()

func enabled() -> bool:
	return url != "" and anon_key != ""

func is_online() -> bool:
	return status == Status.ONLINE

func configure(new_url: String, key: String) -> void:
	url = new_url.trim_suffix("/")
	anon_key = key

func _load_config() -> void:
	for path in [LOCAL_CONFIG_PATH, CONFIG_PATH]:
		# Only an exported game meets the real players; tests and the editor stay out of their world.
		if path == CONFIG_PATH and not OS.has_feature("template"):
			continue
		if FileAccess.file_exists(path):
			var cfg: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if typeof(cfg) == TYPE_DICTIONARY and String(cfg.get("url", "")) != "":
				configure(String(cfg["url"]), String(cfg.get("anon_key", "")))
				return

# --- Start-up ------------------------------------------------------------------

## Signs in, then either restores the cloud save or registers this game in the world.
func connect_and_sync() -> bool:
	if not enabled() or _busy:
		return false
	_busy = true
	_set_status(Status.CONNECTING)
	var ok := await _start()
	_busy = false
	if ok:
		_retry_wait = RETRY_FIRST
	_retry_in = _retry_wait
	_set_status(Status.ONLINE if ok else Status.ERROR)
	return ok

func _start() -> bool:
	if not await sign_in():
		return false
	var gs := _gs()
	# Only a sure answer may lead to an upload: a cloud save that could not be read
	# is still the player's, and sending this phone's over it would wipe it out.
	var got := await download_save()
	if got["state"] == "error":
		return _fail("Buluttaki kayıt okunamadı", got["answer"])
	var cloud: Dictionary = got["data"]
	if not cloud.is_empty():
		if not gs.readable(cloud):
			return _fail("Buluttaki kayıt bu sürümle açılmıyor, oyunu güncelle", got["answer"])
		if _cloud_wins(cloud):
			gs.keep_aside(gs.to_dict())
			gs.from_dict(cloud)
			gs.save_game()
		elif String(cloud.get("mark", "")) != _mark:
			gs.keep_aside(cloud)
	if player_name == "":
		player_name = "Paşa %s" % user_id.substr(0, 4).to_upper()
	# The map must know a moved capital before the server names the home spot.
	await _keep_cities()
	var home := await call_rpc("join_world", {"player_name": player_name})
	if home["code"] >= 300 or typeof(home["data"]) != TYPE_ARRAY or home["data"].is_empty():
		return _fail("Dünyaya katılınamadı", home)
	var spot: Dictionary = home["data"][0]
	# Another city of ours there: the server still has to learn of the new capital.
	var there: int = gs.city_index(String(gs.city_at(String(spot["island_id"]), String(spot["spot"])).get("id", "")))
	if there <= 0:
		gs.relocate_capital(String(spot["island_id"]), String(spot["spot"]))
	_save_session()
	await push_state()
	await fetch_island(gs.city.get("island", ""))
	return true

## Which of two saves goes on. The time in them says little: a phone's own game runs on
## to this minute as soon as it is opened. So: nobody else played since this phone's last
## upload, then its own game; else the one that has come further.
func _cloud_wins(cloud: Dictionary) -> bool:
	var gs := _gs()
	var same: bool = String(cloud.get("game_id", "")) == gs.game_id
	if same and _mark != "" and String(cloud.get("mark", "")) == _mark:
		return false
	if not same and gs.quest_step == 0 and gs.cities.size() == 1 and gs.reports.is_empty():
		return true    # a game that has not really started
	var theirs: int = gs.worth(cloud)
	var ours: int = gs.worth(gs.to_dict())
	return theirs > ours or (theirs == ours and same and float(cloud.get("last_tick", 0.0)) > gs.last_tick + 1.0)

func sign_in() -> bool:
	_load_session()
	if refresh_token != "":
		var r := await _request("POST", "/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh_token}, false)
		if r["code"] < 300 and _take_session(r["data"]):
			return true
		# Only a refused token may lead to a new account. With no network or a
		# server that is down, the player's own account waits for them.
		if not int(r["code"]) in [400, 401, 403]:
			return _fail("Sunucuya ulaşılamadı", r)
	# Anonymous account: no e-mail needed to start playing ("Allow anonymous sign-ins" in Supabase).
	var r := await _request("POST", "/auth/v1/signup", {"data": {}}, false)
	if r["code"] >= 300 or not _take_session(r["data"]):
		return _fail("Giriş yapılamadı", r)
	_save_session()
	return true

func _take_session(data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY or String(data.get("access_token", "")) == "":
		return false
	access_token = data["access_token"]
	refresh_token = String(data.get("refresh_token", refresh_token))
	expires_at = Time.get_unix_time_from_system() + float(data.get("expires_in", 3600))
	user_id = String(data.get("user", {}).get("id", user_id))
	return user_id != ""

# --- Saves and map ----------------------------------------------------------------

## {"state": "ok", "none" (surely no save there) or "error", "data", "answer"}
func download_save() -> Dictionary:
	var r := await _request("GET", "/rest/v1/saves?select=data&user_id=eq.%s" % user_id, null)
	var out := {"state": "error", "data": {}, "answer": r}
	if r["code"] >= 200 and r["code"] < 300 and r["data"] is Array:
		if r["data"].is_empty():
			out["state"] = "none"
		elif r["data"][0] is Dictionary and r["data"][0].get("data") is Dictionary and not r["data"][0]["data"].is_empty():
			out["state"] = "ok"
			out["data"] = r["data"][0]["data"]
	return out

## Uploads the save and the cities' names and sizes for the shared map.
func push_state() -> bool:
	var gs := _gs()
	var save: Dictionary = gs.to_dict()
	var mark := "%08x%08x" % [randi(), randi()]
	save["mark"] = mark
	var r := await _request("POST", "/rest/v1/saves?on_conflict=user_id",
		{"user_id": user_id, "version": int(save["version"]), "data": save}, true,
		["Prefer: resolution=merge-duplicates,return=minimal"])
	if r["code"] >= 300 or r["code"] == 0:
		return _fail("Kayıt sunucuya gönderilemedi", r)
	_mark = mark
	_save_session()
	var report: Array = []
	for i in range(gs.cities.size()):
		var c: Dictionary = gs.cities[i]
		report.append({"city_id": c["id"], "name": c["name"], "level": maxi(1, gs.building_level("divan", i))})
	await _keep_cities()
	await call_rpc("report_cities", {"p_cities": report})
	await send_name()
	var mine := [int(gs.profile.get("flag", 0)), String(gs.profile.get("emblem", "hilal"))]
	if mine != _banner_sent and (await call_rpc("set_banner", {"p_flag": mine[0], "p_emblem": mine[1]}))["code"] < 300:
		_banner_sent = mine
	await _send_arma(gs)
	return true

var _name_refused := ""
var _naming := false

## The name the player chose, for all to see. When another one bears it already, the server keeps the old
## one and he is told once, by letter; a new choice is sent again.
func send_name() -> void:
	var gs := _gs()
	var mine := String(gs.profile.get("name", ""))
	if _naming or access_token == "" or mine == "" or mine == player_name or mine == _name_refused or not gs.profile.get("intro", false):
		return
	_naming = true
	var r := await call_rpc("set_player_name", {"p_name": mine})
	_naming = false
	if r["code"] >= 300 or r["code"] == 0 or typeof(r["data"]) != TYPE_STRING:
		return
	match r["data"]:
		"ok":
			player_name = mine
			_save_session()
		"taken", "bad":
			_name_refused = mine
			gs._letter("Nişancı", "Adın başkasında" if r["data"] == "taken" else "Bu ad olmaz",
				("%s adını başka bir paşa taşıyor." if r["data"] == "taken" else "%s adı kullanılamıyor.") % mine
				+ " Öteki oyuncular seni şimdilik %s diye görüyor. Profilinden başka bir ad seç, hemen değiştirelim." % player_name)

## Deletes the account and everything of it on the server. True when nothing is left there.
func delete_account() -> bool:
	if not enabled():
		return true
	if refresh_token == "":
		_load_session()
		if refresh_token == "":
			return true    # never signed in on this phone
	if access_token == "" and not await sign_in():
		return false
	var r := await call_rpc("delete_account", {})
	if r["code"] >= 300 or r["code"] == 0:
		return _fail("Hesap silinemedi", r)
	forget_session()
	_set_status(Status.OFFLINE)
	return true

## Tells the shared map which cities are ours and which one is the capital: the ones
## standing, the ones settlers sail to, and a spot that is being claimed right now.
func _keep_cities() -> void:
	var gs := _gs()
	var list: Array = gs.cities.map(func(c): return {"city_id": c["id"], "island": c["island"], "spot": c["spot"], "name": c["name"]})
	for m in gs.missions:
		if m["kind"] == "colonize" and m["phase"] == "out":
			list.append({"city_id": String(m.get("city_id", "")), "island": m["island"], "spot": m["spot"], "name": String(m.get("name", ""))})
	if not _claim.is_empty():
		list.append(_claim)
	await call_rpc("keep_cities", {"p_capital": gs.cities[0]["id"], "p_cities": list})

var _claim := {}

## The settlers have left, or stayed at home: the claim no longer stands by itself.
func claim_done() -> void:
	_claim = {}

## Asks the server for an empty spot before settlers sail; false if another player holds it.
func claim_spot(island_id: String, spot: String, city_id: String, city_name: String) -> bool:
	_claim = {"city_id": city_id, "island": island_id, "spot": spot, "name": city_name}
	var r := await call_rpc("claim_spot", {"p_island": island_id, "p_spot": spot, "p_city_id": city_id, "p_name": city_name})
	if r["code"] >= 300 or r["data"] != true:
		_claim = {}
		return false
	return true

## Other players' cities on an island, refreshed at most every MAP_SECONDS.
func fetch_island(island_id: String, force := false) -> void:
	if (not is_online() and status != Status.CONNECTING) or island_id == "":
		return
	var cached: Dictionary = _map.get(island_id, {})
	if not force and not cached.is_empty() and Time.get_unix_time_from_system() - float(cached["at"]) < MAP_SECONDS:
		return
	var r := await _request("GET", "/rest/v1/cities?select=spot,name,level,user_id,held_until,port_until,profiles!cities_user_id_fkey(name,flag,emblem),holder:profiles!cities_held_by_fkey(name,flag,emblem),port:profiles!cities_port_by_fkey(name,flag,emblem)&island_id=eq.%s" % island_id.uri_encode(), null)
	if r["code"] >= 300 or typeof(r["data"]) != TYPE_ARRAY:
		return
	var found := {}
	for row in r["data"]:
		var until := _time_of(row.get("held_until"))
		var held := _take_banner(row.get("holder")) if until > Time.get_unix_time_from_system() else ""
		var port_until := _time_of(row.get("port_until"))
		var port := _take_banner(row.get("port")) if port_until > Time.get_unix_time_from_system() else ""
		if String(row.get("user_id", "")) == user_id:
			var gs := _gs()
			for i in gs.cities.size():
				if gs.cities[i]["island"] == island_id and gs.cities[i]["spot"] == row["spot"]:
					gs.set_holder(i, held, until)
					gs.set_port_holder(i, port, port_until)
			continue
		found[row["spot"]] = {"name": row.get("name", ""), "level": int(row.get("level", 1)),
			"owner": _take_banner(row.get("profiles")), "holder": held, "port": port, "user_id": row.get("user_id", "")}
	await _fetch_armas()
	var bands := await call_rpc("island_alliances", {"p_island": island_id})
	if bands["code"] < 300 and typeof(bands["data"]) == TYPE_ARRAY:
		for f in found.values():
			_alliances.erase(f["owner"])
		for b in bands["data"]:
			_alliances[String(b["player"])] = {"id": str(b["alliance_id"]), "tag": String(b["tag"]), "name": String(b["alliance"])}
	_map[island_id] = {"at": Time.get_unix_time_from_system(), "cities": found}
	remote_cities_changed.emit(island_id)

func _time_of(stamp: Variant) -> float:
	return float(Time.get_unix_time_from_datetime_string(String(stamp).left(19))) if stamp != null else 0.0

## Another player's city on this spot, as last fetched, or {}.
func remote_city(island_id: String, spot: String) -> Dictionary:
	return _map.get(island_id, {}).get("cities", {}).get(spot, {})

## Which alliance a player on the map belongs to, as last fetched: name -> {id, tag, name}.
var _alliances := {}

func alliance_of(player: String) -> Dictionary:
	return _alliances.get(player, {})

## Remembers the sancak in a profile row; returns the player's name.
func _take_banner(who: Variant) -> String:
	if typeof(who) != TYPE_DICTIONARY:
		return ""
	if who.has("emblem"):
		_banners[who.get("name", "")] = [int(who.get("flag", 0)), String(who["emblem"])]
	return String(who.get("name", ""))

## Pictures of their own that other rulers fly, once seen and allowed by the
## keepers of the game: name -> texture, null while there is none.
var _own_armas: Dictionary = {}
var _arma_sent := 0

func arma_of(player: String, fallback: Texture2D) -> Texture2D:
	return _own_armas[player] if _own_armas.get(player) != null else fallback

func _fetch_armas() -> void:
	var social := get_node_or_null("/root/Social")
	var names: Array = _banners.keys().filter(func(n): return not _own_armas.has(n)).slice(0, 60)
	if social == null or not social.is_open("own_arma") or names.is_empty():
		return
	for n in names:
		_own_armas[n] = null
	var r := await call_rpc("own_armas", {"p_names": names})
	if r["code"] >= 300 or typeof(r["data"]) != TYPE_ARRAY:
		return
	for row in r["data"]:
		var img: Image = preload("res://scripts/own_arma.gd").cut(Marshalls.base64_to_raw(String(row.get("picture", ""))))
		if img:
			_own_armas[row["name"]] = ImageTexture.create_from_image(img)

## Sends his own picture (or takes it back) when it changed.
func _send_arma(gs: Node) -> void:
	var social := get_node_or_null("/root/Social")
	if social == null or not social.is_open("own_arma"):
		return
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(gs.OwnArma.PATH) if gs.own_arma() else PackedByteArray()
	var mark := hash(bytes) if not bytes.is_empty() else 0
	if mark != _arma_sent and (await call_rpc("set_own_arma", {"p_picture": Marshalls.raw_to_base64(bytes)}))["code"] < 300:
		_arma_sent = mark

## [colour index, emblem] of another player, as last fetched, or [].
func banner_of(player: String) -> Array:
	if _own_armas.get(player) != null:
		return [_banners[player][0], "ozel:" + player]
	return _banners.get(player, [])

# --- HTTP ------------------------------------------------------------------------

func call_rpc(fn: String, args: Dictionary) -> Dictionary:
	return await _request("POST", "/rest/v1/rpc/" + fn, args)

func _request(method: String, path: String, body: Variant, auth := true, extra: Array = []) -> Dictionary:
	if auth and access_token != "" and Time.get_unix_time_from_system() > expires_at - 60.0 and refresh_token != "":
		var r: Dictionary = await transport.call("POST", "/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh_token},
			_headers(false, []))
		if r["code"] < 300:
			_take_session(r["data"])
			_save_session()
	# The save goes and comes as it is: the game reads it as it reads its own file.
	if path.begins_with("/rest/v1/saves"):
		return await transport.call(method, path, body, _headers(auth, extra))
	var answer: Dictionary = await transport.call(method, path, whole(body), _headers(auth, extra))
	return {"code": answer["code"], "data": whole(answer["data"])}

## JSON knows no whole numbers in Godot: an id comes as 1.0, and the server refuses "1.0" for an id.
## So whole numbers are made whole again, both ways.
static func whole(x: Variant) -> Variant:
	match typeof(x):
		TYPE_FLOAT:
			return int(x) if is_finite(x) and x == floorf(x) and absf(x) < 9.0e15 else x
		TYPE_ARRAY:
			return x.map(func(v): return whole(v))
		TYPE_DICTIONARY:
			var out := {}
			for k in x:
				out[k] = whole(x[k])
			return out
	return x

func _headers(auth: bool, extra: Array) -> PackedStringArray:
	var h := PackedStringArray(["apikey: " + anon_key, "Content-Type: application/json"])
	h.append("Authorization: Bearer " + (access_token if auth and access_token != "" else anon_key))
	for line in extra:
		h.append(line)
	return h

func _http(method: String, path: String, body: Variant, headers: PackedStringArray) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 15.0
	add_child(http)
	var m := HTTPClient.METHOD_GET
	match method:
		"POST": m = HTTPClient.METHOD_POST
		"PATCH": m = HTTPClient.METHOD_PATCH
		"PUT": m = HTTPClient.METHOD_PUT
		"DELETE": m = HTTPClient.METHOD_DELETE
	var err := http.request(url + path, headers, m, "" if body == null else JSON.stringify(body))
	if err != OK:
		http.queue_free()
		return {"code": 0, "data": null}
	var res: Array = await http.request_completed
	http.queue_free()
	var text: String = (res[3] as PackedByteArray).get_string_from_utf8()
	return {"code": int(res[1]), "data": JSON.parse_string(text) if text != "" else null}

# --- Helpers ---------------------------------------------------------------------

func _gs() -> Node:
	return game_state if game_state else get_node("/root/GameState")

func _set_status(s: Status) -> void:
	if s != status:
		status = s
		status_changed.emit(s)

func _fail(what: String, r: Dictionary) -> bool:
	var detail := ""
	if typeof(r.get("data")) == TYPE_DICTIONARY:
		detail = String(r["data"].get("message", r["data"].get("msg", r["data"].get("error_description", ""))))
	last_error = "%s (%d) %s" % [what, int(r.get("code", 0)), detail]
	push_warning(last_error)
	return false

func _load_session() -> void:
	if not FileAccess.file_exists(session_path):
		return
	var s: Variant = JSON.parse_string(FileAccess.get_file_as_string(session_path))
	if typeof(s) == TYPE_DICTIONARY and String(s.get("url", "")) == url:
		refresh_token = String(s.get("refresh_token", ""))
		user_id = String(s.get("user_id", ""))
		player_name = String(s.get("name", ""))
		_mark = String(s.get("mark", ""))

func _save_session() -> void:
	var f := FileAccess.open(session_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"url": url, "refresh_token": refresh_token, "user_id": user_id, "name": player_name, "mark": _mark}))

func forget_session() -> void:
	access_token = ""
	refresh_token = ""
	user_id = ""
	player_name = ""
	_mark = ""
	_map.clear()
	if FileAccess.file_exists(session_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(session_path))
	_set_status(Status.OFFLINE)
