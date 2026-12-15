shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D gravel:repeat_enable,filter_linear_mipmap;
uniform sampler2D inside:repeat_disable,filter_linear;
uniform sampler2D foundation:repeat_disable,filter_linear_mipmap;
uniform sampler2D packed_snow:repeat_disable,filter_linear_mipmap;
uniform sampler2D live_tracks:repeat_disable,filter_linear;
uniform sampler2D pits:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D pack_height:repeat_enable,filter_linear_mipmap;
uniform sampler2D slush_Diffuse:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D slush_nor_gl:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D slush_Rough:repeat_enable,filter_linear_mipmap;
uniform sampler2D asphalt_Diffuse:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_nor_gl:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_Rough:repeat_enable,filter_linear_mipmap;
uniform sampler2D snow_Diffuse:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D snow_nor_gl:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D snow_Rough:repeat_enable,filter_linear_mipmap;
uniform sampler2D drift_Diffuse:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D drift_nor_gl:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D drift_Rough:repeat_enable,filter_linear_mipmap;
uniform sampler2D pavers_Diffuse:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D pavers_nor_gl:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D pavers_Rough:repeat_enable,filter_linear_mipmap;
uniform int zone=0; // 0 outer boroughs, 1 upper terrace, 2 bridge decks
uniform vec3 tail_left;
uniform vec3 tail_right;
uniform float tail_power=0.;
uniform float frost=.32;
uniform vec2 track_origin;
uniform vec2 track_size;
varying vec3 world_pos;
varying float bank;

