shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://sunlight.gdshaderinc"
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 pos;
uniform vec3 left_boot;
uniform vec3 right_boot;

float contact(vec3 v){
	vec3 delta=(pos-v)*vec3(1.,1.5,.9);
	return 1.-smoothstep(.025,.25,length(delta));
}
void vertex(){
	pos=VERTEX;
}
vec2 mirror_uv(vec2 p){return 1.-abs(mod(p,2.)-1.);}
void fragment(){
	vec2 path=vec2(UV.x,1.-abs(mod(UV.y,2.)-1.));
	if(abs(COLOR.g-.5)<abs(path.x-.5)) path.x=COLOR.g;
	if(abs(COLOR.b-.5)<abs(path.x-.5)) path.x=COLOR.b;
	float outside=abs(path.x-.5);
	path.x=clamp(path.x,.012,.988);
	vec3 sand=texture(soil,path).rgb;
	// Map meadow brushwork in world space across the open slopes.
	vec2 turf=mirror_uv(vec2(pos.x*.54+pos.z*.12,pos.z*.153+pos.y*.062-pos.x*.04));
	vec2 edge=mirror_uv(vec2(pos.z*.73-pos.x*.07,pos.x*.19+pos.z*.093));
	vec3 grass=texture(soil,vec2(.02+.155*turf.x,turf.y)).rgb;
	grass=mix(grass,texture(soil,vec2(.826+.16*edge.x,edge.y)).rgb,.38);
	sand=mix(sand,grass,smoothstep(.32,.486,outside));
	vec2 rock_uv=mirror_uv(vec2((pos.x+pos.z*.26)/5.7,(-pos.y+pos.z*.24)/8.5));
	vec3 granite=texture(stone,vec2(.21,0.)+rock_uv*vec2(.785,1.)).rgb;
	float blend=COLOR.r;
	ALBEDO=mix(sand*vec3(.876,.926,1.01),granite*vec3(1.34,1.25,1.13),blend);
	ALBEDO*=1.-.55*max(contact(left_boot),contact(right_boot));
	ALBEDO*=cloud_light(pos);
	ROUGHNESS=1.;
	// Faceted shading comes from the surface itself, letting the mesh share vertices.
	vec3 facet=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	// Preserve the painted facets without flipping the sunlight at
	// grazing angles. The mesh normals provide a stable surface reference.
	if(dot(facet,NORMAL)<0.) facet=-facet;
	NORMAL=normalize(mix(facet,NORMAL,.28));
}
