shader_type spatial;
// A footprint or a dodge's scuff in the dirt (player/footprints.gd): an oval, darkest in the
// middle, soft at the edge, its colour and fade from the MultiMesh instance (COLOR). Drawn a
// little toward the camera (`lift`), as the contact shadow is, so uneven ground never hides it.
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float lift = 0.06;   // metres toward the camera

varying vec4 tint;

void vertex() {
	tint = COLOR;
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view.z += lift;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	float d = length((UV - 0.5) * 2.0);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * (1.0 - smoothstep(0.35, 1.0, d));
}
