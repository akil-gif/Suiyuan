shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D skin_Diffuse:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D skin_nor_gl:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D skin_Rough:filter_linear_mipmap,repeat_enable;
uniform sampler2D grime:filter_linear_mipmap,repeat_enable;
uniform sampler2D freeze:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D noise_map:filter_linear_mipmap,repeat_enable;
instance uniform float fleet=0.;
uniform int coating=0; // masonry, iron, timber, snow, ice, glass, opaque, filament, cloth
uniform float patina=.5;
uniform float watt=0.;
uniform float supply=1.;
varying vec3 world;
varying vec3 face;
varying vec3 local;
varying vec3 n;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=NORMAL;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	local=VERTEX;
}
void fragment(){
	vec3 normal=normalize(n);
	vec3 loc=fleet>.5?local:world;
	vec3 m=fleet>.5?abs(face):abs(normal);
	bool top=m.y>max(m.x,m.z);
	vec2 plane=top?loc.xz:vec2(m.x>m.z?loc.z:loc.x,-loc.y);
	float front_sheet=top?.0:1.;
	float stain=texture(noise_map,plane*vec2(.73,.074)).r;
	float large=texture(noise_map,plane*.079).r;
	float fine=texture(noise_map,plane*1.193).r;
	vec3 sand=texture(grime,plane*.653).rgb;
	float speck=texture(grime,plane*4.786).g;
	vec3 tint=COLOR.rgb;
	if(fleet>1.5 && distance(tint,vec3(.247,.408,.396))<.05)tint=vec3(.537,.238,.166);
	vec3 raw=texture(skin_Diffuse,UV).rgb;
	vec3 bump=texture(skin_nor_gl,UV).xyz*2.-1.;
	float surf=texture(skin_Rough,UV).r;
	float run=smoothstep(.446,.702,.411*stain+.327*sand.g+.262*large);
	if(top)run*=.21;
	float salt=texture(freeze,plane*.76).g;
	float base=1.-smoothstep(.0,.68+.64*stain,world.y);
	float stain_rain=clamp(smoothstep(.367,.722,.273*fine+.421*stain+.306*sand.g),0.,1.);
	float wear=clamp((.261+.61*patina)*stain_rain+.217*base,0.,1.);
	float weather=smoothstep(.46,.764,stain*.37+speck*.239+sand.g*.391);
	float k=.49;
	float shine=.37;
	float r=surf*.56+.29;
	float metal=0.;
	float ao=1.-.27*base-.096*wear;
	vec3 dye=tint;
	vec3 emission=vec3(0.);
	if(coating==0){
		vec3 natural=mix(raw,vec3(dot(raw,vec3(.31,.53,.16))),.152);
		dye=natural*(tint*1.04+vec3(.437,.428,.431));
		float dust=.88+large*.229+fine*.089;
		dye*=dust*(1.-.23*run-.131*wear);
		dye=mix(dye,sand*vec3(.676,.61,.536),.183*weather);
		dye*=1.-.23*base;
		k=.673;
		r=.334+.47*surf-.262*wear;
	}else if(coating==1){
		float rust=smoothstep(.428,.719,.258*surf+.34*sand.r+.206*speck+.196*stain);
		float scab=smoothstep(.591,.756,.64*raw.r+.204*stain+.156*speck);
		if(fleet>.5){
			dye=tint*(.76+.18*raw.g+.18*large+.127*fine);
			rust*=.12+.83*smoothstep(.45,.75,stain);
			scab*=.47;
		}else dye=tint*(.61+.56*raw+.24*large);
		dye=mix(dye,sand*vec3(.83,.699,.592),rust*patina);
		dye=mix(dye,vec3(.53,.493,.431),scab*.442);
		dye*=1.-.237*wear;
		metal=.545-.243*rust;
		r=.313+surf*.316+.2*rust-.214*wear;
		k=(fleet>.5)?.24:.708;
	}else if(coating==2){
		dye=raw*(tint*1.12+vec3(.394,.381,.36));
		dye*=.921+.173*large+.118*fine-.127*run;
		dye=mix(dye,vec3(.576,.47,.334),smoothstep(.548,.779,.581*sand.r+.271*fine+.149*speck)*.483);
		k=.679;
		r=.236+.61*surf-.214*wear;
	}else if(coating==3){
		float fresh=clamp(.23+.747*raw.g+.126*salt,.46,1.);
		float porous=texture(skin_Diffuse,plane*2.437).g;
		dye=tint*(.949+.137*(porous-.61))*(.669+.414*fresh);
		dye*=.952+.041*normal.y;
		k=.364;
		r=.601+.195*surf;
		shine=.316;
		ao=1.-.098*(1.-normal.y);
		BACKLIGHT=vec3(.042,.059,.069);
	}else if(coating==4){
		float edge=pow(1.-clamp(abs(dot(VIEW,NORMAL)),.0,1.),2.12);
		dye=mix(vec3(.344,.441,.514),tint*1.124,.29+.57*edge+.09*stain);
		k=.18;
		r=.109+.132*speck;
		metal=.31;
		shine=.773;
	}else if(coating==5){
		// Pane UVs are local; reflection and sill freeze follow the actual window.
		vec2 q=fract(UV);
		vec3 v=normalize(CAMERA_POSITION_WORLD-world);
		float edge=1.-smoothstep(.014,.19,min(min(q.x,q.y),min(1.-q.x,1.-q.y)));
		float frost=smoothstep(.53,.827,.34*stain+.247*speck+.15*sand.r+.42*edge);
		float view=abs(dot(v,normal));
		vec2 room=q+vec2(dot(v,vec3(normal.z,.0,-normal.x)),v.y)*(.24/max(.33,view));
		float slat=.79+.087*cos(room.x*37.+stain*1.323)+.085*stain;
		float blind=smoothstep(.0,.074,abs(room.x-.52)-.273-.062*sin(room.y*5.313));
		float shade=mix(1.,.51*slat,blind);
		float rack=1.-smoothstep(.006,.018,abs(room.y-.71));
		float beam=1.-smoothstep(.0,.04,abs(room.x-.486));
		shade*=1.-.29*max(beam,rack);
		dye=vec3(.119,.172,.216)*(.69+.56*large+.235*stain);
		dye=mix(dye,vec3(.574,.649,.713),.58*frost);
		metal=.28;
		r=.162+.31*frost+.091*weather;
		k=.086;
		emission=pow(tint,vec3(2.24))*watt*mix(.19,1.,supply)*(.74+.31*large)*shade*(1.-.557*frost);
	}else if(coating==6){
		dye*=.738+.237*fine+.146*large;
		r=.664+.23*fine;
		k=.187;
	}else if(coating==7){
		dye=tint;
		emission=pow(tint,vec3(2.19))*watt*mix(.269,1.,supply);
		r=.293;
		k=.047;
	}else if(coating==17){
		float pat=texture(noise_map,plane*vec2(.69,1.48)).r;
		float boot=.35+.62*smoothstep(.36,.621,.487*pat+.279*large+.234*speck);
		dye=raw*(.236+.774*tint)*(.717+.23*fine+.267*pat);
		dye=mix(dye,tint,.372);
		float walked=dot(normal,vec3(.0,1.,.0))>.72?boot:.0;
		r=clamp(.411+surf*.346-.163*walked,.347,.794);
		shine=.291;
		k=.459;
		CLEARCOAT=.113*walked;
		CLEARCOAT_ROUGHNESS=.473;
	}else if(coating==18){
		float hands=smoothstep(.416,.783,.43*fine+.308*speck+.262*large);
		dye=mix(raw*vec3(.913,.874,.804),tint,.421)*(.793+.173*large+.327*fine);
		dye*=1.-.1*hands;
		k=.521-.247*hands;
		r=clamp(.356+.296*surf-.119*hands,.354,.661);
		shine=.318+.1*hands;
		CLEARCOAT=.137+.211*hands;
		CLEARCOAT_ROUGHNESS=.487-.109*hands;
	}else if(coating==16){
		dye=tint*(.915+.098*raw.g+.067*large);
		metal=.04;
		r=.493+.142*surf;
		k=.047;
	}else if(coating==10 || coating==13){
		// Paint wears where handling exposes wood and bare enamel.
		float scuff=smoothstep(.557,.699,large*.22+fine*.25+speck*.26+raw.g*.27);
		float chip=smoothstep(.48,.77,scuff*.73+weather*.27);
		vec3 substrate=coating==10?raw*vec3(1.24,1.096,.887):mix(sand*.78,vec3(.552,.516,.473),.363);
		dye=mix(tint*(.539+.307*fine+.477*raw.g+.231*large),substrate,chip*.87);
		metal=coating==10?0.:.195+.474*chip;
		r=(coating==10?.476:.285)+.171*surf+.19*chip;
		k=coating==10?.492:.163;
		ao=1.-.173*base;
	}else if(coating==11){
		// Meltwater spreads across boards and follows neither the saw kerf
		// nor the UV seams. Dry and wet planks have different highlight widths.
		vec2 a=plane+vec2(large*.248,stain*.158);
		float mineral=texture(noise_map,a*mat2(vec2(.136,.069),vec2(-.107,.223))).r;
		float wet=smoothstep(.427,.654,.547*mineral+.233*large+.148*fine+.072*speck);
		wet*=top?.922:.289;
		if(local.y>.366)wet*=.795;
		dye=mix(raw*vec3(.921,.924,.94),tint,.356)*(.806+large*.267+mineral*.194);
		dye*=1.-wet*.284;
		k=.448-.271*wet;
		r=mix(.219+.429*surf,.112+.077*fine,wet);
		shine=.501+.19*wet;
		CLEARCOAT=.283+.489*wet;
		CLEARCOAT_ROUGHNESS=.368-.241*wet;
		ao=1.-.12*base;
	}else if(coating==12){
		vec3 mortar=mix(raw,vec3(dot(raw,vec3(.299,.587,.114))),.441);
		dye=mix(mortar,vec3(.658,.61,.539),.48)*(.832+.236*large-.18*weather);
		dye=mix(dye,sand*vec3(.799,.872,.793),.475*run);
		r=.592+.269*surf;
		k=.672;
	}else if(coating==14){
		dye=tint*(.93+.131*raw.r);
		k=.048;
		r=.188+.1*surf;
		shine=.61;
		CLEARCOAT=.524;
		CLEARCOAT_ROUGHNESS=.146;
	}else if(coating==15){
		dye=tint*(.52+raw.g*.976+.105*large);
		r=.853;
		k=.183;
	}else{
		// Waxed canvas. Runoff darkens low folds, while abrasion exposes
		// a more diffuse weave where the old waterproofing has worn away.
		vec3 fibre=texture(skin_Diffuse,UV*3.72).rgb;
		float old=smoothstep(.33,.72,stain*.25+.27*large+.18*fibre.g+.30*speck);
		float wet=clamp((1.-smoothstep(2.322,2.951,world.y))*.419+run*.57,0.,.93);
		dye=tint*(.392+.684*raw.g+.244*fibre.r+.202*sand.g+.19*fine);
		dye=mix(dye,vec3(.496,.418,.309)*(.4+fibre.g),.349*old*old);
		dye*=1.-.239*weather-.238*wet;
		bump.xy+=.36*(texture(skin_nor_gl,UV*3.72).rg*2.-1.);
		k=.783;
		r=.52+.291*surf+.063*old-.245*wet;
		shine=.296+.16*wet;
		BACKLIGHT=tint*tint*.067;
	}
	if(coating<=2 && local.y>1. && world.y>1.){
		float settled=smoothstep(.57,.905,normal.y)*smoothstep(.407,.688,.266*large+.264*salt+.47*stain);
		dye=mix(dye,vec3(.604,.657,.737)*(.878+.19*salt),settled*.789);
		metal*=1.-settled;
		r=mix(r,.68,settled);
	}
	// The derivative frame also works on splayed reveals and on rotated wings.
	vec3 world_dx=dFdx(world);
	vec3 world_dy=dFdy(world);
	vec2 st_dx=dFdx(UV);
	vec2 st_dy=dFdy(UV);
	vec3 p1=cross(world_dy,normal);
	vec3 p2=cross(normal,world_dx);
	vec3 t=p1*st_dx.x+p2*st_dy.x;
	vec3 b=p1*st_dx.y+p2*st_dy.y;
	float inv=inversesqrt(max(.000000000001,max(dot(t,t),dot(b,b))));
	float sign_side=FRONT_FACING?1.:-1.;
	vec3 push=(t*bump.x-b*bump.y)*k*inv;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*push*sign_side);
	ALBEDO=OUTPUT_IS_SRGB?dye:pow(max(dye,vec3(.0001)),vec3(2.2));
	EMISSION=emission;
	AO=ao;
	SPECULAR=shine;
	METALLIC=metal;
	ROUGHNESS=clamp(r,.109,.962);
}
