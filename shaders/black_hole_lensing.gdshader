shader_type spatial;
// Black hole: ray-marched gravitational lensing + volumetric accretion disk.
//
// Drawn on the BACK faces of a sphere around the hole (radius =
// influence_radius), so it works with the camera outside or inside.
// Rays are bent with the Schwarzschild photon equation
//     a = -1.5 * rs * h^2 * x / r^5
// which gives the right shadow size (~2.6 rs) and photon ring (1.5 rs).
// Everything below is computed in units of the horizon radius rs.
//
// Background behind the hole comes from the screen texture (so asteroids
// and the sky get lensed); bent rays that leave the screen fall back to the
// same procedural starfield the sky uses.
//
// Occlusion is done by hand with the depth texture (depth test is off), so
// objects inside the sphere but behind the hole are correctly hidden.
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/include/starfield.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

uniform float horizon_radius = 2.0;      // world units
uniform float influence_radius = 28.0;   // world units; equals the sphere mesh radius
uniform int max_steps = 160;             // quality knob
uniform float lensing_strength = 1.0;

group_uniforms disk;
uniform float disk_inner = 3.0;          // in horizon radii (ISCO = 3 rs)
uniform float disk_outer = 9.0;          // in horizon radii
uniform float disk_thickness = 0.05;     // scale height / radius (flared disk)
uniform float disk_brightness = 2.5;
uniform float disk_opacity = 1.2;
uniform float doppler_strength = 1.0;    // 0 = no beaming, 1 = physical-ish
uniform float disk_spin = 2.0;           // angular speed of swirl pattern
uniform float feed_glow = 0.0;           // flash when something is eaten
group_uniforms;

group_uniforms ring;
uniform float ring_strength = 1.5;
uniform vec3 ring_color = vec3(1.0, 0.82, 0.6);
group_uniforms;

varying vec3 local_pos;
varying vec3 cam_local;

