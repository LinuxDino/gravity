shader_type spatial;
// Procedural rocky asteroid: a low-poly sphere displaced by 3D noise,
// flat-shaded. Each instance gets its own seed. Heats up (glows) near the hole.
render_mode cull_back;
// Decorative belt rocks: seed comes from INSTANCE_CUSTOM (MultiMesh), no heat.

#include "res://shaders/include/noise.gdshaderinc"

varying float seed;
const float heat = 0.0;
uniform vec3 rock_color : source_color = vec3(0.42, 0.38, 0.35);
uniform vec3 rock_color_b : source_color = vec3(0.25, 0.22, 0.24);
uniform float bumpiness = 0.35;
// Layer identity: veins (mantle/core) or specks (crust), optionally glowing.
uniform vec3 vein_color : source_color = vec3(0.9, 0.85, 0.8);
uniform float vein_amount : hint_range(0.0, 1.0) = 0.0;
uniform float vein_glow = 0.0;
uniform float speck_amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 obj_pos;

void vertex() {
	seed = INSTANCE_CUSTOM.x * 97.0;
	vec3 dir = normalize(VERTEX);
	vec3 sp = dir * 1.6 + vec3(seed * 13.1, seed * 7.7, seed * 3.3);
	float n = fbm3(sp) - 0.5;
	float big = value_noise(dir * 0.9 + seed * 5.0) - 0.5;
	VERTEX = dir * (1.0 + n * bumpiness * 2.0 + big * 0.5);
	obj_pos = VERTEX;
}

void fragment() {
	// Flat normals from screen-space derivatives (faceted look).
	NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	float n = fbm3(obj_pos * 3.0 + seed * 4.0);
	vec3 base = mix(rock_color_b, rock_color, n);
	// Cavities darker, ridges lighter (cheap curvature from the noise field).
	base *= 0.8 + 0.4 * smoothstep(0.3, 0.75, n);
	// Thin veins: ridged noise.
	float ridge = 1.0 - abs(fbm3(obj_pos * 3.2 + seed * 9.0) * 2.0 - 1.0);
	float vein = smoothstep(0.94, 0.985, ridge) * vein_amount;
	// Specks: light flecks.
	float speck = smoothstep(0.6, 0.66, fbm3(obj_pos * 9.0 + seed)) * speck_amount;
	base = mix(base, vein_color, max(vein, speck * 0.7));
	// Soft rim so loose rocks pop off the ground.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = base + rim * 0.12;
	ROUGHNESS = mix(0.9, 0.4, vein);
	// Hot side glows orange as it nears the hole.
	vec3 hot = vec3(1.0, 0.35, 0.08) * (heat * heat) * 4.0 * (0.5 + n);
	EMISSION = hot + vein_color * vein * vein_glow;
}
