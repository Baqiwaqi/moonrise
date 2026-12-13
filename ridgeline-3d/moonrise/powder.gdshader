shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://sunlight.gdshaderinc"
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D woodland : filter_linear, repeat_disable;
uniform vec3 left_boot;
uniform vec3 right_boot;
uniform vec4 prints[24];
uniform vec4 track_bounds;
varying vec3 pos;
varying vec3 up;
float contact(vec3 v){
	vec3 delta=(pos-v)*vec3(1.,1.5,.9);
	return 1.-smoothstep(.025,.25,length(delta));
}
void vertex(){
	pos=VERTEX;
	up=NORMAL;
}
vec2 mirror_uv(vec2 p){return 1.-abs(mod(p,2.)-1.);}
void fragment(){
	vec2 path=vec2(UV.x,1.-abs(mod(UV.y,2.)-1.));
	if(abs(COLOR.g-.5)<abs(path.x-.5)) path.x=COLOR.g;
	if(abs(COLOR.b-.5)<abs(path.x-.5)) path.x=COLOR.b;
	float outside=abs(path.x-.5);
	vec3 packed=texture(soil,clamp(path,.012,.988)).rgb;
	vec2 rock_uv=mirror_uv(vec2((pos.x+pos.z*.26)/5.7,(-pos.y+pos.z*.24)/8.5));
	vec3 granite=texture(stone,vec2(.21,0.)+rock_uv*vec2(.785,1.)).rgb;
	vec2 uv=mirror_uv(vec2(.077*pos.x+.04*pos.y,.09*pos.z+.037*pos.x));
	float wash=texture(soil,uv).g;
	float drift=clamp(wash*.45+granite.g*.68,.0,1.);
	vec3 powder=mix(vec3(.63,.77,1.),vec3(1.1,1.08,1.1),drift);
	vec3 ice=mix(vec3(.47,.59,.79),vec3(.87,.87,.96),packed.g);
	float track=1.-smoothstep(.239,.5,outside+.24*(granite.r-.42));
	vec2 woods=texture(woodland,(vec2(pos.x,-pos.z)-vec2(-60.,-20.))/vec2(120.,170.)).rg;
	track=max(track,smoothstep(.03,.93,woods.r+.32*(granite.r-.42)));
	float plaza=(1.-smoothstep(4.,8.,abs(pos.x)))*smoothstep(-3.,.5,pos.z);
	float lane=min(abs(pos.x+.29*sin(pos.z*.8)),abs(pos.z-4.-.46*pos.x));
	float cobbles=1.-smoothstep(.72,1.43,lane+.57*(granite.r-.42));
	track=mix(track,cobbles,plaza);
	vec3 snow=mix(powder,ice,track);
	snow=mix(snow,vec3(.36,.38,.54)+granite*.41,plaza*cobbles*.72);
	float cover=smoothstep(.33,.69,abs(up.y)+.41*(drift-.52));
	ALBEDO=mix(granite*vec3(.91,.97,1.14),snow,cover);
	float dent=0.;
	float rim=0.;
	if(all(greaterThanEqual(pos.xz,track_bounds.xy)) && all(lessThanEqual(pos.xz,track_bounds.zw)) && distance(pos,left_boot)<19.){
		for(int i=0;i<24;i++){
			vec2 delta=pos.xz-prints[i].xy;
			if(dot(delta,delta)<.068){
				float depth=length(prints[i].zw);
				vec2 dir=prints[i].zw/max(depth,.001);
				vec2 xy=vec2(dot(delta,vec2(dir.y,-dir.x)),dot(delta,dir));
				float toe=length((xy-vec2(0.,.069))*vec2(10.9,8.9));
				float heel=length((xy+vec2(0.,.092))*vec2(12.,13.4));
				float r=min(toe,heel);
				dent=max(dent,depth*(1.-smoothstep(.49,1.1,r)));
				rim=max(rim,depth*smoothstep(.61,.91,r)*(1.-smoothstep(.91,1.3,r))*(.65+3.1*xy.x));
			}
		}
	}
	ALBEDO*=cloud_light(pos)*(1.-.55*max(contact(left_boot),contact(right_boot)));
	ALBEDO*=1.-.33*dent+.28*rim;
	EMISSION=vec3(.061,.094,.156)*cover*(1.-dent);
	ALBEDO*=1.-woods.g*vec3(.85,.78,.62);
	EMISSION*=1.-.67*woods.g;
	ROUGHNESS=1.;
	vec3 facet=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(dot(facet,NORMAL)<0.) facet=-facet;
	NORMAL=normalize(mix(facet,NORMAL,.73));
}
