shader_type spatial;
// Planet layers: 0 crust (dusty rock), 1 mantle (warm rock, glowing veins),
// 2 deep core (dark crystal, teal glow), 3 exotic core (the indestructible
// heart). Vertex COLOR.rgb = per-tile shade, COLOR.a = 1 on top faces.
#include "res://shaders/include/noise.gdshaderinc"

uniform int layer = 0;

varying vec3 obj_pos;

void vertex() {
	obj_pos = VERTEX;
}

void fragment() {
	vec3 p = obj_pos * 0.08;
	float detail = fbm3(p * 4.0);
	float big = fbm3(p * 0.7);
	vec3 col;
	vec3 emit = vec3(0.0);
	float rough = 0.95;
	if (layer == 0) {
		float maria = smoothstep(0.45, 0.6, big);
		col = mix(vec3(0.62, 0.52, 0.58), vec3(0.30, 0.26, 0.34), maria);
		float speck = smoothstep(0.78, 0.85, value_noise(p * 25.0));
		col = mix(col, vec3(0.85, 0.72, 0.62), speck * 0.4 * COLOR.a);
	} else if (layer == 1) {
		col = mix(vec3(0.45, 0.20, 0.14), vec3(0.65, 0.35, 0.18), big);
		float vein = 1.0 - smoothstep(0.0, 0.06, abs(fbm3(p * 3.0) - 0.5));
		emit = vec3(1.0, 0.35, 0.08) * vein * 1.6;
	} else if (layer == 2) {
		col = mix(vec3(0.10, 0.14, 0.20), vec3(0.18, 0.28, 0.34), big);
		float crystal = smoothstep(0.62, 0.7, value_noise(p * 12.0));
		emit = vec3(0.2, 0.9, 1.0) * crystal * 2.0;
		rough = 0.4;
	} else {
		col = vec3(0.35, 0.1, 0.5);
		emit = vec3(0.7, 0.2, 1.0) * (0.6 + 0.8 * detail);
		rough = 0.2;
	}
	col *= (0.8 + 0.4 * detail) * COLOR.rgb;
	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = rough;
}
