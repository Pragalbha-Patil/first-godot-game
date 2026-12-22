extends AudioStreamPlayer

const MIX_RATE := 22050.0
const BUFFER_LENGTH := 1.0
const CHORDS := [
	[55.0, 65.41, 82.41],
	[49.0, 58.27, 73.42],
	[43.65, 55.0, 65.41],
	[46.25, 55.0, 69.3],
]

var _playback: AudioStreamGeneratorPlayback
var _sample_index := 0


func _ready() -> void:
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = MIX_RATE
	generator.buffer_length = BUFFER_LENGTH
	stream = generator
	bus = &"Music"
	volume_db = -8.0
	play()
	_playback = get_stream_playback() as AudioStreamGeneratorPlayback


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var frames := _playback.get_frames_available()
	for i in frames:
		var time := float(_sample_index) / MIX_RATE
		var chord_index := int(time / 8.0) % CHORDS.size()
		var chord: Array = CHORDS[chord_index]
		var fade := 0.62 + 0.38 * sin(fmod(time, 8.0) / 8.0 * PI)
		var drone := sin(TAU * chord[0] * time) * 0.055
		drone += sin(TAU * chord[1] * time + 0.7) * 0.025
		drone += sin(TAU * chord[2] * time + 1.4) * 0.018
		var pulse := sin(TAU * chord[0] * 2.0 * time) * maxf(sin(fmod(time, 2.0) * PI), 0.0) * 0.012
		var sample := clampf((drone + pulse) * fade, -0.18, 0.18)
		_playback.push_frame(Vector2(sample, sample * 0.92))
		_sample_index += 1
