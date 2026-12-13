shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D valley : source_color, filter_linear_mipmap, repeat_disable;
uniform float daybreak=0.;
uniform float time=0.;
uniform vec4 shoal[5];
uniform vec4 skaters[4];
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
	vec3 view=normalize(world-CAMERA_POSITION_WORLD);
	float r=length((p-vec2(-24.,-28.))/vec2(12.,13.))+.047*sin(.41*p.x-.36*p.y)+.029*cos(.62*p.y+.23*p.x);
	float shore=wash(p*.76)+.44*wash(p*3.1);
	float ice=smoothstep(.76,.815,r+.12*(shore-.7));
	float glacial=wash(p*.32);
	float ripple=wash(p*vec2(1.3,4.)+vec2(.13,-.51)*time);
	float ripple2=wash(p*vec2(3.2,1.3)+vec2(.42,.26)*time);
	float wobble=(ripple+ripple2-1.)*(1.-ice);
	float elev=asin(clamp(-view.y,0.,1.))+.052*wobble;
	float heading=fract((atan(view.x,-view.z)+wobble*.02+1.82)/TAU);
	float inside=smoothstep(.007,.039,heading)*(1.-smoothstep(.433,.491,heading));
	vec3 mirror=textureLod(valley,vec2(.036+heading*1.948,.449-elev*.667),2.1).rgb;
	vec3 distant=mix(vec3(.29,.26,.56),vec3(.11,.15,.37)+mirror*vec3(.55,.38,.72),inside);
	vec3 deep=mix(vec3(.033,.144,.295),vec3(.051,.43,.48),glacial+.15*wobble);
	vec3 lake=mix(deep,distant,.7*(1.-smoothstep(0.,.72,-view.y)));
	lake+=vec3(.34,.61,.77)*smoothstep(.41,.89,wobble)*.72;
	// Mirror the folds of the sky ribbon. Short ripples break the light
	// across the surface and leave the water dark under the far bank.
	float angle=atan(view.x,-view.z)+.023*wobble;
	float arch=.29+.06*sin(angle*5.)+.047*cos(angle*8.);
	float veil=smoothstep(arch-.055,arch+.015,elev)*exp(-6.*abs(elev-arch));
	float streak=.64+.17*sin(153.*angle)+.14*sin(62.*angle);
	lake*=vec3(.69,.75,.93);
	lake+=vec3(.05,.35,.34)*veil*streak;
	lake+=vec3(.38,.09,.38)*veil*streak*smoothstep(.22,.62,elev);
	vec2 m=vec2(angle-.202,elev-.319);
	float crescent=(1.-smoothstep(.096,.109,length(m)))*smoothstep(.089,.1,length(m-vec2(.042,.041)));
	lake+=vec3(.94,.74,.36)*(.87*crescent+.33*exp(-7.*length(m)));
	float sun=length(vec2(angle+2.25,elev-.285));
	vec3 morning=mix(vec3(.7,.44,.49),vec3(.12,.33,.51),smoothstep(.05,.64,elev));
	morning+=vec3(.87,.5,.18)*exp(-6.*sun)+vec3(.24,.17,.1)*wobble;
	lake=mix(lake,mix(deep,morning,.8),daybreak);
	lake*=.67+.33*smoothstep(.034,.18,elev+.04*wobble);
	// Gold and mint fish slip just under the surface. The fins bend
	// further than the head, with a pair of broken ripples behind each tail.
	for(int i=0;i<5;i++){
		vec2 delta=p-shoal[i].xy;
		if(dot(delta,delta)>3.6) continue;
		vec2 dir=shoal[i].zw;
		vec2 uv=vec2(dot(delta,dir),dot(delta,vec2(dir.y,-dir.x)));
		float tail=smoothstep(.0,.69,-uv.x);
		uv.y+=tail*.096*sin(time*6.+uv.x*7.+float(i))+.048*wobble;
		float body=1.-smoothstep(.85,1.12,length(uv*vec2(2.45,7.6)));
		float fin=(1.-smoothstep(.02,.07,abs(abs(uv.y)+.41*(uv.x+.39))))*smoothstep(.23,.44,-uv.x)*(1.-smoothstep(.59,.7,-uv.x));
		float wake=(1.-smoothstep(.006,.039,abs(abs(uv.y)+.31*uv.x+.03*wobble)))*smoothstep(.17,.57,-uv.x)*(1.-smoothstep(.58,1.55,-uv.x));
		vec3 hue=i%2==0?vec3(1.,.51,.12):vec3(.15,.93,.87);
		lake+=hue*(body*.65+fin*.45+exp(-3.9*length(uv))*.58)+vec3(.17,.35,.37)*wake;
	}
	// Thin plates of ice gather against the shore. Keep the plunge pool open.
	float spray=length(p-vec2(-25.,-38.5));
	vec3 crust=mix(vec3(.23,.48,.67),vec3(.77,.85,1.),smoothstep(.01,.98,shore*.67+2.7*(r-.76)));
	crust+=vec3(.2,.19,.15)*(1.-smoothstep(.0,.015,abs(.55-wash(p*1.2))));
	lake=mix(lake,crust,ice*smoothstep(1.5,4.,spray));
	lake=mix(lake,vec3(.69,.94,1.),(1.-smoothstep(.5,2.7,spray+.7*wobble))*(.62+.4*ripple));
	// Clear blue ice over the shoal, feathered into the snowy banks.
	vec2 sheet=p-vec2(-25.25,-28.);
	float rim=1.-smoothstep(7.13,8.37,length(sheet)+.32*(shore-.66));
	float grain=wash(p*vec2(4.,.53));
	float scratches=1.-smoothstep(.0,.024,abs(wash(p*.8+grain*.04)-.53));
	vec3 glaze=mix(vec3(.065,.19,.39),vec3(.35,.68,.78),.63*glacial+.14*grain);
	glaze+=.079*scratches+vec3(.23,.18,.12)*daybreak;
	lake=mix(lake,glaze,.54*rim);
	// Soft contact at the blades and a broken reflection of each coat.
	for (int i=0;i<4;i++){
		vec2 rel=p-skaters[i].xy;
		if (dot(rel,rel)>6.25) continue;
		vec2 blade=skaters[i].zw;
		vec2 local=vec2(dot(rel,vec2(blade.y,-blade.x)),dot(rel,blade));
		float contact=1.-smoothstep(.02,.43,dot(local,local*vec2(.95,1.6)));
		lake*=1.-.52*contact;
		vec2 toward_eye=-view.xz/max(length(view.xz),.01);
		float side=dot(rel,vec2(-toward_eye.y,toward_eye.x))+.07*(grain-.5);
		float along=dot(rel,toward_eye);
		float reach=clamp(length(view.xz)/max(.2,-view.y),.2,1.67);
		float weight=(1.-smoothstep(.015,.16,side*side))*smoothstep(-.1,.19,along);
		weight*=1.-smoothstep(.73,1.5,along/reach);
		vec3 coat=i==3?vec3(.59,.047,.05):(i==1?vec3(.36,.04,.32):vec3(.01,.22,.21));
		lake=mix(lake,mix(vec3(.018,.035,.078),coat,smoothstep(.55,.97,along/reach)),weight*(.27+.26*grain));
	}
	ALBEDO=lake;
}
