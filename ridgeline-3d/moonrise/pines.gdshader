shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://sunlight.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 hiker;
varying vec3 world;
varying vec3 light_tint;
varying vec3 facing;

void vertex(){
	world=VERTEX;
	facing=vec3(-.25,1.,.04);
	if(UV.y>.772) {
		float tip=clamp((.99-UV.y)*5.,0.,1.);
		VERTEX.x+=tip*tip*(sin(VERTEX.z*1.4+TIME*2.25)*.038+.013*sin(TIME*4.2+VERTEX.x));
	} else if(COLOR.a<.75) {
		facing=NORMAL;
		float wind=(1.-UV.y)*COLOR.b;
		VERTEX.x+=wind*(.043*sin(TIME*1.43+VERTEX.z*.4)+.019*sin(TIME*2.18+VERTEX.y));
	}
	light_tint=COLOR.r*cloud_light(world);
}

void fragment(){
	bool wood=COLOR.a<.25;
	bool fir=COLOR.a<.75 && !wood;
	vec2 uv=UV;
	// Tuck the painted stem inside the solid bark without cutting the
	// lowest sprays in half. Only remap the centre of each fir sprite.
	if(fir && uv.y>.49) {
		float stem=uv.x<.36?.178:.859;
		float weight=max(0.,1.-COLOR.b*2.35);
		uv.x+=(uv.x-stem)*weight*weight*2.13*smoothstep(.49,.65,uv.y);
	}
	vec4 leaf=texture(atlas,uv);
	if (!wood && leaf.a<.43) discard;
	// Keep the full silhouette in the orthographic shadow pass.
	if(PROJECTION_MATRIX[3].w<.5){
		vec3 view=hiker-CAMERA_POSITION_WORLD;
		vec3 ray=world-CAMERA_POSITION_WORLD;
		float t=clamp(dot(ray,view)/max(.01,dot(view,view)),0.,1.);
		vec3 d=ray-view*t;
		float opacity=mix(smoothstep(.65,2.4,length(d)),1.,smoothstep(.85,1.,t));
		opacity*=smoothstep(.8,2.5,length(ray));
		if(opacity*(wood?1.:leaf.a)<.43) discard;
	}
	float l=dot(leaf.rgb,vec3(.3,.57,.13));
	vec3 col;
	if (wood) {
		float ridge=smoothstep(.04,.31,l);
		col=mix(vec3(.062,.047,.085),vec3(.29,.215,.21),ridge);
		// A trace of windblown snow clings to the weather side at the roots.
		float rime=smoothstep(.08,.84,dot(facing,vec3(-.84,0.,.54)));
		rime*=1.-smoothstep(.03,.24+ridge*.14,COLOR.g);
		col=mix(col,vec3(.57,.72,.92),rime*(.31+.42*ridge));
	} else {
		float top=1.-texture(atlas,uv-vec2(.0009,.006)).a;
		float exposure=fir?COLOR.b:.66;
		float snow=fir?COLOR.g:.54;
		float cold=l+.18*top+.041*sin(world.y*6.)+.15*(snow-.5)+.085*(exposure-.4);
		float cap=smoothstep(.156,.46,cold);
		vec3 needles=vec3(.031,.153,.197)*(.5+2.7*l);
		vec3 frost=mix(vec3(.43,.64,.91),vec3(1.17,1.15,1.2),min(1.,l+.24*exposure));
		if(UV.y>.772){
			needles=vec3(.28,.39,.61);
			cap=smoothstep(.19,.62,l+.28*top);
		}
		col=mix(needles,frost,cap)*(.71+.46*exposure);
	}
	col*=light_tint;
	ALBEDO=col;
	EMISSION=col*vec3(.075,.12,.17);
	NORMAL=normalize(mat3(VIEW_MATRIX)*facing);
}
