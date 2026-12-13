shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://sunlight.gdshaderinc"
uniform sampler2D valley : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 world;

float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float wash(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}

void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}

void fragment(){
	vec2 p=world.xz;
	vec3 eye=world-CAMERA_POSITION_WORLD;
	float dist=length(eye);
	vec3 view=eye/max(dist,.001);
	float graze=1.-clamp(-view.y,0.,1.);
	float close=1./(1.+dist*.04);
	// Shore distance. Matches Route.lake(), so r=1 is the waterline.
	vec2 centre=(p-vec2(-24.,-28.))/vec2(12.,13.);
	float r=length(centre)+.047*sin(.41*p.x-.36*p.y)+.029*cos(.62*p.y+.23*p.x);

	// A slow breeze swell carries finer ripples. Both fade toward the bank.
	vec2 q=p+vec2(.9*sin(p.y*.31+TIME*.11),.7*sin(p.x*.27-TIME*.09));
	float swell=sin(q.y*1.9+q.x*.55+TIME*.62)+.6*sin(q.y*3.1-q.x*1.3-TIME*.83);
	float fine=.6*sin(q.y*9.+q.x*2.3+TIME*1.5+swell*1.4)+.4*sin(q.y*13.7-q.x*5.1-TIME*1.9+swell);
	fine*=mix(.35,1.,close);
	// Calm glassy pools between drifting patches of ruffled water.
	float calm=smoothstep(.3,.68,wash(q*vec2(.21,.33)+vec2(TIME*.035,-TIME*.02))+.07*swell);

	// Deep teal in the middle, pale glacial green over the shelf.
	float shelf=smoothstep(.5,1.02,r);
	float tone=wash(p*.42+vec2(3.7,1.2));
	vec3 lake=mix(vec3(.034,.33,.44),vec3(.16,.78,.76),clamp(.06+.78*shelf+.035*swell+.1*(tone-.5),0.,1.));
	lake=mix(lake,lake*vec3(1.1,1.04,.86),.5*smoothstep(.55,.85,tone)*shelf);
	// Stones on the lake bed show through the shallows, bent by the ripples.
	float bed=wash(p*2.7+fine*.05);
	lake*=1.-.15*smoothstep(.5,.8,bed)*smoothstep(.8,.95,r)*(1.-.6*graze);

	// Mirror the painted backdrop exactly where the sky shader hangs it.
	// Ripples smear the image far more down the water than across it.
	float slope=.55*swell+.45*fine;
	float elev=max(asin(clamp(-view.y,0.,1.))+slope*(.016+.05*graze)*mix(1.5,.6,calm),0.);
	float heading=fract((atan(view.x,-view.z)+slope*.01+1.82)/TAU);
	float v=.449-elev*.667;
	float inside=smoothstep(.007,.039,heading)*(1.-smoothstep(.433,.491,heading));
	vec3 mirror=mix(textureLod(valley,vec2(.5,v),6.).rgb,textureLod(valley,vec2(.036+heading*1.948,v),1.6).rgb,inside);
	mirror=mix(mirror,vec3(.105,.32,.605),smoothstep(.41,.656,elev));
	// The far bank and its larches lay a dark, wavering band on the water.
	float beyond=max(0.,dot(normalize(centre/vec2(12.,13.)+vec2(.0001)),normalize(view.xz+vec2(.0001))));
	float bank=smoothstep(.62,.99,r+.03*slope)*beyond*graze*graze;
	mirror=mix(mirror,vec3(.06,.15,.14),.62*bank);
	// Break the image into dabs: ruffled water keeps only a silver sheen.
	float strokes=smoothstep(-.35,.45,fine+.5*swell);
	float glass=(.07+.6*pow(graze,2.2))*mix(.42,1.,calm)*mix(.62,1.,strokes);
	lake=mix(lake,mirror,clamp(glass+.25*bank,0.,.85));
	lake+=vec3(.04,.065,.075)*(1.-calm)*graze*(.6+.4*strokes);

	vec3 sun=cloud_light(world);
	float sunlit=smoothstep(.72,1.,sun.r);
	lake*=mix(vec3(1.),sun,.5);

	// Low sun: a broken golden path toward the sun, loose glints elsewhere.
	float toward=max(0.,dot(normalize(view.xz+vec2(.0001)),normalize(vec2(-1.,.42))));
	float facet=sin(q.y*17.+q.x*4.+TIME*2.1+swell*2.)*sin(q.x*6.3-q.y*2.2-TIME*.7+fine);
	float glint=smoothstep(.62,.96,facet)*mix(.45,1.,close);
	float path=pow(toward,34.)+.3*pow(toward,9.);
	lake+=vec3(.92,.66,.32)*sunlit*path*(.12+.62*glint+.3*smoothstep(1.1,2.,swell+fine));
	lake+=vec3(.5,.52,.4)*sunlit*glint*(1.-calm)*.11*graze;

	// Ripples lap an uneven shore: wet sand, thin rings and a broken foam thread.
	float edge=r+.022*(wash(p*1.6)-.5)+.007*sin(TIME*.9+p.x*.8+p.y*.6);
	lake=mix(lake,vec3(.56,.76,.6)*mix(vec3(1.),sun,.5),.4*smoothstep(.93,.995,edge));
	float rings=smoothstep(.72,1.,sin(edge*250.-TIME*1.25+3.*tone));
	lake+=vec3(.06,.07,.05)*rings*smoothstep(.9,.975,edge)*smoothstep(.3,.6,wash(p*.9+vec2(TIME*.05,0.)));
	float foam=smoothstep(.972,.992,edge)*mix(.3,1.,smoothstep(.36,.6,wash(p*3.1+vec2(0.,TIME*.06))));
	lake=mix(lake,vec3(.86,.88,.76)*mix(vec3(1.),sun,.6),.5*foam);
	// Broken wakes spreading out from the cascade.
	float splash=length((p-vec2(-25.,-38.5))*vec2(.72,1.));
	if(splash<5.) {
		float turbulence=wash(2.5*p+vec2(TIME*.71,-TIME*.98));
		float spray=1.-smoothstep(.48,2.05,splash+turbulence*.64);
		float wake=smoothstep(.57,.98,sin(splash*10.-TIME*5.7+turbulence*2.7));
		lake=mix(lake,vec3(.85,.96,.93),min(.9,spray+.43*wake*(1.-smoothstep(1.,4.9,splash))));
	}
	ALBEDO=lake;
}
