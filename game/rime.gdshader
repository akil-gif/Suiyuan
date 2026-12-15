shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	float edge=1.-abs(dot(NORMAL,VIEW));
	float noise=.5+.5*sin(pos.y*347.+pos.x*33.+sin(120.*pos.y));
	ALBEDO=vec3(.36,.49,.65)*(.58+.36*noise);
	ROUGHNESS=.16+noise*.12;
	ALPHA=.43+.39*edge+.14*noise;
	RIM=.49;
	SPECULAR=.87;
	EMISSION=vec3(.066,.09,.10)*edge;
}