void vertex() {
	local_pos = VERTEX;
	// The node is kept unscaled, so the inverse is a rigid transform.
	cam_local = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

// Blackbody-ish color for a (Doppler-shifted) temperature, brightness-
// normalized: intensity is handled separately (no double counting).
vec3 disk_color(float t) {
	t = clamp(t, 0.0, 1.8);
	vec3 c = mix(vec3(1.0, 0.13, 0.02), vec3(1.0, 0.42, 0.08), smoothstep(0.2, 0.5, t));
	c = mix(c, vec3(1.0, 0.80, 0.52), smoothstep(0.5, 0.95, t));
	c = mix(c, vec3(0.72, 0.84, 1.25), smoothstep(1.05, 1.6, t));
	return c / max(max(c.r, c.g), c.b);
}

// Novikov-Thorne / Shakura-Sunyaev profile with the inner-edge factor:
// T ~ x^-3/4 (1 - x^-1/2)^1/4, x = r / r_in. Zero at the inner edge,
// peak at x ~ 1.36 (about 4.1 rs for r_in = 3 rs). Normalized to peak 1.
float disk_temperature(float rho) {
	float x = max(rho / disk_inner, 1.0001);
	return pow(x, -0.75) * pow(1.0 - inversesqrt(x), 0.25) / 0.488;
}

float disk_streaks(float rho, float a, float y) {
	vec3 q = vec3(rho * 3.0, cos(a) * rho * 0.9, sin(a) * rho * 0.9);
	q.y += y * 6.0;
	float n = value_noise(q) * 0.65 + value_noise(q * 2.7 + 11.0) * 0.35;
	return n;
}

float disk_noise(vec3 p, float rho) {
	// Flow-map style swirl: two phases cross-faded so the differential
	// rotation never shears into infinitely thin rings.
	float period = 6.0;
	float ph1 = fract(TIME / period);
	float ph2 = fract(TIME / period + 0.5);
	float phi = atan(p.z, p.x);
	float omega = disk_spin / pow(rho, 1.5);
	float n1 = disk_streaks(rho, phi - omega * ph1 * period, p.y);
	float n2 = disk_streaks(rho, phi - omega * ph2 * period, p.y);
	float n = mix(n2, n1, 1.0 - abs(1.0 - 2.0 * ph1));
	return 0.3 + 1.6 * n * n;
}

vec2 project_dir(vec3 world_dir, mat4 view, mat4 proj, out bool ok) {
	vec4 clip = proj * (view * vec4(world_dir, 0.0));
	ok = clip.w > 0.0;
	vec2 uv = clip.xy / max(clip.w, 1e-5) * 0.5 + 0.5;
	ok = ok && all(greaterThanEqual(uv, vec2(0.0))) && all(lessThanEqual(uv, vec2(1.0)));
	return uv;
}

void fragment() {
	float rs = horizon_radius;
	float R = influence_radius / rs;
	vec3 ro = cam_local / rs;
	vec3 rd = normalize(local_pos / rs - ro);

	// Distance to whatever opaque thing is already at this pixel.
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 vpos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vpos.xyz /= vpos.w;
	float scene_dist = length(vpos.xyz) / rs;

	// Ray enters the influence sphere at t0 (0 if the camera is inside).
	float b = dot(ro, rd);
	float c = dot(ro, ro) - R * R;
	float disc = max(b * b - c, 0.0);
	float t0 = max(-b - sqrt(disc), 0.0);

	vec3 color = vec3(0.0);
	float trans = 1.0;
	int outcome = 0; // 0 escaped, 1 swallowed, 2 hit opaque object
	vec3 p = ro + rd * t0;
	vec3 v = rd;
	float traveled = t0;

	if (scene_dist <= t0) {
		outcome = 2; // something sits in front of the whole effect
	} else {
		vec3 hv = cross(p, v);
		float h2 = dot(hv, hv);
		float step_scale = 8.0 / float(max_steps);
		float jitter = 0.5 + 0.5 * hash13(vec3(FRAGCOORD.xy, 7.0));

		for (int i = 0; i < max_steps; i++) {
			float r = length(p);
			if (r < 1.0) { outcome = 1; break; }
			if (r > R * 1.001 && dot(p, v) > 0.0) { outcome = 0; break; }
			if (traveled >= scene_dist) { outcome = 2; break; }
			if (trans < 0.01) { outcome = 1; break; }

			float rho = length(p.xz);
			float H = disk_thickness * rho;
			float dt = clamp(r * step_scale, 0.015, R * 0.2);
			if (rho < disk_outer * 1.1 && rho > disk_inner * 0.7) {
				dt = min(dt, max(abs(p.y) - 2.5 * H, H * 0.5 * step_scale / 0.05));
			}
			if (i == 0) { dt *= jitter; }

			// Bend (leapfrog; v is NOT renormalized, that's what makes the
			// photon equation exact). Fade the pull to zero at the sphere
			// edge so there is no seam.
			vec3 ph = p + v * dt * 0.5;
			float rh = length(ph);
			float fade = 1.0 - smoothstep(R * 0.7, R, rh);
			vec3 acc = -1.5 * h2 * ph / pow(rh, 5.0) * fade * lensing_strength;
			v += acc * dt;
			p = ph + v * dt * 0.5;
			float ds = min(length(v), 1.5) * dt; // ~path length (v grows near the horizon)
			traveled += ds;
			vec3 vn = normalize(v);


			// Accretion disk (thick, flared, volumetric).
			rho = length(p.xz);
			H = disk_thickness * rho;
			if (rho > disk_inner * 0.8 && rho < disk_outer * 1.05 && abs(p.y) < 3.0 * H) {
				float y = p.y / H;
				float dens = exp(-y * y)
					* smoothstep(disk_inner * 0.98, disk_inner * 1.05, rho)
					* (1.0 - smoothstep(disk_outer * 0.55, disk_outer, rho));
				dens *= disk_noise(p, rho);
				// Doppler beaming + gravitational redshift.
				vec3 vel = normalize(vec3(-p.z, 0.0, p.x));
				float beta = clamp(sqrt(0.5 / max(rho - 1.0, 0.1)), 0.0, 0.75) * doppler_strength;
				float cos_t = dot(vel, -vn);
				float gamma = inversesqrt(1.0 - beta * beta);
				float dop = 1.0 / (gamma * (1.0 - beta * cos_t));
				float g = dop * sqrt(max(1.0 - 1.0 / rho, 0.01));
				float temp = disk_temperature(rho);
				// Bolometric beaming g^4; emitted intensity rises steeply with T.
				vec3 e = disk_color(temp * g) * pow(g, 4.0) * pow(temp, 2.5) * disk_brightness * 1.6 * (1.0 + feed_glow);
				color += trans * e * dens * ds;
				trans *= exp(-dens * ds * disk_opacity);
			}
		}
	}

	// Photon ring: rays whose impact parameter is close to the critical
	// b_c = 3*sqrt(3)/2 rs ~ 2.598 rs orbit the photon sphere and pile up light.
	if (outcome != 2 || traveled > t0 + 1.0) {
		float bimp = length(cross(ro, rd));
		float ring = exp(-pow((bimp - 2.598) / 0.035, 2.0)) + 0.25 * exp(-pow((bimp - 2.598) / 0.15, 2.0));
		color += trans * ring_color * ring_strength * ring * lensing_strength;
	}

	vec3 bg = vec3(0.0);
	if (outcome == 0) {
		vec3 wdir = normalize(mat3(MODEL_MATRIX) * v);
		bool ok;
		vec2 uv = project_dir(wdir, VIEW_MATRIX, PROJECTION_MATRIX, ok);
		vec3 sky = starfield(wdir);
		if (ok) {
			// Only things BEHIND the hole may be lensed; stuff in front of it
			// is already drawn where it is. Otherwise use the sky.
			float d = textureLod(depth_tex, uv, 0.0).r;
			vec4 sv = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, d, 1.0);
			sv.xyz /= sv.w;
			float hole_z = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).z;
			float behind = 1.0 - smoothstep(hole_z - rs * 2.0, hole_z + rs * 2.0, sv.z);
			// Blend to the procedural sky near the screen edge to hide the switch.
			vec2 e = min(uv, 1.0 - uv);
			float w = smoothstep(0.0, 0.03, min(e.x, e.y)) * behind;
			bg = mix(sky, textureLod(screen_tex, uv, 0.0).rgb, w);
		} else {
			bg = sky;
		}
	} else if (outcome == 2) {
		vec3 wpos = (MODEL_MATRIX * vec4(p * rs, 1.0)).xyz;
		vec4 clip = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(wpos, 1.0));
		vec2 uv = clip.xy / max(clip.w, 1e-5) * 0.5 + 0.5;
		bg = textureLod(screen_tex, clamp(uv, vec2(0.0), vec2(1.0)), 0.0).rgb;
	}

	ALBEDO = color + trans * bg;
	ALPHA = 1.0;
}
