class_name ShipModel
extends RefCounted
## The goofy junk ship, built from primitives. Parts are added in order, so
## the Launch Pad can show it assembling (build(parent, fraction)).
## Ship-local axes: -Z forward, +Y up. About 9 m long.

static func build(parent: Node3D, fraction: float = 1.0, mats: Dictionary = {}) -> Array[Node3D]:
	var parts: Array[Node3D] = []
	var m := mats if not mats.is_empty() else default_materials()
	var specs := [
		# Hull: a fat dented capsule
		["hull", _capsule(1.7, 7.0), "hull", Vector3(0, 0, 0), Vector3(PI / 2, 0, 0), Vector3(1.0, 1.0, 0.92)],
		["belly", _box(Vector3(2.6, 0.6, 4.5)), "panel_b", Vector3(0, -1.35, 0.4), Vector3.ZERO, Vector3.ONE],
		["patch1", _box(Vector3(1.2, 1.0, 0.15)), "panel_a", Vector3(1.55, 0.3, 0.8), Vector3(0, 1.45, 0.1), Vector3.ONE],
		["patch2", _box(Vector3(0.9, 0.8, 0.15)), "panel_c", Vector3(-1.6, -0.2, -0.6), Vector3(0, -1.5, -0.15), Vector3.ONE],
		["cockpit", _sphere(1.25), "glass", Vector3(0, 0.75, -2.6), Vector3.ZERO, Vector3(1.0, 0.85, 1.15)],
		["wingL", _box(Vector3(3.2, 0.2, 1.8)), "panel_a", Vector3(-2.6, -0.4, 0.8), Vector3(0, 0, 0.18), Vector3.ONE],
		["wingR", _box(Vector3(3.0, 0.2, 1.6)), "panel_c", Vector3(2.5, -0.5, 1.0), Vector3(0, 0.1, -0.25), Vector3.ONE],
		["engineL", _cyl(0.55, 0.7, 1.8), "metal", Vector3(-1.1, -0.2, 3.6), Vector3(PI / 2, 0, 0), Vector3.ONE],
		["engineR", _cyl(0.55, 0.7, 1.8), "metal", Vector3(1.1, -0.2, 3.6), Vector3(PI / 2, 0, 0), Vector3.ONE],
		["engineTop", _cyl(0.4, 0.5, 1.4), "metal", Vector3(0, 1.2, 3.4), Vector3(PI / 2, 0, 0), Vector3.ONE],
		["glowL", _cyl(0.5, 0.5, 0.1), "glow", Vector3(-1.1, -0.2, 4.52), Vector3(PI / 2, 0, 0), Vector3.ONE],
		["glowR", _cyl(0.5, 0.5, 0.1), "glow", Vector3(1.1, -0.2, 4.52), Vector3(PI / 2, 0, 0), Vector3.ONE],
		["dish", _cyl(0.9, 0.1, 0.3), "panel_b", Vector3(0.8, 1.75, 1.2), Vector3(0.5, 0, 0.3), Vector3.ONE],
		["antenna", _cyl(0.04, 0.04, 1.6), "metal", Vector3(-0.6, 2.2, 0.3), Vector3(0, 0, 0.3), Vector3.ONE],
		["ball", _sphere(0.16), "glow", Vector3(-0.85, 3.0, 0.3), Vector3.ZERO, Vector3.ONE],
		["legL", _cyl(0.12, 0.12, 1.6), "metal", Vector3(-1.2, -1.9, -1.0), Vector3(0, 0, 0.25), Vector3.ONE],
		["legR", _cyl(0.12, 0.12, 1.6), "metal", Vector3(1.2, -1.9, -1.0), Vector3(0, 0, -0.25), Vector3.ONE],
		["legB", _cyl(0.12, 0.12, 1.6), "metal", Vector3(0, -1.9, 2.0), Vector3(-0.25, 0, 0), Vector3.ONE],
		["dash", _box(Vector3(1.4, 0.3, 0.45)), "metal", Vector3(0, -0.2, -3.7), Vector3(0.5, 0, 0), Vector3.ONE],
		["btn1", _sphere(0.035), "panel_a_glow", Vector3(-0.35, -0.04, -3.64), Vector3.ZERO, Vector3.ONE],
		["btn2", _sphere(0.035), "glow", Vector3(-0.18, -0.04, -3.64), Vector3.ZERO, Vector3.ONE],
		["btn3", _sphere(0.035), "panel_c_glow", Vector3(-0.01, -0.04, -3.64), Vector3.ZERO, Vector3.ONE],
		["bigred", _cyl(0.07, 0.08, 0.05), "red_glow", Vector3(0.35, -0.03, -3.62), Vector3(0.5, 0, 0), Vector3.ONE],
	]
	var n := int(ceil(clampf(fraction, 0.0, 1.0) * specs.size()))
	for i in n:
		var sp: Array = specs[i]
		var mi := MeshInstance3D.new()
		mi.name = sp[0]
		mi.mesh = sp[1]
		mi.material_override = m[sp[2]]
		mi.position = sp[3]
		mi.rotation = sp[4]
		mi.scale = sp[5]
		parent.add_child(mi)
		parts.append(mi)
	if fraction >= 1.0:
		var sign := Label3D.new()
		sign.text = "SNACK CORP\nJUNK-01"
		sign.font_size = 48
		sign.pixel_size = 0.006
		sign.outline_size = 10
		sign.modulate = Color(1, 0.55, 0.2)
		sign.position = Vector3(1.72, 0.1, -0.3)
		sign.rotation = Vector3(0, PI / 2, 0)
		parent.add_child(sign)
		parts.append(sign)
	return parts


static func default_materials() -> Dictionary:
	return {
		"hull": _mat(Color(0.92, 0.9, 0.85), 0.3),
		"panel_a": _mat(Color(1.0, 0.55, 0.15), 0.2),
		"panel_b": _mat(Color(0.35, 0.65, 0.95), 0.2),
		"panel_c": _mat(Color(0.55, 0.85, 0.35), 0.2),
		"metal": _mat(Color(0.5, 0.5, 0.55), 0.85),
		"glass": _glass(),
		"glow": _glow(Color(0.4, 0.9, 1.0)),
		"panel_a_glow": _glow(Color(1.0, 0.6, 0.2)),
		"panel_c_glow": _glow(Color(0.5, 1.0, 0.4)),
		"red_glow": _glow(Color(1.0, 0.15, 0.1)),
	}


static func ghost_materials(ok: bool) -> Dictionary:
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	g.albedo_color = Color(0.4, 0.9, 1.0, 0.18) if ok else Color(1, 0.3, 0.3, 0.2)
	var d := {}
	for k in ["hull", "panel_a", "panel_b", "panel_c", "metal", "glass", "glow", "panel_a_glow", "panel_c_glow", "red_glow"]:
		d[k] = g
	return d


static func _mat(c: Color, metallic: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metallic
	m.roughness = 0.4
	return m


static func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.5, 0.85, 1.0, 0.25)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.metallic = 0.8
	m.roughness = 0.05
	return m


static func _glow(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 3.0
	return m


static func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	return c


static func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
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
