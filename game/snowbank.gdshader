shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D skin_Diffuse:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D skin_nor_gl:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D skin_Rough:repeat_enable,filter_linear_mipmap;
uniform sampler2D noise_map:repeat_enable,filter_linear_mipmap;
uniform sampler2D grime:repeat_enable,filter_linear_mipmap;
uniform sampler2D freeze:repeat_enable,filter_linear_mipmap_anisotropic;
uniform float storm=.34;
varying vec3 w;
varying vec3 norm;

void vertex(){
	w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 plane=w.xz+vec2(.29,-.34)*w.y;
	vec2 st=plane*vec2(.764,.471);
	float curls=texture(noise_map,st).r;
	float chip=texture(noise_map,plane*2.15).r;
	float grains=texture(skin_Diffuse,plane*3.721).r;
	float spots=texture(freeze,plane*1.17).g;
	float ripples=texture(grime,plane*1.88).g;
	float sugar=.237*curls+.321*chip+.214*spots+.108*ripples+.12*grains;
	float edge=(sugar-.488)*.061+.0064;
	if(w.y<edge)discard;
	float h=w.y-edge;
	float dirt=(1.-smoothstep(-.046,.148,h+.128*(curls-.51)))*(.46+.692*(1.-sugar));
	float tar=1.-smoothstep(-.007,.042,h);
	float crust=smoothstep(.414,.74,.49*curls+.144*grains+.366*chip);
	float luma=texture(skin_Diffuse,st).g;
	vec3 clean=COLOR.rgb*(.704+.246*luma+.084*grains+.141*spots);
	vec3 salt=vec3(.442,.421,.408)*(.712+.426*ripples+.096*spots);
	vec3 mix_rgb=mix(clean,salt,clamp((.658*dirt+.322*tar+.119*(1.-crust))*(1.1-.16*storm),0.,1.));
	mix_rgb*=1.-.28*tar;
	vec3 n=normalize(norm);
	vec2 fine=texture(skin_nor_gl,plane*2.143).rg*2.-1.;
	vec2 clods=texture(skin_nor_gl,st).rg*2.-1.;
	vec2 rip=vec2(dFdx(sugar),dFdy(sugar));
	float grit=1.-smoothstep(3.2,11.,length(CAMERA_POSITION_WORLD-w));
	vec2 push=clods*.29+fine*(.079+.062*dirt);
	vec3 perturbed=normalize(n+vec3(push.x,.0,-push.y));
	NORMAL=normalize(mat3(VIEW_MATRIX)*perturbed-vec3(rip,0.)*.49*grit);
	ALBEDO=OUTPUT_IS_SRGB?mix_rgb:pow(mix_rgb,vec3(2.18));
	SPECULAR=.358+.181*tar;
	ROUGHNESS=clamp(.58+.121*texture(skin_Rough,st).r+.114*grains-.238*dirt-.118*tar,.219,.94);
	AO=.991-.159*dirt-.184*tar;
	BACKLIGHT=vec3(.079,.094,.121)*(1.-dirt)*.73;
}
