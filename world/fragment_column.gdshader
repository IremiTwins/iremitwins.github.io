// The soft column of light over a seal fragment (world/fragment.gd, run 217): brightest at the
// ground, fading out upwards and at its sides, pulsing slowly, added to what is behind it.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;   // fog would add its own colour over the whole column

uniform vec3 glow_color = vec3(0.5, 0.8, 1.0);
uniform float strength = 0.5;     // brightness at the foot of the column
uniform float height = 4.0;       // metres tall (the mesh's own height)
uniform float pulse_speed = 2.2;  // how fast it pulses (radians a second)
uniform float pulse_depth = 0.35; // how far it dims at the bottom of a pulse (0 = steady)

varying float up;   // 0 at the foot, 1 at the top

void vertex() {
	up = clamp(VERTEX.y / height + 0.5, 0.0, 1.0);
}

void fragment() {
	float side = abs(dot(NORMAL, VIEW));        // 1 facing the camera, 0 at the silhouette
	float fade = pow(1.0 - up, 1.6) * side * side;
	float pulse = 1.0 - pulse_depth * (0.5 + 0.5 * sin(TIME * pulse_speed));
	ALBEDO = glow_color * strength * fade * pulse;
}
