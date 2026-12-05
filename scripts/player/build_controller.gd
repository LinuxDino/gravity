class_name BuildController
extends Node
## Local build mode: D-pad up / Tab toggles, RB/LB or wheel or 1-3 picks a
## machine, a ghost shows where it goes (green ok / red not), RT / LMB places,
## LT / RMB cancels. The host validates and spawns (World.request_build).

var player: Player
var active: bool = false
var index: int = 0
var target_tile: int = -1
var problem: String = ""
var _ghost: Building


func _ready() -> void:
	player = get_parent() as Player


func selected_type() -> String:
	return Balance.BUILD_ORDER[index]


func _world() -> World:
	return get_tree().get_first_node_in_group("world") as World


func set_active(on: bool) -> void:
	active = on
	if not on and _ghost:
		_ghost.queue_free()
		_ghost = null


func _unhandled_input(event: InputEvent) -> void:
	if not active or not player.is_local():
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k := (event as InputEventKey).physical_keycode
		if k >= KEY_1 and k < KEY_1 + Balance.BUILD_ORDER.size():
			_select(k - KEY_1)


func _select(i: int) -> void:
	index = posmod(i, Balance.BUILD_ORDER.size())
	if _ghost:
		_ghost.queue_free()
		_ghost = null


func _process(_delta: float) -> void:
	if not player.is_local() or _world() == null:
		return
	if WorldHud.menu_open:
		return
	if Input.is_action_just_pressed("build_menu"):
		set_active(not active)
	if not active:
		return
	if Input.is_action_just_pressed("build_next"):
		_select(index + 1)
	elif Input.is_action_just_pressed("build_prev"):
		_select(index - 1)
	if _ghost == null:
		_ghost = Building.create(selected_type(), true)
		_world().add_child(_ghost)

	var w := _world()
	var from := player.camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from + player.aim_direction() * Balance.BUILD_RANGE, 1, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	target_tile = -1
	if hit and hit["collider"] is Planet:
		target_tile = w.planet.tile_from_shape(int(hit["shape"]))
	if target_tile >= 0:
		_ghost.visible = true
		_ghost.position = w.planet.to_global(w.planet.tile_top(target_tile))
		_ghost.align_to_surface()
		problem = w.build_problem(selected_type(), target_tile, player.global_position)
		_ghost.preview_ok = problem == ""
	else:
		_ghost.visible = false
		problem = "Aim at the ground"

	if Input.is_action_just_pressed("tool_primary"):
		if problem == "":
			w.request_build.rpc_id(1, selected_type(), target_tile)
		else:
			AudioDirector.ui_sound(preload("res://audio/ui/error_002.ogg"))
	elif Input.is_action_just_pressed("tool_secondary"):
		set_active(false)
