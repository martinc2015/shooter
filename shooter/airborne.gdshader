shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// Direction towards the district's existing sun (no additional lights).
uniform vec3 daylight = vec3(-0.253, 0.574, -0.779);
varying flat float opacity;
varying flat float is_leaf;
varying flat vec3 pigment;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	vec3 eye = CAMERA_POSITION_WORLD;
	is_leaf = step(0.78, seed.w);
	float age = fract(TIME * mix(0.055, 0.105, seed.w) + seed.z);
	float flutter = TIME * mix(1.7, 2.9, seed.z) + seed.w * 6.2831853;
	// A slow prevailing wind with independent, bounded eddies. The field
	// remains world-anchored and recycles only beyond its radial fade.
	float gust = TIME * 0.36 + seed.z * 6.2831853;
	vec2 eddy = vec2(sin(gust + seed.y * 4.0), cos(gust * 0.83 + seed.x * 4.0));
	vec2 wind = vec2(0.24, 0.11) * TIME + eddy * mix(0.38, 0.68, is_leaf);
	wind += vec2(sin(flutter), cos(flutter * 0.73)) * mix(0.08, 0.27, is_leaf);
	// Same particle budget, concentrated in a slightly closer 24 m tile.
	// Radial and near fades keep the wrap and any large near sprite invisible.
	vec2 offset = mod(seed.xy * 24.0 + wind - eye.xz + 12.0, 24.0) - 12.0;
	// Motes drift at a nearly constant height. Leaves settle through the
	// breeze rather than travelling down in synchrony with the dust.
	float dust_height = mix(0.63, 2.94, fract(seed.x * 4.0 + seed.y))
		+ 0.20 * sin(gust + seed.y * 6.0);
	float leaf_height = 0.34 + (2.12 + 0.40 * seed.x) * (1.0 - age)
		+ 0.11 * sin(flutter);
	vec3 center = vec3(eye.x + offset.x, mix(dust_height, leaf_height, is_leaf), eye.z + offset.y);
	float distance_to_eye = length(center - eye);
	float envelope = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.81, 1.0, age));
	float range_fade = smoothstep(1.1, 2.4, distance_to_eye)
		* (1.0 - smoothstep(8.2, 11.5, length(offset)));
	float sunward = max(0.0, dot(normalize(center - eye + vec3(0.0, 0.001, 0.0)), daylight));
	if (is_leaf > 0.5) {
		// Real three-dimensional flutter: at grazing angles the leaf shows
		// its narrow edge; the billboards no longer all face the camera.
		float heading = seed.y * 6.2831853 + 0.41 * sin(gust);
		vec3 across = vec3(cos(heading), 0.0, sin(heading));
		vec3 along = vec3(-across.z, 0.0, across.x);
		float tilt = 1.12 * sin(flutter * 0.62 + seed.x * 6.2831853);
		vec3 stem = along * cos(tilt) + vec3(0.0, sin(tilt), 0.0);
		float roll = flutter * 0.46 + 0.65 * sin(flutter * 0.82);
		vec3 blade = across * cos(roll) + cross(stem, across) * sin(roll);
		float size = mix(0.11, 0.175, seed.z);
		VERTEX = center + blade * VERTEX.x * size * 0.78 + stem * VERTEX.y * size;
		float face_light = abs(dot(cross(blade, stem), daylight));
		vec3 young = mix(vec3(0.28, 0.34, 0.13), vec3(0.43, 0.38, 0.18), seed.x);
		vec3 dry = mix(vec3(0.61, 0.43, 0.18), vec3(0.46, 0.28, 0.12), seed.y);
		pigment = mix(young, dry, smoothstep(0.28, 0.82, seed.z))
			* (0.68 + 0.40 * face_light);
		opacity = envelope * range_fade * 0.88;
	} else {
		// Tiny soft airborne motes catch warm daylight at varying angles.
		// Keep the halo dim and avoid screen-sized sprites near the camera.
		float size = mix(0.033, 0.067, seed.z);
		VERTEX = center + INV_VIEW_MATRIX[0].xyz * VERTEX.x * size
			+ INV_VIEW_MATRIX[1].xyz * VERTEX.y * size;
		pigment = mix(vec3(0.62, 0.66, 0.69), vec3(0.86, 0.78, 0.64), 0.26 + 0.64 * sunward);
		opacity = envelope * range_fade * mix(0.38, 0.58, sunward);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	if (is_leaf > 0.5) {
		// Pointed silhouette with a bent midrib and restrained side veins.
		float spine = p.x + 0.14 * (p.y * p.y - 0.35);
		float taper = max(0.0, 1.0 - abs(p.y));
		float width = 0.72 * sqrt(taper) * (0.72 + 0.28 * taper);
		float margin = width - abs(spine);
		float aa = max(0.018, fwidth(margin));
		float blade = smoothstep(-aa, aa, margin) * (1.0 - smoothstep(0.92, 1.0, abs(p.y)));
		float vein = 1.0 - smoothstep(0.023, 0.085 + aa, abs(spine));
		float filaments = 1.0 - smoothstep(0.08, 0.23 + aa, abs(sin((p.y - abs(spine) * 0.77) * 15.0)));
		float detail_fade = 1.0 - smoothstep(0.075, 0.20, aa);
		ALPHA = opacity * blade;
		ALBEDO = pigment * (0.90 + 0.20 * smoothstep(-0.65, 0.6, spine)
			+ (0.11 * vein + 0.055 * filaments) * detail_fade);
	} else {
		float core = max(0.0, 1.0 - dot(p, p));
		ALPHA = opacity * core * core;
		ALBEDO = pigment * (0.84 + 0.16 * core);
	}
}
