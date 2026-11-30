shader_type spatial;
// For the downloaded forest models (trees, bushes, grass, rocks): their own painted
// colours, shaded a little by each copy's tint, swaying in the wind above `stiff_below`.
uniform sampler2D paint : source_color, filter_linear;
uniform float sway = 0.03;         // metres of sway per metre of height above `stiff_below` (0 = stands still)
uniform float stiff_below = 1.0;   // nothing below this height moves (the trunk)
// Run 173: grass leans away from the hero walking through it. `part` is how near (metres) the
// hero has to be (0 = this model never leans: trees, bushes, rocks); `lean` how far it bends,
// per metre of its height. The hero's place is a global uniform the player sets each frame.
uniform float part = 0.0;
uniform float lean = 0.8;
global uniform vec3 hero_position;
varying vec3 shade;
void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lift = max(VERTEX.y - stiff_below, 0.0);
	float phase = world.x * 0.35 + world.z * 0.27;
	float gust = 0.6 + 0.4 * sin(TIME * 0.35 + world.x * 0.05);
	VERTEX.xz += vec2(sin(TIME * 1.3 + phase), cos(TIME * 1.1 + phase * 1.3)) * sway * lift * gust;
	if (part > 0.0) {
		vec2 away = world.xz - hero_position.xz;
		float d = length(away);
		float near = (1.0 - smoothstep(part * 0.25, part, d)) * step(abs(world.y - hero_position.y), 2.0);
		float tall = max(world.y - MODEL_MATRIX[3].y, 0.0);
		vec2 dir = away / max(d, 0.001);
		vec3 bend = vec3(dir.x, -0.35, dir.y) * lean * near * tall;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * bend;
	}
	shade = COLOR.rgb;
}
void fragment() {
	ALBEDO = texture(paint, UV).rgb * shade;
	ROUGHNESS = 1.0;
}
