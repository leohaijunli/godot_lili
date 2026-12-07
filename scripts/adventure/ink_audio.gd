extends Node
## Short original chimes / paper impacts, baked into PCM in memory.

var _clips: Dictionary = {}


func cue(label: StringName, volume := -9.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not _clips.has(label):
		_clips[label] = _make(label)
	var player := AudioStreamPlayer.new()
	player.stream = _clips[label]
	player.volume_db = volume
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _make(label: StringName) -> AudioStreamWAV:
	const RATE := 22050
	var tone := 270.0
	var time := 0.28
	var ringing := false
	var noise := 0.10
	match label:
		&"bell":
			tone = 649.0
			time = 1.16
			ringing = true
		&"parry":
			tone = 761.0
			time = 0.41
			ringing = true
		&"win":
			tone = 518.0
			time = 1.32
			ringing = true
		&"plea":
			tone = 474.0
			time = 0.33
			noise = 0.025
		&"step":
			tone = 170.0
			time = 0.14
			noise = 0.36
		&"hit", &"rush":
			tone = 115.0
			time = 0.33
			noise = 0.28
		&"sweep":
			tone = 234.0
			time = 0.19
			noise = 0.18
		&"gong":
			tone = 196.0
			time = 2.05
	var data := PackedByteArray()
	var count := roundi(time * RATE)
	data.resize(count * 2)
	var rand := RandomNumberGenerator.new()
	rand.seed = 97283
	for i in count:
		var t := float(i) / RATE
		if label == &"gong":
			# A bronze hand gong: hard strike, then inharmonic partials that bloom and shimmer.
			var strike := minf(t * 1400.0, 1.0)
			var bloom := 1.0 - exp(-t * 26.0)
			var metal := 0.0
			metal += sin(TAU * (196.0 * (1.0 + 0.006 * exp(-t * 2.8))) * t) * 0.21 * exp(-t * 1.35)
			metal += sin(TAU * 198.7 * t + 0.55 * sin(TAU * 3.4 * t)) * 0.15 * exp(-t * 1.5)
			metal += sin(TAU * 319.0 * t) * 0.22 * exp(-t * 1.9)
			metal += sin(TAU * 468.0 * t) * 0.19 * exp(-t * 2.4)
			metal += sin(TAU * 541.0 * t) * 0.12 * exp(-t * 2.8)
			metal += sin(TAU * 604.0 * t) * 0.14 * exp(-t * 3.1)
			metal += sin(TAU * 811.0 * t) * 0.10 * exp(-t * 4.0)
			metal += sin(TAU * 1132.0 * t) * 0.06 * exp(-t * 5.6)
			var shimmer := 1.0 + 0.12 * sin(TAU * 5.3 * t + 0.9) * bloom
			var knock := rand.randf_range(-0.55, 0.55) * exp(-t * 110.0)
			var ring := strike * (1.0 - smoothstep(time * 0.80, time, t))
			data.encode_s16(i * 2, roundi(22600.0 * ring * clampf(metal * shimmer + knock, -1.0, 1.0)))
			continue
		var env := minf(t * 620.0, 1.0) * exp(-t * (4.4 if ringing else 17.5)) * (1.0 - smoothstep(time * 0.83, time, t))
		var f := tone * (t if ringing else 0.18 + (t - 0.18) * exp(-t * 1.55))
		var value := sin(TAU * f) * 0.62
		if ringing:
			value += sin(TAU * f * 2.41) * exp(-t * 7.7) * 0.30 + sin(TAU * f * 1.505) * 0.21
		else:
			value += rand.randf_range(-noise, noise) * exp(-t * 7.1)
		data.encode_s16(i * 2, roundi(23400.0 * env * clampf(value, -1.0, 1.0)))
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = RATE
	sample.data = data
	return sample
