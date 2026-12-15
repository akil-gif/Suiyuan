shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D weave_norm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weave_detail : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leather_norm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leather : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D worn : repeat_enable, filter_linear_mipmap;
uniform sampler2D wardrobe : repeat_disable, filter_linear_mipmap_anisotropic;
uniform float offset;
uniform float pose;
uniform int style;
uniform vec3 tint;
varying vec3 rest_position;
varying vec3 rest_normal;
varying float blends;
varying flat float form;

void vertex(){
	rest_position=CUSTOM0.xyz;
	rest_normal=CUSTOM1.xyz;
	form=floor(COLOR.g*8.+.5);
	blends=COLOR.r;
}
void fragment() {
	vec3 p = rest_position;
	vec3 f = texture(wardrobe,UV,-.48).rgb;
	vec3 b = texture(wardrobe,UV2,-.48).rgb;
	vec3 cloth = mix(b,f,blends);
	if(form==6.){
		float x=UV.x*6.283185;
		float y=UV.y+.026*sin(x*2.4)+.021*sin(x*3.+UV.y*9.);
		float rib=.5+.5*cos(134.*x+sin(y*666.)*.74);
		float pleat=.5+.5*sin(y*75.+sin(x*5.));
		float fiber=.5+.5*cos(460.*y);
		vec3 wool=mix(vec3(.235,.241,.244),tint*.781,.65+.17*sin(offset));
		float weave_shadow=.66+.31*smoothstep(-.105,.119,p.z);
		wool*=weave_shadow;
		cloth=wool*(.568+.18*rib+.223*pleat+.088*fiber)*(.88+.2*sin(y*7.+offset));
	}
	if(form==0. && style!=4){
		float neckline=smoothstep(1.391,1.471,p.y)*(1.-smoothstep(.112,.145,abs(p.x)));
		cloth=mix(cloth,vec3(.146,.139,.129)*(.76+.28*texture(weave_detail,UV*vec2(11.,16.)).g),neckline);
	}
	float fabric = smoothstep(.72,.86,p.y)*(1.-step(4.5,form));
	vec3 dyed = vec3(.51)+tint*1.42;
	if(style!=4){
		cloth *= mix(vec3(1.),dyed,fabric);
		if (style==7 && p.y>1.32) cloth*=vec3(.68,.62,.61);
		if (style==6 && p.y>1.32) cloth*=vec3(1.19,1.01,.86);
		
	}
	vec2 q=vec2(p.x+.63*p.z,-p.y+.27*p.z);
	vec2 warp=q*3.6;
	if(form==6.)warp=UV*vec2(3.8,1.1);
	float weave=texture(weave_detail,warp).g;
	float stain=texture(worn,q*1.17).r;
	float salt=texture(worn,q*4.6).g;
	float damp=smoothstep(.55,.73,.56*stain+.44*salt);
	bool hide=(form<2.5&&form>.5&&p.y<.266)||(form>2.5&&form<4.5&&p.y<.891&&style<4);
	vec3 yarn=texture(weave_norm,warp).xyz*2.-1.;
	if(hide){
		cloth=mix(cloth,texture(leather,q*2.1).rgb*vec3(.53,.63,.76),.38);
		yarn=texture(leather_norm,q*2.1).xyz*2.-1.;
	}
	float thick=style==4?.79:.57;
	float folds=.5+.5*cos((q.x+q.y)*81.+.83*sin(q.x*22.7)+2.*stain);
	float quilting=.5+.5*cos((q.x-q.y)*76.+.91*sin(q.y*29.)+1.2*stain);
	float pad=1.-min(1.,smoothstep(.937,.998,folds)+smoothstep(.938,.997,quilting));
	if(style==4&&form!=6.&&(form>2.5||p.y>1.34||p.z<.09)){
		cloth*=.86+.14*pad;
		cloth+=.019*step(.55,fract(q.x*302.))*(1.-pad);
	}
	cloth*=.611+weave*.55+salt*.27+.066*stain;
	cloth*=1.-.26*damp;
	float snow=clamp(.82*rest_normal.y+.36*salt+.39*stain-.62,0.,.75);
	if(style!=4){
		float mottled=smoothstep(.377,.55,salt*.47+stain*.26+weave*.27);
		cloth=mix(cloth,vec3(.49,.538,.568),snow*mottled);
		cloth*=1.-.18*smoothstep(.0,.12,.14-p.y);
	}
	// Derive the tangent frame from the actual skinned surface. View-space
	// XY offsets used to swivel all the thread highlights with the camera.
	vec3 ax=dFdx(VERTEX), ay=dFdy(VERTEX);
	vec2 du=dFdx(warp), dv=dFdy(warp);
	vec3 vx=cross(ay,NORMAL), vy=cross(NORMAL,ax);
	vec3 tu=vx*du.x+vy*dv.x, tv=vx*du.y+vy*dv.y;
	float amp=inversesqrt(max(1.e-16,max(dot(tu,tu),dot(tv,tv))));
	NORMAL=normalize(NORMAL+amp*(tu*yarn.x+tv*yarn.y)*thick);
	float caked=smoothstep(.313,.529,salt*.46+weave*.19+stain*.35);
	vec3 cloth_salt=mix(vec3(.314,.278,.217),vec3(.671,.672,.657),weave);
	cloth=mix(cloth,cloth_salt,.183*caked*smoothstep(.0,.529,abs(rest_normal.y)));
	cloth*=.95+.083*stain;
	float luma=dot(cloth,vec3(.2126,.7152,.0722));
	float colouration = smoothstep(.15,.55,luma);
	cloth *= mix(vec3(1.1,1.13,1.17),vec3(.98),colouration);
	ALBEDO = OUTPUT_IS_SRGB?cloth:pow(max(cloth,vec3(.001)),vec3(2.12));
	ROUGHNESS = (hide?.562:.715)+.152*weave-.088*damp;
	SPECULAR = .21;
	RIM = .043;
	RIM_TINT = .65;
}
