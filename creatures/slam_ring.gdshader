shader_type spatial;
// The Bone King's slam warning (creatures/skeleton_attack.gd), on a flat square exactly the
// slam's reach: a solid bright edge (inside it is hit, outside is safe), glowing cracks
// running out from the King that brighten as it comes, and a fill spreading out from the
// middle that reaches the edge as the slam lands. `progress` goes 0 -> 1 over the wind-up.
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.25, 0.08, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.75, 0.3, 1.0);
uniform float progress = 0.0;
uniform float seed = 0.0;
uniform float lift = 0.12;   // metres toward the camera, so the ground never hides it

// Tunable:
const float EDGE_WIDTH = 0.05;   // the solid edge, as a share of the reach
const float EDGE_ALPHA = 0.9;
const float FILL_ALPHA = 0.32;   // how solid the spreading fill is
const float CRACKS = 7.0;        // how many cracks run out from the middle
const float CRACK_ALPHA = 0.85;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view.z += lift;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	if (d > 1.0) {
		discard;
	}
	float a = atan(p.y, p.x);
	float t = clamp(progress, 0.0, 1.0);
	// The edge: solid from the start, pulsing a little faster as the slam nears.
	float pulse = 0.8 + 0.2 * sin(TIME * (6.0 + t * 14.0));
	float edge = smoothstep(1.0 - EDGE_WIDTH * 2.0, 1.0 - EDGE_WIDTH, d) * (1.0 - smoothstep(0.985, 1.0, d));
	// The fill spreads out from the middle and reaches the edge as the slam lands.
	float front = t;
	float fill = (1.0 - smoothstep(front - 0.04, front, d)) * FILL_ALPHA * (0.5 + 0.5 * t);
	float front_line = smoothstep(0.05, 0.0, abs(d - front)) * step(0.02, t) * 0.9;
	// Cracks running out from the middle, wandering, glowing brighter as it comes.
	float wander = (noise(vec2(d * 4.0, seed)) - 0.5) * 0.5;
	float spokes = abs(sin((a + wander) * CRACKS * 0.5 + seed));
	float crack = smoothstep(0.08, 0.0, spokes) * smoothstep(0.08, 0.2, d) * t * CRACK_ALPHA;
	vec3 col = tint.rgb;
	float alpha = fill;
	col = mix(col, hot.rgb, crack);
	alpha = max(alpha, crack);
	col = mix(col, hot.rgb, front_line);
	alpha = max(alpha, front_line * (0.4 + 0.6 * t));
	col = mix(col, tint.rgb * 1.2, edge);
	alpha = max(alpha, edge * EDGE_ALPHA * pulse);
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
