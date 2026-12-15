shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float offset;
uniform float pose;
uniform int style;
uniform vec3 tint;
uniform sampler2D shearling : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D hair_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D detail_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D face_detail : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D leather : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float eye_center=.028;
uniform vec3 skin_tint=vec3(1.);
uniform vec2 look_shift=vec2(0.);
uniform vec2 lids=vec2(0.);
uniform float age = .3;
uniform bool female=false;
varying vec3 local;
varying float shelter;
varying flat float region;
varying float blink;

float sq(float a){return a*a;}
float freckles(vec3 p){
	p = fract(p*.1031);
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float voronoi(vec3 p){
	vec3 v=floor(p);
	vec3 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(mix(freckles(v),freckles(v+vec3(1,0,0)),f.x),
	mix(freckles(v+vec3(0,1,0)),freckles(v+vec3(1,1,0)),f.x),f.y),
	mix(mix(freckles(v+vec3(0,0,1)),freckles(v+vec3(1,0,1)),f.x),
	mix(freckles(v+vec3(0,1,1)),freckles(v+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){
	region=floor(COLOR.r*16.+.5);
	shelter=COLOR.a;
	local=CUSTOM0.xyz-vec3(0.,female?1.592:1.61,female?.116:.122);
	float t=TIME+offset*5.41;
	blink=local.x>0.?lids.x:lids.y;
	if(region==4.){
		float w=1.-smoothstep(-.22,-.055,local.y);
		VERTEX.x+=w*sin(2.4*t)*.008;
	}
}
void fragment(){
	vec3 p=local;
	vec3 rgb=vec3(.15);
	float rough=.6;
	float spec=.29;
	float micro=voronoi(p*850.);
	float macro=voronoi(p*163.);
	float alpha=1.;
	if((region==10.||region==11.)&&style!=4&&style!=6&&style!=7){
		vec2 grain_uv=(p.xy+p.z*vec2(.64,-.46))*5.9;
		vec3 hide=texture(leather,grain_uv).rgb;
		rgb=(vec3(.019,.014,.012)+hide*vec3(.127,.103,.084))*(.69+.44*macro+.21*micro);
		rough=.69+.14*macro;
		spec=.26;
	}else if(region>=13.){
		rgb=region==15.?vec3(.145,.026,.024):vec3(.406,.322,.226);
		rgb*=mix(.08,.85,smoothstep(-.003,.014,p.z));
		rough=.31;
		spec=.18;
	}else if(region==0.||region==10.||region==11.){
		vec3 base=texture(skin_tex,UV).rgb;
		float red=exp(-sq((abs(p.x)-.047)*47.)-sq((p.y+.029)*57.));
		red+=.66*exp(-sq(p.x*52.)-sq((p.y+.034)*57.));
		red*=smoothstep(-.012,.017,p.z);
		rgb=base*vec3(.517,.46,.415)*mix(.81,1.1,pose);
		if(region==0.){
			vec2 loc=vec2(p.x,p.y);
			vec2 eye=female?vec2(961.,100.):vec2(196.5,80.5);
			vec2 uv=(eye+vec2(loc.x*17.25/eye_center,-loc.y*(female?618.:641.)))/vec2(1536.,1024.);
			vec3 fine=texture(face_detail,uv,-.72).rgb;
			float area=(1.-smoothstep(.04,.067,abs(p.x)))*smoothstep(-.104,-.078,p.y)*(1.-smoothstep(.003,.014,p.y))*smoothstep(-.012,.014,p.z);
			float w=exp(-sq((abs(p.x)-eye_center)*53.)-sq((p.y+.001)*135.));
			float amt=style==4?.033:(.043+.044*age);
			rgb=mix(rgb,fine*vec3(.83,.767,.739),area*amt*(1.-.94*w));
			float crease=exp(-sq((abs(p.x)-.022+p.y*.092)*296.)-sq((p.y+.059)*56.));
			rgb*=1.-age*.32*crease;
			rgb*=1.-.241*exp(-sq((p.y+.008)*146.)-sq((abs(p.x)-eye_center)*48.));
			float upper=.0015*sin(abs(p.x)*134.+.41);
			float lip=exp(-sq((p.y+.065-upper)*192.))*(1.-smoothstep(.011,.026,abs(p.x)))*smoothstep(.004,.021,p.z);
			rgb*=mix(vec3(1.),vec3(.873,.388,.428),lip);
			float temple=smoothstep(.039,.068,abs(p.x));
			float root=.057-.028*temple-.013*(1.-smoothstep(-.044,.0,p.z))+.003*sin(p.x*158.+offset)+.003*(macro-.5);
			float hairline=smoothstep(root-.008,root+.003,p.y+.003*micro)*(1.-smoothstep(.018,.031,p.z));
			rgb=mix(rgb,vec3(.017,.009,.006)*(.52+macro),hairline*.973);
			rgb*=1.-.49*(1.-smoothstep(-.119,-.074,p.y));
			float x=abs(p.x);
			float brow_y=.0132+sin(offset*5.93)*.0014*sign(p.x)+.005*sin((x-.015)*95.)+.021*(x-.028);
			float brow_w=(female?.0023:.00346)*(1.18-.47*smoothstep(.017,.05,x));
			float feather=exp(-sq((p.y-brow_y)/brow_w))*smoothstep(.008,.017,x)*(1.-smoothstep(.039,.052,x))*smoothstep(-.006,.002,p.z);
			rgb*=1.-feather*(.74-.21*micro);
			float folds=sin(1230.*p.y+3.9*sin(71.*p.x+p.y*33.))*.5+.5;
			rgb*=1.-.24*age*folds*smoothstep(.021,.041,p.y)*(1.-smoothstep(.045,.063,p.y))*smoothstep(.004,.018,p.z);
			float laugh=sin(1410.*p.y+sin(440.*x)*.45+570.*x);
			rgb*=1.+.143*age*laugh*exp(-sq((x-.043)*105.)-sq((p.y+.009)*156.))*smoothstep(.001,.01,p.z);
		}
		rgb*=mix(vec3(1.),vec3(1.11,.88,.866),red);
		float stubble=(1.-smoothstep(-.09,-.029,p.y))*smoothstep(-.034,.018,p.z);
		if(!female && region==0.)rgb*=mix(vec3(1.),vec3(.71,.79,.87),stubble*(.57+macro*.56));
		rgb*=skin_tint*shelter*(.877+.151*micro+.099*macro);
		vec2 pores=vec2(voronoi(p*1725.+33.),voronoi(p*1523.+131.))-.5;
		float pore_fade=1.-smoothstep(.45,1.84,length(VERTEX));
		NORMAL=normalize(NORMAL+vec3(pores,.0)*.104*pore_fade);
		float oil=exp(-sq(p.x*44.)-sq((p.y+.008)*25.));
		rough=.638+.066*age-.154*oil+.139*(micro-.5);
		spec=.239;
		if(region==0.){
			BACKLIGHT=vec3(.17,.054,.024)*(1.-smoothstep(.25,.57,shelter));
		}
	}else if (region<4.){
		vec4 d=texture(detail_tex,UV);
		if(region==1.){
			vec2 delta=vec2(p.x-sign(p.x)*eye_center,p.y+.00027)-look_shift;
			float radius=length(delta);
			float r=radius/.00587;
			float a=atan(delta.y,delta.x);
			float fibers=sin(a*45.+r*6.)*.19+.19*sin(a*91.+r*3.)+.12*cos(a*65.+r*14.);
			float iris_outer=1.-smoothstep(.906,1.06,r);
			float pupil=1.-smoothstep(.403,.509,r);
			vec3 iris=mix(vec3(.024,.013,.009),vec3(.175,.078,.028),(.56+fibers)*(1.-smoothstep(.73,1.,r)));
			iris=mix(iris,vec3(.004,.002,.002),pupil);
			vec3 white=vec3(.354,.282,.228)*mix(1.,.64,smoothstep(.007,.013,radius));
			rgb=mix(white,iris,iris_outer);
			rgb*=.737-.39*smoothstep(-.0017,.003,p.y);
			float glint=exp(-sq((delta.x+.00157)*1247.)-sq((delta.y-.00146)*1368.));
			float glint2=exp(-sq((delta.x-.0021)*2832.)-sq((delta.y+.0016)*2480.));
			EMISSION=(vec3(.39,.34,.28)*glint+vec3(.23,.32,.41)*glint2)*(1.-blink);
			rgb*=shelter*(1.-.98*blink);
			spec=.119;
			rough=.251;
		}else{
			alpha=d.a*(region==2.?.68:.91);
			rgb=d.rgb*.49+vec3(.018,.011,.009);
			spec=.115;
			rough=.69;
		}
	}else if(region==4.){
		vec4 hair=texture(hair_tex,UV);
		alpha=hair.a;
		float roots=voronoi(p*540.);
		if(p.z>-.03 && p.y<.076)alpha*=.527+.52*roots;
		float strands=.85+.15*cos(UV.x*2901.+.55*sin(99.*UV.y));
		rgb=(min(hair.rgb,vec3(.36))*vec3(.119,.112,.103)+vec3(.007,.005,.004))*shelter*strands*(.7+.61*macro);
		rgb+=pow(age,4.)*vec3(.31,.31,.3)*(.36+.7*macro);
		spec=.214;
		rough=.537+macro*.11;
	}else if(region==12.){
		rgb=mix(vec3(.016,.009,.006),vec3(.153,.135,.122),UV.y)*(.74+.72*micro);
		spec=.199;
		rough=.67;
	}else{
		vec3 dye=mix(vec3(.04,.044,.052),pow(tint,vec3(2.2)),.54);
		float rib=.5+.5*cos(6.283185*UV.x*112.+sin(190.*UV.y)*.61);
		float weft=sin(1140.*UV.y)*.5+.5;
		rgb=dye*(.72+rib*.31+weft*.16)*(.61+macro*.31+micro*.39);
		if(region==6.)rgb*=.91;
		float wool=texture(shearling,UV*vec2(2.49,1.78)).g;
		rgb*=.67+.76*wool;
		if(region==7.)rgb=mix(vec3(.047,.033,.02),vec3(.287,.229,.148),macro*.41+wool*.66);
		if(region==8.)rgb*=vec3(.61,.47,.32);
		rgb+=vec3(.12,.139,.16)*smoothstep(.08,.116,p.y)*smoothstep(.48,.81,macro);
		rough=.82;
		spec=.186;
	}
	ALPHA=alpha;
	ALPHA_SCISSOR_THRESHOLD=region==4.?.478:.39;
	ALBEDO=rgb;
	ROUGHNESS=rough;
	SPECULAR=spec;
}
