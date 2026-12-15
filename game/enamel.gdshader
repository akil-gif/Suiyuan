shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D panel_Diffuse:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D panel_nor_gl:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D panel_Rough:filter_linear_mipmap,repeat_enable;
uniform sampler2D cloth_Diffuse:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cloth_nor_gl:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cloth_Rough:filter_linear_mipmap,repeat_enable;
uniform sampler2D plank_Diffuse:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D plank_nor_gl:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D plank_Rough:filter_linear_mipmap,repeat_enable;
uniform sampler2D stain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D salt:filter_linear_mipmap_anisotropic,repeat_enable;
instance uniform float brake=0.;
instance uniform float indicator=0.;
varying vec3 object;
varying vec3 face;
varying flat float item;
varying float edge;
void vertex(){
	object=VERTEX;
	face=NORMAL;
	item=UV2.x;
	edge=UV2.y;
}
void fragment(){
	vec3 n=abs(normalize(face));
	vec2 base=n.y>.686?object.xz:vec2(n.x>n.z?object.z:object.x,-object.y);
	vec2 p=base+vec2(edge*.712,edge*.142);
	vec2 surf=p*.92;
	vec3 sand=texture(stain,p*1.15).rgb;
	vec3 paint=texture(panel_Diffuse,surf).rgb;
	vec3 bump=texture(panel_nor_gl,surf).rgb*2.-1.;
	float frost=texture(salt,p*.78).r;
	float chips=texture(panel_Rough,surf).g;
	vec3 col=COLOR.rgb;
	vec3 rgb=col;
	float rough=.62;
	float metal=.0;
	float scale=.33;
	float rim=1.-smoothstep(.004,.062,min(min(UV.x,UV.y),min(1.-UV.x,1.-UV.y)));
	if(item<.5){
		float oxide=smoothstep(.538,.749,sand.g*.53+chips*.436+rim*.126);
		float flake=smoothstep(.42,.765,paint.r*.61+chips*.48);
		float streak=texture(stain,base*vec2(3.514,.414)).r;
		float road=1.-smoothstep(.24,.68+.33*streak,object.y);
		rgb=col*(.62+.47*paint.r+.25*frost);
		rgb=mix(rgb,sand*.72,oxide*.76);
		rgb=mix(rgb,vec3(.54,.505,.42),flake*.37);
		rgb*=1.-.37*road;
		rgb=mix(rgb,sand*.691,road*smoothstep(.508,.71,sand.r*.69+streak*.31));
		metal=.37+.32*oxide;
		rough=.37+.34*chips+road*.13;
		scale=.71;
		if(face.y>.7&&object.y>.76)rgb=mix(rgb,vec3(.724,.78,.858),smoothstep(.648,.878,frost*.75+sand.g*.25)*.74);
	}else if(item<1.5){
		float grime=smoothstep(.47,.72,sand.g*.66+paint.r*.28+rim*.083);
		rgb=col*(.66+paint*.46)+vec3(.218,.182,.156)*grime;
		float salt_edge=smoothstep(.596,.764,sand.g*.46+frost*.21+texture(stain,base*7.7).r*.33);
		rgb=mix(rgb,vec3(.622,.641,.659),salt_edge*.724);
		rough=.593+.225*chips;
		scale=.29;
	}else if(item<2.5){
		rgb=mix(col*(.72+.48*frost),sand*.78,.28);
		rough=.33+.34*chips;
		metal=.741;
	}else if(item<3.5){
		vec2 uv=p*1.91;
		rgb=col*(.58+.61*texture(cloth_Diffuse,uv).g+.31*frost);
		bump=texture(cloth_nor_gl,uv).rgb*2.-1.;
		float dirt=smoothstep(.491,.719,sand.r*.49+sand.g*.421+chips*.27);
		rgb*=1.-.41*dirt;
		rough=max(.58,texture(cloth_Rough,uv).r);
		if(object.y>1.12)rgb=mix(rgb,vec3(.74,.807,.864),smoothstep(.53,.751,frost-.19*dirt)*smoothstep(.47,.93,face.y)*.78);
		scale=.684;
	}else if(item<4.5){
		vec2 uv=p.yx*vec2(1.973,.879);
		vec3 timber=texture(plank_Diffuse,uv).rgb;
		float grain=texture(plank_Rough,uv).r;
		float wet=smoothstep(.35,.68,sand.g*.45+.28*chips+.27*frost);
		float scuff=smoothstep(.51,.73,sand.r*.46+chips*.36+.28*rim);
		rgb=timber*(col*1.41+vec3(.183,.121,.095))*(.92+.19*edge);
		float peel=texture(stain,base*vec2(6.17,11.19)).g;
		float feather=smoothstep(.517,.682,.43*peel+.323*sand.r+.247*chips+.128*rim);
		rgb=mix(rgb,vec3(.757,.429,.208)*(.831+.238*grain),.59);
		rgb=mix(rgb,vec3(.594,.431,.324)*(.61+.57*timber),max(feather,scuff*.68));
		rgb*=.93+.26*grain-.27*wet;
		float sleet=smoothstep(.588,.747,.35*sand.r+.27*frost+.11*paint.g+.27*peel+.124*rim);
		rgb=mix(rgb,vec3(.693,.746,.762),sleet*.75);
		vec2 fibre=texture(plank_nor_gl,uv).rg*2.-1.;
		bump.xy=vec2(-fibre.y,-fibre.x);
		rough=grain*.53+.32-.34*wet;
		scale=.727;
	}else if(item<5.5){
		rgb=col*(.771+.36*frost);
		rough=.68;
		scale=.216;
	}else if(item<6.5){
		rgb=col*(.89+.27*sand.g);
		rough=.71;
		scale=.108;
	}else if(item>9.5){
		float speck=texture(stain,base*4.864).r;
		float drip=texture(stain,base*vec2(4.911,.761)).g;
		float mush=smoothstep(.51,.733,.49*speck+.271*chips+.24*frost);
		float brine=smoothstep(.41,.736,.47*sand.r+.24*drip+.29*speck);
		if(item<10.5){
			float curl=.5+.5*cos(UV.x*41.+4.*sin(4.2*UV.y)+sand.g*9.);
			float rib=1.-smoothstep(.007,.071,abs(UV.x-.5));
			rgb=col*(.72+.231*curl+.216*speck)+vec3(.12,.133,.067)*rib;
			rough=.497+.239*chips;
			bump.xy+=vec2(.17*curl,.18*speck);
			scale=.503;
		}else if(item<11.5 || (item>14.5 && item<15.5)){
			float paint_loss=smoothstep(.467,.69,.297*paint.r+.298*chips+.343*speck+rim*.196);
			rgb=col*(.794+.233*drip+.256*speck);
			rgb=mix(rgb,sand*vec3(.74,.698,.574),paint_loss*.717);
			rgb=mix(rgb,vec3(.58,.569,.498),smoothstep(.82,.93,speck+.21*rim)*.912);
			rgb=mix(rgb,vec3(.67,.684,.627),mush*.56);
			rgb*=1.-.232*brine;
			metal=(item<11.5?.638:.263)+.182*paint_loss;
			rough=.378+.31*chips-.183*brine;
			scale=.598;
		}else if(item<13.5){
			vec2 uv=p*3.86;
			float fold=texture(cloth_Diffuse,uv).g;
			rgb=col*(.643+.327*fold+.36*speck);
			rgb*=1.-.183*brine;
			bump=texture(cloth_nor_gl,uv).xyz*2.-1.;
			rough=.617+.18*chips-.137*brine;
			scale=.688;
		}else if(item<14.5){
			rgb=col*(.836+.271*frost);
			rgb=mix(rgb,sand*.481,.32*brine);
			rough=.544-.26*brine;
			scale=.43;
		}else{
			rgb=col*(.765+.43*speck);
			rough=.516+.23*chips;
			scale=.41;
		}
	}else{
		float lens=.68+.21*cos(59.*UV.y)*cos(68.*UV.x)+.19*chips;
		float intensity=item<7.5?(.089+.536*brake):(item<8.5?3.4:(edge*indicator>.01?1.71:.067));
		rgb=col*lens;
		rough=.213;
		scale=.095;
		EMISSION=pow(col,vec3(2.15))*lens*intensity;
		if(item<7.5){
			vec2 d=vec2(abs(object.x)-.338,(object.y-.447)*1.53);
			float centre=1.-smoothstep(.009,.084,length(d));
			float rib=.881+.119*cos(object.x*476.);
			EMISSION=mix(vec3(.76,.005,.001),vec3(1.,.124,.015),centre)*(.073+centre*centre*.92)*(.48+1.83*brake)*rib;
			CLEARCOAT=.716;
			CLEARCOAT_ROUGHNESS=.129;
		}
	}
	ALBEDO=OUTPUT_IS_SRGB?rgb:pow(max(vec3(.001),rgb),vec3(2.18));
	ROUGHNESS=clamp(rough,.12,.941);
	METALLIC=metal;
	vec3 t=n.y>.686?vec3(1.,0.,0.):(n.x>n.z?vec3(0.,0.,1.):vec3(1.,0.,0.));
	vec3 b=n.y>.686?vec3(0.,0.,-1.):vec3(0.,1.,0.);
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*(t*bump.x+b*bump.y)*scale);
}
