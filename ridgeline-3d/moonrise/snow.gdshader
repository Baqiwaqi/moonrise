shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords, depth_draw_never, fog_disabled;
uniform vec4 drift;
uniform float breeze=.3;
varying float strength;
void vertex(){
	vec3 box=vec3(20.,15.,20.);
	vec3 base=INSTANCE_CUSTOM.xyz*box;
	float seed=INSTANCE_CUSTOM.w;
	float t=drift.w;
	float phase=seed*130.+t*1.41;
	vec3 p=base+vec3(t*.41+(.26+.78*breeze)*sin(phase),-t*(.74+.78*seed)+.09*sin(phase),-.21*t+.33*cos(phase*.72));
	vec3 local=mod(p-drift.xyz+box*.5,box)-box*.5;
	float near_eye=distance(drift.xyz+local,CAMERA_POSITION_WORLD);
	float r=(.019+.048*seed*seed)*(1.+.22*cos(phase*3.));
	strength=(.61+.56*breeze)*(1.-smoothstep(.64,1.,length(local*2./box)))*smoothstep(1.1,2.75,near_eye);
	vec2 corner=UV-.5;
	VERTEX=drift.xyz+local+(INV_VIEW_MATRIX[0].xyz*corner.x-INV_VIEW_MATRIX[1].xyz*corner.y*1.18)*r;
}
void fragment(){
	ALBEDO=vec3(.85,.94,1.);
	ALPHA=strength*(1.-smoothstep(.16,.5,length(UV-.5)))*.89;
}
