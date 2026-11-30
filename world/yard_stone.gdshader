shader_type spatial;
// The training yard's steps, platform and wall (main.tscn): dressed stone blocks laid in
// courses, in world space so every box matches, with darker mortar and a little noise.
uniform vec3 stone : source_color = vec3(0.66, 0.62, 0.55);
uniform vec3 mortar : source_color = vec3(0.38, 0.35, 0.31);
const float COURSE = 0.5;      // metres between courses
const float BLOCK = 1.0;       // metres along a block
const float JOINT = 0.035;     // how wide a joint is, as a share of a block
varying vec3 world_pos;
varying vec3 world_normal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(world_normal);
	// The face's own two directions: along it and up it (the top uses x and z).
	vec2 p = n.y > 0.5 ? world_pos.xz : (n.x > n.z ? world_pos.zy : world_pos.xy);
	vec2 cell = vec2(p.x / BLOCK, p.y / COURSE);
	cell.x += mod(floor(cell.y), 2.0) * 0.5;   // every other course is offset half a block
	vec2 f = fract(cell);
	vec2 id = floor(cell);
	float joint = step(f.x, JOINT) + step(f.y, JOINT * 2.0);
	float shade = 0.88 + 0.18 * hash(id) + 0.06 * (hash(floor(p * 9.0)) - 0.5);
	ALBEDO = mix(stone * shade, mortar, clamp(joint, 0.0, 1.0));
	ROUGHNESS = 0.95;
}
