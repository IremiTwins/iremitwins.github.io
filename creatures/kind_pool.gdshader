// The soft glow on the ground under an ember skeleton (creatures/kind_fx.gd, run 209):
// bright in the middle, fading smoothly to nothing at the rim, added to what is under it.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;   // fog would add its own colour over the whole square

uniform vec3 glow_color = vec3(1.0, 0.42, 0.1);
uniform float strength = 0.55;   // brightness at the middle

void fragment() {
	float d = clamp(length(UV - vec2(0.5)) * 2.0, 0.0, 1.0);
	float f = (1.0 - d) * (1.0 - d);
	ALBEDO = glow_color * strength * f;
}
