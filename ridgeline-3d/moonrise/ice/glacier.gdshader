shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D stone : source_color, filter_linear_mipmap,repeat_disable;
uniform vec3 climber;
uniform vec3 contacts[4];
varying vec3 p;

void vertex() {
	p=VERTEX;
}

void fragment() {
	vec2 uv=vec2(p.x+.066*sin(p.y*2.+p.x),p.y);
	vec3 grain=texture(stone,vec2(.21,0.)+vec2(.78,1.)*(1.-abs(mod(uv*vec2(.47,.095),2.)-1.))).rgb;
	// The paint texture is sampled in linear space. Let the brighter
	// strokes scatter light through the ice and the thin seams catch it.
	float frost=smoothstep(.15,.38,grain.r+.07*grain.b);
	float flutes=pow(abs(sin(uv.x*31.+grain.b*2.6)),9.);
	float scar=abs(sin(p.y*2.4+p.x*1.6+grain.r*2.8));
	float vein=(1.-smoothstep(.0,.046,scar))*smoothstep(.073,.21,grain.g);
	vec3 ice=mix(vec3(.019,.109,.32),vec3(.21,.76,.83),COLOR.r);
	ice=mix(ice,vec3(.61,.85,.98),.36*frost+.083*flutes+.29*vein);
	float sky=smoothstep(5.2,7.74,p.y+.32*grain.r);
	float scatter=.07+.17*COLOR.r+.05*vein+.058*frost;
	vec3 light=ice*scatter+sky*vec3(.085,.048,.052);
	if(COLOR.g>.7) {
		ice=mix(vec3(.71,.81,1.),vec3(.98),grain.r);
		light=ice*.21;
	}
	// Local contact shadows follow the tools and the toe points even
	// when the ice is outside the trail camera's shadow cascades.
	vec3 shade=(p-climber+vec3(.08,.09,.0))*vec3(1.48,.93,1.35);
	float occlusion=.39*(1.-smoothstep(.0,1.31,dot(shade,shade)));
	for (int i=0;i<4;i++) {
		vec3 d=p-contacts[i];
		occlusion+=.41*(1.-smoothstep(.0,.037,dot(d,d)));
	}
	float visibility=1.-min(.68,occlusion);
	ALBEDO=ice*visibility;
	EMISSION=light*visibility;
}
