shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// With a window in it, see see_through.gdshaderinc.
#define SEE_THROUGH
#include "res://shaders/voxel.gdshaderinc"
