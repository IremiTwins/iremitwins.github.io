shader_type spatial;
// A mark a burst leaves on the ground, lying on a flat square: a blotch with a ragged,
// soft edge, darker or paler than the ground, and a glow in it that dies first.
//   pattern 0 = scorch: blackened, with embers in it that cool from orange to nothing
//   pattern 1 = rime:   frost that grows out in crystal streaks, with glints in it
//   pattern 2 = wet:    darkened soaked ground, splash spots thrown past its edge, and a
//                       wet sheen that dries first
//   pattern 3 = swept:  grass and dust laid flat in spiral streaks by a whirlwind
//   pattern 4 = struck: a burnt scar branching out from where the bolt hit, its lines
//                       glowing blue-white for a moment
//   pattern 5 = cracked: churned dark soil in the middle, cracks running out from it,
//                       and clods thrown round the edge; `hot` makes the cracks glow
//                       (magma, lodestone)
// `heat` (1 -> 0) fades the glow; `fade` (0 -> 1) fades the whole mark away.
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, unshaded;
uniform vec4 tint : source_color = vec4(0.08, 0.06, 0.05, 0.8);
uniform vec4 glow : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform int pattern = 0;
uniform float heat = 1.0;
uniform float fade = 0.0;
uniform float seed = 0.0;
uniform float hot = 0.0;    // 0 -> 1: how much a cracked mark's cracks glow (pattern 5)
uniform float grow = 1.0;   // 0 -> 1 as the mark spreads out at the start
uniform float lift = 0.15;  // metres it is drawn towards the camera, so the ground never hides it

