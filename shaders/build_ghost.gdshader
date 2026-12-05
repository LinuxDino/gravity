shader_type spatial;
// Build preview hologram: faint fill, bright fresnel rim, scanlines.
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform vec3 tint : source_color = vec3(0.37, 0.89, 0.48);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float scan = 0.5 + 0.5 * sin(world_pos.y * 18.0 - TIME * 4.0);
	ALBEDO = tint * (0.05 + rim * 0.9 + scan * 0.04);
}
