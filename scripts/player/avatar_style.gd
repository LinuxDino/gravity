class_name AvatarStyle
extends RefCounted
## Applies cosmetics (suit color, helmet shape, visor tint, hat) to an avatar.

static func apply(avatar: Node3D, cosmetics: Dictionary, slot: int) -> Color:
	var ci := int(cosmetics.get("color", -1))
	var suit: Color = Profile.SUIT_COLORS[ci % Profile.SUIT_COLORS.size()] if ci >= 0 else Player.COLORS[slot % Player.COLORS.size()]
	for path in ["Body", "ArmL", "ArmR", "Helmet/Antenna/Ball", "Backpack"]:
		var mi := avatar.get_node_or_null(path) as MeshInstance3D
		if mi == null:
			continue
		var base := mi.mesh.surface_get_material(0) as StandardMaterial3D
		var mat := base.duplicate() as StandardMaterial3D
		mat.albedo_color = suit if path != "Backpack" else suit.darkened(0.35)
		if path == "Helmet/Antenna/Ball":
			mat.emission_enabled = true
			mat.emission = suit
			mat.emission_energy_multiplier = 2.0
		mi.material_override = mat
	var helmet := avatar.get_node("Helmet") as MeshInstance3D
	match int(cosmetics.get("helmet", 0)):
		1: helmet.scale = Vector3(0.9, 1.25, 0.9)
		2: helmet.scale = Vector3(1.15, 0.82, 1.1)
		_: helmet.scale = Vector3.ONE
	var visor := avatar.get_node("Helmet/Visor") as MeshInstance3D
	var vm := (visor.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	var vc: Color = Profile.VISOR_COLORS[int(cosmetics.get("visor", 0)) % Profile.VISOR_COLORS.size()]
	vm.emission = vc
	visor.material_override = vm
	_hat(helmet, int(cosmetics.get("hat", 0)), suit)
	return suit


static func _hat(helmet: Node3D, kind: int, suit: Color) -> void:
	var old := helmet.get_node_or_null("Hat")
	if old:
		old.free()
	if kind <= 0:
		return
	var hat := Node3D.new()
	hat.name = "Hat"
	hat.position = Vector3(0, 0.5, 0)
	helmet.add_child(hat)
	match kind:
		1: # party hat
			_part(hat, _cone(0.0, 0.28, 0.6), Color(1.0, 0.3, 0.6), Vector3(0, 0.3, 0), 1.0)
			_part(hat, _sphere(0.08), Color(1.0, 0.95, 0.3), Vector3(0, 0.62, 0), 2.0)
		2: # chef hat
			_part(hat, _cone(0.26, 0.26, 0.3), Color(0.98, 0.98, 1.0), Vector3(0, 0.15, 0), 0.0)
			_part(hat, _sphere(0.36), Color(0.98, 0.98, 1.0), Vector3(0, 0.42, 0), 0.0, Vector3(1, 0.7, 1))
		3: # propeller cap
			_part(hat, _sphere(0.36), suit.darkened(0.2), Vector3(0, -0.05, 0), 0.0, Vector3(1, 0.5, 1))
			var prop := Node3D.new()
			prop.name = "Propeller"
			prop.position = Vector3(0, 0.22, 0)
			hat.add_child(prop)
			_part(prop, _box(Vector3(0.7, 0.03, 0.1)), Color(1.0, 0.85, 0.2), Vector3.ZERO, 0.0)
			_part(prop, _box(Vector3(0.1, 0.03, 0.7)), Color(0.3, 0.7, 1.0), Vector3.ZERO, 0.0)
		4: # crown
			_part(hat, _cone(0.3, 0.3, 0.18), Color(1.0, 0.8, 0.2), Vector3(0, 0.05, 0), 0.6)
			for i in 5:
				var a := i * TAU / 5.0
				_part(hat, _cone(0.0, 0.07, 0.2), Color(1.0, 0.8, 0.2), Vector3(cos(a) * 0.26, 0.22, sin(a) * 0.26), 0.6)
		5: # traffic cone
			_part(hat, _cone(0.04, 0.3, 0.7), Color(1.0, 0.45, 0.05), Vector3(0, 0.3, 0), 0.0)
			_part(hat, _cone(0.16, 0.2, 0.1), Color(1, 1, 1), Vector3(0, 0.35, 0), 0.0)


static func _part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, glow: float, scl: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.layers = 2
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.5
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	mi.material_override = m
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)


static func _cone(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	return c


static func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


static func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b
