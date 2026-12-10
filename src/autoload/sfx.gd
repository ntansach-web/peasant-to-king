extends Node
## Audio (autoload "Sfx"): tiny procedural sound effects generated in code,
## plus original background music (assets/music, made by tools/compose_music.py).
## iOS/Safari only allow audio after the first tap; Godot unlocks it then.

const RATE := 22050
const VOICES := 10

var _streams := {}
var _players: Array = []
var _next := 0
var _last_play := {}
var muted := false
const SETTINGS_PATH := "user://settings.json"
const MUSIC := {"map": "res://assets/music/map.ogg", "battle": "res://assets/music/battle.ogg", "victory": "res://assets/music/victory.ogg"}
var music_level := 2          # 0 off, 1 quiet, 2 normal
var sound_on := true
var _music: AudioStreamPlayer
var _music_name := ""
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	_music = AudioStreamPlayer.new()
	add_child(_music)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	_streams["hit"] = _make(0.12, func(t, i): return _noise(rng) * _env(t, 0.003, 0.1) * 0.55 + sin(TAU * 140.0 * t) * _env(t, 0.002, 0.08) * 0.6)
	_streams["clang"] = _make(0.22, func(t, i): return (sin(TAU * 1250.0 * t) * 0.4 + sin(TAU * 1870.0 * t) * 0.25 + _noise(rng) * 0.2) * _env(t, 0.001, 0.2))
	_streams["bow"] = _make(0.18, func(t, i): return _noise(rng) * _env(t, 0.01, 0.16) * 0.35 * (1.0 - t * 4.0) + sin(TAU * (300.0 - t * 900.0) * t) * _env(t, 0.001, 0.05) * 0.4)
	_streams["coin"] = _make(0.32, func(t, i): return sin(TAU * (1568.0 if t < 0.07 else 2093.0) * t) * _env(t, 0.002, 0.3) * 0.45)
	_streams["recruit"] = _arpeggio([523.25, 659.25, 783.99], 0.09, 0.35)
	_streams["victory"] = _arpeggio([523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5], 0.13, 0.45)
	_streams["defeat"] = _arpeggio([392.0, 349.23, 311.13, 261.63], 0.2, 0.4)
	_streams["click"] = _make(0.05, func(t, i): return sin(TAU * 900.0 * t) * _env(t, 0.001, 0.045) * 0.3)
	_streams["horn"] = _make(0.6, func(t, i): return (_sq(220.0 * t) * 0.25 + sin(TAU * 440.0 * t) * 0.2) * _env(t, 0.05, 0.55))


func play(name: String, volume_db := 0.0, min_gap := 0.05) -> void:
	if muted or not sound_on or not _streams.has(name):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_play.get(name, -10.0) < min_gap:
		return
	_last_play[name] = now
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = _streams[name]
	p.volume_db = volume_db
	p.pitch_scale = randf_range(0.92, 1.08)
	p.play()


# ------------------------------------------------------------------ music

func music_db() -> float:
	return [-80.0, -18.0, -9.0][music_level]


## Crossfades to a track ("map", "battle", "victory") or silence ("").
func play_music(name: String) -> void:
	if name == _music_name and _music.playing:
		return
	_music_name = name
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween()
	if _music.playing:
		_music_tween.tween_property(_music, "volume_db", -40.0, 0.6)
	_music_tween.tween_callback(func():
		_music.stop()
		if name == "" or music_level == 0 or not MUSIC.has(name):
			return
		var st = load(MUSIC[name])
		if st is AudioStreamOggVorbis:
			st.loop = name != "victory"
		_music.stream = st
		_music.volume_db = -30.0
		_music.play())
	_music_tween.tween_property(_music, "volume_db", music_db(), 0.8)


func current_music() -> String:
	return _music_name


func cycle_music_level() -> void:
	music_level = (music_level + 2) % 3
	var name := _music_name
	_music_name = ""
	if music_level == 0:
		_music.stop()
		_music_name = name
	else:
		_music.volume_db = music_db()
		play_music(name)
	_save_settings()


func toggle_sound() -> void:
	sound_on = not sound_on
	_save_settings()


func music_label() -> String:
	return "Music: " + ["Off", "Quiet", "On"][music_level]


func sound_label() -> String:
	return "Sounds: " + ("On" if sound_on else "Off")


func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if typeof(d) == TYPE_DICTIONARY:
		music_level = clampi(int(d.get("music_level", 2)), 0, 2)
		sound_on = bool(d.get("sound_on", true))


func _save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"music_level": music_level, "sound_on": sound_on}))


func has_sound(name: String) -> bool:
	return _streams.has(name)


# ------------------------------------------------------------------ synthesis

func _make(dur: float, f: Callable) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var v: float = clampf(f.call(t, i), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s


func _arpeggio(notes: Array, step: float, tail: float) -> AudioStreamWAV:
	var dur := step * notes.size() + tail
	return _make(dur, func(t, i):
		var v := 0.0
		for k in notes.size():
			var start: float = k * step
			if t >= start:
				var lt: float = t - start
				var f: float = notes[k]
				v += (sin(TAU * f * lt) * 0.6 + sin(TAU * f * 2.0 * lt) * 0.15) * _env(lt, 0.005, step + tail * 0.6) * 0.35
		return v)


static func _env(t: float, attack: float, decay: float) -> float:
	if t < attack:
		return t / attack
	return maxf(0.0, 1.0 - (t - attack) / decay)


static func _noise(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(-1.0, 1.0)


static func _sq(phase: float) -> float:
	return 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
