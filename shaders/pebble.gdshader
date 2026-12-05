shader_type spatial;
// Scattered surface rocks (MultiMesh). Each instance gets its own lumpy
// shape from INSTANCE_ID. Same palette as the crust.
#include "res://shaders/include/noise.gdshaderinc"

varying vec3 obj;
varying float inst;

void vertex() {
	inst = float(INSTANCE_ID) * 1.618;
	vec3 dir = normalize(VERTEX);
	float n = fbm3(dir * 1.8 + vec3(inst * 3.1, inst * 1.7, inst * 2.3)) - 0.5;
	VERTEX = dir * (1.0 + n * 0.7) * vec3(1.0, 0.7, 1.0);
	obj = VERTEX;
}

void fragment() {
	NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	float n = fbm3(obj * 3.0 + inst);
	ALBEDO = mix(vec3(0.17, 0.14, 0.2), vec3(0.36, 0.31, 0.38), n);
	ROUGHNESS = 0.9;
}
