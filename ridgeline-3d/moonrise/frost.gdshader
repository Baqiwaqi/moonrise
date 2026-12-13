shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://sunlight.gdshaderinc"
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 pos;
varying vec3 norm;
uniform vec3 palm0;
uniform vec3 palm1;
uniform vec3 shoe0;
uniform vec3 shoe1;
uniform vec3 body;
uniform vec4 chalk_mark;
float contact(vec3 joint){
	vec3 delta=pos-joint;
	return 1.-smoothstep(.001,.043,dot(delta,delta));
}
void vertex(){
	pos=VERTEX;
	norm=NORMAL;
}
vec3 paint(vec2 p){
	vec2 q=1.-abs(mod(p,2.)-1.);
	return texture(stone,q*vec2(.795,1.)+vec2(.20,0.)).rgb;
}
void fragment(){
	vec3 w=pow(abs(norm),vec3(5.));
	w/=max(.001,w.x+w.y+w.z);
	vec3 tex=paint(vec2((pos.x-pos.y*.14)/3.2,-pos.y/4.7))*w.z + paint(vec2((pos.z+pos.y*.22)/3.4,-pos.y/4.9))*w.x + paint(pos.xz/3.3)*w.y;
	// Deep seams in the gouache and warm flecks on upward-facing rock.
	tex=max((tex-vec3(.39,.34,.31))*1.36+vec3(.41,.36,.33),vec3(.06));
	tex*=mix(vec3(1.),vec3(1.12,1.06,1.),w.y);
	vec3 colour=COLOR.rgb;
	ALBEDO=tex*mix(vec3(.63,.78,1.05),vec3(1.6,1.46,1.24),colour.r)*mix(vec3(1.),colour*1.67,.43);
	if(colour.r>.86) ALBEDO=colour;
	float snow=smoothstep(.43,.75,norm.y+.52*(tex.r-.42));
	ALBEDO=mix(ALBEDO,vec3(.86,.95,1.06)*(.81+.44*tex.g),snow);
	EMISSION=vec3(.06,.085,.14)*snow;
	vec3 offset=pos-body;
	if(dot(offset,offset)<3.24){
		float touch=max(max(contact(palm0),contact(palm1)),max(contact(shoe0),contact(shoe1)));
		float shade=1.-smoothstep(.16,.91,length(offset*vec3(1.,.76,1.)));
		ALBEDO*=1.-.44*touch-.25*shade;
	}
	if(chalk_mark.w>0.) {
		vec3 near_edge=(pos-chalk_mark.xyz)*vec3(3.9,10.,7.);
		float dust=(1.-smoothstep(.15,1.,dot(near_edge,near_edge)))*chalk_mark.w;
		ALBEDO=mix(ALBEDO,vec3(.99,.88,.68),dust);
		EMISSION=vec3(.24,.18,.12)*dust;
	}
	ALBEDO*=cloud_light(pos);
	ROUGHNESS=1.;
}
