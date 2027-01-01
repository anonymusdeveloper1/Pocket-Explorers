shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// The islands on the horizon: painted like everything else, but they fade into the sky.
#define FAR
#include "res://shaders/haze.gdshaderinc"
#include "res://shaders/voxel.gdshaderinc"
