shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The skin of a boss: its glowing lines and eyes shine in their own colours, light runs along the lines from its heart
// outwards, faster and brighter while it gathers strength. The golden thing glows while it can be hit.
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform sampler2D lines : filter_linear_mipmap; // red the lines, green the eyes and lamps
uniform vec3 gold : source_color = vec3(1.0, 0.72, 0.20);
uniform vec3 rim : source_color = vec3(0.55, 0.75, 1.0);
uniform float edge = 0.20; // a cool edge of light, so it stands out from what is behind it
uniform float lift = 0.0; // makes a dark skin lighter, for a boss in a dark place
uniform float shine = 1.0; // how bright the lines are at all
uniform float lamps = 1.0; // how bright the eyes are
uniform float run = 0.0; // how far the light has run, grows all the time
uniform float charge = 0.0; // 0 calm, 1 just before it strikes
uniform float rage = 0.0; // more with every hit
uniform float flash = 0.0; // white for a moment when it is hit
uniform float crown = 0.0; // the golden thing glows
varying vec3 place; // red the way from the heart to the tips, green the height, blue the part: a third is gold

void vertex() {
	place = COLOR.rgb;
}

void fragment() {
	vec3 c = pow(texture(skin, UV).rgb, vec3(1.0 - lift * 0.5));
	vec3 l = texture(lines, UV).rgb;
	float way = place.r * 1.7 + abs(place.g - 0.5) * 0.7;
	float wave = pow(0.5 + 0.5 * sin(way * 9.0 - run), 5.0);
	float spark = pow(0.5 + 0.5 * sin(way * 31.0 - run * 2.3), 12.0) * charge;
	float is_gold = 1.0 - smoothstep(0.04, 0.08, abs(place.b - 0.333));
	ALBEDO = mix(c, vec3(1.0), flash * 0.75);
	EMISSION = c * l.r * shine * (0.75 + rage * 0.35 + wave * (1.0 + charge * 2.6) + spark * 2.2)
			+ c * l.g * lamps * (0.7 + rage * 0.6 + charge)
			+ gold * is_gold * crown
			+ vec3(0.95, 0.97, 1.0) * flash * 0.7;
	EMISSION += mix(c, rim, 0.45) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2) * edge;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
