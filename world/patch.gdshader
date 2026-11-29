shader_type spatial;
// A patch an element leaves on the ground (world/zone.gd), drawn on a flat square as a
// blob with a soft, wandering edge and a look of its own (`look`, set from the zone's
// KINDS row through Zone.LOOKS):
//   0 water    soaked, a darker tide line at its edge, slow ripples and a moving sheen
//   1 rain     water, with raindrops ringing all over it
//   2 charged  water, with pale arcs flickering across it (storm pool)
//   3 ice      pale, cracked into plates, a bright rim and glints
//   4 fire     flames: hot bands rolling across a dark red bed
//   5 magma    a dark crust broken into plates, the cracks glowing and pulsing
//   6 mist     soft wisps drifting, no hard body at all (steam, blizzard)
//   7 mud      dark wet earth, a dull sheen, bubbles slowly popping
// `tint` is the patch's colour; its alpha is how solid it is, and zone.gd fades it out at
// the end. Drawn a little toward the camera (`lift`) so the ground never hides it.
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.2, 0.45, 0.95, 0.5);
uniform int look = 0;
uniform float seed = 0.0;
uniform float lift = 0.12;   // metres toward the camera

// Tunable:
const float EDGE = 0.86;        // where the edge sits, as a share of the square's half width (wanders round it)
const float EDGE_WANDER = 0.12; // how far the edge wanders in and out
const float EDGE_SOFT = 0.16;   // how soft the edge is (mist is softer still)
const float BAND = 0.2;         // how wide the darker (or brighter) band inside the edge is
const float RIPPLE_SPEED = 2.2; // water's rings, outward
const float FLAME_SPEED = 1.6;  // fire's bands rolling across
const float MAGMA_PULSE = 1.8;  // how fast magma's cracks pulse
const float MIST_DRIFT = 0.25;  // how fast the wisps drift
const float WARP = 0.35;        // how much ice's and magma's plates are bent out of a regular pattern

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// The distances to the nearest and second nearest cell centre: their gap is small on a crack.
vec2 cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash(i + g + seed), hash(i + g + seed + 17.0));
			float d = length(g + o - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return vec2(d1, d2);
}
// Rings spreading in a grid of cells, each starting at its own time (raindrops, mud bubbles).
float rings(vec2 p, float rate, float t) {
	vec2 c = floor(p);
	vec2 f = fract(p) - 0.5;
	float phase = fract(t * rate + hash(c + seed));
	float ring = abs(length(f) - phase * 0.45);
	return smoothstep(0.05, 0.0, ring) * (1.0 - phase) * step(0.35, hash(c + seed + 3.0));
}

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view.z += lift;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float a = atan(p.y, p.x);
	float t = TIME;
	float edge = EDGE - EDGE_WANDER * 0.5 + EDGE_WANDER * noise(vec2(a * 2.2 + seed * 5.0, seed)) + 0.05 * (noise(p * 4.0 + seed) - 0.5);
	float soft = look == 6 ? EDGE_SOFT * 3.0 : EDGE_SOFT;
	float body = 1.0 - smoothstep(edge - soft, edge, d);
	if (body <= 0.001) {
		discard;
	}
	float rim = smoothstep(edge - BAND - soft, edge - soft * 0.5, d);
	vec3 col = tint.rgb;
	float alpha = tint.a * body;
	if (look <= 2) {
		col = mix(col, col * 0.5, rim * 0.8);   // the tide line
		float ripple = smoothstep(0.86, 1.0, sin(d * 26.0 - t * RIPPLE_SPEED + noise(p * 3.0 + seed) * 4.0)) * (1.0 - rim) * 0.3;
		float sheen = smoothstep(0.55, 0.9, noise(p * 1.6 + vec2(t * 0.06, seed)));
		col += vec3(ripple + sheen * 0.2);
		if (look == 1) {
			col += vec3(rings(p * 5.0, 1.3, t) * 0.6);
		}
		if (look == 2) {
			float flash = floor(t * 12.0);
			float arc = abs(noise(p * 5.0 + vec2(flash * 3.1, seed)) - 0.5);
			float lit = smoothstep(0.035, 0.0, arc) * step(0.45, hash(vec2(flash, seed)));
			col = mix(col, vec3(1.0, 0.96, 0.65), lit);
			alpha = max(alpha, lit * body);
		}
	} else if (look == 3) {
		vec2 v = cells(p * 3.5 + seed + (vec2(noise(p * 2.0 + seed), noise(p * 2.0 - seed)) - 0.5) * WARP * 2.0);
		float crack = smoothstep(0.07, 0.0, v.y - v.x);
		col = mix(col * (0.92 + 0.1 * v.x), vec3(1.0), crack * 0.55);
		col += vec3(rim * 0.3);
		float glint = smoothstep(0.92, 1.0, noise(p * 9.0 + vec2(seed, floor(t * 3.0)))) * 0.8;
		col += vec3(glint);
		alpha = max(alpha, (crack * 0.3 + glint) * body);
	} else if (look == 4) {
		float n1 = noise(p * 3.0 + vec2(seed, -t * FLAME_SPEED));
		float n2 = noise(p * 7.0 + vec2(t * 0.7, -t * FLAME_SPEED * 1.5));
		float heat = (n1 * 0.6 + n2 * 0.4) * (1.15 - d * 0.6);
		col = mix(vec3(0.6, 0.1, 0.02), vec3(1.0, 0.85, 0.35), smoothstep(0.3, 0.75, heat));
		col = mix(col, tint.rgb, 0.1);
		alpha = clamp(body * (0.4 + heat * 0.9), 0.0, 1.0) * clamp(tint.a * 2.2, 0.0, 1.0);
	} else if (look == 5) {
		vec2 v = cells(p * 3.0 + seed + (vec2(noise(p * 2.0 + seed), noise(p * 2.0 - seed)) - 0.5) * WARP * 2.0);
		float glow = smoothstep(0.14, 0.0, v.y - v.x) * (0.7 + 0.3 * sin(t * MAGMA_PULSE + v.x * 6.0));
		vec3 crust = vec3(0.13, 0.06, 0.04) * (0.8 + 0.4 * noise(p * 8.0 + seed));
		col = mix(crust, tint.rgb * 1.25 + vec3(0.1, 0.05, 0.0), clamp(glow + (1.0 - d) * 0.15, 0.0, 1.0));
		alpha = body * clamp(tint.a * 1.15, 0.0, 1.0);   // solid, but still fades out with the tint
	} else if (look == 6) {
		float n = noise(p * 2.5 + vec2(t * MIST_DRIFT, t * MIST_DRIFT * 0.4) + seed) * 0.6 + noise(p * 5.0 - vec2(t * MIST_DRIFT * 1.6, 0.0)) * 0.4;
		alpha = tint.a * body * smoothstep(0.3, 0.8, n) * 1.8;
	} else {
		col = tint.rgb * (0.8 + 0.35 * noise(p * 6.0 + seed));
		col = mix(col, col * 0.6, rim * 0.7);
		col += vec3(smoothstep(0.6, 0.95, noise(p * 2.0 + vec2(seed, t * 0.03))) * 0.1);
		col += vec3(rings(p * 3.0, 0.35, t) * 0.25);
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
