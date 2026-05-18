## VOLTRIS — procedurally synthesized background music.
##
## Korobeiniki chiptune cover (public domain Russian folk, 1861 — the
## traditional source for the famous Tetris theme).
extends Node

const _SAMPLE_RATE: int = 22050
const _VOLUME_DB: float = -18.0

var volume_scale: float = 1.0

const REST: float = 0.0
const A3: float = 220.0
const B3: float = 246.94
const C4: float = 261.63
const D4: float = 293.66
const E4: float = 329.63
const F4: float = 349.23
const G4: float = 392.0
const A4: float = 440.0
const B4: float = 493.88
const C5: float = 523.25
const D5: float = 587.33
const E5: float = 659.25
const F5: float = 698.46
const G5: float = 783.99
const A5: float = 880.0

# KOROBEINIKI — traditional Russian folk, public domain (1861). The melody
# used by the original Tetris A-type theme. ~150 BPM, A minor.
const PLAY_NOTES: Array[float] = [
	# Section A — iconic opening (16 bars × 8 8ths = 128 notes)
	E5, E5, B4, B4, C5, C5, D5, D5,    # E B C D
	C5, C5, B4, B4, A4, A4, A4, A4,    # C B A A
	A4, A4, C5, C5, E5, E5, D5, D5,    # A C E D
	C5, C5, B4, B4, B4, B4, C5, C5,    # C B B C
	D5, D5, E5, E5, C5, C5, A4, A4,    # D E C A
	A4, A4, B4, B4, C5, C5, D5, D5,    # A B C D
	E5, E5, C5, C5, A4, A4, A4, A4,    # E C A A
	A4, A4, REST, REST, A4, A4, A4, A4,    # turn-around
	# Section B — lower register, contrasting (8 bars)
	D4, D4, F4, F4, A4, A4, G4, G4,
	F4, F4, E4, E4, C4, C4, E4, E4,
	D4, D4, C4, C4, B3, B3, C4, C4,
	D4, D4, E4, E4, C4, C4, A4, A4,
	A4, A4, B4, B4, C5, C5, D5, D5,    # leading back to A
	E5, E5, C5, C5, A4, A4, A4, A4,
	A4, A4, REST, REST, A4, A4, B4, B4,
	C5, C5, D5, D5, E5, E5, REST, REST,
]
const PLAY_DURATION: float = 0.20   # 150 BPM 8th-note
const PLAY_AMPLITUDE: float = 0.16

# Title screen — slow ambient arpeggio (A minor).
const TITLE_NOTES: Array[float] = [
	A3, C4, E4, A4, E4, C4, A3, REST,
	A3, D4, F4, A4, F4, D4, A3, REST,
	A3, C4, E4, G4, A4, G4, E4, C4,
	A3, B3, C4, D4, E4, D4, C4, B3,
]
const TITLE_DURATION: float = 0.30
const TITLE_AMPLITUDE: float = 0.10

# Results screen — short triumphant phrase.
const RESULTS_NOTES: Array[float] = [
	A4, C5, E5, A4, C5, E5, A5, REST,
]
const RESULTS_DURATION: float = 0.28
const RESULTS_AMPLITUDE: float = 0.18

var _tracks: Dictionary[String, AudioStreamWAV] = {}
var _track_durations: Dictionary[String, float] = {}
var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.volume_db = _VOLUME_DB
	add_child(_player)
	_register("title",   TITLE_NOTES,   TITLE_DURATION,   TITLE_AMPLITUDE)
	_register("play",    PLAY_NOTES,    PLAY_DURATION,    PLAY_AMPLITUDE)
	_register("results", RESULTS_NOTES, RESULTS_DURATION, RESULTS_AMPLITUDE)


func play(track_name: String) -> void:
	if Game.test_mode:
		return
	var stream: AudioStreamWAV = _tracks.get(track_name)
	if stream == null:
		push_warning("Music.play: unknown track '%s'" % track_name)
		return
	_apply_volume()
	if _player.stream == stream and _player.playing:
		return
	_player.stop()
	_player.stream = stream
	_player.play()


func stop() -> void:
	if _player != null:
		_player.stop()


func get_track_loop_duration(track_name: String) -> float:
	return float(_track_durations.get(track_name, 0.0))


func _apply_volume() -> void:
	if _player == null:
		return
	if volume_scale <= 0.001:
		_player.volume_db = -80.0
	else:
		_player.volume_db = _VOLUME_DB + linear_to_db(volume_scale)


func _register(
	track_name: String, notes: Array, note_duration: float, amplitude: float
) -> void:
	var stream: AudioStreamWAV = _synth_loop(notes, note_duration, amplitude)
	_tracks[track_name] = stream
	_track_durations[track_name] = note_duration * float(notes.size())


func _synth_loop(
	notes: Array, note_duration: float, amplitude: float
) -> AudioStreamWAV:
	var note_samples: int = int(note_duration * float(_SAMPLE_RATE))
	var total_samples: int = note_samples * notes.size()
	var data: PackedByteArray = PackedByteArray()
	data.resize(total_samples * 2)
	var fade_samples: int = maxi(1, _SAMPLE_RATE / 80)
	var phase: float = 0.0
	for n in notes.size():
		var freq: float = float(notes[n])
		var note_offset: int = n * note_samples
		for i in note_samples:
			if freq <= 0.0:
				_write_sample(data, note_offset + i, 0.0)
				continue
			phase += TAU * freq / float(_SAMPLE_RATE)
			var sample: float = (1.0 if sin(phase) > 0.0 else -1.0) * amplitude
			var env: float = 1.0
			if i < fade_samples:
				env = float(i) / float(fade_samples)
			elif note_samples - i < fade_samples:
				env = float(note_samples - i) / float(fade_samples)
			sample *= env
			_write_sample(data, note_offset + i, sample)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = _SAMPLE_RATE
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_samples
	return wav


func _write_sample(data: PackedByteArray, i: int, sample: float) -> void:
	var amp: int = int(clampf(sample * 32767.0, -32768.0, 32767.0))
	data[i * 2]     = amp & 0xFF
	data[i * 2 + 1] = (amp >> 8) & 0xFF
