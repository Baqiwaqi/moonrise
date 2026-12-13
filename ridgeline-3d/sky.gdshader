shader_type sky;
uniform sampler2D valley : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D distance_view : source_color, filter_linear_mipmap, repeat_disable;
void sky(){
	// Unroll two painted views around the horizon. Overlap the treelines
	// at the two joins so a turn never flips the mountain silhouettes.
	vec3 dir=normalize(EYEDIR);
	float angle=atan(dir.x,-dir.z);
	float elev=asin(clamp(dir.y,-1.,1.));
	float heading=fract((angle+1.82)/TAU);
	float v=.449-elev*.667;
	float u=heading<.85 ? heading : heading-1.;
	vec3 a=texture(valley,vec2(.036+u*1.948,v)).rgb;
	float reverse=heading<.38 ? heading+1. : heading;
	// Only the distant cirque belongs above the 3D foothills. Keep the
	// painted foreground path and tree trunks below the playable horizon.
	float ridge_u=.14+.38*(reverse-.432)+.282*smoothstep(.66,1.075,reverse);
	vec3 b=texture(distance_view,vec2(ridge_u,.06+v*.72)).rgb;
	b=mix(b,vec3(.55,.71,.83),.54*smoothstep(.03,.38,-elev));
	float join=smoothstep(.433,.491,heading)*(1.-smoothstep(.007,.039,heading-1.));
	if(heading<.039) join=1.-smoothstep(.007,.039,heading);
	vec3 sky=mix(a,b,join);
	sky=mix(sky,vec3(.105,.32,.605),smoothstep(.41,.656,elev));
	sky=mix(sky,vec3(.063,.141,.184),smoothstep(.76,1.05,-elev));
	COLOR=sky;
}
