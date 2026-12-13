shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://sunlight.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
varying float shade;
uniform vec3 hiker;
varying vec3 world;
void vertex(){
	shade=COLOR.r;
	world=VERTEX;
	if(UV.y>.772) {
		float tip=clamp((.99-UV.y)*5.,0.,1.);
		VERTEX.x+=tip*tip*(sin(VERTEX.z*1.4+TIME*2.25)*.038+.013*sin(TIME*4.2+VERTEX.x));
	}
}
void fragment(){
	vec4 leaf=texture(atlas,UV);
	// Thin out branches that would hide the character from an orbiting camera.
	vec3 view=hiker-CAMERA_POSITION_WORLD;
	float t=clamp(dot(world-CAMERA_POSITION_WORLD,view)/max(.01,dot(view,view)),0.,1.);
	float dist=length(world-CAMERA_POSITION_WORLD-view*t);
	float clear=mix(smoothstep(.65,2.4,dist),1.,smoothstep(.85,1.,t));
	clear*=smoothstep(.8,2.5,distance(world,CAMERA_POSITION_WORLD));
	// Sunlight uses an orthographic shadow map. Keep entire branches
	// casting shadows even when they fade out of the follow camera.
	float visible=PROJECTION_MATRIX[3].w>.5 ? 1. : min(1.,clear);
	ALPHA=leaf.a*visible;
	ALPHA_SCISSOR_THRESHOLD=.43;
	vec3 col=leaf.rgb*shade*cloud_light(world);
	ALBEDO=col;
	EMISSION=col*vec3(.052,.073,.105);
	NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(-.25,1.,.04));
}
