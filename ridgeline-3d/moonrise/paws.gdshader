shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float reached;
varying float along;
void vertex(){
	along=INSTANCE_CUSTOM.x;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float print_shape=length((p-vec2(0.,.29))*vec2(1.,1.22))-.48;
	p.x=abs(p.x);
	print_shape=min(print_shape,length((p-vec2(.21,-.51))*vec2(1.,.75))-.17);
	print_shape=min(print_shape,length((p-vec2(.58,-.26))*vec2(1.,.81))-.156);
	ALBEDO=mix(vec3(.12,.22,.46),vec3(.69,.94,1.),smoothstep(-.075,.055,print_shape));
	ALPHA=.77*(1.-smoothstep(.01,.12,print_shape))*smoothstep(-.008,.002,reached-along);
}
