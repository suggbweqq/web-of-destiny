extends Node

## Procedural audio synthesizer & bus manager.
## Generates crisp AudioStreamWAV clips at startup so all SFX, wind, city ambience,
## and heroic soundtrack loops work immediately with zero external audio dependencies.

var _sfx_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _wind_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _dialogue_player: AudioStreamPlayer
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

const SAMPLE_RATE: int = 22050
const SFX_POOL_SIZE: int = 8

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 482026
	_ensure_audio_buses()
	_build_players()
	_synthesize_all_sounds()
	apply_volume_settings()

func _ensure_audio_buses() -> void:
	for bus_name: String in ["Music", "SFX", "Ambience", "Dialogue"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx: int = AudioServer.get_bus_count() - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")

func _build_players() -> void:
	for i: int in range(SFX_POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)

	_wind_player = AudioStreamPlayer.new()
	_wind_player.bus = "Ambience"
	_wind_player.volume_db = -30.0
	add_child(_wind_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.bus = "Ambience"
	_ambience_player.volume_db = -14.0
	add_child(_ambience_player)

	_dialogue_player = AudioStreamPlayer.new()
	_dialogue_player.bus = "Dialogue"
	add_child(_dialogue_player)

func _synthesize_all_sounds() -> void:
	_sfx_cache["web_shoot"] = _make_web_shoot_wav()
	_sfx_cache["web_release"] = _make_noise_burst_wav(0.14, 0.35, 0.9, 1800.0)
	_sfx_cache["web_zip"] = _make_sweep_wav(0.24, 340.0, 1280.0, 0.45)
	_sfx_cache["swing_whoosh"] = _make_whoosh_wav(0.55)
	_sfx_cache["hit_light"] = _make_impact_wav(0.14, 175.0, 0.55)
	_sfx_cache["hit_heavy"] = _make_impact_wav(0.28, 95.0, 0.8)
	_sfx_cache["dodge"] = _make_sweep_wav(0.16, 480.0, 210.0, 0.3)
	_sfx_cache["special"] = _make_shockwave_wav(0.55)
	_sfx_cache["jump"] = _make_sweep_wav(0.12, 160.0, 390.0, 0.32)
	_sfx_cache["land"] = _make_impact_wav(0.16, 110.0, 0.42)
	_sfx_cache["footstep"] = _make_impact_wav(0.06, 130.0, 0.2)
	_sfx_cache["ui_click"] = _make_tone_wav(0.06, 680.0, 0.22)
	_sfx_cache["ui_confirm"] = _make_chord_wav(0.28, [440.0, 554.37, 659.25], 0.28)
	_sfx_cache["dialogue_blip"] = _make_tone_wav(0.055, 520.0, 0.18)
	_sfx_cache["shard"] = _make_chord_wav(0.45, [523.25, 659.25, 783.99, 1046.5], 0.3)
	_sfx_cache["mission_clear"] = _make_fanfare_wav()
	_sfx_cache["wind_loop"] = _make_wind_loop_wav(2.4)
	_sfx_cache["city_loop"] = _make_city_ambience_wav(3.2)
	_sfx_cache["music_roam"] = _make_music_loop_wav(false)
	_sfx_cache["music_action"] = _make_music_loop_wav(true)

func apply_volume_settings() -> void:
	_set_bus_linear("Master", float(GameState.settings.get("master_volume", 0.85)))
	_set_bus_linear("Music", float(GameState.settings.get("music_volume", 0.65)))
	_set_bus_linear("SFX", float(GameState.settings.get("sfx_volume", 0.9)))
	_set_bus_linear("Ambience", float(GameState.settings.get("ambience_volume", 0.55)))
	_set_bus_linear("Dialogue", float(GameState.settings.get("dialogue_volume", 0.95)))

func _set_bus_linear(bus_name: String, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var clamped: float = clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.001)))

func play_sfx(sfx_name: String, pitch_jitter: float = 0.08, volume_db: float = 0.0) -> void:
	if not _sfx_cache.has(sfx_name):
		return
	var stream: AudioStreamWAV = _sfx_cache[sfx_name]
	for p: AudioStreamPlayer in _sfx_players:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
			p.volume_db = volume_db
			p.play()
			return
	# Fallback to first player if all busy
	var first: AudioStreamPlayer = _sfx_players[0]
	first.stream = stream
	first.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	first.volume_db = volume_db
	first.play()

