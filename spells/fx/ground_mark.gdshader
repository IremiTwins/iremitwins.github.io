shader_type spatial;
// A mark a burst leaves on the ground, lying on a flat square: a blotch with a ragged,
// soft edge, darker or paler than the ground, and a glow in it that dies first.
//   pattern 0 = scorch: blackened, with embers in it that cool from orange to nothing
//   pattern 1 = rime:   frost that grows out in crystal streaks, with glints in it
// `heat` (1 -> 0) fades the glow; `fade` (0 -> 1) fades the whole mark away.
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, unshaded;
uniform vec4 tint : source_color = vec4(0.08, 0.06, 0.05, 0.8);
uniform vec4 glow : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform int pattern = 0;
uniform float heat = 1.0;
uniform float fade = 0.0;
uniform float seed = 0.0;
uniform float grow = 1.0;   // 0 -> 1 as the mark spreads out at the start
uniform float lift = 0.15;  // metres it is drawn towards the camera, so the ground never hides it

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
	float a = atan(p.y, p.x);
	vec2 q = p * 3.0 + seed * 7.0;
	float n = noise(q) * 0.6 + noise(q * 2.7) * 0.4;
	// A ragged outline: the edge wanders in and out around the circle.
	float edge = (0.62 + 0.22 * noise(vec2(a * 2.5 + seed * 3.0, seed))) * grow;
	float body = 1.0 - smoothstep(edge - 0.25, edge + 0.05, d + (n - 0.5) * 0.25);
	vec3 col = tint.rgb;
	float alpha = body * tint.a;
	float shine = 0.0;
	if (pattern == 0) {
		// Scorch: darkest in the middle, sooty towards the edge, with embers.
		alpha *= mix(1.0, 0.7, smoothstep(0.0, edge, d)) * (0.85 + n * 0.3);
		float ash = smoothstep(edge - 0.3, edge - 0.08, d) * body;   // a paler ring of ash round the edge
		col = mix(col, vec3(0.32, 0.28, 0.25), ash * 0.7);
		float ember = smoothstep(0.72, 0.9, noise(q * 3.3 + 11.0)) * (1.0 - smoothstep(0.0, edge * 0.85, d) * 0.6);
		shine = ember * heat * heat;
		col = mix(col, glow.rgb * 1.6, clamp(shine, 0.0, 1.0));
		alpha = max(alpha, shine * body);
	} else {
		// Rime: streaks of crystal running outward from the middle, and glints along them.
		float streak = pow(abs(sin(a * 9.0 + n * 3.0)), 6.0) * smoothstep(0.1, 0.5, d);
		alpha *= 0.55 + 0.45 * n + streak * 0.5;
		float glint = step(0.985, hash(floor(p * 40.0) + seed)) * body;
		shine = clamp(glint + streak * 0.5, 0.0, 1.0) * heat;
		col = mix(col, glow.rgb, shine);
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0) * (1.0 - fade);
}
