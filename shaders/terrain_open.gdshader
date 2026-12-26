shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx; // through the window one sees the walls of the hill from inside
// The ground with a window in it, see see_through.gdshaderinc.
#define SEE_THROUGH
#include "res://shaders/terrain.gdshaderinc"
