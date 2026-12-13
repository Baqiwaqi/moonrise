shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform sampler2D stone : source_color,filter_linear_mipmap,repeat_disable;
uniform float danger;
uniform float radius;
uniform vec2 offset;
varying vec3 here;
varying vec3 n;
void vertex(){here=VERTEX;n=NORMAL;}
void fragment(){
	vec2 q=mix(here.xy,here.zy,abs(n.x));
	q=mix(q,here.xz,abs(n.y));
	vec2 duv=1.-abs(mod(q*.23+offset,2.)-1.);
	vec3 paint=texture(stone,vec2(.21,0.)+duv*vec2(.785,1.)).rgb;
	vec3 ink=COLOR.rgb*(.62+paint*.86);
	float frost=step(-.06,here.y);
	float rim=smoothstep(.72,1.03,length(here.xz)/radius+.20*(paint.g-.36));
	float drift=smoothstep(.12,.58,paint.r+.04*here.x);
	vec3 snow=mix(vec3(.41,.57,.87),vec3(.95,.91,1.),drift);
	snow=mix(snow,vec3(.96,1.,1.15),rim);
	ink=mix(ink,snow,frost);
	ALBEDO=mix(ink,vec3(1.,.28,.14),.66*danger);
	EMISSION=snow*vec3(.18,.22,.33)*frost+danger*vec3(.52,.095,.006);
	ROUGHNESS=1.;
}
