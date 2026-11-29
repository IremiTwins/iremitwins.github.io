shader_type spatial;
// A patch an element leaves on the ground (world/zone.gd): flat colour, see-through, drawn
// a little toward the camera (`lift`) so the ground never hides it, near or far, as the
// burst marks are (spells/fx/ground_mark.gdshader).
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.2, 0.45, 0.95, 0.5);
uniform float lift = 0.12;   // metres toward the camera

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view.z += lift;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = tint.a;
}