// Wet marks (pattern 2), tunable:
const float WET_INNER = 0.65;   // how soaked the middle looks next to the edge (0 = dry, 1 = as dark)
const float WET_TIDE = 1.0;     // how dark the tide line at the soaked edge is (0 = none, 1 = full tint)
const float WET_TIDE_WIDTH = 0.1;   // how wide that tide line is, as a share of the mark's radius
const float WET_DROP_SHARE = 0.72;  // share of spots past the edge that get no drop (lower = more drops)
const float WET_DROP_SIZE = 0.36;   // a drop's size in its cell (0.5 fills the cell)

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
	} else if (pattern == 1) {
		// Rime: streaks of crystal running outward from the middle, and glints along them.
		float streak = pow(abs(sin(a * 9.0 + n * 3.0)), 6.0) * smoothstep(0.1, 0.5, d);
		alpha *= 0.55 + 0.45 * n + streak * 0.5;
		float glint = step(0.985, hash(floor(p * 40.0) + seed)) * body;
		shine = clamp(glint + streak * 0.5, 0.0, 1.0) * heat;
		col = mix(col, glow.rgb, shine);
	} else if (pattern == 2) {
		// Wet: a soaked ring round the puddle the water lays (which covers the middle),
		// darkest towards its edge, with drops spattered past it.
		alpha *= mix(WET_INNER, 1.0, smoothstep(0.2, edge, d)) * (0.75 + n * 0.5);
		// The tide line: where the water soaked to, a darker crisp band that follows the
		// ragged edge, so the wet reads as a shape on sunlit ground and not a faint smudge.
		float wd = d + (n - 0.5) * 0.12;
		float tide = smoothstep(edge - 0.08 - WET_TIDE_WIDTH, edge - 0.08, wd) * (1.0 - smoothstep(edge - 0.06, edge - 0.01, wd));
		alpha = max(alpha, tide * tint.a * WET_TIDE);
		col = mix(col, col * 0.6, tide);
		vec2 cell = floor(p * 9.0 + seed);
		vec2 in_cell = fract(p * 9.0 + seed) - 0.5;
		float drop = step(WET_DROP_SHARE, hash(cell)) * (1.0 - smoothstep(WET_DROP_SIZE * 0.4, WET_DROP_SIZE, length(in_cell)));
		float ring_out = smoothstep(edge - 0.05, edge + 0.08, d) * (1.0 - smoothstep(0.85 * grow, 0.98 * grow, d));
		alpha = max(alpha, drop * ring_out * tint.a * 0.95);
		// Sheen: pale glossy streaks on the wet, strongest just inside the edge.
		float gloss = smoothstep(0.55, 0.85, noise(q * 1.7 + 5.0)) + smoothstep(edge - 0.2, edge - 0.05, d) * body * 0.6;
		shine = clamp(gloss, 0.0, 1.0) * body * heat * 0.55;
		col = mix(col, glow.rgb, shine);
		alpha = max(alpha, shine * 0.7);
	} else if (pattern == 4) {
		// Struck: a few main arms wandering outward, each with finer branches, thinning out.
		float arms = 7.0;
		float wander = (noise(vec2(d * 5.0, seed)) - 0.5) * 1.4 + (noise(vec2(d * 17.0, seed + 3.0)) - 0.5) * 0.35;
		float main_arm = abs(fract(a * arms / 6.2832 + wander + seed) - 0.5) * 6.2832 / arms * d;
		float twig_wander = (noise(vec2(d * 11.0, seed + 7.0)) - 0.5) * 2.0;
		float twig = abs(fract(a * arms * 3.0 / 6.2832 + twig_wander + seed * 2.0) - 0.5) * 6.2832 / (arms * 3.0) * d;
		float reach = edge * 1.15;
		float main_w = 0.035 * (1.0 - smoothstep(0.0, reach, d)) + 0.004;
		float twig_w = 0.016 * (1.0 - smoothstep(0.15, reach, d)) * step(0.25, d);
		float line = max(1.0 - smoothstep(main_w * 0.5, main_w, main_arm), (1.0 - smoothstep(twig_w * 0.5, twig_w, twig)) * 0.8);
		line *= 1.0 - smoothstep(reach * 0.75, reach, d);
		float scorch = (1.0 - smoothstep(0.0, 0.22 * grow, d)) * 0.9;   // a burnt spot where it struck
		alpha = max(line, scorch) * tint.a;
		shine = line * heat * heat;
		col = mix(col, glow.rgb * 1.5, clamp(shine, 0.0, 1.0));
	} else if (pattern == 5) {
		// Cracked: churned soil in the middle, cracks out from it, clods round the rim.
		alpha *= (1.0 - smoothstep(0.0, edge * 0.7, d) * 0.55) * (0.7 + n * 0.6);
		float cracks = 9.0;
		float bend = (noise(vec2(d * 6.0, seed)) - 0.5) * 0.9;
		float crack = abs(fract(a * cracks / 6.2832 + bend + seed) - 0.5) * 6.2832 / cracks * d;
		float crack_w = 0.022 * (1.0 - smoothstep(0.2, edge * 1.25, d));
		float crack_line = (1.0 - smoothstep(crack_w * 0.4, crack_w, crack)) * step(0.12, d) * (1.0 - smoothstep(edge * 1.0, edge * 1.3 * grow, d));
		vec2 cell = floor(p * 11.0 + seed);
		float clod = step(0.72, hash(cell)) * (1.0 - smoothstep(0.1, 0.32, length(fract(p * 11.0 + seed) - 0.5)));
		float rim = smoothstep(edge - 0.2, edge, d) * (1.0 - smoothstep(edge + 0.05, edge + 0.3, d));
		alpha = max(alpha, max(crack_line * 0.95, clod * rim * 0.85));
		col = mix(col, vec3(0.08, 0.05, 0.03), crack_line);
		col = mix(col, glow.rgb, clod * rim * 0.6);
		shine = crack_line * hot * heat;
		col = mix(col, glow.rgb * 1.6, clamp(shine, 0.0, 1.0));
	} else {
		// Swept: spiral streaks of flattened grass, the middle blown clear.
		float spiral = sin(a * 7.0 + d * 13.0 + n * 2.5 + seed);
		float streak = pow(abs(spiral), 4.0) * smoothstep(0.08, 0.35, d);
		alpha = body * tint.a * (0.12 + streak * 0.9) * (0.7 + n * 0.6);
		shine = streak * body * heat * 0.6;
		col = mix(col, glow.rgb, shine);
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0) * (1.0 - fade);
}
