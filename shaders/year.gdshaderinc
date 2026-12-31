// The seasons of Season Shore, for the ground and for what grows on it. A new season runs over the land in a ring from the bell
// that was rung (scripts/world/year.gd). 0 autumn, 1 spring, 2 winter, 3 summer. All colours here are linear.
uniform int was = 1;
uniform int now = 1;
uniform vec4 front = vec4(0.0, 0.0, 999.0, 0.0); // where it began, and how far it has got

int season_at(vec2 at) {
	float ragged_ = (hash(vec3(floor(at * 2.0 + 0.001), 2.0)) - 0.5) * 1.4;
	return length(at - front.xy) + ragged_ < front.z ? now : was;
}

// The light edge of the ring.
float ring_at(vec2 at) {
	float d = front.z - length(at - front.xy);
	return front.z > 900.0 ? 0.0 : smoothstep(1.6, 0.0, abs(d - 0.8));
}

// Colour, second colour and material of a piece of ground.
void year_ground(inout vec3 col, inout vec3 two, inout float layer, float up, vec2 at) {
	int s = season_at(at);
	float n = hash(vec3(floor(at * 4.0 + 0.001), 7.0));
	if (layer < 2.5) {
		if (s == 0) {
			col = mix(vec3(0.46, 0.27, 0.075), vec3(0.54, 0.33, 0.09), hash(vec3(floor(at * 0.5), 1.0)));
			two = vec3(0.58, 0.19, 0.04);
			if (up > 0.5 && n > 0.93) { col = two = n > 0.965 ? vec3(0.85, 0.10, 0.02) : vec3(1.0, 0.50, 0.05); }
		} else if (s == 1) {
			col = vec3(0.24, 0.54, 0.055);
			two = vec3(0.50, 0.74, 0.10);
			if (up > 0.5 && n > 0.945) { col = two = n > 0.97 ? vec3(1.0, 0.42, 0.56) : vec3(1.0, 0.70, 0.78); }
		} else if (s == 2) {
			col = vec3(0.84, 0.90, 1.0);
			two = vec3(0.60, 0.72, 1.0);
			layer = 3.0;
		} else {
			col = vec3(0.34, 0.45, 0.055);
			two = vec3(0.66, 0.60, 0.10);
			if (up > 0.5 && n > 0.965) { col = two = vec3(0.46, 0.16, 0.90); }
		}
	} else if (s == 2) { // stones: snow lies on them here and there
		float lump = hash(vec3(floor(at * 1.0 + 0.001), 4.0)) * 0.6 + hash(vec3(floor(at * 4.0 + 0.001), 5.0)) * 0.4;
		if (up > 0.5 && lump < 0.42) {
			col = vec3(0.84, 0.90, 1.0);
			two = vec3(0.62, 0.74, 1.0);
			layer = 3.0;
		} else {
			col *= vec3(0.86, 0.96, 1.16);
			two *= vec3(0.86, 0.96, 1.16);
		}
	}
	float r = ring_at(at);
	col = mix(col, vec3(1.0, 0.97, 0.80), r * 0.55);
	two = mix(two, vec3(1.0, 0.97, 0.80), r * 0.55);
}

// Colour of a leaf, a blade of grass or a petal. tree: a tall one, up: does this face look up, own: a number of this plant.
vec3 year_leaf(vec3 c, float layer, float tree, float up, float own, vec2 root) {
	int s = season_at(root);
	float light = dot(c, vec3(0.30, 0.60, 0.10));
	bool leafy = layer == 21.0;
	bool green = c.g > c.r * 1.02 && c.g > c.b;
	vec3 o = c;
	if (leafy) {
		if (s == 0) { o = (own < 0.4 ? vec3(1.0, 0.30, 0.03) : own < 0.75 ? vec3(1.0, 0.52, 0.05) : vec3(0.86, 0.13, 0.03)) * (0.34 + light * 2.3); }
		else if (s == 1) { o = own < 0.62 || tree < 0.5 && own < 0.75 ? vec3(1.0, 0.46, 0.60) * (0.45 + light * 1.9) : c * vec3(1.05, 1.32, 0.9); }
		else if (s == 2) { o = up > 0.5 ? vec3(0.88, 0.94, 1.0) : mix(vec3(0.42, 0.50, 0.62) * (0.5 + light * 1.6), vec3(0.88, 0.94, 1.0), step(0.58, fract(own * 7.0 + light * 9.0))); }
		else { o = c * vec3(0.80, 0.98, 0.55); }
	} else if (layer > 30.5 && green) {
		if (s == 0) { o = vec3(0.70, 0.36, 0.05) * (0.45 + light * 1.8); }
		else if (s == 2) { o = vec3(0.74, 0.84, 1.0) * (0.5 + light * 1.2); }
		else if (s == 3) { o = c * vec3(1.35, 1.05, 0.7); }
	} else if (layer > 30.5 && s == 2) {
		o = vec3(0.80, 0.88, 1.0);
	}
	return mix(o, vec3(1.0, 0.95, 0.75), ring_at(root) * 0.5);
}
