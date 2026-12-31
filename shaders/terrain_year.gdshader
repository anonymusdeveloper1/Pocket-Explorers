shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// With the seasons of Season Shore, see year.gdshaderinc.
#define YEAR
#include "res://shaders/terrain.gdshaderinc"
