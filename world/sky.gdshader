shader_type sky;
// The forest sky: a gradient, a soft sun, and still clouds.
// Never animated, on purpose: a sky that does not change is drawn into the lighting
// once, which keeps the browser build fast. Colours and amounts are set from
// world/atmosphere.gd; the defaults below are only used if nothing sets them.

uniform vec3 top_color : source_color = vec3(0.24, 0.46, 0.78);      // straight up
uniform vec3 horizon_color : source_color = vec3(0.80, 0.86, 0.84);  // where sky meets land; fog uses this too
uniform vec3 ground_color : source_color = vec3(0.30, 0.36, 0.30);   // below the horizon (mostly hidden)
uniform vec3 cloud_color : source_color = vec3(1.0, 0.98, 0.95);     // sunlit tops
uniform vec3 cloud_shade : source_color = vec3(0.62, 0.68, 0.78);    // undersides
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.48;   // more = more sky covered
uniform float cloud_softness : hint_range(0.01, 0.5) = 0.22; // edge blur
uniform float cloud_scale = 1.6;          // smaller = bigger clouds
uniform float sun_glow : hint_range(0.0, 2.0) = 0.55;      // haze around the sun
uniform float sun_disk : hint_range(0.0, 8.0) = 3.0;       // brightness of the disk itself

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.1, 9.7);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = dir.y;

	// Gradient: horizon band widens near the ground, deep colour overhead.
	float h = clamp(up, 0.0, 1.0);
	vec3 col = mix(horizon_color, top_color, pow(h, 0.55));
	if (up < 0.0) {
		col = mix(horizon_color, ground_color, clamp(-up * 4.0, 0.0, 1.0));
	}

	// Sun: a wide warm haze and a small disk.
	if (LIGHT0_ENABLED) {
		float s = max(dot(dir, LIGHT0_DIRECTION), 0.0);
		vec3 warm = LIGHT0_COLOR;
		col += warm * sun_glow * (pow(s, 8.0) * 0.5 + pow(s, 64.0) * 0.6);
		col += warm * sun_disk * smoothstep(0.9993, 0.9997, s);
	}

	// Clouds on a flat layer overhead, fading out toward the horizon.
	if (up > 0.0 && !AT_CUBEMAP_PASS) {
		vec2 uv = dir.xz / (up + 0.12) * cloud_scale;
		float n = fbm(uv);
		float edge = 1.0 - cloud_cover;
		float c = smoothstep(edge - cloud_softness, edge + cloud_softness, n);
		c *= smoothstep(0.02, 0.25, up);
		// Thick middles go grey-blue like undersides; thin edges stay bright.
		float thick = smoothstep(edge, edge + 0.35, fbm(uv + vec2(0.06, 0.04)));
		vec3 cc = mix(cloud_color, cloud_shade, thick * 0.6);
		col = mix(col, cc, c * 0.92);
	}

	COLOR = col;
}
