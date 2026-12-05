class_name BuildController
extends Node
## Local build mode: D-pad up / Tab toggles, RB/LB or wheel or 1-3 picks a
## machine, a ghost shows where it goes (green ok / red not), RT / LMB places,
## LT / RMB cancels. The host validates and spawns (World.request_build).

var player: Player
var active: bool = false
var index: int = 0
var target_point: Vector3 = Vector3.ZERO
var has_target: bool = false
var problem: String = ""
## Belt mode: extra info for the HUD (height, snapped to what).
var hint: String = ""
var _ghost: Building
## Belt placement: start point (INF = not chosen yet) and the end's height offset.
var _belt_start: Vector3 = Vector3.INF
var _belt_height: float = 0.0


func _ready() -> void:
	player = get_parent() as Player


func selected_type() -> String:
	return Balance.BUILD_ORDER[index]


func _world() -> World:
	return get_tree().get_first_node_in_group("world") as World


func set_active(on: bool) -> void:
	active = on
	_belt_start = Vector3.INF
	hint = ""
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
	_belt_start = Vector3.INF
	hint = ""
	if _ghost:
		_ghost.queue_free()
		_ghost = null


## Building under the crosshair that Interact would remove (null = none).
var remove_target: Building = null


func _process(_delta: float) -> void:
	if not player.is_local() or _world() == null:
		return
	if WorldHud.menu_open:
		return
	if Input.is_action_just_pressed("build_menu"):
		set_active(not active)
	if not active:
		remove_target = null
		return
	remove_target = _aimed_building(_world())
	if remove_target and Input.is_action_just_pressed("interact"):
		_world().request_demolish.rpc_id(1, String(remove_target.name))
	if Input.is_action_just_pressed("build_next"):
		_select(index + 1)
	elif Input.is_action_just_pressed("build_prev"):
		_select(index - 1)
	if _ghost == null:
		_ghost = Building.create(selected_type(), true)
		_world().add_child(_ghost)

	var w := _world()
	if selected_type() == "belt":
		_belt_mode(w)
		return
	hint = ""
	var from := player.camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from + player.aim_direction() * Balance.BUILD_RANGE, 1, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	has_target = hit and hit["collider"] is Planet
	if has_target:
		target_point = hit["position"]
		# Never place right under your nose: keep the ghost a few metres out.
		var up := (player.global_position - w.planet.global_position).normalized()
		var flat := (target_point - player.global_position)
		flat -= up * flat.dot(up)
		if flat.length() < Balance.BUILD_MIN_DISTANCE:
			var fwd := player.aim_direction() - up * player.aim_direction().dot(up)
			if fwd.length() > 0.01:
				var p := player.global_position + fwd.normalized() * Balance.BUILD_MIN_DISTANCE
				target_point = w.ground_point(p - w.planet.global_position)
		_ghost.visible = true
		_ghost.position = target_point
		_ghost.align_to_surface()
		problem = w.build_problem(selected_type(), target_point, player.global_position)
		_ghost.preview_ok = problem == ""
	else:
		_ghost.visible = false
		problem = "Aim at the ground"

	if Input.is_action_just_pressed("tool_primary"):
		if problem == "":
			w.request_build.rpc_id(1, selected_type(), target_point)
		else:
			AudioDirector.ui_sound(preload("res://audio/ui/error_002.ogg"))
	elif Input.is_action_just_pressed("tool_secondary"):
		set_active(false)



# --- Conveyor placement ---------------------------------------------------------
## Click a start, then an end; the next belt starts where the last one ended
## (chain). Ends snap to belt ends/starts and machine ports. Raise/lower sets
## the height of the point you're placing. Cancel drops the current start.

