shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float curl;
uniform float sway;
uniform float lift;
void vertex(){
	// Bend a single tapered brush around an arc from the base of the tail.
	float u=UV.y;
	float ang=sway+curl*u;
	float k=max(.001,curl);
	vec3 pivot=vec3((cos(sway)-cos(ang))*.86/k, u*(lift+.2*u), (sin(ang)-sin(sway))*.86/k);
	vec3 tangent=normalize(vec3(sin(ang),lift+.4*u,cos(ang)));
	vec3 edge=vec3(cos(ang),0.,-sin(ang));
	mat3 frame=mat3(edge,cross(tangent,edge),tangent);
	VERTEX=pivot+frame*vec3(VERTEX.xy,0.);
	NORMAL=frame*NORMAL;
}
void fragment(){
	float tip=smoothstep(.72,.76,UV.y+.037*cos(UV.x*31.416));
	ALBEDO=mix(mix(vec3(.58,.13,.06),vec3(.99,.34,.06),UV.y),vec3(1.,.925,.792),tip);
	EMISSION=ALBEDO*.26;
	ROUGHNESS=1.;
}
