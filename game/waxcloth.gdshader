shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fabric_Diffuse : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fabric_Rough : repeat_enable,filter_linear_mipmap;
uniform sampler2D fabric_nor_gl : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D smut : repeat_enable,filter_linear_mipmap;
uniform sampler2D snow : repeat_enable,filter_linear_mipmap;
uniform vec3 dye;
varying vec3 pos;
void vertex(){
	pos=VERTEX;
	VERTEX.x+=UV2.y*UV.x*UV.x*sin(3.*TIME+7.1*VERTEX.z+UV2.x)*.019;
}
void fragment(){
	vec2 coord=vec2(UV.x*mix(4.1,.26,UV2.y),UV.y*5.53)+UV2.x;
	float irregular=texture(smut,coord*.72).r;
	float scab=texture(smut,coord*.33+UV2.x).g;
	float cloth=texture(fabric_Diffuse,coord*1.72).r;
	float seam=smoothstep(.486,.5,abs(fract(4.*UV.y+.07)-.5));
	vec3 fray=texture(fabric_nor_gl,coord*1.72).xyz*2.-1.;
	vec3 rgb=dye*(.43+.72*cloth+.49*irregular)*(.70+.44*scab);
	float water=1.-smoothstep(.72,.96,UV.x+.11*irregular);
	rgb*=1.-UV2.y*.28*(1.-water);
	rgb*=1.-.62*seam;
	float band=smoothstep(.94,.985,UV.x)*UV2.y;
	rgb=mix(rgb,vec3(.35,.25,.15),band*.65);
	float seamline=1.-smoothstep(.0,.005,abs(UV.x-.915));
	rgb+=.18*seamline*UV2.y*step(.32,fract(UV.y*212.));
	vec3 frosted=texture(snow,coord*.29).rgb;
	if(FRONT_FACING && UV2.y<.5){
		float pack=smoothstep(.12,.38,.33+.4*irregular-.48*scab+.22*cos(UV.y*9.));
		rgb=mix(rgb,frosted,pack);
	}
	ALBEDO=OUTPUT_IS_SRGB?rgb:pow(max(rgb,vec3(.001)),vec3(2.2));
	NORMAL=normalize(NORMAL+.117*vec3(fray.xy,0.));
	ROUGHNESS=.52+.34*texture(fabric_Rough,coord*1.72).r;
}