func _belt_mode(w: World) -> void:
	if Input.is_action_just_pressed("build_raise"):
		_belt_height = minf(_belt_height + Balance.BELT_HEIGHT_STEP, Balance.BELT_MAX_HEIGHT)
	elif Input.is_action_just_pressed("build_lower"):
		_belt_height = maxf(_belt_height - Balance.BELT_HEIGHT_STEP, 0.0)
	var from := player.camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from + player.aim_direction() * Balance.BUILD_RANGE, 1, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not hit["collider"] is Planet:
		if _ghost:
			_ghost.visible = false
		has_target = false
		problem = "Aim at the ground"
		hint = ""
		_belt_cancel_or_exit()
		return
	has_target = true
	var ground: Vector3 = hit["position"]
	var up := (ground - w.planet.global_position).normalized()
	var point := ground + up * (0.6 + _belt_height)
	# Snap to the nearest port / belt end.
	var snapped := ""
	var best := Balance.BELT_SNAP
	var picking_start := _belt_start == Vector3.INF
	for sp: Vector3 in Conveyor.snap_points(w, not picking_start):
		var d := minf(sp.distance_to(point), sp.distance_to(ground))
		if d < best and sp != _belt_start:
			best = d
			point = sp
			snapped = "start of a belt" if not picking_start else "belt end / machine"
	target_point = point
	var conv := _ghost as Conveyor
	if conv == null:
		if _ghost:
			_ghost.queue_free()
		conv = Building.create("belt", true) as Conveyor
		_ghost = conv
		w.add_child(conv)
	conv.visible = true
	if picking_start:
		# Show a short stub pointing where you look.
		var fwd := player.aim_direction() - up * player.aim_direction().dot(up)
		conv.set_points(point, point + fwd.normalized() * 1.6)
		problem = "" if w.inventory.can_afford(Balance.BUILDINGS["belt"]["cost"]) else "Not enough resources"
	else:
		conv.set_points(_belt_start, point)
		problem = w.belt_problem(_belt_start, point, player.global_position)
	conv.preview_ok = problem == ""
	var hs := "height +%.1f m" % _belt_height
	hint = ("Pick the START" if picking_start else "Pick the END (%.1f m)" % _belt_start.distance_to(point)) + "  ·  " + hs
	if snapped != "":
		hint += "  ·  snapped to " + snapped
	if Input.is_action_just_pressed("tool_primary"):
		if problem != "":
			AudioDirector.ui_sound(preload("res://audio/ui/error_002.ogg"))
		elif picking_start:
			_belt_start = point
		else:
			w.request_belt.rpc_id(1, _belt_start, point)
			# Chain: keep going from here, unless we just fed a machine.
			_belt_start = point if snapped != "belt end / machine" else Vector3.INF
	else:
		_belt_cancel_or_exit()


func _belt_cancel_or_exit() -> void:
	if Input.is_action_just_pressed("tool_secondary"):
		if _belt_start != Vector3.INF:
			_belt_start = Vector3.INF
		else:
			set_active(false)



## The building the player is pointing at (rays to belts use the whole segment).
func _aimed_building(w: World) -> Building:
	var from := player.camera.global_position
	var dir := player.aim_direction()
	var best: Building = null
	var best_d := 1.8
	for n: Node in w.buildings.get_children():
		var b := n as Building
		if b == null or b.is_queued_for_deletion() or b.type in Balance.UNREMOVABLE:
			continue
		var p := b.global_position + b.surface_up() * 1.0
		if b is Conveyor:
			# Closest point on the belt to the aim ray (sampled; belts are short).
			var c := b as Conveyor
			var bd := INF
			for i in 9:
				var q := c.global_position.lerp(c.end_point, i / 8.0)
				var t := maxf((q - from).dot(dir), 0.0)
				bd = minf(bd, (from + dir * t).distance_to(q))
			if bd < best_d and from.distance_to(c.global_position) < Balance.BUILD_RANGE + 6.0:
				best_d = bd
				best = b
			continue
		var t2 := (p - from).dot(dir)
		if t2 < 0.0 or t2 > Balance.BUILD_RANGE:
			continue
		var d := (from + dir * t2).distance_to(p)
		if d < best_d:
			best_d = d
			best = b
	return best
