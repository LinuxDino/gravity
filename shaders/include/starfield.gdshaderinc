// Procedural starfield as a function of view direction.
// Used by the sky shader AND by the lensing shader (for bent rays that
// leave the screen), so both always agree.
#include "res://shaders/include/noise.gdshaderinc"

vec3 star_layer(vec3 dir, float scale, float density, float size, float bright) {
	vec3 p = dir * scale;
	vec3 cell = floor(p);
	vec3 f = fract(p);
	vec3 col = vec3(0.0);
	float h = hash13(cell + 17.0);
	if (h < density) {
		vec3 pos = 0.2 + 0.6 * hash33(cell);
		float d = length(f - pos);
		float b = bright * (0.3 + 0.7 * hash13(cell + 3.7));
		// temperature tint: blue-white to orange
		float t = hash13(cell + 9.1);
		vec3 tint = mix(vec3(1.0, 0.75, 0.55), vec3(0.7, 0.85, 1.2), t);
		col = tint * b * smoothstep(size, 0.0, d);
	}
	return col;
}

vec3 starfield(vec3 dir) {
	dir = normalize(dir);
	vec3 col = vec3(0.0);
	col += star_layer(dir, 60.0, 0.35, 0.12, 1.2);
	col += star_layer(dir, 140.0, 0.45, 0.10, 0.7);
	col += star_layer(dir, 300.0, 0.55, 0.09, 0.45);
	col += star_layer(dir, 25.0, 0.08, 0.06, 6.0); // a few bright ones

	// Galactic band along a tilted great circle.
	vec3 band_n = normalize(vec3(0.25, 1.0, 0.35));
	float band = exp(-pow(dot(dir, band_n) * 3.2, 2.0));
	float dust = fbm3(dir * 4.0);
	col += vec3(0.30, 0.26, 0.40) * band * (0.08 + 0.12 * dust);
	col += star_layer(dir, 420.0, 0.9 * band, 0.12, 0.6 * band);

	// Soft nebula clouds.
	float neb = fbm3(dir * 2.2 + vec3(4.0));
	neb = smoothstep(0.45, 0.85, neb);
	vec3 neb_col = mix(vec3(0.10, 0.04, 0.18), vec3(0.02, 0.10, 0.16), fbm3(dir * 1.3));
	col += neb_col * neb * 0.6;
	return col;
}
