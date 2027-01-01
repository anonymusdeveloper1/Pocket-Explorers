shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// The water around a world. It runs on to the horizon and ends in the colour of the sky, see scripts/world/horizon.gd.
#define SEA
#include "res://shaders/haze.gdshaderinc"
#include "res://shaders/water.gdshaderinc"
