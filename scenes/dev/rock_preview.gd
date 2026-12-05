extends Node3D
## Dev preview: one loose rock per planet layer (crust, mantle, deep core).


func _ready() -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 14
	mesh.rings = 7
	for l in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = Rock.material_for(l)
		mi.position = Vector3(-2.8 + l * 2.8, 0, 0)
		mi.rotation = Vector3(0.3 * l, 0.7 * l, 0.0)
		add_child(mi)
		mi.set_instance_shader_parameter("seed", 1.7 + l * 3.1)
