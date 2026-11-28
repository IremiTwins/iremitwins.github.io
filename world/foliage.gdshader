shader_type spatial;
// Leaves, needles, bushes and grass: one flat colour per face, lighter towards the top,
// swaying in the wind. Each copy sways out of step with its neighbours.
uniform vec3 tint : source_color = vec3(0.3, 0.5, 0.2);
uniform float sway = 0.03;         // metres of sway per metre of height above `stiff_below`
uniform float stiff_below = 2.5;   // nothing below this height moves (the trunk)
uniform float tall = 6.0;          // roughly how tall the thing is, for the light-to-dark shading
varying vec3 shade;
void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lift = max(VERTEX.y - stiff_below, 0.0);
	float phase = world.x * 0.35 + world.z * 0.27;
	float gust = 0.6 + 0.4 * sin(TIME * 0.35 + world.x * 0.05);
	VERTEX.xz += vec2(sin(TIME * 1.3 + phase), cos(TIME * 1.1 + phase * 1.3)) * sway * lift * gust;
	shade = COLOR.rgb * mix(0.78, 1.18, clamp(VERTEX.y / tall, 0.0, 1.0));
}
void fragment() {
	ALBEDO = tint * shade;
	ROUGHNESS = 1.0;
}
