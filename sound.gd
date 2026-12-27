extends RefCounted

# Короткий удар дерева. Сумма двух затухающих колебаний и шума.
static func knock(freq: float) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var samples := PackedByteArray()
	samples.resize(6000)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 3000:
		var t := i / 22050.0
		var phase := TAU*t*freq
		var value := (sin(phase)+0.4*sin(1.57*phase))*exp(-49*t)
		value += rng.randf_range(-0.8,0.8)*exp(-230*t)
		samples.encode_s16(i*2,int(value*12500))
	wav.data = samples
	return wav
