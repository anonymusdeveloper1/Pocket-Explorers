// What lies far away: first the haze that everything in the world gets, as Godot makes it, then a second one in the colour
// that the sky has where it meets the sea. scripts/world/horizon.gd fills in the numbers.
uniform vec3 mist : source_color = vec3(0.62, 0.84, 0.98); // the haze of the world
uniform vec3 mist_range = vec3(24.0, 95.0, 0.75); // metres: where it begins and where it is at its thickest, and how thick
uniform vec3 haze : source_color = vec3(0.66, 0.87, 0.98);
uniform vec3 veil = vec3(45.0, 190.0, 1.0);

vec4 far_haze(float metres) {
	float a = smoothstep(mist_range.x, mist_range.y, metres) * mist_range.z;
	float b = smoothstep(veil.x, veil.y, metres) * veil.z;
	float both = 1.0 - (1.0 - a) * (1.0 - b);
	return vec4((mist * a * (1.0 - b) + haze * b) / max(both, 0.0001), both);
}
