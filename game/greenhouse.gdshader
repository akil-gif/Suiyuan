shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, depth_draw_never;
uniform sampler2D noise_map : repeat_enable,filter_linear_mipmap;
uniform sampler2D ice : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float power = 1.;
varying vec3 world;
varying float dist;
varying vec3 normal;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	dist=length(CAMERA_POSITION_WORLD-world);
}
void fragment(){
	float rise=abs(world.z-42.1);
	float angle=atan(world.y-32.54,max(rise,.001));
	float y=world.y<32.54?world.y-30.:2.54+angle*4.1;
	vec2 p=vec2(world.x,y);
	vec2 frame=vec2(abs(fract((world.x+9.43-17.*sign(world.x))/1.886)-.5)*1.886,
		world.y<32.54?abs(y-1.67):abs(fract((y-2.54)/1.0734)-.5)*1.0734);
	float edge=min(.943-frame.x,(world.y<32.54?.85:.537)-frame.y);
	vec3 ice_noise=texture(ice,p*.88).rgb;
	float stain=texture(noise_map,p*.47).r;
	float base=texture(noise_map,p*vec2(2.7,.12)).r;
	float trail=texture(noise_map,p*vec2(12.,.315)).r;
	float grain=texture(noise_map,p*2.63).r;
	float drops=smoothstep(.58,.82,trail*.45+base*.25+grain*.3);
	float freeze=1.-smoothstep(.021,.195,edge-.16*stain-.24*ice_noise.g+.231);
	freeze*=.68+.28*grain;
	freeze+=.46*(1.-smoothstep(.81,1.19,y));
	freeze+=smoothstep(5.06,7.21,y+stain)*.41;
	float dim=smoothstep(10.,48.,dist);
	float haze=.21+.24*stain;
	vec3 grey=mix(vec3(.127,.182,.22),ice_noise*.73,clamp(freeze,0.,1.));
	ALBEDO=grey;
	SPECULAR=.54;
	ROUGHNESS=.153+.39*freeze+.15*base-.116*drops;
	vec3 n=vec3(trail-.51,drops*.57-.014,base-.47);
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*n*(.11+.4*drops));
	float fres=pow(1.-max(dot(NORMAL,VIEW),.0),3.);
	vec3 amber=vec3(1.,.509,.169)*power;
	EMISSION=amber*((.054+.076*haze)+dim*(.83+grain*.28))*(1.-.39*freeze);
	ALPHA=clamp(haze-.13+.21*drops+.34*dim+.49*freeze+.18*fres,.102,.813);
}
