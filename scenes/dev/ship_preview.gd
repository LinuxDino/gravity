extends Node3D
## Dev: JUNK-01 turntable for screenshots. --junk=0..1, --yaw=radians
func _ready() -> void:
	var junk := 1.0
	var yaw := 0.7
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--junk="):
			junk = float(a.get_slice("=", 1))
		if a.begins_with("--ship-yaw="):
			yaw = float(a.get_slice("=", 1))
	var model := $Model as Node3D
	ShipModel.build(model, 1.0, {}, junk)
	model.rotation.y = yaw
