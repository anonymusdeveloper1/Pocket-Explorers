// A soft round window in whatever stands between the camera and your explorer, and round the camera itself, so
// nothing ever hides you and nothing sticks into the picture. Every shader that can have such a window comes twice:
// name.gdshader, and name_open.gdshader with SEE_THROUGH defined. scripts/world/see_through.gd puts the second one on
// for as long as it is needed, because `discard` costs phones time.
#ifdef SEE_THROUGH
#ifndef SEE_NEAR
#define SEE_NEAR 1.9 // so close to the camera, in metres, everything begins to fade
#endif
global uniform vec4 see_at; // the middle of your explorer, and how wide the window is there, in metres
global uniform vec4 see_from; // the camera, and how high your feet are: the floor in front of you stays
instance uniform float see = 0.0; // 0 shut, 1 open

// Call it first in fragment(): if (see_cut(world_position, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) { discard; }
// gap: so far in front of the explorer nothing is cut any more; what is seen from inside may be cut a little beyond.
bool see_cut_to(vec3 at, vec3 eye, vec2 pixel, float gap) {
	if (see <= 0.0 || distance(eye, see_from.xyz) > 0.5) { // the second: shadows stay whole
		return false;
	}
	vec3 way = see_at.xyz - see_from.xyz;
	float far = length(way);
	way /= far;
	float along = dot(at - see_from.xyz, way);
	float open = smoothstep(SEE_NEAR, SEE_NEAR * 0.47, distance(at, see_from.xyz)); // right in front of the camera
	if (along < far - gap && at.y > see_from.w + 0.07) {
		float wide = see_at.w * mix(0.35, 1.0, clamp(along / far, 0.0, 1.0));
		open = max(open, smoothstep(wide, wide * 0.70, distance(at, see_from.xyz + way * along)));
	}
	open *= see;
	// a fine grid of dots instead of real transparency: it needs no sorting and no second pass
	vec2 q = floor(mod(pixel, 4.0));
	vec2 h = floor(q * 0.5);
	vec2 l = q - h * 2.0;
	float bayer = (4.0 * mod(2.0 * l.x + 3.0 * l.y, 4.0) + mod(2.0 * h.x + 3.0 * h.y, 4.0) + 0.5) / 16.0;
	return open > bayer;
}

bool see_cut(vec3 at, vec3 eye, vec2 pixel) {
	return see_cut_to(at, eye, pixel, 0.5);
}
#endif
