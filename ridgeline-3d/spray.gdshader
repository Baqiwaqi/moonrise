shader_type spatial;
render_mode unshaded, cull_disabled;
varying float life;
void vertex(){
	life=fract(UV2.x+TIME*(.61+.28*UV2.y));
	vec2 corner=UV-.5;
	vec3 centre=VERTEX-vec3(corner,0.);
	centre+=vec3(cos(UV2.x*51.)*.51,UV2.y*1.16,.35)*life;
	VERTEX=centre+mat3(INV_VIEW_MATRIX)*vec3(corner*(1.+life),0.);
}
void fragment(){
	ALBEDO=vec3(.87,.96,1.);
	ALPHA=.39*sin(life*PI)*(1.-smoothstep(.06,.5,length(UV-.5)));
}
