shader_type sky;
uniform sampler2D clouds : filter_linear_mipmap,repeat_enable;
uniform float chill = 0.4;
uniform float daylight = 0.95;
void sky() {
	vec3 d = EYEDIR;
	float h = max(0.001,d.y);
	vec2 p = d.xz / (0.13 + h) * 0.17 + vec2(TIME*.0016,0.);
	float m=texture(clouds,p).r*.57+texture(clouds,p*2.74).r*.286+texture(clouds,p*7.1).r*.144;
	float high=sqrt(smoothstep(.025,.74,h));
	vec3 sky=mix(vec3(.514,.631,.712),vec3(.079,.161,.26),high);
	float silver=pow(max(dot(d,normalize(vec3(-.27,.66,-.79))),0.),7.);
	vec3 vapour=mix(vec3(.137,.212,.328),vec3(.556,.652,.726),smoothstep(.161,.862,m));
	sky=mix(sky,vapour*.848,smoothstep(.12,.54,m+chill*.14)*smoothstep(.012,.17,h));
	sky+=vec3(.157,.181,.189)*silver*(1.-smoothstep(.41,.72,m));
	sky=mix(sky,vec3(.411,.512,.61),clamp(chill*.414,.0,.436))*(.883+.26*m);
	sky*=vec3(.209,.265,.31)+vec3(.735,.714,.701)*daylight;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	COLOR = sky;
#else
	COLOR = pow(sky,vec3(2.2));
#endif
}
