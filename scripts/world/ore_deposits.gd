class_name OreDeposits
extends RefCounted
## Mineral deposits inside the planet: blobs of copper and gold ore.
## Generated once from a fixed seed, so every peer has the same list. The same
## list feeds the planet shader (what you see) and the host's dig code (what you
## get), so visible ore always pays out.
## Positions are planet-local (the planet sits at its own origin).

## Ore types, in shader order (index is encoded into the uniform array).
const ORES: Array[String] = ["copper", "gold"]
const MAX := 48  ## must match `deposits[]` in planet_layer.gdshader

## [ore, count, min radius (from center), max radius, min size, max size, share that breaks the surface]
const SPEC: Array = [
	["copper", 34, 47.0, 61.0, 2.4, 4.6, 0.45],
	["gold", 14, 38.0, 53.0, 1.6, 3.0, 0.2],
]

var list: Array[Dictionary] = []  ## {pos: Vector3, r: float, ore: String}


static func generate(surface_radius: float, foundation_dir: Vector3, seed_value: int = 4711) -> OreDeposits:
	var d := OreDeposits.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var axis := foundation_dir.normalized()
	for spec: Array in SPEC:
		var placed := 0
		var tries := 0
		while placed < int(spec[1]) and tries < 400:
			tries += 1
			var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			# Keep the base (Snack Corp foundation) clear.
			if dir.dot(axis) > 0.93:
				continue
			var size := rng.randf_range(spec[4], spec[5])
			var depth: float
			if rng.randf() < float(spec[6]):
				depth = surface_radius - size * 0.45  # pokes out: an outcrop you can spot
			else:
				depth = rng.randf_range(spec[2], minf(spec[3], surface_radius - size - 0.5))
			var pos := dir * depth
			var clash := false
			for other in d.list:
				if (other["pos"] as Vector3).distance_to(pos) < float(other["r"]) + size + 1.5:
					clash = true
					break
			if clash:
				continue
			d.list.append({"pos": pos, "r": size, "ore": String(spec[0])})
			placed += 1
	return d


## Ore at a planet-local point ("" = plain rock). Slightly generous so the
## nugget-speckled rim of a deposit also counts.
func ore_at(local_pos: Vector3) -> String:
	for dep in list:
		if local_pos.distance_to(dep["pos"]) < float(dep["r"]) * 1.2:
			return dep["ore"]
	return ""


## Shader uniform: xyz = center, w = radius + 100 * ore index.
func shader_array() -> PackedVector4Array:
	var arr := PackedVector4Array()
	arr.resize(MAX)
	for i in mini(list.size(), MAX):
		var dep: Dictionary = list[i]
		var p: Vector3 = dep["pos"]
		arr[i] = Vector4(p.x, p.y, p.z, float(dep["r"]) + 100.0 * ORES.find(String(dep["ore"])))
	return arr