float span(float x,float center,float half_width,float falloff){
	return 1.-smoothstep(half_width,half_width+falloff,abs(x-center));
}
float souk(vec2 p){
	return span(p.y,102.,18.,3.)*span(p.x,6.45,6.68,2.2);
}
float lee(vec2 p) {
	float east=span(p.x,11.94,2.13,.38);
	float west=span(p.x,.66,1.86,.41);
	float shade=east*max(max(span(p.y,86.5,2.54,.42),span(p.y,93.2,2.54,.46)),
		max(span(p.y,102.2,2.51,.51),span(p.y,112.,2.52,.39)));
	shade+=west*max(max(span(p.y,89.,2.46,.47),span(p.y,96.,2.55,.51)),
		max(span(p.y,105.,2.55,.49),span(p.y,116.8,2.53,.49)));
	return clamp(shade,0.,1.);
}
float crossing(vec2 p) {
	// Ploughed strips from loading bays to counters, wide enough for a barrow.
	float east=max(span(p.y,111.87,1.91,.38),span(p.y,93.13,1.34,.51));
	east=max(east,max(span(p.y,102.31,1.04,.44),span(p.y,86.26,.93,.61)));
	float west=max(span(p.y,104.95,1.91,.57),span(p.y,116.46,1.46,.47));
	west=max(west,max(span(p.y,96.13,.95,.51),span(p.y,88.97,.86,.53)));
	return mix(west,east,step(6.,p.x));
}
float apron(vec2 p){
	// Shelter at the south lift and paved freight / residential forecourts.
	float yards=span(abs(p.x),94.,10.5,1.34)*span(p.y,14.,4.7,.69);
	float lift=span(p.x,0.,4.9,.38)*span(p.y,131.8,2.4,.52);
	return max(yards,lift);
}
float lane_distance(vec2 p){
	float r=length(p);
	float street=min(abs(p.x),abs(p.y));
	if(zone==2){
		if(abs(p.x)>45.)return abs(p.y);
		float bend=mix(-8.,-6.3,smoothstep(85.,95.,170.-p.y));
		bend=mix(bend,-2.2,smoothstep(95.,105.,170.-p.y));
		bend=mix(bend,.0,smoothstep(105.,115.,170.-p.y));
		return abs(p.x-bend);
	}
	if(zone==1){
		street=min(street,abs(r-21.));
		street=min(street,abs(r-31.2));
		if(abs(p.x)>7.&&abs(p.x)<27.&&p.y>28.)street=min(street,abs(abs(p.x)-17.));
		return street;
	}
	if(r>146.){
		float spokes=abs(abs(p.x)-abs(p.y))*.7071;
		float back=min(street,abs(r-182.));
		return min(back,spokes+max(0.,abs(r-182.)-13.));
	}
	// Keep ring roads and the loading loop open through their junctions.
	street=min(street,min(abs(r-80.),abs(r-125.)));
	if(abs(p.x)>60.)street=min(street,abs(p.y-14.));
	if(p.y>77.&&p.y<132.&&abs(p.x)<37.){
		float side=min(abs(p.x+19.1),abs(p.x-29.9));
		float main=min(abs(p.x-5.91),abs(p.x+9.15));
		street=min(min(main,side),min(abs(p.y-79.3),abs(p.y-124.3)));
	}
	return street;
}
float drift_amount(vec2 p,float a,float b,float c){
	float kitchen=lee(p);
	float ploughed=crossing(p);
	float toe=mix(2.475,9.91,step(6.,p.x));
	float edge=abs(p.x-toe+.46*(a-.5)+.32*(b-.5)+.18*(c-.5));
	float rim=1.-smoothstep(.063,.53+.34*b,edge);
	float mix_wind=.28+.72*smoothstep(.21,.64,b*.64+c*.36);
	return rim*mix_wind*(1.-.93*ploughed)*(1.-.65*kitchen)*souk(p);
}
vec2 broken(vec2 p){
	return mat2(vec2(.97437,.22495),vec2(-.22495,.97437))*p*.4262;
}
// Only the compacted central part of the scan is sampled here. Wheel
// bearings and step direction come from the simulated vehicle and rigs.
vec2 drift_uv(vec2 p){
	vec2 q=p*.321;
	return vec2(.269+.462*abs(fract(q.x*1.083)*2.-1.),q.y);
}
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	bank=0.;
	if(zone==0 && length(world_pos.xz)<218.){
		vec2 p=world_pos.xz;
		float a=textureLod(gravel,p*.118,1.).r;
		float b=textureLod(gravel,p*.423,1.).r;
		float c=textureLod(gravel,p*.923,1.).r;
		float wall=length(p)<218.?textureLod(foundation,p/448.+.5,2.).r:0.;
		float verge=smoothstep(2.7,6.2,lane_distance(p)+1.13*(a-.5));
		float thrown=drift_amount(p,a,b,c);
		float cover=smoothstep(.08,.49,wall);
		float shelter=lee(p)*souk(p);
		float mixice=textureLod(pack_height,drift_uv(p),3.).r;
		float holes=textureLod(pits,broken(p),3.).r;
		float pile=(.004+.013*a+.006*b+.003*c)*thrown;
		pile+=(.041+.063*a)*cover*(1.-shelter)*(1.-.84*souk(p));
		pile+=verge*(.004+.036*a+.025*mixice)*(.54+.46*b)*(1.-shelter)*(1.-.89*apron(p));
		float level=clamp(min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y))*42.,0.,1.);
		// Clumps build up beside the wheels while their rolling surface stays level.
		if(abs(p.x-7.)<9. && abs(p.y-104.)<24.){
			vec2 tracks=(p-track_origin)/track_size;
			float wheel=textureLod(packed_snow,tracks,1.39).r;
			float compact=textureLod(live_tracks,tracks,0.).r;
			float outside=textureLod(packed_snow,tracks,3.016).r;
			float thrown_rim=clamp(2.83*outside-2.9*wheel,.0,1.);
			pile+=souk(p)*(.014*thrown_rim*(.573+.48*c)-.007*max(wheel,compact));
		}
		float datum=(holes-.48)*.014+.004*(b-.51)+.0012*(c-.54);
		// Interior slabs have a fixed threshold. Flatten the terrain on their footprint.
		float indoors=smoothstep(.018,.33,textureLod(inside,p/448.+.5,0.).r);
		bank=mix((pile*(.886+.36*frost)+datum)*level,-.017,indoors);
		VERTEX.y+=bank;
		world_pos.y+=bank;
	}
}
float lamp(vec3 position,vec3 reflected,float sharp){
	vec3 v=position-world_pos;
	float nd=clamp(dot(reflected,normalize(v)),0.,1.);
	return pow(nd,sharp)*min(1.,10./(dot(v,v)+.04));
}
void fragment(){
	vec2 p=world_pos.xz;
	float r=length(p);
	float street=lane_distance(p);
	float a=texture(gravel,p*.036).r;
	float b=texture(gravel,p*.143+vec2(.61,.77)).r;
	float c=texture(gravel,p*.46).r;
	float d=texture(gravel,p*1.173).r;
	float yard=zone==0?apron(p):.0;
	float forecourt=.0;
	float shade=.0;
	float market=.0;
	float old=.0;
	float fresh=.0;
	vec2 pressed=vec2(.0);
	float foundation_ao=.0;
	float walls=.0;
	if(zone!=2 && r<218.){
		vec2 uv=p/448.+.5;
		foundation_ao=textureLod(foundation,uv,.88).r;
		walls=textureLod(foundation,uv,2.31).r;
	}
	if(zone==0){
		market=souk(p);
		shade=lee(p)*market;
		if(abs(p.x-7.)<9. && abs(p.y-104.)<24.){
			vec2 uv=(p-track_origin)/track_size;
			float taper=1.-smoothstep(.457,.498,max(abs(uv.x-.5),abs(uv.y-.5)));
			float distance_to_eye=length(CAMERA_POSITION_WORLD-world_pos);
			old=texture(packed_snow,uv).r*taper;
			fresh=texture(live_tracks,uv).r*taper*(1.-smoothstep(6.,15.,distance_to_eye));
			vec2 spread=1./vec2(textureSize(live_tracks,0));
			pressed=vec2(texture(live_tracks,uv+vec2(spread.x,0.)).r-texture(live_tracks,uv-vec2(spread.x,0.)).r,
				texture(live_tracks,uv+vec2(.0,spread.y)).r-texture(live_tracks,uv-vec2(.0,spread.y)).r);
			pressed*=taper*(1.-smoothstep(5.,12.,distance_to_eye));
		}
	}
	float foot=max(.788*old,fresh*.956);
	vec2 st=p*.414+vec2(.09*a,.11*b);
	vec2 raw_uv=broken(p)+vec2(.035*b,.044*a);
	vec2 ice_uv=drift_uv(p+vec2(.124*b,.089*a));
	vec2 flakes_uv=mat2(vec2(.868,.497),vec2(-.497,.868))*p*.458;
	float height=texture(pits,raw_uv).r;
	vec3 dirty=texture(asphalt_Diffuse,raw_uv).rgb;
	float mud=dot(dirty,vec3(.33,.53,.14));
	vec3 chip=texture(slush_Diffuse,st).rgb;
	vec3 salt=texture(drift_Diffuse,ice_uv).rgb;
	vec3 crust=texture(snow_Diffuse,flakes_uv).rgb;
	float wind=1.7*(a-.45)+1.15*(b-.5)+.56*(c-.48)+.27*(d-.44);
	float trench=clamp((.492-height)*5.8,.0,1.);
	float ice_ridge=drift_amount(p,b,c,d)*market;
	float edge=street;
	float rut=1.-smoothstep(.083,.302,abs(edge-1.41-.25*(b-.52)));
	float path=0.;
	if(zone==0){
		if(r>146.){
			float side=min(abs(p.x),abs(p.y));
			float deviation=1.55*(a-.468)+1.14*(chip.r-.5)+.86*(salt.r-.5);
			edge=street+deviation;
			float approach=span(abs(r-182.)+.61*wind,14.44,5.27,5.9)*span(side+.27*wind,5.71,5.81,5.12);
			forecourt=clamp(approach*(.843+.11*wind),0.,1.);
			yard=max(yard,forecourt*.59);
			float curb=abs(side-4.194-.14*sin(.35*r)-.28*wind);
			float rimtrack=abs(r-182.-.18*sin(side*.347)-.083*wind);
			float trail=min(abs(curb-.534),min(abs(side-1.221+.192*wind),abs(rimtrack-1.19)));
			rut=max(rut,(1.-smoothstep(.096,.264,trail))*(.811+.171*c));
			edge=min(edge,4.52-forecourt*1.403+1.566*wind);
		}
		float half_width=abs(p.x-6.12);
		edge=mix(edge,half_width+.51,market);
		rut=mix(rut,old*(.48+.39*c),market);
		path=clamp(yard+shade*.968,0.,1.);
	}else if(zone==1){
		path=1.;
		float roof=span(abs(p.x),17.,9.,.43)*span(p.y,42.13,3.68,.38);
		shade=max(roof,span(p.x,0.,5.3,.41)*span(p.y,-21.13,6.39,.39));
	}else{
		edge=street*1.23;
		if(p.y<55.&&p.y>32.&&abs(p.x)<4.)shade=1.;
		rut=1.-smoothstep(.08,.27,abs(abs(edge-2.21)-.896+.14*(b-.5)));
	}
	// The broken asphalt is exposed through ice lenses. Only the lowest
	// parts take on a mirror finish, with an uneven rim of re-frozen water.
	float spots=.26*(chip.r-.48)+.453*(crust.r-.604)+.14*(d-.51);
	float spread=smoothstep(2.24,4.85,edge+wind+.97*(frost-.35)+spots*1.51);
	float powder=smoothstep(.553,.778,.45*b+.23*c+.11*d+.21*a+spots*.128);
	float zebra=smoothstep(.38,.68,.32*a+.27*b+.138*c+.189*chip.g+.083*d+.055*(frost-.4));
	spread=max(spread,powder*.71);
	float worn_path=market*clamp(1.-.864*shade,0.,1.);
	float broken_rim=smoothstep(2.495,4.179,edge+.38*wind+.279*(chip.g-.5));
	spread=mix(spread,max(.752*zebra,broken_rim*.908),worn_path*.861);
	spread=max(spread,clamp((.76+.31*zebra)*ice_ridge+smoothstep(.016,.089,bank),.0,1.));
	spread=max(spread,smoothstep(.08,.46,walls)*.938);
	spread*=1.-.977*shade;
	spread*=1.-.722*market*crossing(p)*smoothstep(2.6,3.86,edge);
	if(zone==0)spread*=1.-yard*.71;
	float snow=clamp(spread*(1.-.814*foot-.253*rut)*(1.-.166*market),0.,1.);
	float broken_ice=smoothstep(.319,.737,b*.358+c*.22+chip.r*.242+a*.18);
	float compaction=clamp(.23+.49*market+.18*yard+.28*rut-.59*spread+.26*b,.0,1.);
	float rim=1.-smoothstep(.096,.48,abs(abs(p.x-6.136)-3.28));
	float saturation=.282*a+.372*b+.173*c+.173*d+.167*trench+.074*rut+.079*foot+.046*market*rim;
	float trough=(1.-smoothstep(-.004,.0036,bank))*(1.-smoothstep(.076,.48,snow));
	saturation+=.097*market*trough*(1.-shade);
	saturation+=.091*forecourt+.043*yard;
	float wet=smoothstep(.283,.683,saturation)*(1.-snow);
	float pool=smoothstep(.496,.633,saturation+.136*(chip.r-.54)-.043*frost)*(1.-snow)*(1.-.78*shade)*(1.-.73*path+.346*forecourt);
	vec3 gravel_rgb=mix(vec3(mud),dirty,.31)*vec3(1.12,1.185,1.224);
	gravel_rgb*=.783+.323*a+.23*c;
	vec3 worn=mix(gravel_rgb,chip*vec3(.704,.727,.75),.46+.254*broken_ice+.132*compaction);
	worn=mix(worn,gravel_rgb,.55*trench);
	vec2 tile_uv=p*.479;
	vec3 normal_stone=texture(asphalt_nor_gl,raw_uv).rgb*2.-1.;
	vec3 normal_frost=texture(slush_nor_gl,st).rgb*2.-1.;
	vec2 stone=mat2(vec2(.974,.225),vec2(-.225,.974))*normal_stone.xy;
	vec2 grit=mix(stone*.716,normal_frost.xy*.576,.306+.45*broken_ice);
	float rough0=texture(asphalt_Rough,raw_uv).r;
	float rough1=texture(slush_Rough,st).r;
	if(path>.001){
		vec3 tile=texture(pavers_Diffuse,tile_uv).rgb;
		vec2 crack=texture(pavers_nor_gl,tile_uv).rg*2.-1.;
		float age=texture(pavers_Rough,tile_uv).r;
		worn=mix(worn,tile*vec3(1.08,1.16,1.27)*(.77+.4*c),path);
		grit=mix(grit,crack*.842+normal_frost.xy*.14,path);
		rough0=mix(rough0,age,path);
	}
	vec3 pack=mix(crust*vec3(.896,.935,.978),salt*vec3(.92,.953,.977),.333+.47*b);
	pack*=.733+.191*spread+.116*c;
	pack=mix(pack,vec3(.469,.45,.433)*(.72+chip.g*.68),market*(1.-.67*spread)*.41);
	vec3 surface=mix(worn*(1.-.368*wet-.221*pool),pack,snow);
	surface*=1.-(.24+.21*shade)*smoothstep(.136,.71,foundation_ao);
	surface*=1.-.158*walls-.236*foot-.104*rut;
	surface*=1.-.19*shade;
	if(zone==0 && r<218.)surface*=1.-.78*smoothstep(.0,.27,texture(inside,p/448.+.5).r);
	vec2 crystal=texture(snow_nor_gl,flakes_uv).rg*2.-1.;
	vec2 frozen=texture(drift_nor_gl,ice_uv).rg*2.-1.;
	frozen.x*=sign(fract(p.x*.321*1.083)-.5);
	vec2 powder_n=mat2(vec2(.868,.497),vec2(-.497,.868))*crystal;
	vec2 detail=mix(grit*(1.-.32*wet),mix(powder_n*.64,frozen*.688,.57),snow);
	detail*=1.-.912*pool;
	detail+=vec2(pressed.x,-pressed.y)*(.047+.127*snow);
	vec3 base=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	if(bank>.014){
		vec3 slope=normalize(cross(dFdy(world_pos),dFdx(world_pos)));
		detail+=vec2(slope.x,-slope.z)*sign(slope.y)*smoothstep(.014,.077,bank)*.386;
	}
	vec3 ground_normal=normalize(base+vec3(detail.x,.0,-detail.y));
	NORMAL=normalize(mat3(VIEW_MATRIX)*ground_normal);
	if(market>.001){
		vec3 ro=normalize(world_pos-CAMERA_POSITION_WORLD);
		vec3 rr=reflect(ro,normalize(mix(base,ground_normal,.947)));
		float vr=tail_power*(lamp(tail_left,rr,world_pos.y*5.+142.)+lamp(tail_right,rr,161.));
		float g=lamp(vec3(10.795,2.338,113.5),rr,123.)+lamp(vec3(10.795,2.239,110.5),rr,137.);
		g+=lamp(vec3(1.605,2.239,106.5),rr,145.)+lamp(vec3(1.605,2.239,115.3),rr,126.);
		g+=lamp(vec3(10.795,2.239,103.7),rr,113.)+lamp(vec3(1.605,2.239,94.5),rr,113.);
		g+=lamp(vec3(10.795,2.239,94.69),rr,111.)+lamp(vec3(10.795,2.239,87.99),rr,92.);
		EMISSION=market*(vec3(1.,.071,.021)*vr*.155+vec3(1.,.479,.178)*g*.783)*(.24*wet+.684*pool)*(.35+.97*c);
	}
	ALBEDO=OUTPUT_IS_SRGB?surface:pow(max(surface,vec3(.003)),vec3(2.18));
	float stone_r=mix(.376+.298*rough0+.153*rough1,.211+.218*d,wet);
	float powder_r=.551+.178*texture(snow_Rough,flakes_uv).r+.164*texture(drift_Rough,ice_uv).r;
	ROUGHNESS=clamp(mix(mix(stone_r,powder_r,snow),.101+.086*d,pool),.1,.95);
	SPECULAR=mix(.282,.447,wet);
	CLEARCOAT=.647*pool;
	CLEARCOAT_ROUGHNESS=.083+.074*c;
	AO=1.-.48*trench*(1.-pool)*(1.-snow)-.152*foot;
}
