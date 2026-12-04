extends Node

const SAMPLE_RATE := 22050
const POOL_SIZE := 12

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0

func _ready() -> void:
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)
	_build_all_sfx()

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

func _build_all_sfx() -> void:
	_streams["laser"] = _synth_sweep(0.11, 980.0, 290.0, "saw", 0.35)
	_streams["smg"] = _synth_sweep(0.08, 720.0, 220.0, "square", 0.32)
	_streams["heavy"] = _synth_sweep(0.22, 340.0, 85.0, "saw", 0.45)
	_streams["hit"] = _synth_sweep(0.07, 260.0, 90.0, "noise", 0.35)
	_streams["explosion"] = _synth_sweep(0.36, 160.0, 38.0, "noise", 0.55)
	_streams["loot"] = _synth_arpeggio([660.0, 990.0], 0.06, 0.32)
	_streams["quest_accept"] = _synth_arpeggio([440.0, 554.0, 659.0], 0.075, 0.35)
	_streams["quest_complete"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.09, 0.38)
	_streams["level_up"] = _synth_arpeggio([440.0, 554.37, 659.25, 880.0, 1108.7], 0.085, 0.4)
	_streams["dash"] = _synth_sweep(0.16, 300.0, 900.0, "noise", 0.32)
	_streams["nova"] = _synth_sweep(0.42, 620.0, 95.0, "saw", 0.55)
	_streams["ui_click"] = _synth_sweep(0.045, 740.0, 520.0, "sine", 0.25)
	_streams["heal"] = _synth_arpeggio([523.0, 784.0], 0.08, 0.28)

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
