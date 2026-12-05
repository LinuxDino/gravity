class_name VoiceChat
extends Node
## Proximity voice for one player. Lives on every copy of the player:
## - on the owner's machine it captures the mic and sends packets,
## - on everyone else's it plays them through a 3D player on the avatar's head.
## Steam path: Steam Voice (Opus) via GodotSteam. LAN path: raw 16 kHz PCM.
## Time dilation: playback rate follows (speaker dilation / listener dilation).

const SAMPLE_RATE := VoiceCodec.SAMPLE_RATE
const VOICE_OK := 0
const TALK_THRESHOLD := 0.02

@export var voice_player_path: NodePath = ^"../Head/VoicePlayer"

var muted: bool = false
var frames_received: int = 0     ## for tests / debug HUD
var current_pitch: float = 1.0
var test_tone: bool = false      ## --voice-test-tone: send a beep instead of the mic

var _player: Node3D
var _out: AudioStreamPlayer3D
var _playback: AudioStreamGeneratorPlayback
var _capture: AudioEffectCapture
var _mic: AudioStreamPlayer
var _tone_phase: float = 0.0
var _talk_hold: float = 0.0


func _ready() -> void:
	_player = get_parent() as Node3D
	_out = get_node(voice_player_path) as AudioStreamPlayer3D
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 1.0
	_out.stream = gen
	test_tone = "--voice-test-tone" in OS.get_cmdline_user_args()
	if is_multiplayer_authority():
		_start_capture()
	else:
		_out.play()
		_playback = _out.get_stream_playback() as AudioStreamGeneratorPlayback


func is_talking() -> bool:
	return _talk_hold > 0.0


func _process(delta: float) -> void:
	if multiplayer.multiplayer_peer == null:
		return
	if is_multiplayer_authority():
		_process_capture(delta)
	else:
		_update_pitch()


# --- Capture (owner only) ---------------------------------------------------

func _start_capture() -> void:
	if Net.steam_ok:
		Net.steam.call("startVoiceRecording")
		return
	if test_tone or DisplayServer.get_name() == "headless":
		return
	var bus := AudioServer.get_bus_index("Mic")
	if bus == -1:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, "Mic")
		AudioServer.set_bus_volume_db(bus, -80.0) # don't hear yourself
		AudioServer.add_bus_effect(bus, AudioEffectCapture.new())
	_capture = AudioServer.get_bus_effect(bus, 0) as AudioEffectCapture
	_mic = AudioStreamPlayer.new()
	_mic.stream = AudioStreamMicrophone.new()
	_mic.bus = "Mic"
	add_child(_mic)
	_mic.play()


func _process_capture(delta: float) -> void:
	_talk_hold = maxf(_talk_hold - delta, 0.0)
	if muted:
		if _capture:
			_capture.clear_buffer()
		return
	if Net.steam_ok:
		var av: Dictionary = Net.steam.call("getAvailableVoice")
		if int(av.get("result", -1)) == VOICE_OK and int(av.get("buffer", 0)) > 0:
			var v: Dictionary = Net.steam.call("getVoice")
			if int(v.get("result", -1)) == VOICE_OK:
				var buf: PackedByteArray = v.get("buffer", PackedByteArray())
				var written := int(v.get("written", buf.size()))
				if written > 0:
					_send(buf.slice(0, written), true)
					_talk_hold = 0.3
		return
	var samples := PackedFloat32Array()
	if test_tone:
		var n := int(SAMPLE_RATE * delta)
		samples.resize(n)
		for i in n:
			_tone_phase = fmod(_tone_phase + TAU * 440.0 / SAMPLE_RATE, TAU)
			samples[i] = sin(_tone_phase) * 0.3
	elif _capture:
		var frames := _capture.get_frames_available()
		if frames > 0:
			samples = VoiceCodec.downmix_resample(_capture.get_buffer(frames), AudioServer.get_mix_rate())
	if samples.size() > 0 and VoiceCodec.rms(samples) > TALK_THRESHOLD:
		_send(VoiceCodec.encode_pcm16(samples), false)
		_talk_hold = 0.3


func _send(data: PackedByteArray, steam_compressed: bool) -> void:
	if multiplayer.get_peers().is_empty():
		return
	_receive_voice.rpc(data, steam_compressed)


# --- Playback (everyone else) -------------------------------------------------

@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _receive_voice(data: PackedByteArray, steam_compressed: bool) -> void:
	if _playback == null:
		return
	var pcm := data
	if steam_compressed:
		if not Net.steam_ok:
			return
		var d: Dictionary = Net.steam.call("decompressVoice", data, SAMPLE_RATE, 20480)
		if int(d.get("result", -1)) != VOICE_OK:
			return
		var raw: PackedByteArray = d.get("uncompressed", PackedByteArray())
		pcm = raw.slice(0, int(d.get("size", raw.size())))
	var frames := VoiceCodec.decode_pcm16(pcm)
	frames_received += frames.size()
	_talk_hold = 0.3
	# When the speaker is time-dilated we play slower than we receive:
	# drop audio instead of building up latency.
	if _playback.get_frames_available() >= frames.size():
		_playback.push_buffer(frames)


func _update_pitch() -> void:
	_talk_hold = maxf(_talk_hold - get_process_delta_time(), 0.0)
	var listener := get_tree().get_first_node_in_group("local_player") as Node3D
	var speaker_d := Gravity.time_dilation(get_tree(), _player.global_position)
	var listener_d := 1.0
	if listener:
		listener_d = Gravity.time_dilation(get_tree(), listener.global_position)
	current_pitch = VoiceCodec.dilation_pitch(speaker_d, listener_d)
	_out.pitch_scale = current_pitch
