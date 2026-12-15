shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D grime:repeat_enable,filter_linear_mipmap;
uniform sampler2D ice:repeat_enable,filter_linear_mipmap;
uniform sampler2D noise_map:repeat_enable,filter_linear_mipmap;
uniform float mist=.0;
uniform bool roof=false;
varying vec3 world;
varying vec3 facing;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	// The glass is a thin sheet. Real contents on the far side supply the light.
	vec2 pane=abs(facing.x)>abs(facing.z)?vec2(world.z,world.y):world.xy;
	if(roof)pane=vec2(world.x+sign(facing.x)*(.286*world.y),world.z);
	float moisture=texture(noise_map,pane*(roof?vec2(.34,.31):vec2(.68,.275))).r;
	float flow=texture(grime,pane*(roof?vec2(.77,1.918):vec2(1.94,.537))).g;
	float cover=texture(ice,pane*.644).g;
	float fleck=texture(grime,pane*3.23).r;
	float freezing=smoothstep(.48,.79,.23*moisture+.23*flow+.19*fleck+.35*cover);
	vec2 gap=min(fract(UV),1.-fract(UV));
	float seal=(1.-smoothstep(.009,.129,min(gap.x,gap.y)))*(.24+.37*moisture+.3*cover);
	float glaze=clamp(.36*freezing+.31*mist+.47*seal,.0,.94);
	float edge=pow(1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.),3.);
	float settling=roof?smoothstep(.46,.79,moisture*.388+cover*.33+fleck*.133+.17*seal)*smoothstep(.27,.86,abs(facing.y)):0.;
	ALBEDO=mix(vec3(.059,.091,.114),vec3(.39,.463,.521),glaze*.52+.47*settling);
	ALPHA=clamp(.072+.41*glaze+.53*edge+.329*settling,.067,.91);
	ROUGHNESS=clamp(.146+.33*glaze+.241*settling,.13,.78);
	SPECULAR=.357;
	METALLIC=.018;
	NORMAL=normalize(NORMAL+vec3(flow-.42,fleck-.42,0.)*.023);
}
