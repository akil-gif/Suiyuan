shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone_Diffuse : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_nor_gl : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_Rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_Diffuse : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_nor_gl : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_Rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D steel_Diffuse : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D steel_nor_gl : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D steel_Rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D oxidation_Diffuse : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D oxidation_Rough : repeat_enable,filter_linear_mipmap;
uniform sampler2D oxidation_nor_gl : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float power = 1.0;
varying vec3 wp;
varying vec3 wn;
varying vec3 raw;
varying flat float lamp;
varying vec3 extent;
varying vec3 face;
varying vec3 shape;
varying flat float room;
varying vec3 ray;
void vertex(){
	wp = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	extent = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 eye=wp-CAMERA_POSITION_WORLD;
	ray=transpose(mat3(MODEL_MATRIX))*eye/extent;
	room=fract(dot(MODEL_MATRIX[3].xyz,vec3(.741372,.85784,.362104)));
	face = VERTEX;
	shape = NORMAL;
	raw = COLOR.rgb;
	lamp = COLOR.a * 5.;
}
float rect(vec2 p,vec2 bounds){
	vec2 box=abs(p)-bounds;
	float delta=max(box.x,box.y);
	return 1.-smoothstep(-.002,.002+min(fwidth(delta),.038),delta);
}
void fragment(){
	vec3 n = abs(wn);
	vec2 uv = n.y>0.62 ? wp.xz : vec2(n.x > n.z ? wp.z : wp.x,-wp.y);
	vec3 rgb = raw;
	vec3 normal_tex = vec3(0.0,0.0,1.0);
	float rough = .7;
	float metal = .0;
	float small = min(extent.z,min(extent.x,extent.y));
	bool timber = raw.r > raw.b*1.35 && raw.r > raw.g*1.12 && raw.r < .75 && raw.g > raw.r*.54;
	bool concrete = small>.39 && !timber && length(extent)>2.35 && raw.b<.79;
	if(lamp < .025){
		vec3 tex;
		if (concrete){
			vec2 a = uv * .226;
			tex = texture(stone_Diffuse,a).rgb;
			normal_tex = texture(stone_nor_gl,a).xyz*2.-1.;
			rough = texture(stone_Rough,a).r;
			rgb = raw*(.23+tex*1.25);
		}else if (timber){
			vec2 a = uv * .52;
			tex = texture(wood_Diffuse,a).rgb;
			normal_tex = texture(wood_nor_gl,a).xyz*2.-1.;
			rough = texture(wood_Rough,a).r;
			rgb = mix(raw*.68,tex*1.1,.64);
		}else{
			vec2 a = uv * .39;
			tex = texture(steel_Diffuse,a).rgb;
			normal_tex = texture(steel_nor_gl,a).xyz*2.-1.;
			rough = texture(steel_Rough,a).r;
			metal = .28;
			vec3 corrosion=texture(oxidation_Diffuse,uv*.72).rgb;
			float pits=texture(oxidation_Rough,uv*.72).r;
			float stain=smoothstep(.41,.65,dot(corrosion,vec3(.38,.43,.19))*.49+texture(grain,uv*.42).r*.51);
			float rusted=smoothstep(.055,.22,raw.r-raw.b)*.41;
			stain=clamp(stain+rusted*.75,0.,1.);
			rgb=mix(raw*(.54+tex.g*.88),corrosion*.87,stain*.73);
			normal_tex=mix(normal_tex,texture(oxidation_nor_gl,uv*.72).rgb*2.-1.,.23+.55*stain);
			metal=.43-.31*stain;
			rough=mix(rough,pits,stain);
			if(raw.b>.72 && raw.g>.69 && raw.r>.57){
				rgb=mix(rgb,raw,.84);
				metal=0.;
			}
		}
		float streaks = texture(grain,uv*vec2(.21,.036)).r;
		float grainy = texture(grain,uv*1.1).r;
		float dirt = smoothstep(.09,.70,streaks*.8+grainy*.2);
		if(concrete){
			float rind=texture(grain,uv*vec2(1.28,.072)).r;
			float drainage=texture(grain,uv*vec2(.55,.028)).r;
			float seep=smoothstep(.48,.69,.37*rind+.63*drainage);
			float flake=smoothstep(.56,.72,grainy*.5+streaks*.26+rind*.24);
			rgb *= mix(vec3(.95,.97,1.05),vec3(.53,.42,.35),seep*.89);
			rgb += (.10+.13*seep)*flake;
			float form_joint = smoothstep(.472,.5,abs(fract(uv.y*.324+rind*.003)-.5));
			float panel = smoothstep(.485,.5,abs(fract(uv.x*.44+grainy*.004)-.5));
			rgb *= 1.-.34*max(form_joint,panel)*(1.-n.y);
		}
		float base = min(abs(wp.y),abs(wp.y-30.));
		float soak = 1.-smoothstep(.0,.48+grainy*.35,base);
		vec3 edge = (.5 - abs(face))*extent+abs(shape)*3.;
		float chip = 1.-smoothstep(.0,.016+grainy*.023,min(edge.x,min(edge.y,edge.z)));
		float scrape = (1.-smoothstep(.501,.51,max(abs(face.x),abs(face.z))))*chip;
		rgb = rgb*(.71+.37*dirt)*(1.-.33*soak) + vec3(.12,.115,.107)*scrape*grainy;
		rough = clamp(rough*.73+.19-.21*soak,.26,.95);
		if(n.y>.69 && wp.y>2.57 && !(abs(abs(wp.x)-17.)<9.45 && abs(wp.z-42.1)<4.1 && wp.y<36.5) && raw.r<.76 && length(extent.xz)>.21){
			float frost=smoothstep(.34,.60,.55*grainy+.45*streaks);
			rgb=mix(rgb,vec3(.74,.82,.88),frost*.87*max(wn.y,0.));
		}
		vec3 tangent = n.y>.62?vec3(1.,0.,0.):(n.x>n.z?vec3(0.,0.,1.):vec3(1.,0.,0.));
		vec3 bitangent = n.y>.62?vec3(0.,0.,-1.):vec3(0.,1.,0.);
		vec3 bump = tangent*normal_tex.x+bitangent*normal_tex.y;
		NORMAL = normalize(NORMAL + (mat3(VIEW_MATRIX)*bump)*.67);
	}
	ALBEDO = OUTPUT_IS_SRGB?rgb:pow(max(rgb,vec3(.001)), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	vec3 lit = OUTPUT_IS_SRGB ? raw*.74 : pow(raw,vec3(2.1))*1.65;
	if(lamp>.03 && extent.y>.23 && max(extent.x,extent.z)>.52 && min(extent.x,extent.z)<.18){
		// A recess, a second plane for blinds, and a deeper layer for room contents.
		bool yz=extent.x<extent.z;
		vec2 pane=yz?face.zy:face.xy;
		vec3 to_back=yz?ray.zyx:ray;
		vec2 bounds=vec2(yz?extent.z:extent.x,extent.y);
		vec2 path=clamp(to_back.xy/max(.32*length(ray),abs(to_back.z)),vec2(-1.4),vec2(1.4))/bounds;
		vec2 recess=pane+path*.096;
		vec2 blind=pane+path*.21;
		vec2 back=pane+path*.543;
		vec2 ledge=(.5-abs(pane))*bounds;
		float clearance=min(ledge.x,ledge.y);
		float speckle=texture(grain,uv*.93).r;
		float patina=texture(oxidation_Diffuse,uv*1.21).g;
		float grime=texture(grain,uv*vec2(4.3,.38)).r;
		float dust=texture(grain,uv*vec2(.51,.86)).r;
		float borders=1.-smoothstep(.012,.102+.13*speckle,clearance);
		float glass=rect(pane,vec2(.5)-.037/bounds);
		float rabbet=rect(recess,vec2(.499)-.041/bounds);
		float pick=fract(room*49.4);
		float bar_size=extent.y>.7?.021:.013;
		if(bounds.x>1.02)glass*=1.-rect(pane,vec2(.018/bounds.x,.54));
		if(extent.y>.8&&room>.19)glass*=1.-rect(pane-vec2(.0,.217),vec2(.54,bar_size/bounds.y));
		float frost=smoothstep(.42,.78,borders*.62+speckle*.27+patina*.26);
		vec3 frame=mix(vec3(.027,.025,.021),vec3(.146,.141,.123),room*.54+patina*.45);
		vec3 reflection=mix(vec3(.023,.039,.054),vec3(.148,.193,.246),smoothstep(-.46,.59,pane.y-path.y*.51));
		reflection*=.44+.56*smoothstep(.22,.62,grime+pane.y*.25);
		float veil=.29+.53*abs(sin(room*17.));
		float wrinkles=sin(blind.x*64.+.2*sin(blind.y*13.+pick)+.157*speckle);
		float draw=smoothstep(.0,.026,abs(blind.x+room*.149-.081)+.086*blind.y*blind.y-.32*pick-.07);
		vec3 curtain=mix(vec3(.264,.186,.111),vec3(.59,.567,.457),veil)*(.912+.16*wrinkles+.08*speckle);
		float falloff=.46+.49*max(.0,1.-length((back-vec2(room-.5,.18))*vec2(.97,1.32)));
		float shelf=rect(back-vec2(.41-room*.53,-.46),vec2(.313,.171));
		float bottle=rect(back-vec2(.4-room*.53,-.21),vec2(.027,.102));
		float trunk=rect(back-vec2(.32,-.39),vec2(.142,.287));
		float side=rect(back-vec2(-.522,.084),vec2(.16,.46));
		float unit=clamp(shelf+bottle+trunk+side,.0,1.);
		float wire=rect(back-vec2(pick*.46-.23,.42),vec2(.005,.16));
		float shade=rect(back-vec2(pick*.46-.23,.235),vec2(.092-.37*(back.y-.235),.053));
		float lamp_glow=(1.-smoothstep(.018,.21,length(back-vec2(pick*.46-.23,.163))));
		vec3 inside=mix(vec3(.81,.74,.62),vec3(.98,.95,.84),pick)*falloff;
		inside*=1.-.84*unit-.35*wire;
		inside+=vec3(1.34,1.21,.833)*lamp_glow;
		inside*=1.-.82*shade;
		if(room<.34)draw=0.;
		if(room>.816){
			draw=1.-smoothstep(.19,.225,.52-blind.y-.4*pick);
			curtain=vec3(.39+.11*sin(blind.y*94.));
		}
		inside=mix(inside,curtain,draw*.867);
		float powered=smoothstep(.07,.21,lamp);
		vec3 glaze=mix(reflection,reflection*.41,powered);
		glaze=mix(glaze,vec3(.271,.315,.329),frost*.62);
		ALBEDO=mix(frame,glaze,glass);
		ROUGHNESS=mix(.679,.227+.22*grime+.2*frost,glass);
		METALLIC=.192*(1.-glass);
		lit*=glass*mix(.19,1.,rabbet)*powered*max(inside,vec3(.047))*(1.-.45*frost)*(.72+.33*dust);
	}
	EMISSION = lit*lamp*mix(.4,1.,power);
}
