class_name VoiceCodec
extends RefCounted
## PCM helpers for the LAN voice path, plus the time-dilation pitch formula.
## (The Steam path uses Steam's own Opus codec.)

const SAMPLE_RATE := 16000


## Stereo float frames (any rate) -> mono float samples at SAMPLE_RATE.
static func downmix_resample(frames: PackedVector2Array, src_rate: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if frames.is_empty():
		return out
	var step := src_rate / SAMPLE_RATE
	var n := int(frames.size() / step)
	out.resize(n)
	for i in n:
		var f := frames[int(i * step)]
		out[i] = (f.x + f.y) * 0.5
	return out


## Float samples [-1, 1] -> 16-bit little-endian PCM bytes.
static func encode_pcm16(samples: PackedFloat32Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	return bytes


## 16-bit little-endian PCM bytes -> stereo frames for an AudioStreamGenerator.
static func decode_pcm16(bytes: PackedByteArray) -> PackedVector2Array:
	var n := bytes.size() / 2
	var out := PackedVector2Array()
	out.resize(n)
	for i in n:
		var s := bytes.decode_s16(i * 2) / 32768.0
		out[i] = Vector2(s, s)
	return out


static func rms(samples: PackedFloat32Array) -> float:
	if samples.is_empty():
		return 0.0
	var acc := 0.0
	for s in samples:
		acc += s * s
	return sqrt(acc / samples.size())


## How a speaker sounds to a listener, from both their time-dilation factors.
## Real ratio, exaggerated (^1.5) so it's audible outside ~2 rs, then clamped.
static func dilation_pitch(speaker_dilation: float, listener_dilation: float) -> float:
	var ratio := maxf(speaker_dilation, 0.0) / maxf(listener_dilation, 0.05)
	return clampf(pow(ratio, 1.5), 0.35, 1.6)
