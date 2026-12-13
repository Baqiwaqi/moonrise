shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float time;
float hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float wash(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
void vertex() {
	vec3 axis=normalize(cross(vec3(0.,1.,0.),CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz));
	vec3 p=MODEL_MATRIX[3].xyz+axis*VERTEX.x+vec3(0.,VERTEX.y,0.);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment() {
	vec2 p=vec2(2.*UV.x-1.,1.-UV.y);
	float t=time*1.63;
	float drift=wash(vec2(2.6*p.x,4.*p.y-t*2.));
	p.x+=p.y*(.25-drift*.67);
	float a=wash(vec2(p.x*6.,p.y*3.-t*3.1));
	float b=wash(vec2(p.x*14.,p.y*5.-t*5.3));
	float energy=.78-.95*p.y-abs(p.x)*(.77+.3*p.y)+.54*(a-.5)+.19*(b-.5)+.34*(drift-.54);
	vec3 fire=mix(vec3(1.,.207,.034),vec3(1.,.64,.075),smoothstep(.0,.28,energy));
	fire=mix(fire,vec3(1.,.99,.70),smoothstep(.26,.64,energy));
	ALBEDO=fire;
	ALPHA=smoothstep(-.066,.054,energy)*smoothstep(.0,.09,p.y)*(1.-smoothstep(.81,1.,p.y));
}
