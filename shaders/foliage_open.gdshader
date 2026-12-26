shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// With a window in it, see see_through.gdshaderinc.
#define SEE_THROUGH
#define SEE_NEAR 5.6 // the crown of a tree covers half the picture long before the camera touches it
#include "res://shaders/foliage.gdshaderinc"
