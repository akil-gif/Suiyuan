shader_type spatial;
render_mode depth_draw_never, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grime:repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 pos;
varying vec3 n;
void vertex(){pos=VERTEX;n=NORMAL;}
void fragment(){
	vec2 p=(abs(n.x)>.6)?pos.zy:pos.xy;
	vec3 stain=texture(grime,p*1.59).rgb;
	float drip=texture(grime,p*vec2(7.613,.32)).g;
	float rim=1.-smoothstep(.018,.163,min(min(UV.x,UV.y),min(1.-UV.x,1.-UV.y)));
	float ice=smoothstep(.41,.773,stain.g*.51+rim*.44+drip*.23);
	float wiped=0.;
	if(pos.z< -2.6 && abs(n.z)>.9){
		vec2 blade=p-vec2(sign(p.x)*.451,1.559);
		float span=length(blade);
		float a=abs(atan(blade.x,blade.y)-.136);
		wiped=(1.-smoothstep(.427,.468,a))*(1.-smoothstep(.754,.791,span))*smoothstep(.25,.287,span);
		ice*=1.-wiped*.953;
		drip=mix(drip,.154+.03*sin(span*487.),wiped);
	}
	float fres=pow(1.-max(dot(NORMAL,VIEW),.0),3.);
	ALBEDO=mix(vec3(.024,.049,.062),vec3(.421,.523,.646),ice);
	ALPHA=clamp(.161+ice*.56+drip*.167+fres*.27-.078*wiped,.081,.826);
	ROUGHNESS=.147+.32*ice+.089*drip;
	SPECULAR=.63;
	NORMAL=normalize(NORMAL+(stain-.45)*.153);
}
