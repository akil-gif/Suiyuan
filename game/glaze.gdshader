shader_type spatial;
render_mode cull_disabled;
uniform bool grip=false;
uniform sampler2D weather : repeat_enable,filter_linear_mipmap;
uniform sampler2D steel_nor : repeat_enable,filter_linear_mipmap;
uniform sampler2D seal_atlas : repeat_disable,filter_linear;
varying vec3 p;
varying vec3 w;
void vertex(){
	p=VERTEX;
	w=NORMAL;
}
void fragment(){
	vec2 coord=abs(w.y)>.66?p.xz:vec2(p.z+.74*p.x,-p.y);
	vec3 patina=texture(weather,coord*1.79).rgb;
	float dust=texture(weather,coord*6.8).g;
	float spot=texture(weather,coord*3.39).r;
	vec3 rgb=COLOR.rgb*(.63+dust*.5+.21*spot);
	vec3 k=p-vec3(11.12,1.125,112.);
	float metal=UV.x;
	float rough=UV.y+.18*patina.g;
	vec3 tangent=texture(steel_nor,coord*3.15).rgb*2.-1.;
	float relief=.24;
	if(UV.y>1.99){
		float mark=texture(seal_atlas,UV-vec2(.0,2.)).a;
		vec2 edge=abs(fract((UV-vec2(0,2.))*vec2(4.,3.))-.5);
		float red=smoothstep(.388,.412,max(edge.x,edge.y))*(1.-smoothstep(.428,.45,max(edge.x,edge.y)));
		rgb*=.73+patina.r*.44+dust*.25;
		rgb=mix(rgb,vec3(.53,.172,.094),red*.74);
		rgb=mix(rgb,vec3(.139,.095,.076),mark*(.84+.19*spot));
		metal=0.;rough=.88;
	}else if(UV.x>.67&&!grip){
		float soot=(1.-smoothstep(.00,.165,k.y))*(.52+.35*patina.r);
		float pitted=smoothstep(.15,.39,patina.r-patina.b);
		vec3 fired=mix(rgb*.50+.27*vec3(patina.g),patina*.66,pitted);
		rgb=mix(fired,vec3(.135,.104,.08),soot);
		rgb*=.61+.9*dust+.32*spot;
		metal=metal*(.83-.61*pitted);
		rough+=.19*pitted+.148*soot;
		relief=.68;
	}else if(UV.y<.1){
		vec2 swirl=vec2(sin(p.z*91.+TIME*4.+dust*2.),sin(p.x*97.+TIME*3.8));
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(swirl.x,.0,swirl.y)*.095);
		rgb*=.83+.38*spot;
		relief=.015;
	}else{
		float wear=smoothstep(.221,.39,patina.r-patina.b);
		float scratch=smoothstep(.62,.78,spot*.63+dust*.37);
		rgb=mix(rgb,.26*patina+vec3(.32,.258,.17),wear*.49+scratch*.54);
		rgb*=.82+.26*patina.g+.21*dust;
		rough+=.24*wear+.095*dust;
	}
	if(!grip){
		float base=abs(k.y+.129);
		if(p.x>12.7) base=abs(fract((p.y-.524)/.572+.5)-.5)*.572;
		rgb*=.47+.53*smoothstep(.0,.084,base);
	}
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(tangent.x*vec3(.53,0.,.85)+tangent.y*vec3(0.,1.,0.))*relief);
	ALBEDO=OUTPUT_IS_SRGB?rgb:pow(max(rgb,vec3(.001)),vec3(2.2));
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.07,.98);
}
