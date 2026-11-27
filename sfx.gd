extends Node3D
# All sound is synthesised at start-up into short samples, then played from positions in the house.

const RATE := 22050
var streams := {}
var pool: Array = []
var next := 0
var hum: AudioStreamPlayer3D
var muted := false
# Recorded CC0 sounds (see CREDITS.md). Each game sound maps to one or more files in res://sounds and a level offset in dB.
const RECORDED := {
	"chirp": [["chirp"], 0.0], "step": [["step_1", "step_2", "step_3", "step_4"], 2.0], "creak": [["creak", "creak2"], 6.0],
	"snore_in": [["snore"], 6.0], "grumble": [["grumble_1", "grumble_2"], 2.0], "bark": [["bark", "bark2"], 0.0],
	"meow": [["meow", "meow2"], 2.0], "door": [["door"], 16.0], "click": [["click"], 4.0], "beep": [["alarm"], 0.0],
	"pop": [["pop"], 6.0], "thud": [["thud"], 6.0], "drawer": [["drawer"], 8.0]}
var rec := {}
var rec_gain := {}

func _ready() -> void:
	streams["chirp"] = _wav(_tone(3200, 3200, 0.11, "square", 0.5))
	streams["step"] = _wav(_noise(0.08, 190.0, 0.05, 0.9))
	streams["creak"] = _wav(_lowpass(_tone(190, 135, 0.28, "saw", 0.35), 900.0))
	streams["snore_in"] = _wav(_noise(1.1, 260.0, 0.6, 0.6))
	streams["snore_out"] = _wav(_noise(1.2, 150.0, 0.3, 0.4))
	streams["grumble"] = _wav(_lowpass(_tone(112, 98, 0.1, "saw", 0.6), 650.0))
	streams["bark"] = _wav(_mix(_lowpass(_tone(430, 190, 0.12, "square", 0.6), 1400.0), _noise(0.12, 900.0, 0.05, 0.5)))
	streams["meow"] = _wav(_concat(_tone(620, 980, 0.22, "tri", 0.5), _tone(980, 540, 0.34, "tri", 0.5)))
	streams["door"] = _wav(_lowpass(_tone(260, 410, 0.32, "saw", 0.2), 1600.0))
	streams["click"] = _wav(_noise(0.02, 6000.0, 0.05, 0.8))
	streams["beep"] = _wav(_tone(3400, 3400, 0.14, "square", 0.6))
	streams["ding"] = _wav(_tone(880, 880, 0.2, "sine", 0.6))
	streams["pop"] = _wav(_tone(500, 1500, 0.09, "sine", 0.7))
	streams["thud"] = _wav(_noise(0.3, 110.0, 0.02, 1.0))
	streams["drawer"] = _wav(_noise(0.5, 420.0, 0.35, 0.7))
	var h := _mix(_tone(60, 60, 1.0, "sine", 0.6, false), _tone(120, 120, 1.0, "sine", 0.2, false))
	var hw := _wav(h)
	hw.loop_mode = AudioStreamWAV.LOOP_FORWARD
	hw.loop_end = h.size()
	for i in 10:
		var p := AudioStreamPlayer3D.new()
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		p.panning_strength = 1.6
		add_child(p)
		pool.append(p)
	hum = AudioStreamPlayer3D.new()
	hum.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	hum.stream = hw
	hum.volume_db = -34.0
	for key in RECORDED:
		var list := []
		for f in RECORDED[key][0]:
			var path := "res://sounds/%s.ogg" % f
			if ResourceLoader.exists(path):
				list.append(load(path))
		if not list.is_empty():
			rec[key] = list
			rec_gain[key] = RECORDED[key][1]
	if ResourceLoader.exists("res://sounds/hum.ogg"):
		var hs: AudioStreamOggVorbis = load("res://sounds/hum.ogg")
		hs.loop = true
		hum.stream = hs
		hum.volume_db = -30.0
	add_child(hum)
	var rv := AudioEffectReverb.new()
	rv.room_size = 0.45
	rv.wet = 0.16
	rv.dry = 1.0
	AudioServer.add_bus_effect(0, rv)

func set_muted(m: bool) -> void:
	muted = m
	AudioServer.set_bus_mute(0, m)

func start_hum(pos: Vector3) -> void:
	hum.position = pos
	if not hum.playing:
		hum.play()

func has_rec(sound: String) -> bool:
	return rec.has(sound)


func say(text: String) -> void:
	if muted or not ProjectSettings.get_setting("audio/general/text_to_speech", false):
		return
	var voices := DisplayServer.tts_get_voices_for_language("en")
	if voices.is_empty():
		return
	DisplayServer.tts_speak(text, voices[0], 70, 1.3, 0.9)


func play(sound: String, pos: Vector3, vol_db: float = -8.0, pitch: float = 1.0, delay: float = 0.0) -> void:
	if sound == "snore_out" and rec.has("snore_in"):
		return
	if not (streams.has(sound) or rec.has(sound)) or not is_inside_tree():
		return
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var p: AudioStreamPlayer3D = pool[next]
	next = (next + 1) % pool.size()
	if rec.has(sound):
		p.stream = rec[sound].pick_random()
		vol_db += rec_gain[sound]
		if sound != "chirp" and sound != "beep":   # a real detector sounds exactly the same every time
			pitch *= randf_range(0.95, 1.05)
	else:
		p.stream = streams[sound]
	p.position = pos
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()

func _wav(s: PackedFloat32Array) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(s.size() * 2)
	for i in s.size():
		b.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = b
	return w

func _tone(f1: float, f2: float, dur: float, shape: String, vol: float, envelope: bool = true) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var k := float(i) / n
		ph += lerpf(f1, f2, k) / RATE
		var x := fmod(ph, 1.0)
		var v := 0.0
		match shape:
			"square": v = 1.0 if x < 0.5 else -1.0
			"saw": v = x * 2.0 - 1.0
			"tri": v = absf(x * 4.0 - 2.0) - 1.0
			_: v = sin(x * TAU)
		var env := 1.0
		if envelope:
			env = minf(1.0, minf(k / 0.06, (1.0 - k) / 0.2))
		s[i] = v * vol * env
	return s

func _noise(dur: float, cutoff: float, attack: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var a := 1.0 - exp(-TAU * cutoff / RATE)
	var y := 0.0
	for i in n:
		var k := float(i) / n
		y += a * ((randf() * 2.0 - 1.0) - y)
		var env := minf(k / maxf(attack, 0.001), 1.0) * (1.0 - k)
		s[i] = clampf(y * 3.0, -1.0, 1.0) * vol * env
	return s

func _lowpass(s: PackedFloat32Array, cutoff: float) -> PackedFloat32Array:
	var a := 1.0 - exp(-TAU * cutoff / RATE)
	var y := 0.0
	for i in s.size():
		y += a * (s[i] - y)
		s[i] = y
	return s

func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var n := maxi(a.size(), b.size())
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		s[i] = (a[i] if i < a.size() else 0.0) + (b[i] if i < b.size() else 0.0)
	return s

func _concat(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var s := a.duplicate()
	s.append_array(b)
	return s
