shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float style;
varying vec2 local;
void vertex(){local=VERTEX.xy;}
void fragment(){
	vec3 ink=COLOR.rgb;
	float veins=smoothstep(.04,.69,ink.r-ink.b);
	float light=smoothstep(.26,.97,ink.g);
	vec3 dye=mix(vec3(.13,.47,.97),vec3(.39,1.,.92),light);
	if(style>1.5) dye=mix(vec3(.68,.13,.61),vec3(1.,.68,.78),light);
	if(style>2.5) {
		float wave=.5+.5*cos(7.*local.x+3.*local.y-2.7*TIME);
		dye=mix(vec3(.56,.28,1.),vec3(.17,1.,.83),wave)+.23*light;
	}
	ALBEDO=mix(ink,dye,veins);
}
