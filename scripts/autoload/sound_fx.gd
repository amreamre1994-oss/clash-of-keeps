extends Node

const SAMPLE_RATE := 22050
const MUSIC_RATE := 11025
const POOL_SIZE := 12

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0

var _music_player: AudioStreamPlayer
var _music_tracks: Dictionary = {}
var _current_music_state: String = ""

func _ready() -> void:
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Master"
	_music_player.volume_db = -14.0
	add_child(_music_player)

	_build_all_sfx()
	_build_music_tracks()

func play(sfx_name: String, volume_db: float = -6.0, pitch_jitter: float = 0.06) -> void:
	if not GameState.sfx_enabled:
		return
	if not _streams.has(sfx_name):
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % POOL_SIZE
	p.stream = _streams[sfx_name]
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()

func set_music_state(state_name: String) -> void:
	if _current_music_state == state_name:
		return
	_current_music_state = state_name
	refresh_music_enabled()

func refresh_music_enabled() -> void:
	if not is_instance_valid(_music_player):
		return
	if not GameState.music_enabled:
		if _music_player.playing:
			_music_player.stop()
		return
	var key := _current_music_state if _music_tracks.has(_current_music_state) else "hub"
	var target_stream: AudioStream = _music_tracks.get(key)
	if target_stream != null:
		if _music_player.stream != target_stream:
			_music_player.stream = target_stream
			_music_player.play()
		elif not _music_player.playing:
			_music_player.play()

func _build_all_sfx() -> void:
	_streams["laser"] = _synth_sweep(0.11, 980.0, 290.0, "saw", 0.35)
	_streams["smg"] = _synth_sweep(0.08, 720.0, 220.0, "square", 0.32)
	_streams["heavy"] = _synth_sweep(0.22, 340.0, 85.0, "saw", 0.45)
	_streams["hit"] = _synth_sweep(0.07, 260.0, 90.0, "noise", 0.35)
	_streams["crit"] = _synth_arpeggio([880.0, 1318.5], 0.045, 0.42)
	_streams["explosion"] = _synth_sweep(0.36, 160.0, 38.0, "noise", 0.55)
	_streams["loot"] = _synth_arpeggio([660.0, 990.0], 0.06, 0.32)
	_streams["quest_accept"] = _synth_arpeggio([440.0, 554.0, 659.0], 0.075, 0.35)
	_streams["quest_complete"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.09, 0.38)
	_streams["wave_clear"] = _synth_arpeggio([523.25, 659.25, 783.99, 987.77, 1046.5], 0.085, 0.42)
	_streams["level_up"] = _synth_arpeggio([440.0, 554.37, 659.25, 880.0, 1108.7], 0.085, 0.4)
	_streams["dash"] = _synth_sweep(0.16, 300.0, 900.0, "noise", 0.32)
	_streams["nova"] = _synth_sweep(0.42, 620.0, 95.0, "saw", 0.55)
	_streams["ui_click"] = _synth_sweep(0.045, 740.0, 520.0, "sine", 0.25)
	_streams["heal"] = _synth_arpeggio([523.0, 784.0], 0.08, 0.28)

func _build_music_tracks() -> void:
	# Calm atmospheric hub track (C major / Am7 chill synth chimes)
	_music_tracks["hub"] = _synth_loop(
		[261.63, 329.63, 392.00, 493.88, 392.00, 329.63, 293.66, 349.23],
		[130.81, 130.81, 110.00, 110.00, 87.31, 87.31, 98.00, 98.00],
		0.48,
		0.24,
		0.20
	)
	# Energetic rhythmic combat track (driving pulse bass + sci-fi arpeggio)
	_music_tracks["combat"] = _synth_loop(
		[329.63, 392.00, 440.00, 523.25, 440.00, 392.00, 349.23, 392.00,
		 329.63, 440.00, 493.88, 659.25, 587.33, 493.88, 440.00, 392.00],
		[110.00, 110.00, 130.81, 130.81, 98.00, 98.00, 110.00, 110.00,
		 110.00, 110.00, 146.83, 146.83, 130.81, 130.81, 123.47, 98.00],
		0.24,
		0.30,
		0.26
	)
	# Dramatic minor-key boss & wave track
	_music_tracks["boss"] = _synth_loop(
		[220.00, 261.63, 329.63, 311.13, 293.66, 261.63, 246.94, 220.00,
		 220.00, 329.63, 392.00, 440.00, 392.00, 349.23, 329.63, 293.66],
		[73.42, 73.42, 82.41, 82.41, 87.31, 87.31, 73.42, 65.41,
		 73.42, 73.42, 98.00, 98.00, 87.31, 82.41, 73.42, 65.41],
		0.22,
		0.34,
		0.32
	)

