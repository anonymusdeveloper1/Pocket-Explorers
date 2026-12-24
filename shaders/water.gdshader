shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D shore : filter_linear, repeat_disable, hint_default_black;
uniform vec4 area = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 flow = vec3(0.0, 0.0, 0.6);
uniform vec3 deep : source_color = vec3(0.02, 0.40, 0.70);
uniform vec3 mid : source_color = vec3(0.05, 0.60, 0.85);
uniform vec3 light : source_color = vec3(0.42, 0.88, 0.98);
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 cell = floor(wpos.xz * 4.0) / 4.0;
	vec2 drift = flow.xz * TIME;
	float a = noise((cell - drift) * vec2(0.55, 0.28));
	float c = noise((cell - drift * 1.7) * vec2(1.3, 0.6) + 17.0);
	float v = floor((a * 0.62 + c * 0.38) * 7.0) / 7.0;
	vec3 col = mix(deep, mid, smoothstep(0.2, 0.6, v));
	col = mix(col, light, smoothstep(0.66, 0.80, v) * 0.55);
	vec2 uv = (cell + 0.125 - area.xy) / area.zw;
	float s = texture(shore, uv).r;
	float wob = noise(cell * 1.7 + vec2(TIME * 0.55, -TIME * 0.4));
	float foam = step(0.62 + wob * 0.30, s);
	float ring = step(0.40, s) * step(s, 0.52) * step(0.62, wob);
	col = mix(col, mid * 1.25, s * 0.5);
	col = mix(col, vec3(0.86, 0.98, 1.0), clamp(foam + ring * 0.6, 0.0, 1.0));
	float glint = step(0.985, hash(cell + floor(TIME * 2.0) * 0.37)) * (1.0 - foam);
	ALBEDO = col;
	EMISSION = col * 0.12 + vec3(1.0) * glint * 0.8;
	ROUGHNESS = 0.25;
	SPECULAR = 0.45;
	float w = noise(cell * 2.0 - drift * 2.0) - 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(w * 0.35, 1.0, (a - 0.5) * 0.35)), 0.0)).xyz);
}
