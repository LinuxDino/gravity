shader_type spatial;
// Inside of the ship cabin (drawn from the inside: cull_front), vertex-painted,
// with the porthole holes cut through so passengers can see out.
render_mode cull_front;

uniform float hull_scale = 1.45;
const vec4 HOLES[4] = vec4[4](vec4(-1.83, 0.2, -0.4, 0.19), vec4(-1.83, 0.2, 0.6, 0.19), vec4(1.83, 0.2, -0.4, 0.19), vec4(1.83, 0.2, 0.6, 0.19));

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX / hull_scale;  // back to hull units
}

void fragment() {
	for (int i = 0; i < 4; i++) {
		vec4 h = HOLES[i];
		if (sign(local_pos.x) == sign(h.x) && abs(local_pos.x) > 1.1 && length(local_pos.yz - h.yz) < h.w) {
			discard;
		}
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.7;
}
