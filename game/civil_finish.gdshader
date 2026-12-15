shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D cast_Diffuse:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D cast_nor_gl:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D cast_Rough:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D facing_Diffuse:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D facing_nor_gl:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D facing_Rough:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D iron_Diffuse:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D iron_nor_gl:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D iron_Rough:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D oxidation:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D salt:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D noise_map:repeat_enable,filter_linear_mipmap;
varying vec3 point;
varying vec3 dir;
varying flat float kind;
varying flat float seed;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	dir=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	kind=UV2.x;
	seed=UV2.y;
}
void fragment(){
	vec3 n=abs(normalize(dir));
	bool up=n.y>max(n.x,n.z);
	vec3 t=(up||n.z>=n.x)?vec3(1.,.0,.0):vec3(.0,.0,1.);
	vec3 b=up?vec3(.0,.0,-1.):vec3(.0,1.,.0);
	vec2 xy=vec2(dot(t,point),-dot(b,point));
	vec2 uv=xy*.486+vec2(.491,.318)*seed;
	float a=texture(noise_map,xy*.224).r;
	float b1=texture(noise_map,xy*1.442).r;
	float bleed=texture(noise_map,xy*vec2(2.72,.154)).r;
	vec3 crust=texture(oxidation,uv*2.38).rgb;
	float streak=smoothstep(.42,.68,.38*bleed+.35*crust.g+.27*a);
	float base=1.-smoothstep(.02,.63+.44*b1,point.y);
	float damp=clamp((.37+.42*base)*smoothstep(.28,.67,.27*a+.49*b1+.24*bleed)+.137*streak,.0,1.);
	vec2 bump=vec2(0.);
	vec3 rgb=COLOR.rgb;
	float r=.71;
	float m=0.;
	float occlusion=.0;
	if(kind==1.||kind==4.||kind==5.||kind==9.){
		vec2 paint=uv*1.57;
		vec3 plate=texture(iron_Diffuse,paint).rgb;
		bump=texture(iron_nor_gl,paint).xy*2.-1.;
		float fatigue=texture(iron_Rough,paint).r;
		float oxide=smoothstep(.361,.58,.32*crust.r+.26*fatigue+.21*bleed+.21*a);
		if(kind==4.)oxide=.4+.6*oxide;
		rgb*=.589+.64*plate+.16*streak;
		rgb=mix(rgb,crust*vec3(.822,.676,.59),oxide*.689);
		r=.25+.446*fatigue+.18*oxide;
		m=kind==5.?.342:.671;
		if(kind==9.){rgb*=.28;m=.061;r=.649;}
		bump*=.712;
	}else if(kind==2.||kind==8.){
		vec3 snow=texture(salt,uv*1.443).rgb;
		rgb*=.584+.436*snow.r+.124*b1;
		bump=(texture(cast_nor_gl,uv).rg*2.-1.)*.166;
		r=kind==2.?.724:.193;
		damp*=.229;
		if(kind==8.){
			rgb=mix(rgb*.576,vec3(.869,.928,.946),pow(1.-max(.0,dot(NORMAL,VIEW)),2.33));
			m=.271;
		}
	}else{
		if(kind==7.){
			vec2 form=xy*.27;
			vec3 colour=texture(facing_Diffuse,form).rgb;
			rgb*=colour*1.684;
			bump=(texture(facing_nor_gl,form).rg*2.-1.)*.851;
			r=.312+.514*texture(facing_Rough,form).r;
		}else{
			vec3 stone=texture(cast_Diffuse,uv).rgb;
			rgb*=.188+1.323*stone;
			bump=(texture(cast_nor_gl,uv).rg*2.-1.)*.58;
			r=.321+.523*texture(cast_Rough,uv).r;
		}
		float lime=smoothstep(.481,.768,a*.41+bleed*.46+b1*.13);
		rgb*=.84+.286*a+.194*lime-.22*streak;
		rgb=mix(rgb,crust*.787,streak*.25);
		occlusion=.136*streak+.21*base;
		if(kind==6.){rgb*=1.094;damp*=.69;}
	}
	rgb*=1.-.339*damp;
	ALBEDO=OUTPUT_IS_SRGB?rgb:pow(max(vec3(.001),rgb),vec3(2.17));
	ROUGHNESS=clamp(r-.379*damp,.11,.934);
	METALLIC=m;
	SPECULAR=.32+.132*damp;
	AO=1.-occlusion;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(t*bump.x+b*bump.y));
}
