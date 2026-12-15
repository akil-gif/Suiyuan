shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D cliff_Diffuse : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D cliff_nor_gl : repeat_enable,filter_linear_mipmap;
uniform sampler2D cliff_Rough : repeat_enable,filter_linear_mipmap;
uniform sampler2D powder : repeat_enable,filter_linear_mipmap;
uniform float daylight=1.;
uniform float snowfall=.45;
varying vec3 world;
varying vec3 slope;
void vertex(){
	world=VERTEX;
	slope=NORMAL;
}
void fragment(){
	vec3 n=normalize(slope);
	float across=atan(world.x,world.z)*57.2958;
	vec2 uv=vec2(across*.147-world.y*.009,-world.y*.031);
	vec3 bed=texture(cliff_Diffuse,uv).rgb;
	vec3 air=texture(powder,uv*.68).rgb;
	vec3 broken=texture(cliff_nor_gl,uv).rgb*2.-1.;
	float cracks=texture(cliff_Rough,uv*2.91).r;
	vec3 rock_normal=normalize(n+vec3(broken.x,broken.y,.0)*.32);
	float light=.5+.5*dot(rock_normal,normalize(vec3(-.68,.45,.58)));
	float height=smoothstep(18.,133.,world.y);
	float patches=COLOR.r*.47+COLOR.b*.34+cracks*.19;
	float snow=smoothstep(.44,.783,rock_normal.y*.61+patches*.54+.28*height-.19*bed.g);
	float shade=clamp(.65+.59*light-.26*COLOR.g,.34,1.);
	vec3 granite=mix(vec3(.115,.143,.18),vec3(.392,.416,.455),bed.g);
	granite*=.7+.53*cracks;
	vec3 cap=air*vec3(.696,.754,.833)*(.74+.23*light);
	vec3 surface=mix(granite,cap,snow)*shade;
	float d=length(world-CAMERA_POSITION_WORLD);
	float veil=clamp(.067+d*.00093+snowfall*.22+.21*(1.-smoothstep(16.,92.,world.y)),.235,.826);
	vec3 mist=mix(vec3(.35,.418,.515),vec3(.464,.54,.638),smoothstep(0.,111.,world.y));
	vec3 color=mix(surface,mist,veil)*(.25+.74*daylight);
	ALBEDO=OUTPUT_IS_SRGB?color:pow(max(color,vec3(.001)),vec3(2.2));
}
