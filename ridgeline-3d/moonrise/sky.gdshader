shader_type sky;
uniform float daybreak=0.;
uniform float crossing=0.;
uniform float altitude=0.;
uniform sampler2D valley : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D distance_view : source_color, filter_linear_mipmap, repeat_disable;
void sky(){
	// Unroll two painted views around the horizon. Overlap the treelines
	// at the two joins so a turn never flips the mountain silhouettes.
	vec3 dir=normalize(EYEDIR);
	float angle=atan(dir.x,-dir.z);
	float elev=asin(clamp(dir.y,-1.,1.))+.018*crossing;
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
	float l=dot(sky,vec3(.26,.64,.1));
	float high=smoothstep(.04,.53,elev);
	vec3 dusk=mix(vec3(.085,.112,.29),vec3(.71,.49,.79),l);
	dusk+=vec3(.32,.08,-.14)*smoothstep(.70,1.,l);
	dusk+=.44*(sky-l);
	dusk=mix(dusk,vec3(.035,.059,.206),high*.93);
	float original=elev;
	elev+=.235*crossing;
	float arch=.29+.06*sin(angle*5.)+.047*cos(angle*8.);
	float veil=smoothstep(arch-.04,arch+.015,elev)*exp(-6.*abs(elev-arch));
	dusk+=mix(vec3(.08,.54,.51),vec3(.44,.16,.53),smoothstep(.26,.56,elev))*veil*(.65+.08*sin(angle*153.)+.11*sin(angle*62.));
	vec2 cells=vec2(angle,elev)*37.;
	vec2 n=fract(sin(vec2(dot(floor(cells),vec2(57.,17.)),dot(floor(cells),vec2(13.,89.))))*1354.);
	float star=1.-smoothstep(.001,.043,length(fract(cells)-.78*n-.11));
	dusk+=star*step(.76,n.x)*smoothstep(.09,.34,elev);
	vec2 m=vec2(angle-.202+.043*crossing,elev-.319+.057*crossing);
	m*=1.+.54*crossing;
	float r=length(m);
	dusk+=vec3(.45,.32,.11)*exp(-9.*r);
	dusk=mix(dusk,vec3(.596,.553,.898),altitude*(1.-smoothstep(-.4,.01,original)));
	float crescent=(1.-smoothstep(.103,.105,r))*smoothstep(.092,.094,length(m-vec2(.042,.041)));
	vec3 night=mix(dusk,vec3(1.,.959,.719),crescent);
	vec3 rose=mix(vec3(.19,.168,.36),vec3(1.,.756,.55),l)+.34*(sky-l);
	rose=mix(rose,vec3(.28,.531,.815),smoothstep(.15,.83,elev));
	float sun=length(vec2(angle+2.25,elev-.12-.165*daybreak));
	rose+=vec3(.48,.26,.086)*exp(-3.2*sun);
	rose+=vec3(.68,.42,.25)*exp(-12.*sun);
	rose=mix(rose,vec3(1.,.994,.82),1.-smoothstep(.081,.084,sun));
	rose=mix(rose,vec3(1.,.74,.61),altitude*(1.-smoothstep(-.4,.01,original)));
	COLOR=mix(night,rose,daybreak);
}
