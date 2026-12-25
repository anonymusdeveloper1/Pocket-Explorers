shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The skin of the storm eagle: lightning runs along the lines from its heart to the tips
// of its wings, faster and brighter while it gathers strength.
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform sampler2D lines : filter_linear_mipmap; // red the lines, green the eyes
uniform vec3 bolt : source_color = vec3(0.16, 0.86, 1.0);
uniform vec3 eyes : source_color = vec3(1.0, 0.36, 0.06);
uniform vec3 gold : source_color = vec3(1.0, 0.72, 0.20);
uniform float run = 0.0; // how far the light has run, grows all the time
uniform float charge = 0.0; // 0 calm, 1 just before it falls
uniform float rage = 0.0; // more with every hit
uniform float flash = 0.0; // white for a moment when it is hit
uniform float crown = 0.0; // the crown glows while it can be hit
varying vec3 place; // red the way out along a wing, green the height, blue the part

void vertex() {
	place = COLOR.rgb;
}

void fragment() {
	vec3 c = texture(skin, UV).rgb;
	vec3 l = texture(lines, UV).rgb;
	float way = place.r * 1.7 + abs(place.g - 0.52) * 0.9;
	float wave = pow(0.5 + 0.5 * sin(way * 9.0 - run), 5.0);
	float spark = pow(0.5 + 0.5 * sin(way * 31.0 - run * 2.3), 12.0) * charge;
	float is_crown = 1.0 - smoothstep(0.04, 0.08, abs(place.b - 0.333));
	ALBEDO = mix(c, vec3(1.0), flash * 0.75);
	EMISSION = bolt * l.r * (0.85 + rage * 0.35 + wave * (1.1 + charge * 2.6) + spark * 2.2)
			+ eyes * l.g * (0.9 + rage * 0.9 + charge)
			+ gold * is_crown * crown
			+ mix(vec3(1.0), bolt, 0.35) * flash * 0.7;
	// a cool edge of light, so the dark bird stands out from dark rock
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	EMISSION += mix(c, vec3(0.45, 0.70, 1.0), 0.55) * edge * 0.42;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
