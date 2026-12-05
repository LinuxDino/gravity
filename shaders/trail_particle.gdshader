shader_type spatial;
// Soft additive glow dot for particle trails. Billboarded, unshaded.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform float energy = 3.0;

void vertex() {
	// Particle billboard keeping the particle's scale.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
		INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
		INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
		MODEL_MATRIX[3]);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = exp(-d * d * 4.0) * (1.0 - smoothstep(0.8, 1.0, d));
	ALBEDO = COLOR.rgb * energy * a * COLOR.a;
}
