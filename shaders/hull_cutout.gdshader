shader_type spatial;
// Ship hull (vertex-painted) with the cockpit opening cut out under the canopy
// bubble, so the pilot sits *in* the ship and you can see inside from outside.
render_mode cull_back;

uniform vec3 cut_center = vec3(0.0, 0.45, -2.75);
uniform vec2 cut_radii = vec2(1.1, 1.42);   // x, z (hull units)
uniform float cut_min_y = 0.22;              // keep everything below the sill
// Passenger portholes (x, y, z, radius in hull units); the cabin cuts the same holes.
const vec4 HOLES[4] = vec4[4](vec4(-1.83, 0.2, -0.4, 0.19), vec4(-1.83, 0.2, 0.6, 0.19), vec4(1.83, 0.2, -0.4, 0.19), vec4(1.83, 0.2, 0.6, 0.19));

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec2 d = (local_pos.xz - cut_center.xz) / cut_radii;
	if (local_pos.y > cut_min_y && dot(d, d) < 1.0) {
		discard;
	}
	for (int i = 0; i < 4; i++) {
		vec4 h = HOLES[i];
		if (sign(local_pos.x) == sign(h.x) && abs(local_pos.x) > 1.2 && length(local_pos.yz - h.yz) < h.w) {
			discard;
		}
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.42;
	METALLIC = 0.05;
	RIM = 0.35;
	RIM_TINT = 0.6;
}
