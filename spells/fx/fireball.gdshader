shader_type spatial;
// A ball of fire: its surface boils, and it burns away into holes as `progress` goes from 0 to 1.
// Drawn as solid colour, not added light, so it stays orange against a bright day:
// white-yellow in the middle, orange, then deep red and soot at the edges and as it burns out.
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 hot : source_color = vec4(1.0, 0.95, 0.6, 1.0);
uniform vec4 cool : source_color = vec4(1.0, 0.3, 0.05, 1.0);
uniform vec4 soot : source_color = vec4(0.25, 0.08, 0.03, 1.0);
uniform float progress = 0.0;
varying vec3 at;
float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	at = VERTEX;
	VERTEX += NORMAL * (noise(VERTEX * 5.0 + vec3(0.0, -TIME * 2.0, 0.0)) - 0.3) * 0.22;
}
void fragment() {
	float n = noise(at * 6.0 + vec3(0.0, -TIME * 3.0, 0.0)) * 0.6 + noise(at * 13.0 + vec3(TIME * 2.0)) * 0.4;
	float cut = smoothstep(progress - 0.12, progress + 0.12, n);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	float t = clamp(progress * 1.1 + rim * 0.55 + (1.0 - n) * 0.45, 0.0, 1.0);
	ALBEDO = t < 0.55 ? mix(hot.rgb, cool.rgb, t / 0.55) : mix(cool.rgb, soot.rgb, (t - 0.55) / 0.45);
	ALPHA = cut * (1.0 - progress * progress) * (1.0 - rim * 0.35);
}
