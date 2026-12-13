shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
float grain(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z)-.5;
}
void fragment(){
	vec2 p=SCREEN_UV;
	vec3 c=texture(scene,p).rgb;
	float l=dot(c,vec3(.25,.65,.1));
	// Cool blue ink in the shadows, warm paper through sunlit areas.
	c=mix(vec3(l),c,1.14);
	c=(c-.45)*1.087+.45;
	c+=vec3(.008,.04,.063)*(1.-smoothstep(.15,.55,l));
	c+=vec3(.055,.014,-.028)*smoothstep(.48,.91,l);
	float paper=grain(FRAGCOORD.xy)*.032+grain(floor(FRAGCOORD.xy/2.))*.019;
	c+=paper;
	c*=1.-.145*smoothstep(.15,.72,length(p-.5));
	COLOR=vec4(clamp(c,.018,1.),1.);
}
