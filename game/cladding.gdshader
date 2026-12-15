shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D surface_Diffuse : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D surface_Rough : repeat_enable,filter_linear_mipmap;
uniform sampler2D surface_nor_gl : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D damage : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D roof_grid:filter_nearest,repeat_disable,hint_default_black;
uniform int surface_type=0;
varying vec3 world;
varying vec3 size;
varying vec3 face;
varying vec3 local;
varying vec3 normal;
varying flat float random;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	face=NORMAL;
	normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	random=fract(dot(MODEL_MATRIX[3].xyz,vec3(22.369,5.783,2.4194)));
	local=VERTEX;
}
float cup_ring(vec2 p,float radius){
	return (1.-smoothstep(.0,.004,abs(length(p)-radius)))*.41;
}
void fragment(){
	vec3 n=abs(normal);
	vec2 coords=n.y>.65?world.xz:vec2(n.x>n.z?world.z:world.x,-world.y);
	vec2 a=coords;
	vec3 t=n.y>.65?vec3(1.,0.,0.):(n.x>n.z?vec3(0.,0.,1.):vec3(1.,0.,0.));
	vec3 b=n.y>.65?vec3(0.,0.,-1.):vec3(0.,1.,0.);
	float mixin=texture(grain,coords*.29).r;
	vec3 wear=texture(damage,coords*.83).rgb;
	float run=texture(grain,coords*vec2(.94,.095)).r;
	float seep=smoothstep(.41,.65,run*.58+wear.g*.42);
	vec3 edge=(.5-abs(local))*size+abs(face)*5.;
	float margin=min(min(edge.x,edge.y),edge.z);
	float chip=1.-smoothstep(.0003,.006+.009*wear.g,margin);
	vec3 tone=COLOR.rgb;
	float wet=0.;
	if(surface_type==0){
		// Rough-sawn planks. Grain follows the long axis including on the cut end.
		bool down=size.y>max(size.x,size.z);
		bool across=size.x>max(size.z,size.y);
		if(down){
			a=coords*vec2(.91,.62);
		}else if(n.y>.65){
			a=across?coords.yx:coords;
			a*=vec2(.91,.55);
		}else{
			a=coords.yx*vec2(.91,.55);
		}
		a+=vec2(random*.73,random*1.37);
		if(normal.y>.7&&world.x>10.5&&world.x<11.72&&abs(world.y-.996)<.02){
			vec2 q=world.xz-vec2(11.108,112.);
			float puddle=texture(grain,q*2.7).r*.34+texture(grain,q*.94).r*.51+wear.r*.15;
			wet=smoothstep(.43,.586,puddle);
			float rings=cup_ring(q-vec2(-.14,.51),.046)+cup_ring(q-vec2(.055,.97),.077);
			rings+=cup_ring(q-vec2(-.122,-.78),.086)+cup_ring(q-vec2(-.178,-.62),.054);
			tone*=1.-rings*wear.r;
			float hot=1.-smoothstep(.21,.43,length(q));
			tone*=1.-.56*hot;
		}
	}else{
		a*=surface_type==1?.388:(surface_type==2?.473:.62);
		if(surface_type>=4)a=coords*(surface_type==4?.728:(surface_type==5?.55:(surface_type==6?.27:.97)));
		// Keep masonry courses aligned across window and door heads.
		if(surface_type!=1)a+=vec2(random*.81,0.);
	}
	vec3 raw=texture(surface_Diffuse,a).rgb;
	vec3 bump=texture(surface_nor_gl,a).xyz*2.-1.;
	float rough=texture(surface_Rough,a).r;
	vec3 rgb=raw;
	float metal=0.;
	if(surface_type==0){
		float oil=.57+wear.r*.52+.23*mixin;
		rgb=raw*(tone*1.02+vec3(.39,.403,.42))*oil;
		rgb*=.78+random*.21;
		rgb=mix(rgb,vec3(.614,.481,.331),chip*(.24+wear.r*.51));
		rgb*=1.-.24*wet;
		rough=clamp(rough*.71+.14-.53*wet,.14,.95);
		if(size.z>size.y && n.y<.65){
			bump.xy=bump.yx*vec2(1.,-1.);
		}
	}else if(surface_type==2){
		metal=.49-.35*seep;
		rgb=mix(tone*(.43+raw.g),raw,.58);
		rgb=mix(rgb,wear*.81,.48*seep);
		rough=rough*.71+.17;
	}else if(surface_type>=4){
		wet=smoothstep(.36,.64,mixin*.44+wear.g*.23+run*.33);
		rgb=raw*(.58+.76*tone);
		if(surface_type==4){
			rgb*=.91-.33*wet;
			rough=.79-.25*wet;
		}else{
			rgb*=.96-.17*wet;
			rough=.56*rough+.25-.36*wet;
			if(surface_type==7){
				metal=.57-.28*seep;
				rgb=mix(rgb,wear*.72,seep*.34);
			}
		}
	}else{
		// Stagger the chips in the render so isolated repairs have clean borders.
		rgb=raw*(.69+.84*tone);
		if(surface_type==3) rgb=mix(rgb,vec3(.28,.267,.22),.19);
		rgb*=1.-.23*seep;
		rough=max(rough,.61);
	}
	float dirt=surface_type>=4?.12:1.-smoothstep(.04,.6+.21*run,max(world.y,-world.y-7.));
	rgb*=1.-.34*dirt;
	rgb*=.77+.32*mixin+.16*wear.g;
	rgb*=.71+.29*smoothstep(0.,.047,margin+chip*.019);
	if(surface_type<=3&&normal.y>.71&&world.y>3.1&&textureLod(roof_grid,world.xz/448.+.5,0.).r<world.y+.14&&!(abs(abs(world.x)-17.)<9.45&&abs(world.z-42.1)<4.1)) rgb=mix(rgb,vec3(.68,.76,.85),.84*smoothstep(.16,.59,mixin));
	ALBEDO=OUTPUT_IS_SRGB?rgb:pow(max(rgb,vec3(.001)),vec3(2.2));
	ROUGHNESS=clamp(rough,.096,.96);
	METALLIC=metal;
	SPECULAR=.34+.12*wet;
	NORMAL=normalize(NORMAL+(mat3(VIEW_MATRIX)*(bump.x*t+bump.y*b))*(surface_type==0?.78-.41*wet:.88));
}
