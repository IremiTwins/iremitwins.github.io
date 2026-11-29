shader_type spatial;
// A shaft of sunlight through the trees: a long soft streak of pale warm light, faded at
// both ends and both edges, shimmering slowly as if leaves moved across the sun. Drawn as
// see-through colour (added light came out grey in this renderer).
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float strength = 0.12;
uniform float shimmer = 0.35;
varying float seed;   // which shaft (each shimmers in its own time)

void vertex() {
	seed = float(INSTANCE_ID);
}

void fragment() {
	float across = 1.0 - abs(UV.x - 0.5) * 2.0;           // 1 in the middle, 0 at the edges
	float along = smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	float soft = pow(across, 1.6) * along;
	float flicker = 1.0 - shimmer + shimmer * (0.5 + 0.5 * sin(TIME * 0.7 + seed * 1.9 + UV.y * 3.0));
	ALBEDO = tint.rgb;
	ALPHA = clamp(soft * strength * flicker, 0.0, 1.0);
}
