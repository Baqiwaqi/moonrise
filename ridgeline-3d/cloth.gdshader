shader_type spatial;
render_mode diffuse_burley, specular_disabled;
#include "res://sunlight.gdshaderinc"
uniform vec4 tint:source_color=vec4(1.);
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 dye=COLOR.rgb*tint.rgb;
	ALBEDO=dye*cloud_light(world);
	// A soft fabric edge catches light without a metallic highlight.
	RIM=.14;
	RIM_TINT=.8;
	ROUGHNESS=.96;
}
