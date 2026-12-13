shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float airborne;
void fragment(){
	float r=length(UV-.5)*2.;
	float ring=1.-smoothstep(.02,.068,abs(r-.78));
	ALBEDO=mix(vec3(.09,.064,.21),vec3(1.,.51,.06),airborne*ring);
	ALPHA=.64*(1.-smoothstep(.22,.96,r))+.86*airborne*ring;
}
