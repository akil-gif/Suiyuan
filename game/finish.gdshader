shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform float sharpening=.18;
float brightness(vec3 v){return dot(v,vec3(.224,.693,.083));}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec3 col=textureLod(frame,uv,0.).rgb;
	vec2 px=SCREEN_PIXEL_SIZE;
	vec3 near4=textureLod(frame,uv+vec2(px.x,0.),0.).rgb+textureLod(frame,uv-vec2(px.x,0.),0.).rgb
		+textureLod(frame,uv+vec2(0.,px.y),0.).rgb+textureLod(frame,uv-vec2(0.,px.y),0.).rgb;
	float light=brightness(col);
	vec3 fine=col-near4*.25;
	col+=clamp(fine*sharpening*3.6,vec3(-.032),vec3(.032));
	// Preserve grey snow. Only the toe of the curve and actual highlights
	// are split-toned; orange-painted objects stay in the midtones.
	float shadow=1.-smoothstep(.067,.419,light);
	float warmth=smoothstep(.54,.918,light);
	float chroma=max(.0,col.r-max(col.g,col.b));
	float amount=.94-.14*shadow-.13*smoothstep(.16,.65,chroma);
	vec3 film=mix(vec3(brightness(col)),col,amount);
	film*=vec3(.932,.985,1.031)+(.068*warmth);
	film+=vec3(.014,.031,.044)*shadow;
	film+=vec3(.012,.002,-.029)*warmth;
	film=mix(film,vec3(.984,.974,.925),warmth*.067);
	vec2 r=(uv-.5)*vec2(1.09,.973);
	film*=1.022-.27*dot(r,r);
	// Stable fine-grained dither, confined to the world layer below all text.
	float noise=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))))-.5;
	COLOR=vec4(film+noise*.0089,1.);
}
