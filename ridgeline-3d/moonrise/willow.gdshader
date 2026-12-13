shader_type spatial;
render_mode cull_disabled, unshaded;
uniform float time;
uniform float bloom;
varying vec3 tint;
void vertex(){
	vec4 seed=INSTANCE_CUSTOM;
	float t=time+seed.w*6.283;
	float open=smoothstep(seed.z*.73,seed.z*.73+.27,bloom);
	float breeze=sin(t*1.35+MODEL_MATRIX[3].x)+.53*cos(time*2.7+MODEL_MATRIX[3].z);
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	p.x+=.12*breeze*seed.x;
	p.z+=.078*sin(t*1.6)*seed.x;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
	vec3 frost=mix(vec3(.12,.27,.54),vec3(.69,.98,1.),seed.y);
	vec3 autumn=mix(vec3(.93,.22,.07),vec3(1.,.923,.36),seed.y);
	tint=mix(frost,autumn,open)*(.83+.17*sin(t*1.32)+.12*NORMAL.y);
	tint+=vec3(.48,.43,.28)*pow(max(0.,cos(t*2.3)),28.)*seed.y;
}
void fragment(){ ALBEDO=tint; }
