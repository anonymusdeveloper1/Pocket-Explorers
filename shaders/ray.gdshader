shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(1.0, 0.92, 0.65, 1.0);
uniform float strength = 0.25;
void fragment() {
	float side = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x);
	float fade = smoothstep(1.0, 0.15, UV.y) * smoothstep(0.0, 0.08, UV.y);
	float shimmer = 0.75 + 0.25 * sin(TIME * 0.7 + UV.x * 9.0);
	ALBEDO = tint.rgb;
	ALPHA = side * fade * shimmer * strength;
}
