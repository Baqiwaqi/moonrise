shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform float core = 0.0;
uniform float twinkle = 0.0;
varying float visibility;
void vertex() {
	float radius = length(MODEL_MATRIX[0].xyz);
	if (twinkle>0.) {
		float phase=dot(MODEL_MATRIX[3].xyz, vec3(9.7, 2.3, 5.2));
		radius*=1.+twinkle*sin(2.07*TIME+phase);
	}
	visibility=smoothstep(1.3,2.95,length(MODELVIEW_MATRIX[3].xyz));
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX[3] + vec4(VERTEX.xy * radius, 0., 0.));
}
void fragment() {
	vec2 p = UV * 2. - 1.;
	float d = length(p);
	float a = pow(max(0., 1.-d), 3.);
	float spark = exp(-65.*min(abs(p.x),abs(p.y))) * a;
	ALBEDO = COLOR.rgb;
	ALPHA = visibility * COLOR.a * (a + core * (spark + 2.5 * (1.-smoothstep(.0,.109,d))));
}
