shader_type spatial;
// Cockpit bubble: tinted glass with a bright fresnel edge. Only the part above
// the sill is drawn, so it doesn't show up as a bubble inside the cabin.
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;

uniform float sill_y = -0.15;   // sphere-local (unit sphere, scaled by the node)
uniform vec4 tint : source_color = vec4(0.5, 0.85, 1.0, 0.16);

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	if (local_pos.y < sill_y) {
		discard;
	}
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = tint.rgb;
	ALPHA = clamp(tint.a + fres * 0.55, 0.0, 0.85);
	METALLIC = 0.6;
	ROUGHNESS = 0.04;
	EMISSION = tint.rgb * fres * 0.25;
}
