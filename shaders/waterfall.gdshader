shader_type spatial;
render_mode cull_disabled;
uniform float speed = 3.2;
uniform float height = 6.0;
varying vec3 lpos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
void vertex() { lpos = VERTEX; }
void fragment() {
	float cx = floor(lpos.x * 4.0);
	float y = lpos.y + TIME * speed * (0.85 + 0.35 * hash(vec2(cx, 1.0)));
	float cy = floor(y * 2.0 + hash(vec2(cx, 7.0)) * 5.0);
	float v = hash(vec2(cx, cy));
	float broad = hash(vec2(floor(lpos.x * 1.5), floor(y * 0.7)));
	vec3 col = mix(vec3(0.02, 0.33, 0.72), vec3(0.10, 0.62, 0.92), broad * 0.6 + v * 0.4);
	col = mix(col, vec3(0.75, 0.96, 1.0), step(0.80, v));
	float base = 1.0 - (lpos.y / height + 0.5);
	col = mix(col, vec3(0.92, 0.99, 1.0), smoothstep(0.80, 1.0, base + v * 0.14));
	col = mix(col, vec3(0.85, 0.98, 1.0), step(0.955, 1.0 - base + v * 0.03));
	ALBEDO = col;
	EMISSION = col * 0.22;
	ROUGHNESS = 0.35;
}