func _synth_loop(lead_freqs: Array, bass_freqs: Array, step_sec: float, lead_amp: float, bass_amp: float) -> AudioStreamWAV:
	var step_samples := int(MUSIC_RATE * step_sec)
	var steps := lead_freqs.size()
	var total := step_samples * steps
	var data := PackedByteArray()
	data.resize(total * 2)
	var lead_phase := 0.0
	var bass_phase := 0.0
	var idx := 0
	var fade_edge := float(mini(500, step_samples))

	for s in steps:
		var lf := float(lead_freqs[s])
		var bf := float(bass_freqs[s % bass_freqs.size()])
		for i in step_samples:
			var local_t := float(i) / float(step_samples)
			lead_phase = fmod(lead_phase + TAU * lf / float(MUSIC_RATE), TAU)
			bass_phase = fmod(bass_phase + TAU * bf / float(MUSIC_RATE), TAU)
			var note_env := sin(PI * local_t) * (0.45 + 0.55 * (1.0 - local_t))
			var bass_env := 0.55 + 0.45 * (1.0 - local_t)
			var lead := (sin(lead_phase) * 0.72 + sin(lead_phase * 2.0) * 0.18) * lead_amp * note_env
			var bass := (sin(bass_phase) * 0.80 + sin(bass_phase * 2.0) * 0.20) * bass_amp * bass_env
			var loop_win := 1.0
			if idx < fade_edge:
				loop_win = float(idx) / fade_edge
			elif idx > total - int(fade_edge):
				loop_win = float(total - idx) / fade_edge
			var val := int(clamp((lead + bass) * loop_win, -1.0, 1.0) * 32767.0)
			data.encode_s16(idx * 2, val)
			idx += 1

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MUSIC_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total
	wav.data = data
	return wav

func _synth_sweep(duration: float, f_start: float, f_end: float, wave: String, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(count)
		var freq := lerpf(f_start, f_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var sample := 0.0
		match wave:
			"sine":
				sample = sin(phase)
			"square":
				sample = 1.0 if sin(phase) >= 0.0 else -1.0
			"saw":
				sample = fmod(phase / PI, 2.0) - 1.0
			"noise":
				sample = randf_range(-1.0, 1.0) * 0.65 + sin(phase) * 0.35
		var env := (1.0 - t) * (1.0 - t)
		var val := int(clamp(sample * env * amp, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, val)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav

func _synth_arpeggio(freqs: Array, step_dur: float, amp: float) -> AudioStreamWAV:
	var step_samples := int(SAMPLE_RATE * step_dur)
	var total := step_samples * freqs.size()
	var data := PackedByteArray()
	data.resize(total * 2)
	var idx := 0
	for f_val in freqs:
		var freq := float(f_val)
		var phase := 0.0
		for i in step_samples:
			var t := float(i) / float(step_samples)
			phase += TAU * freq / float(SAMPLE_RATE)
			var env := sin(PI * min(1.0, t * 4.0)) * (1.0 - t * 0.65)
			var sample := sin(phase) * 0.75 + sin(phase * 2.0) * 0.25
			var val := int(clamp(sample * env * amp, -1.0, 1.0) * 32767.0)
			data.encode_s16(idx * 2, val)
			idx += 1
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav
