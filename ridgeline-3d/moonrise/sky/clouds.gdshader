shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
uniform float time;
uniform vec3 deep;
uniform vec3 light;
varying vec3 world;
float h(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float mist(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(h(i),h(i+vec2(1.,0.)),f.x),mix(h(i+vec2(0.,1.)),h(i+vec2(1.)),f.x),f.y);
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=world.xz*.07+vec2(.036,.012)*time;
	float body=mist(p)+.42*mist(p*2.7)+.17*mist(p*7.7)+.084*mist(p*16.);
	float high=smoothstep(.35,1.18,body);
	vec3 fog=mix(deep,light,high);
	fog+=vec3(.084,.045,.02)*smoothstep(.85,1.18,body);
	float r=length(world.xz-CAMERA_POSITION_WORLD.xz);
	ALBEDO=mix(fog,mix(light,vec3(.53,.43,.77),.43),smoothstep(12.,102.,r));
	ALPHA=1.-smoothstep(29.,95.,r+10.*body);
}