func play_dialogue_blip(pitch: float = 1.0) -> void:
	if not _sfx_cache.has("dialogue_blip"):
		return
	_dialogue_player.stream = _sfx_cache["dialogue_blip"]
	_dialogue_player.pitch_scale = pitch + _rng.randf_range(-0.07, 0.07)
	_dialogue_player.play()

func start_ambience_and_music(action_mode: bool = false) -> void:
	if _ambience_player.stream == null and _sfx_cache.has("city_loop"):
		_ambience_player.stream = _sfx_cache["city_loop"]
		_ambience_player.play()
	if _wind_player.stream == null and _sfx_cache.has("wind_loop"):
		_wind_player.stream = _sfx_cache["wind_loop"]
		_wind_player.play()
	set_music_mode(action_mode)

func set_music_mode(action_mode: bool) -> void:
	var key: String = "music_action" if action_mode else "music_roam"
	if not _sfx_cache.has(key):
		return
	var target: AudioStreamWAV = _sfx_cache[key]
	if _music_player.stream == target and _music_player.playing:
		return
	_music_player.stream = target
	_music_player.volume_db = -9.0
	_music_player.play()

func update_wind_intensity(speed: float) -> void:
	if _wind_player == null:
		return
	var t: float = clampf((speed - 8.0) / 38.0, 0.0, 1.0)
	_wind_player.volume_db = lerpf(-34.0, -5.0, t)
	_wind_player.pitch_scale = lerpf(0.82, 1.38, t)

func stop_world_audio() -> void:
	if _wind_player != null:
		_wind_player.stop()
	if _ambience_player != null:
		_ambience_player.stop()

func _pack_pcm16(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.mix_rate = SAMPLE_RATE
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = false
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i: int in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav

func _make_web_shoot_wav() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 0.22)
	var s: PackedFloat32Array = PackedFloat32Array()
	s.resize(n)
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = pow(1.0 - t, 1.8) * minf(t * 25.0, 1.0)
		var freq: float = lerpf(1650.0, 290.0, t)
		var tone: float = sin(TAU * freq * float(i) / float(SAMPLE_RATE))
		var noise: float = _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, 0.42)
		s[i] = (tone * 0.35 + lp * 0.65) * env * 0.65
	return _pack_pcm16(s)

