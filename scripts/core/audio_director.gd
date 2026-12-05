extends Node
## Music + UI sounds (autoload "AudioDirector").
## - Every Button anywhere gets hover/focus and press sounds automatically.
## - play_music(track) crossfades between looping ambient tracks.

const TRACKS := {
	"menu": "res://audio/music/space_echo.ogg",
	"planet": "res://audio/music/cosmic_navigation_loop.ogg",
}
const UI_FOCUS := preload("res://audio/ui/tap-a.ogg")
const UI_PRESS := preload("res://audio/ui/click-b.ogg")
const FADE := 2.0

var music_volume_db: float = -10.0
var _players: Array[AudioStreamPlayer] = []
var _current: int = 0
var _track: String = ""
var _ui: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "SFX", "UI"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)
	_ui = AudioStreamPlayer.new()
	_ui.bus = "UI"
	_ui.volume_db = -6.0
	add_child(_ui)
	get_tree().node_added.connect(_on_node_added)


func play_music(track: String) -> void:
	if track == _track or not TRACKS.has(track) or DisplayServer.get_name() == "headless":
		return
	_track = track
	var stream := load(TRACKS[track]) as AudioStreamOggVorbis
	stream.loop = true
	var old := _players[_current]
	_current = 1 - _current
	var new := _players[_current]
	new.stream = stream
	new.volume_db = -60.0
	new.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(new, "volume_db", music_volume_db, FADE)
	tw.tween_property(old, "volume_db", -80.0, FADE)
	tw.chain().tween_callback(old.stop)


func ui_sound(stream: AudioStream, pitch: float = 1.0) -> void:
	_ui.stream = stream
	_ui.pitch_scale = pitch
	_ui.play()


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var b := node as BaseButton
		b.focus_entered.connect(func() -> void: ui_sound(UI_FOCUS, randf_range(0.95, 1.05)))
		b.mouse_entered.connect(func() -> void:
			if not b.disabled:
				b.grab_focus())
		b.pressed.connect(func() -> void: ui_sound(UI_PRESS))
