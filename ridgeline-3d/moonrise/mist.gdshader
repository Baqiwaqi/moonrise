shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void vertex() {
	float r=length(MODEL_MATRIX[0].xyz);
	POSITION=PROJECTION_MATRIX*(MODELVIEW_MATRIX[3]+vec4(VERTEX.xy*r,0.,0.));
}
void fragment(){
	vec2 p=UV*2.-1.;
	float fade=1.-smoothstep(.06,1.,length(p));
	ALBEDO=COLOR.rgb;
	ALPHA=COLOR.a*fade*fade;
}
