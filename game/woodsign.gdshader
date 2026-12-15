shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D oak_Diffuse : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D oak_nor_gl : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D oak_Rough : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D oak_AO : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D ink : repeat_disable, filter_linear;
uniform vec2 uv_pick;
uniform vec3 board;
varying vec3 lp;
varying vec3 local_n;
varying vec3 model_u;
varying vec3 model_v;
void vertex(){
	lp=VERTEX;
	local_n=NORMAL;
	model_u=normalize(MODELVIEW_MATRIX[0].xyz);
	model_v=normalize(MODELVIEW_MATRIX[1].xyz);
}
float crack(vec2 p,float len,float angle) {
	float z=p.y+angle*p.x+.009*sin(p.x*22.)+.005*sin(p.x*111.)+.002*sin(p.x*223.);
	float change=1.-smoothstep(.0,len,p.x);
	float thickness=.003+.002*sin(p.x*73.)+.002*cos(p.x*192.);
	return (1.-smoothstep(thickness*.19,thickness+.001,abs(z)))*change;
}
void fragment(){
	vec2 q=UV;
	bool end=abs(local_n.x)>.93;
	bool edge=abs(local_n.y)>.93;
	vec2 st=vec2(q.y*.407,q.x*.973)+uv_pick;
	if (end) st.y+=lp.z*.8;
	if (edge) st.x+=lp.z*.66;
	vec3 scan=texture(oak_Diffuse,st).rgb;
	float occlusion=texture(oak_AO,st).r;
	float rough=texture(oak_Rough,st).r;
	vec3 ht=texture(oak_nor_gl,st).rgb*2.-1.;
	float f=dot(scan,vec3(.27,.56,.17));
	float tiny=texture(oak_Diffuse,st*vec2(3.8,1.44)+.2).r;
	float knots=texture(oak_AO,st*vec2(1.8,.7)).r;
	vec3 lightwood=clamp((scan-.36)*1.49+.62,vec3(.08),vec3(.96))*vec3(1.08,.92,.736);
	float margin=min(min(q.x,1.-q.x)*board.x,min(q.y,1.-q.y)*board.y);
	float grime=1.-smoothstep(.002,.069,margin+.04*(tiny-.4));
	float rot=1.-smoothstep(.14,.288,margin+(.4-f)*.44+.071*knots);
	float fissure=crack(q-vec2(.0,.798),.27,.11)+crack(q-vec2(.0,.263),.17,-.023)+crack(vec2(1.-q.x,q.y-.675),.25,.11);
	float rust=0.;
	for(int j=0;j<2;j++) {
		vec2 r=(q-vec2(.093+float(j)*.814,.19))*board.xy;
		rust+=1.-smoothstep(.025,.064,length(r)+.032*(f-.4));
		rust+=.44*(1.-smoothstep(.0,.018,abs(r.x+.002*sin(64.*r.y))))*smoothstep(.0,.026,r.y)*(1.-smoothstep(.0,.222,r.y));
	}
	vec3 c=lightwood*(.94+.26*(tiny-.36));
	// A thin lime wash penetrates the earlywood more deeply than the ridges.
	float chalk=smoothstep(.046,.228,margin+.119*(tiny-.4)+.016*ht.x);
	c=mix(c,vec3(.814,.743,.624)*(.68+.54*f+.193*(tiny-.53)),.71*chalk);
	c*=1.-.136*rot-.295*grime;
	c=mix(c,vec3(.30,.13,.061)*(.56+tiny),min(1.,rust*.79));
	c*=mix(.49,1.,pow(occlusion,1.9));
	c*=1.-.93*clamp(fissure,0.,1.);
	if (!end && !edge && abs(local_n.z)>.47){
		vec2 letters=q+vec2(.0016*ht.x,.002*ht.y)+.0018*(tiny-.48);
		if(local_n.z<0.)letters.x=1.-letters.x;
		float brushed=texture(ink,letters).a;
		float wear=clamp(smoothstep(.49,.7,tiny)*.71+smoothstep(.09,.35,1.-occlusion)*.31,0.,.88);
		vec3 ink_color=vec3(.089,.069,.047)*(.62+1.28*f);
		c=mix(c,ink_color,brushed*(.98-wear));
		rough+=brushed*.03;
		NORMAL=normalize(NORMAL+(model_u*ht.y-model_v*ht.x)*.87);
	}
	if (end){
		float rings=sin(800.*length(vec2(lp.z,lp.y+.29))+18.*tiny);
		c*=.75+.16*rings;
	}
	ALBEDO=OUTPUT_IS_SRGB?c:pow(max(c,vec3(.002)),vec3(2.2));
	ROUGHNESS=clamp(.58+.32*rough-.1*grime,.32,.94);
	AO=occlusion;
	SPECULAR=.22;
}
