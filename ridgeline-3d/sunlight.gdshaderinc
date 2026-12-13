// The same slow cloud shadows travel over the needles, scree and meadow.
vec3 cloud_light(vec3 world){
	vec2 p=world.xz+vec2(1.,-.42)*world.y/.92+vec2(.46,.19)*TIME;
	float ink=sin(.127*p.x+.071*p.y)+.68*sin(.159*p.y-.066*p.x)+.33*cos(.31*p.x+.21*p.y);
	return mix(vec3(.76,.84,.97),vec3(1.03,1.,.975),smoothstep(-1.5,.4,ink));
}
