shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D noise_map : repeat_enable,filter_linear_mipmap;
uniform float frost=0.;
uniform float ripe=.0;
uniform float power=.75;
varying vec3 world;
varying flat float part;
varying float seed;
void vertex(){
	part=UV2.x;
	seed=fract(.724*UV2.y+INSTANCE_CUSTOM.y);
	float phase=INSTANCE_CUSTOM.x*6.28;
	float a=VERTEX.y;
	if(part<1.25){
		float tip=part>.5?UV.y:0.;
		float sway=sin(1.39*TIME+phase+VERTEX.z*3.1);
		VERTEX.x+=a*(.007*sway+.084*frost);
		VERTEX.y*=1.-.22*frost;
		VERTEX.y-=frost*tip*.043;
	}else{
		VERTEX.x+=a*.007*sin(1.39*TIME+phase+VERTEX.z*3.1);
		if(frost>.5)VERTEX=vec3(0.);
	}
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float grain=texture(noise_map,world.xy*3.+world.zy*.49).r;
	float fine=texture(noise_map,UV*1.9).r;
	float shine=.25;
	vec3 base;
	float rough=.738;
	if(part<.5){
		base=mix(vec3(.077,.134,.017),vec3(.181,.24,.043),grain);
		base*=.68+.25*fine+.16*sin(UV.x*34.);
	}else if(part<1.5||part>3.5){
		vec2 p=vec2(abs(UV.x-.5)*2.,UV.y);
		float mid=1.-smoothstep(.009,.065,p.x);
		float cell=fract(6.2*p.y-1.34*p.x-.36*p.x*p.x+fine*.073);
		float vein=(1.-smoothstep(.014,.092,abs(cell-.5)))*(1.-p.x);
		float secondary=abs(fract(14.*p.y+4.*p.x)-.5);
		float rib=mid+.65*vein+.135*(1.-smoothstep(.0,.086,secondary));
		float edge=smoothstep(.83,.998,p.x);
		base=mix(vec3(.021,.078,.008),vec3(.115,.221,.026),seed);
		base*=.54+.52*p.y+.31*grain+.21*fine;
		base+=vec3(.104,.132,.018)*rib+vec3(.016,.012,.001)*edge;
		NORMAL=normalize(NORMAL+vec3((.5-fine)*.23,(.5-grain)*.12,rib*.053));
		rough=.72-.163*grain;
		shine=.13;
	}else if(part<2.5){
		float blush=smoothstep(.245,.71,seed*.485+.123*grain+.536*ripe-.098*UV.y);
		float stem=smoothstep(.825,.967,UV.y);
		base=mix(vec3(.129,.213,.03),vec3(.559,.097,.007),smoothstep(.04,.74,blush));
		base=mix(base,vec3(.542,.014,.003),smoothstep(.54,.91,blush));
		base=mix(base,vec3(.158,.113,.018),stem*.52);
		base*=.81+.32*grain+.094*fine;
		rough=.34+.087*fine;
		shine=.348;
	}else{
		base=vec3(.805,.426,.013);
	}
	if(frost>.01)base=mix(base,vec3(.129,.072,.019)*(.49+grain),frost*(.68+seed*.27));
	ALBEDO=base;
	ROUGHNESS=rough;
	SPECULAR=shine;
	EMISSION=base*(.079+.145*power)*(1.-.71*frost);
}
