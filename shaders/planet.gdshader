shader_type spatial;
// Stylized rocky planet surface: dusty plains, darker maria, bright crater rims.
#include "res://shaders/include/noise.gdshaderinc"

uniform vec3 dust : source_color = vec3(0.62, 0.52, 0.58);
uniform vec3 rock : source_color = vec3(0.30, 0.26, 0.34);
uniform vec3 highlight : source_color = vec3(0.85, 0.72, 0.62);
uniform float scale = 0.08;

varying vec3 obj_pos;

void vertex() {
	obj_pos = VERTEX;
}

void fragment() {
	vec3 p = obj_pos * scale;
	float maria = smoothstep(0.45, 0.6, fbm3(p * 0.6));
	float detail = fbm3(p * 4.0);
	float speck = smoothstep(0.78, 0.85, value_noise(p * 25.0));
	vec3 col = mix(dust, rock, maria);
	col *= 0.8 + 0.4 * detail;
	col = mix(col, highlight, speck * 0.4);
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
