shader_type spatial;
// A soft dark blob on the ground under a character (characters/contact_shadow.gd): darkest
// in the middle, fading to nothing at the edge. Drawn a little toward the camera (`lift`)
// so uneven ground never hides it.
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float strength = 0.4;   // alpha in the middle
uniform float lift = 0.08;      // metres toward the camera

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view.z += lift;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	float d = length((UV - 0.5) * 2.0);
	ALBEDO = vec3(0.03, 0.03, 0.05);
	ALPHA = strength * (1.0 - smoothstep(0.15, 1.0, d));
}
