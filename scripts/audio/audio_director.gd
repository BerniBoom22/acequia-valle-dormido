extends Node
## Música procedural con crossfade + SFX con pool y cooldown anti-saturación.
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active_music: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index := 0
var _last_played: Dictionary = {}
var _streams: Dictionary = {}
var _current_track := ""

func _ready() -> void:
	_music_a = _make_player("Music")
	_music_b = _make_player("Music")
	_active_music = _music_a
	for i in 8:
		_sfx_pool.append(_make_player("SFX"))
	_build_streams()
	apply_volumes()
	EventBus.settings_changed.connect(apply_volumes)

func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

func apply_volumes() -> void:
	_set_bus("Music", float(GameState.setting("music")))
	_set_bus("SFX", float(GameState.setting("sfx")))

func _set_bus(bus: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.001)))
		AudioServer.set_bus_mute(idx, linear <= 0.01)

func play_music(track: String) -> void:
	if track == _current_track:
		return
	_current_track = track
	var next := _music_b if _active_music == _music_a else _music_a
	next.stream = _streams.get(track)
	next.volume_db = -40.0
	next.play()
	var tw := create_tween().set_parallel()
	tw.tween_property(next, "volume_db", -12.0, 1.6)
	tw.tween_property(_active_music, "volume_db", -40.0, 1.6)
	var old := _active_music
	tw.chain().tween_callback(old.stop)
	_active_music = next

func play_sfx(id: String, cooldown_ms: int = 90) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(id, -10000)) < cooldown_ms:
		return
	_last_played[id] = now
	var p := _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_pool.size()
	p.stream = _streams.get(id)
	p.pitch_scale = randf_range(0.96, 1.04)
	p.play()

# --- Síntesis procedural (placeholder de audio; ver README) ---
func _build_streams() -> void:
	_streams["menu"] = _melody([262, 330, 392, 330, 294, 349, 440, 349], 0.55, 0.16)
	_streams["valle"] = _melody([196, 262, 330, 392, 330, 262, 220, 294], 0.7, 0.13)
	_streams["agua"] = _melody([392, 494, 587, 494, 440, 587, 659, 587], 0.5, 0.15)
	_streams["tap"] = _tone(660, 0.07, 0.25)
	_streams["pickup"] = _melody([523, 784], 0.12, 0.3)
	_streams["solve"] = _melody([523, 659, 784, 1047], 0.16, 0.3)
	_streams["splash"] = _noise(0.5, 0.2)
	_streams["dialogue"] = _tone(440, 0.05, 0.12)

func _melody(notes: Array, note_len: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var frames := int(rate * note_len * notes.size())
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var t := float(i) / rate
		var idx := int(t / note_len) % notes.size()
		var local := fmod(t, note_len) / note_len
		var env := sin(local * PI)
		var s := sin(TAU * float(notes[idx]) * t) * 0.7 + sin(TAU * float(notes[idx]) * 2.0 * t) * 0.3
		var v := clampi(int(s * env * vol * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, v)
	return _wav(data, rate, true)

func _tone(freq: float, len_s: float, vol: float) -> AudioStreamWAV:
	return _melody([freq], len_s, vol)

func _noise(len_s: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var frames := int(rate * len_s)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var last := 0.0
	for i in frames:
		last = lerpf(last, randf_range(-1.0, 1.0), 0.08)
		var env := 1.0 - float(i) / frames
		data.encode_s16(i * 2, clampi(int(last * env * vol * 32767.0), -32768, 32767))
	return _wav(data, rate, false)

func _wav(data: PackedByteArray, rate: int, loop: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = data.size() / 2
	return w
