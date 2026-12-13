shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment(){
	float x=UV.x+.023*sin(23.*UV.y-4.*TIME+9.*UV.x);
	float t=UV.y-TIME*.77;
	float streak=.36*sin(32.*x+7.*t)+.24*sin(66.*x-9.*t)+.25*sin(14.*x+27.*t);
	float spray=smoothstep(.72,1.,UV.y);
	float foam=smoothstep(-.75,.71,streak+.16*sin(47.*t+20.*x)+.57*spray);
	vec3 water=mix(vec3(.39,.73,.77),vec3(.97,.98,.92),foam);
	ALBEDO=water*mix(vec3(.61,.78,.9),vec3(1.),smoothstep(.03,.46,UV.y));
	ALPHA=mix(.63,.98,foam)*smoothstep(0.,.16,min(x,1.-x)+.079*streak);
}
