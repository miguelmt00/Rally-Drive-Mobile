class_name EngineAudio
extends AudioStreamPlayer
## Áudio original sintetizado: motor segue RPM e carga; ruído para pneus e piso.

const RATE := 22050.0
var car: RallyCar
var engine_vol := 1.0
var fx_vol := 1.0
var _phase := 0.0
var _rpm := 1000.0
var _noise := 0.0
var _playback: AudioStreamGeneratorPlayback

func _ready() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.1
	stream = gen
	play()
	_playback = get_stream_playback()

func _process(_delta: float) -> void:
	var frames := _playback.get_frames_available()
	var load_amp := 0.0
	var skid := 0.0
	var roll := 0.0
	var target := 1000.0
	if car:
		target = car.rpm
		load_amp = (0.12 + 0.18 * car.throttle) * engine_vol
		skid = car.slip * 0.25 * fx_vol
		if car.surface != "asfalto":
			roll = clampf(car.speed_kmh() / 150.0, 0.0, 1.0) * 0.5 * fx_vol
	for i in frames:
		_rpm = lerpf(_rpm, target, 0.002)
		_phase = fmod(_phase + _rpm / 30.0 / RATE, 2.0)
		var p := _phase * TAU
		var tone := sin(p) * 0.6 + sin(p * 2.0) * 0.3 + sin(p * 0.5) * 0.4 + (fmod(_phase, 1.0) - 0.5) * 0.5
		var white := randf() * 2.0 - 1.0
		_noise = lerpf(_noise, white, 0.08)
		var v := tone * load_amp + white * skid * 0.4 + _noise * roll
		_playback.push_frame(Vector2.ONE * clampf(v, -1.0, 1.0))
