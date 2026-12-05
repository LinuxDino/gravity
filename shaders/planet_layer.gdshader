shader_type spatial;
// Voxel planet surface. Everything is driven by depth (distance from the
// planet center), so digging reveals strata: dusty crust -> warm mantle with
// magma veins -> dark crystal deep core -> purple exotic core.
#include "res://shaders/include/noise.gdshaderinc"

uniform int force_layer = -1;      // >=0 forces one look (used by the core sphere)
uniform vec3 planet_center = vec3(0.0);
uniform float r_surface = 60.0;
uniform float r_mantle = 54.0;
uniform float r_deep = 45.0;
uniform float r_core = 36.0;
// Ore deposits (OreDeposits.shader_array): xyz center (planet-local), w = radius + 100 * ore.
// Ore 0 = copper, 1 = gold.
uniform vec4 deposits[48];
uniform int deposit_count = 0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float tri_noise(vec3 p, vec3 n, float scale) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return value_noise(p.yzx * scale) * w.x + value_noise(p.zxy * scale) * w.y + value_noise(p * scale) * w.z;
}

void fragment() {
	vec3 rel = wpos - planet_center;
	float r = length(rel);
	vec3 radial = rel / max(r, 0.001);
	float upness = dot(wnrm, radial);              // 1 = facing up (open sky)
	float n1 = fbm3(wpos * 0.08);
	float n2 = tri_noise(wpos, wnrm, 0.9);
	float n3 = tri_noise(wpos, wnrm, 3.5);
	int layer = force_layer;
	if (layer < 0) {
		float rr = r + (n1 - 0.5) * 1.5;           // wobbly layer boundaries
		layer = rr > r_mantle ? 0 : (rr > r_deep ? 1 : (rr > r_core ? 2 : 3));
	}
	// Strata bands on cut walls.
	float band = 0.5 + 0.5 * sin(r * 2.3 + n1 * 6.0);
	vec3 col;
	vec3 emit = vec3(0.0);
	float rough = 0.92;
	float metal = 0.0;
	if (layer == 0) {
		vec3 dust = vec3(0.44, 0.40, 0.45);
		vec3 rock = vec3(0.30, 0.26, 0.33);
		vec3 dark = vec3(0.15, 0.12, 0.19);
		col = mix(rock, dark, smoothstep(0.35, 0.75, n1));
		col = mix(col, col * 0.82, band * (1.0 - upness));
		// Regolith dust settles on upward faces near the original surface.
		float dusty = smoothstep(0.55, 0.95, upness) * smoothstep(r_surface - 4.0, r_surface - 0.5, r);
		col = mix(col, dust * (0.8 + 0.35 * n3), dusty);
		// Pebbles + small-scale grit.
		col *= 0.7 + 0.45 * n2;
		col = mix(col, col * 0.55, smoothstep(0.7, 0.85, value_noise(wpos * 2.2)));
	} else if (layer == 1) {
		col = mix(vec3(0.46, 0.20, 0.13), vec3(0.70, 0.38, 0.18), n2);
		col = mix(col, col * 0.7, band);
		float vein = 1.0 - smoothstep(0.0, 0.05, abs(fbm3(wpos * 0.25) - 0.5));
		emit = vec3(1.0, 0.36, 0.07) * vein * 2.2;
		col = mix(col, vec3(0.15, 0.05, 0.03), vein * 0.6);
	} else if (layer == 2) {
		col = mix(vec3(0.07, 0.10, 0.15), vec3(0.16, 0.24, 0.30), n2);
		col = mix(col, col * 0.75, band);
		float crystal = smoothstep(0.66, 0.74, tri_noise(wpos, wnrm, 1.6));
		col = mix(col, vec3(0.3, 0.85, 1.0), crystal * 0.6);
		emit = vec3(0.15, 0.8, 1.0) * crystal * 2.5;
		rough = mix(0.6, 0.15, crystal);
		metal = crystal * 0.4;
	} else {
		col = vec3(0.30, 0.08, 0.46);
		float swirl = fbm3(wpos * 0.15 + vec3(TIME * 0.05));
		emit = vec3(0.7, 0.2, 1.0) * (0.5 + 1.2 * swirl);
		rough = 0.2;
		metal = 0.3;
	}
	// Ore deposits: copper (green patina + copper nuggets), gold (pale quartz + glinting nuggets).
	if (force_layer < 0) {
		float wob = value_noise(wpos * 1.3) - 0.5;
		for (int i = 0; i < deposit_count; i++) {
			vec4 d = deposits[i];
			float ore = floor(d.w / 100.0);
			float rad = d.w - ore * 100.0;
			float dist = length(rel - d.xyz) + wob * rad * 0.35;
			float inside = 1.0 - smoothstep(rad * 1.0, rad * 1.25, dist);
			if (inside <= 0.0) {
				continue;
			}
			float nug = smoothstep(0.58, 0.66, tri_noise(wpos, wnrm, 1.8));
			if (ore < 0.5) {
				vec3 matrix_col = mix(vec3(0.16, 0.42, 0.38), vec3(0.28, 0.6, 0.5), n3);
				vec3 ore_col = mix(matrix_col, vec3(0.86, 0.46, 0.22), nug);
				col = mix(col, ore_col, inside);
				metal = mix(metal, 0.85, nug * inside);
				rough = mix(rough, 0.3, nug * inside);
				emit += vec3(0.9, 0.45, 0.15) * nug * inside * 0.25;
			} else {
				vec3 matrix_col = mix(vec3(0.62, 0.6, 0.56), vec3(0.82, 0.8, 0.74), n3);
				vec3 ore_col = mix(matrix_col, vec3(1.0, 0.78, 0.25), nug);
				col = mix(col, ore_col, inside);
				metal = mix(metal, 1.0, nug * inside);
				rough = mix(rough, 0.18, nug * inside);
				float glint = step(0.97, value_noise(wpos * 9.0)) * (0.5 + 0.5 * sin(TIME * 3.0 + wpos.x * 7.0));
				emit += vec3(1.0, 0.8, 0.3) * (nug * 0.35 + glint * 2.0) * inside;
			}
		}
	}
	// Micro-relief: bend the normal with small-scale noise (cheap bumps/grit).
	float e = 0.15;
	float h0 = value_noise(wpos * 1.7) + 0.5 * value_noise(wpos * 4.3);
	vec3 grad = vec3(
		value_noise((wpos + vec3(e, 0, 0)) * 1.7) + 0.5 * value_noise((wpos + vec3(e, 0, 0)) * 4.3) - h0,
		value_noise((wpos + vec3(0, e, 0)) * 1.7) + 0.5 * value_noise((wpos + vec3(0, e, 0)) * 4.3) - h0,
		value_noise((wpos + vec3(0, 0, e)) * 1.7) + 0.5 * value_noise((wpos + vec3(0, 0, e)) * 4.3) - h0) / e;
	grad -= wnrm * dot(grad, wnrm);
	vec3 bumped = normalize(wnrm - grad * 0.22);
	NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = rough;
	METALLIC = metal;
}
