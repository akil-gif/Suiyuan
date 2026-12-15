shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled;
uniform vec3 left=vec3(.124,.031,.065);
uniform vec3 right=vec3(-.124,.031,.065);
varying vec2 spot;
void vertex(){ spot=VERTEX.xz; }
float contact(vec2 p, vec3 foot){
	vec2 v=(p-foot.xz)/vec2(.103,.199);
	return (1.-smoothstep(.0,1.11,length(v)))*(.86-.61*smoothstep(.05,.162,foot.y));
}
void fragment(){
	float ca=contact(spot,left);
	float cb=contact(spot,right);
	float a=length(spot/vec2(.44,.53));
	float core=(1.-smoothstep(.05,1.31,a))*.47;
	float feather=.28*(1.-smoothstep(.0,1.,length((spot-vec2(-.08,-.04))/vec2(.7,.68))));
	ALPHA=clamp(core+feather+ca+cb,0.,.954);
	ALBEDO=vec3(.003,.0027,.0035);
}
