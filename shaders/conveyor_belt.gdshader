shader_type spatial;
// Conveyor belt surface: dark rubber with scrolling cream chevrons pointing the
// way the belt moves (local -Z).
render_mode cull_back;

uniform float speed = 3.0;
instance uniform float belt_len = 4.0;

varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float along = lp.z + TIME * speed;
	float chev = fract(along / 0.7 + abs(lp.x) * 0.9);
	float stripe = smoothstep(0.0, 0.06, chev) * (1.0 - smoothstep(0.22, 0.28, chev));
	float edge = smoothstep(0.38, 0.45, abs(lp.x));
	vec3 rubber = vec3(0.09, 0.085, 0.11);
	vec3 col = mix(rubber, vec3(0.93, 0.9, 0.84), stripe * (1.0 - edge) * 0.85);
	col = mix(col, vec3(1.0, 0.48, 0.1), edge * 0.6);
	ALBEDO = col;
	ROUGHNESS = 0.8;
}
