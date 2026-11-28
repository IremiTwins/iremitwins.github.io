shader_type spatial;
// For the downloaded forest models (trees, bushes, grass, rocks): their own painted
// colours, shaded a little by each copy's tint, swaying in the wind above `stiff_below`.
uniform sampler2D paint : source_color, filter_linear;
uniform float sway = 0.03;         // metres of sway per metre of height above `stiff_below` (0 = stands still)
uniform float stiff_below = 1.0;   // nothing below this height moves (the trunk)
varying vec3 shade;
void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lift = max(VERTEX.y - stiff_below, 0.0);
	float phase = world.x * 0.35 + world.z * 0.27;
	float gust = 0.6 + 0.4 * sin(TIME * 0.35 + world.x * 0.05);
	VERTEX.xz += vec2(sin(TIME * 1.3 + phase), cos(TIME * 1.1 + phase * 1.3)) * sway * lift * gust;
	shade = COLOR.rgb;
}
void fragment() {
	ALBEDO = texture(paint, UV).rgb * shade;
	ROUGHNESS = 1.0;
}
