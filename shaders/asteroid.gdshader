shader_type spatial;
// Procedural rocky asteroid: a low-poly sphere displaced by 3D noise,
// flat-shaded. Each instance gets its own seed. Heats up (glows) near the hole.
render_mode cull_back;

#include "res://shaders/include/noise.gdshaderinc"

instance uniform float seed = 0.0;
instance uniform float heat : hint_range(0.0, 1.0) = 0.0;
uniform vec3 rock_color : source_color = vec3(0.42, 0.38, 0.35);
uniform vec3 rock_color_b : source_color = vec3(0.25, 0.22, 0.24);
uniform float bumpiness = 0.35;

varying vec3 obj_pos;

void vertex() {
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
	ALBEDO = mix(rock_color_b, rock_color, n);
	ROUGHNESS = 0.9;
	// Hot side glows orange as it nears the hole.
	vec3 hot = vec3(1.0, 0.35, 0.08) * (heat * heat) * 4.0 * (0.5 + n);
	EMISSION = hot;
}
