## VOLTRIS — procedurally synthesized sound effects.
##
## Square-wave bleeps generated at startup. No external sample files needed.
extends Node

const _SAMPLE_RATE: int = 22050
const _VOLUME_DB: float = -10.0

var volume_scale: float = 1.0

# Sound id → {freq, duration, amplitude}
const SOUNDS: Dictionary = {
	"move":     {"freq": 660.0, "duration": 0.04, "amp": 0.10},
	"rotate":   {"freq": 880.0, "duration": 0.05, "amp": 0.10},
	"lock":     {"freq": 220.0, "duration": 0.06, "amp": 0.16},
	"clear":    {"freq": 880.0, "duration": 0.18, "amp": 0.18},
	"tetris":   {"freq": 1320.0, "duration": 0.40, "amp": 0.22},
	"hold":     {"freq": 440.0, "duration": 0.08, "amp": 0.14},
	"hard":     {"freq": 110.0, "duration": 0.10, "amp": 0.20},
	"gameover": {"freq": 165.0, "duration": 0.60, "amp": 0.25},
	"levelup":  {"freq": 1100.0, "duration": 0.25, "amp": 0.18},
	"menu":     {"freq": 523.25, "duration": 0.05, "amp": 0.10},
	"confirm":  {"freq": 880.0, "duration": 0.10, "amp": 0.16},
}

var _streams: Dictionary[String, AudioStreamWAV] = {}
var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.volume_db = _VOLUME_DB
	add_child(_player)
	for id in SOUNDS.keys():
		var spec: Dictionary = SOUNDS[id]
		_streams[id] = _synth(
			float(spec["freq"]),
			float(spec["duration"]),
			float(spec["amp"]))


func play(id: String) -> void:
	if Game.test_mode:
		return
	var stream: AudioStreamWAV = _streams.get(id)
	if stream == null:
		return
	_apply_volume()
	_player.stop()
	_player.stream = stream
	_player.play()


func _apply_volume() -> void:
	if _player == null:
		return
	if volume_scale <= 0.001:
		_player.volume_db = -80.0
	else:
		_player.volume_db = _VOLUME_DB + linear_to_db(volume_scale)


func _synth(freq: float, duration: float, amplitude: float) -> AudioStreamWAV:
	var total_samples: int = int(duration * float(_SAMPLE_RATE))
	var data: PackedByteArray = PackedByteArray()
	data.resize(total_samples * 2)
	var phase: float = 0.0
	var fade_samples: int = maxi(1, total_samples / 8)
	for i in total_samples:
		phase += TAU * freq / float(_SAMPLE_RATE)
		var sample: float = (1.0 if sin(phase) > 0.0 else -1.0) * amplitude
		var env: float = 1.0
		if i < fade_samples:
			env = float(i) / float(fade_samples)
		elif total_samples - i < fade_samples:
			env = float(total_samples - i) / float(fade_samples)
		sample *= env
		var amp: int = int(clampf(sample * 32767.0, -32768.0, 32767.0))
		data[i * 2]     = amp & 0xFF
		data[i * 2 + 1] = (amp >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = _SAMPLE_RATE
	wav.data = data
	return wav
