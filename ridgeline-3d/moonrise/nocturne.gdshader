shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float daybreak=0.;
uniform float curtain=0.;
float grain(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z)-.5;
}
void fragment(){
	vec2 p=SCREEN_UV;
	vec3 c=texture(scene,p).rgb;
	float l=dot(c,vec3(.25,.65,.1));
	c=mix(vec3(l),c,1.18);
	c=(c-.4)*1.09+.4;
	c+=vec3(.025,.037,.103)*(1.-smoothstep(.08,.47,l));
	c+=vec3(.045,.016,-.025)*smoothstep(.48,.91,l);
	c+=daybreak*vec3(.049,.016,-.025);
	c+=grain(FRAGCOORD.xy)*.026+grain(floor(FRAGCOORD.xy/2.))*.016;
	c*=1.-.26*smoothstep(.22,.74,length(p-.5));
	COLOR=vec4(mix(clamp(c,.018,1.),vec3(.059,.069,.17),curtain),1.);
}
