shader_type spatial;
// A shockwave ring on a flat square: a bright band that runs outward and thins as it goes.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float progress = 0.0;   // 0 = just started, 1 = finished
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float r = mix(0.12, 0.95, progress);
	float w = mix(0.3, 0.07, progress);
	float band = smoothstep(r - w, r, d) * (1.0 - smoothstep(r, r + 0.045, d));
	ALBEDO = tint.rgb;
	ALPHA = band * tint.a * (1.0 - progress * progress);
}
