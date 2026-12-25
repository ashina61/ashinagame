extends Node
## Sound effects, harbour ambience and music, with on/off settings kept in
## user://settings.cfg. Sounds play on game events, so screens need no audio code.
## A missing file is skipped quietly, so real sounds can be dropped in by name.

const SFX_DIR := "res://assets/audio/sfx/"
const AMBIENT := "res://assets/audio/ambient/liman.ogg"
const MUSIC_DIR := "res://assets/audio/music/"
const SETTINGS := "user://settings.cfg"
const VOICES := 8
## Same sound again within this many seconds is dropped (no machine-gun taps).
const MIN_GAP := 0.06

var sfx_on := true
var music_on := true
## A short shake of the phone when something finishes or an attack comes.
var buzz_on := true
const BUZZ := {"build_done": 35, "reward": 25, "coins": 20, "research": 25, "alert": 220}
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last: Dictionary = {}
var _ambient: AudioStreamPlayer
var _music: AudioStreamPlayer
var _tracks: Array[String] = []
var _queue: Array[String] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_ambient = AudioStreamPlayer.new()
	_ambient.volume_db = -15.0
	add_child(_ambient)
	var amb := _stream(AMBIENT)
	if amb is AudioStreamOggVorbis:
		amb.loop = true
	_ambient.stream = amb
	_music = AudioStreamPlayer.new()
	_music.volume_db = -10.0
	_music.finished.connect(_next_track)
	add_child(_music)
	_tracks = _music_files()
	_apply_music()
	get_tree().node_added.connect(_on_node_added)
	GameState.upgrade_started.connect(func(_p): play("build"))
	GameState.job_finished.connect(func(_j): play("build_done"))
	GameState.training_started.connect(func(_u): play("train"))
	GameState.research_changed.connect(func(): play("research"))
	GameState.quest_claimed.connect(func(): play("reward"))
	GameState.daily_claimed.connect(func(_r): play("reward"))
	GameState.attack_incoming.connect(func(_m): play("alert"))
	GameState.forge_finished.connect(func(_j): play("build_done"))
	GameState.cruise_finished.connect(func(_c): play("coins"))
	GameState.mission_arrived.connect(func(m: Dictionary):
		if m.get("kind", "") in ["transport", "deploy", "colonize"]:
			play("ship"))
	GameState.report_added.connect(_on_report)

## Plays a named effect from assets/audio/sfx/<name>.wav (or .ogg).
func play(sound: String, volume_db := 0.0) -> void:
	if buzz_on and BUZZ.has(sound) and OS.has_feature("mobile"):
		Input.vibrate_handheld(BUZZ[sound])
	if not sfx_on:
		return
	var t := Time.get_ticks_msec() / 1000.0
	if t - float(_last.get(sound, -1.0)) < MIN_GAP:
		return
	_last[sound] = t
	var stream := _stream(SFX_DIR + sound + ".wav")
	if stream == null:
		stream = _stream(SFX_DIR + sound + ".ogg")
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.play()

# --- The band of a battle -------------------------------------------------------------------------

const BAND := "res://assets/audio/savas/"
var _drums: AudioStreamPlayer
var _pipes: AudioStreamPlayer
var _fade: Tween

## The mehter plays while a raid is fought, and the music of the town is silent. The drums are
## there from the start, the pipes come in when it gets hot; both run side by side, bar for bar.
func battle(on: bool) -> void:
	if _drums == null:
		if not on:
			return
		_drums = AudioStreamPlayer.new()
		_pipes = AudioStreamPlayer.new()
		for pair in [[_drums, "davul"], [_pipes, "mehter"]]:
			add_child(pair[0])
			var s := _stream(BAND + pair[1] + ".ogg")
			if s is AudioStreamOggVorbis:
				s.loop = true
			pair[0].stream = s
	if _fade:
		_fade.kill()
	_music.stream_paused = on
	_ambient.stream_paused = on
	if on and music_on and _drums.stream and _pipes.stream:
		_drums.volume_db = -9.0
		_pipes.volume_db = -60.0
		_drums.play()
		_pipes.play()
	elif not on and _drums.playing:
		_fade = create_tween().set_parallel()
		_fade.tween_property(_drums, "volume_db", -50.0, 1.2)
		_fade.tween_property(_pipes, "volume_db", -50.0, 1.2)
		_fade.chain().tween_callback(func():
			_drums.stop()
			_pipes.stop())

## Where the march of the band is, in seconds, for those who are seen playing it; -1: it is silent.
func battle_beat() -> float:
	return _drums.get_playback_position() if _drums and _drums.playing else -1.0

## 0: only the drums, 1: the whole band.
func battle_heat(much: float) -> void:
	if _pipes == null or not _pipes.playing:
		return
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_pipes, "volume_db", lerpf(-60.0, -8.0, much), 1.5)

func set_sfx(on: bool) -> void:
	sfx_on = on
	_save_settings()

func set_buzz(on: bool) -> void:
	buzz_on = on
	_save_settings()

func set_music(on: bool) -> void:
	music_on = on
	_apply_music()
	_save_settings()

func _apply_music() -> void:
	if music_on:
		if _ambient.stream and not _ambient.playing:
			_ambient.play()
		if not _tracks.is_empty() and not _music.playing:
			_next_track()
	else:
		_ambient.stop()
		_music.stop()

func _next_track() -> void:
	if not music_on or _tracks.is_empty():
		return
	# Each piece once before any comes again, and never the same one twice in a row.
	if _queue.is_empty():
		_queue = _tracks.duplicate()
		_queue.shuffle()
		if _queue.size() > 1 and _music.stream == _stream(_queue[-1]):
			_queue.push_front(_queue.pop_back())
	_music.stream = _stream(_queue.pop_back())
	_music.play()

func _music_files() -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(MUSIC_DIR)
	if dir == null:
		return out
	for f in dir.get_files():
		# Exported games list "x.ogg.import"; the editor lists "x.ogg".
		var name := f.trim_suffix(".import")
		if name.ends_with(".ogg") or name.ends_with(".mp3") or name.ends_with(".wav"):
			if not out.has(MUSIC_DIR + name):
				out.append(MUSIC_DIR + name)
	return out

func _stream(path: String) -> AudioStream:
	if _streams.has(path):
		return _streams[path]
	var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
	_streams[path] = s
	return s

## Every button in the game clicks softly when pressed.
func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta("silent"):
		node.pressed.connect(func(): play("tap", -4.0))

func _on_report(r: Dictionary) -> void:
	match r.get("kind", "raid"):
		"letter":
			play("notify")
		"spy":
			play("notify" if r.get("won", false) else "error")
		_:
			play("victory" if r.get("won", false) else "defeat")

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		sfx_on = bool(cfg.get_value("audio", "sfx", true))
		music_on = bool(cfg.get_value("audio", "music", true))
		buzz_on = bool(cfg.get_value("audio", "buzz", true))

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("audio", "sfx", sfx_on)
	cfg.set_value("audio", "music", music_on)
	cfg.set_value("audio", "buzz", buzz_on)
	cfg.save(SETTINGS)
