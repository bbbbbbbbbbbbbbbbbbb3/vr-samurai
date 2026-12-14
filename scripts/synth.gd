class_name Synth
extends RefCounted
# Procedural audio - no asset files needed.
const RATE := 22050

static func _wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray(); data.resize(samples.size() * 2)
	for i in samples.size(): data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = RATE; w.stereo = false; w.data = data
	if loop: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = samples.size()
	return w

static func pluck(freq: float, dur := 1.2) -> AudioStreamWAV:        # lute / shamisen (Karplus-Strong)
	var n := int(RATE * dur); var p := maxi(2, int(RATE / freq)); var buf := PackedFloat32Array(); buf.resize(p)
	for i in p: buf[i] = randf_range(-1, 1)
	var out := PackedFloat32Array(); out.resize(n)
	for i in n:
		var j := i % p; var k := (i + 1) % p
		out[i] = buf[j]; buf[j] = 0.497 * (buf[j] + buf[k])
	return _wav(out)

static func drum(freq := 70.0, dur := 0.5) -> AudioStreamWAV:        # taiko / war drum
	var n := int(RATE * dur); var out := PackedFloat32Array(); out.resize(n)
	for i in n:
		var t := float(i) / RATE; var f := freq * (1.0 + 2.0 * exp(-t * 25.0))
		out[i] = (sin(TAU * f * t) * 0.9 + randf_range(-1, 1) * 0.15 * exp(-t * 40.0)) * exp(-t * 7.0)
	return _wav(out)

static func flute(freq: float, dur := 1.0) -> AudioStreamWAV:        # shakuhachi
	var n := int(RATE * dur); var out := PackedFloat32Array(); out.resize(n)
	for i in n:
		var t := float(i) / RATE; var env := minf(t * 8.0, 1.0) * minf((dur - t) * 6.0, 1.0)
		var vib := 1.0 + 0.006 * sin(TAU * 5.2 * t)
		out[i] = (sin(TAU * freq * vib * t) * 0.6 + sin(TAU * freq * 2.0 * t) * 0.15 + randf_range(-1, 1) * 0.05) * env
	return _wav(out)

static func conch(dur := 1.4) -> AudioStreamWAV:                     # cursed conch shell
	var n := int(RATE * dur); var out := PackedFloat32Array(); out.resize(n)
	for i in n:
		var t := float(i) / RATE; var env := minf(t * 6.0, 1.0) * exp(-t * 1.2)
		var ph := fmod(t * 110.0, 1.0)
		out[i] = ((ph * 2.0 - 1.0) * 0.5 + sin(TAU * 55.0 * t) * 0.5) * env
	return _wav(out)

static func noise_burst(dur := 0.25, decay := 12.0, low := false) -> AudioStreamWAV:   # gunshot / cannon / hit
	var n := int(RATE * dur); var out := PackedFloat32Array(); out.resize(n); var prev := 0.0
	for i in n:
		var t := float(i) / RATE; var r := randf_range(-1, 1)
		if low: r = prev * 0.9 + r * 0.1; prev = r; r *= 4.0
		out[i] = r * exp(-t * decay)
	return _wav(out)

static func whoosh(dur := 0.3) -> AudioStreamWAV:
	var n := int(RATE * dur); var out := PackedFloat32Array(); out.resize(n); var prev := 0.0
	for i in n:
		var t := float(i) / RATE; prev = prev * 0.8 + randf_range(-1, 1) * 0.2
		out[i] = prev * sin(PI * t / dur) * 2.0
	return _wav(out)

static func ambience(dur := 6.0, base := 80.0) -> AudioStreamWAV:      # looping wind/ocean bed
	var n := int(RATE * dur); var out := PackedFloat32Array(); out.resize(n); var prev := 0.0
	for i in n:
		var t := float(i) / RATE; prev = prev * 0.97 + randf_range(-1, 1) * 0.03
		out[i] = prev * 3.0 * (0.6 + 0.4 * sin(TAU * t / dur * 2.0)) + sin(TAU * base * t) * 0.03
	return _wav(out, true)

static func play(parent: Node3D, stream: AudioStream, pos := Vector3.ZERO, vol := 0.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.stream = stream; p.volume_db = vol; parent.add_child(p); p.global_position = pos
	p.finished.connect(p.queue_free); p.play(); return p
