shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
// The same with a window in it, see see_through.gdshaderinc.
#define YEAR
#define SEE_THROUGH
#include "res://shaders/terrain.gdshaderinc"
