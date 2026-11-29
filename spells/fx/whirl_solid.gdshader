shader_type spatial;
// The whirlwind's streaks (as whirl.gdshader) drawn as solid colour, not added light, so a
// coloured whirl (firestorm's flames) keeps its colour over bright daylit ground.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float progress = 0.0;
void fragment() {
	float s = fract(UV.x * 3.0 + UV.y * 1.6 - TIME * 2.2);
	float streak = smoothstep(0.0, 0.12, s) * (1.0 - smoothstep(0.12, 0.55, s));
	ALBEDO = tint.rgb;
	ALPHA = streak * sin(UV.y * 3.14159) * tint.a * (1.0 - progress);
}
