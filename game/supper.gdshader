shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform bool is_bamboo=false;
uniform sampler2D timber : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stains : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D micro : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D brushed : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 cn;
varying vec3 dir;
varying vec3 shade;
varying float seed;
void vertex(){
	p=VERTEX;
	cn=NORMAL;
	dir=normalize(MODELVIEW_MATRIX[2].xyz);
	shade=normalize(MODELVIEW_MATRIX[1].xyz);
	seed=fract(sin(float(INSTANCE_ID)*3.597)*488.35);
}
void fragment(){
	float rough=UV2.x;
	float metal=UV2.y;
	vec3 dye=COLOR.rgb;
	vec2 q=vec2(p.x+.47*p.z,p.y-.311*p.z);
	vec3 spot=texture(stains,q*2.417).rgb;
	float wear=texture(stains,q*10.23).r;
	vec3 b=texture(micro,q*3.49).rgb*2.-1.;
	float d=spot.r-.40;
	if(is_bamboo){
		vec2 uv=vec2(UV.x*.054+seed, (p.z+.087)*.71+.137);
		float grain=texture(timber,uv).r;
		float fibre=sin(UV.x*314.+sin(23.*p.z+grain)*2.+seed);
		float eroded=smoothstep(.42,.71,wear+.12*fibre);
		dye*=.65+.67*grain+.034*fibre+.16*seed;
		if(p.z<-.061 && metal<.08){
			dye=mix(dye,vec3(.59,.427,.279),.19*eroded);
			CLEARCOAT=.46;
			CLEARCOAT_ROUGHNESS=.264;
		}
		float wet=smoothstep(.114,.16,p.z+grain*.014);
		dye*=1.-.126*wet;
		rough=clamp(rough+.212*(grain-.5)-.089*wet,.093,.604);
		NORMAL=normalize(NORMAL+.039*shade*b.x+.014*dir*b.y);
	}else if(metal>.4){
		vec2 uv=vec2(UV.x*.447,UV.y*.695);
		vec3 scratch=texture(brushed,uv).rgb*2.-1.;
		float dark=1.-smoothstep(.0,.04,p.y);
		dye*=.79+.31*wear+.27*d;
		dye=mix(dye,vec3(.31,.173,.09),smoothstep(.24,.51,spot.r-spot.b)*.52);
		dye*=1.-.47*dark;
		rough+=d*.48+dark*.18;
		NORMAL=normalize(NORMAL+dir*scratch.x*.22+shade*scratch.y*.19);
	}else if(rough<.17){
		vec2 flow=vec2(p.x,p.z)*11.;
		float ripple=sin(flow.x*7.16+TIME*1.53+spot.r*2.1)*sin(flow.y*2.7-TIME*1.27);
		CLEARCOAT=.63;
		CLEARCOAT_ROUGHNESS=.108;
		NORMAL=normalize(NORMAL+dir*ripple*.041+shade*b.x*.012);
		dye*=.872+.216*wear;
	}else{
		float dirt=smoothstep(.62,.74,spot.g*.369+wear*.68);
		float foot=1.-smoothstep(.0,.031,p.y);
		dye*=.94+.14*wear-.147*foot;
		dye=mix(dye,vec3(.3,.211,.139),dirt*(.3+.47*foot));
		rough+=.239*dirt+.23*foot;
		NORMAL=normalize(NORMAL+dir*b.x*.058+shade*b.y*.054);
		CLEARCOAT=.28;
		CLEARCOAT_ROUGHNESS=.202;
	}
	ALBEDO=OUTPUT_IS_SRGB?dye:pow(max(vec3(.0001),dye),vec3(2.2));
	ROUGHNESS=clamp(rough,.084,.977);
	METALLIC=metal;
	SPECULAR=.345;
}