func _make_noise_burst_wav(dur: float, amp: float, decay: float, smooth: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var s: PackedFloat32Array = PackedFloat32Array()
	s.resize(n)
	var lp: float = 0.0
	var alpha: float = clampf(smooth / float(SAMPLE_RATE) * 4.0, 0.05, 0.9)
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = pow(1.0 - t, decay)
		lp = lerpf(lp, _rng.randf_range(-1.0, 1.0), alpha)
		s[i] = lp * env * amp
	return _pack_pcm16(s)

func _make_whoosh_wav(dur: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var s: PackedFloat32Array = PackedFloat32Array()
	s.resize(n)
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = sin(t * PI)
		var cutoff: float = lerpf(0.06, 0.28, env)
		lp = lerpf(lp, _rng.randf_range(-1.0, 1.0), cutoff)
		s[i] = lp * env * 0.45
	return _pack_pcm16(s)

func _make_sweep_wav(dur: float, f0: float, f1: float, amp: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var s: PackedFloat32Array = PackedFloat32Array()
	s.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = sin(t * PI)
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		s[i] = (sin(phase) * 0.7 + _rng.randf_range(-0.15, 0.15)) * env * amp
	return _pack_pcm16(s)

func _make_impact_wav(dur: float, base_freq: float, amp: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var s: PackedFloat32Array = PackedFloat32Array()
	s.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = pow(1.0 - t, 2.4)
		var freq: float = lerpf(base_freq * 1.9, base_freq * 0.45, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var thump: float = sin(phase)
		var crack: float = _rng.randf_range(-1.0, 1.0) * pow(1.0 - t, 6.0)
		s[i] = (thump * 0.78 + crack * 0.45) * env * amp
	return _pack_pcm16(s)

func _make_shockwave_wav(dur: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var s: PackedFloat32Array = PackedFloat32Array()
	s.resize(n)
	var phase: float = 0.0
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = pow(1.0 - t, 1.5)
		var freq: float = lerpf(260.0, 52.0, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		lp = lerpf(lp, _rng.randf_range(-1.0, 1.0), lerpf(0.35, 0.05, t))
		s[i] = (sin(phase) * 0.6 + lp * 0.5) * env * 0.75
	return _pack_pcm16(s)

func _make_tone_wav(dur: float, freq: float, amp: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var s: PackedFloat32Array = PackedFloat32Array()
	s.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = sin(t * PI)
		s[i] = sin(TAU * freq * float(i) / float(SAMPLE_RATE)) * env * amp
	return _pack_pcm16(s)

func _make_chord_wav(dur: float, freqs: Array, amp: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var s: PackedFloat32Array = PackedFloat32Array()
	s.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = pow(1.0 - t, 1.5) * minf(t * 20.0, 1.0)
		var acc: float = 0.0
		for f: Variant in freqs:
			acc += sin(TAU * float(f) * float(i) / float(SAMPLE_RATE))
		s[i] = (acc / float(max(freqs.size(), 1))) * env * amp
	return _pack_pcm16(s)

func _make_fanfare_wav() -> AudioStreamWAV:
	var notes: Array[float] = [261.63, 329.63, 392.0, 523.25]
	var note_dur: float = 0.16
	var total_n: int = int(SAMPLE_RATE * (note_dur * float(notes.size()) + 0.35))
	var s: PackedFloat32Array = PackedFloat32Array()
	s.resize(total_n)
	for idx: int in range(notes.size()):
		var start_i: int = int(float(idx) * note_dur * float(SAMPLE_RATE))
		var len_i: int = total_n - start_i
		var f: float = notes[idx]
		for j: int in range(len_i):
			var t: float = float(j) / float(SAMPLE_RATE)
			var env: float = exp(-t * 3.0) * minf(t * 30.0, 1.0)
			s[start_i + j] += (sin(TAU * f * t) + 0.25 * sin(TAU * f * 2.0 * t)) * env * 0.22
	return _pack_pcm16(s)

func _make_wind_loop_wav(dur: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var s: PackedFloat32Array = PackedFloat32Array()
	s.resize(n)
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var mod: float = 0.72 + 0.28 * sin(TAU * t * 2.0)
		lp = lerpf(lp, _rng.randf_range(-1.0, 1.0), 0.045 + 0.025 * sin(TAU * t))
		s[i] = lp * mod * 0.42
	return _pack_pcm16(s, true)

func _make_city_ambience_wav(dur: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var s: PackedFloat32Array = PackedFloat32Array()
	s.resize(n)
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		lp = lerpf(lp, _rng.randf_range(-1.0, 1.0), 0.025)
		var hum: float = sin(TAU * 58.0 * float(i) / float(SAMPLE_RATE)) * 0.08
		var mod: float = 0.8 + 0.2 * sin(TAU * t)
		s[i] = (lp * 0.45 + hum) * mod * 0.35
	return _pack_pcm16(s, true)

func _make_music_loop_wav(action: bool) -> AudioStreamWAV:
	var bpm: float = 122.0 if action else 90.0
	var beat_dur: float = 60.0 / bpm
	var beats: int = 16
	var total_n: int = int(SAMPLE_RATE * beat_dur * float(beats))
	var s: PackedFloat32Array = PackedFloat32Array()
	s.resize(total_n)
	var bass_notes: Array[float]
	if action:
		bass_notes = [110.0, 110.0, 87.31, 98.0]
	else:
		bass_notes = [110.0, 130.81, 87.31, 98.0]
	var arp_notes: Array[float] = [220.0, 261.63, 329.63, 392.0, 440.0, 392.0, 329.63, 293.66]
	for i: int in range(total_n):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var beat_idx: int = int(sec / beat_dur)
		var beat_pos: float = fmod(sec, beat_dur) / beat_dur
		var bar_idx: int = (beat_idx / 4) % bass_notes.size()
		var bass_f: float = bass_notes[bar_idx]
		var pad: float = (sin(TAU * bass_f * sec) + 0.4 * sin(TAU * bass_f * 1.5 * sec)) * 0.14
		var arp_idx: int = int(sec / (beat_dur * 0.5)) % arp_notes.size()
		var arp_pos: float = fmod(sec, beat_dur * 0.5) / (beat_dur * 0.5)
		var arp_env: float = exp(-arp_pos * (5.5 if action else 3.2))
		var arp_amp: float = 0.13 if action else 0.08
		var arp: float = sin(TAU * arp_notes[arp_idx] * sec) * arp_env * arp_amp
		var kick: float = 0.0
		if action:
			var kf: float = lerpf(115.0, 44.0, clampf(beat_pos * 4.0, 0.0, 1.0))
			kick = sin(TAU * kf * beat_pos * beat_dur) * exp(-beat_pos * 8.0) * 0.16
		s[i] = clampf(pad + arp + kick, -0.85, 0.85)
	return _pack_pcm16(s, true)
