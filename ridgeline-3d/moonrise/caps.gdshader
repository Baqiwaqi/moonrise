shader_type spatial;
render_mode unshaded, cull_disabled;
varying float distance_to_eye;
void vertex(){
	distance_to_eye=distance(CAMERA_POSITION_WORLD,VERTEX);
}
void fragment(){
	// Keep the foreground clear on the switchbacks and while turning the camera.
	float fade=smoothstep(1.7,3.8,distance_to_eye);
	float dither=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
	if(fade<dither) discard;
	ALBEDO=COLOR.rgb;
}
