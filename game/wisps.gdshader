shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never;
instance uniform float source_height=1.316;
instance uniform float rise=1.0;
uniform sampler2D turbulence : repeat_enable,filter_linear_mipmap;
varying vec4 pressure;
varying vec3 phase;
void vertex(){
	pressure=COLOR;
	phase=MODEL_MATRIX[3].xyz;
	vec3 size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX.xy*=size.xy;
}
void fragment(){
	float t=TIME*.3;
	vec2 uv=UV+vec2(phase.x*.34+phase.y*.17,phase.z*.23+t*.2);
	float mid=texture(turbulence,uv*.65+vec2(-t*.086,t*.085)).r;
	float twist=texture(turbulence,uv*.31+vec2(t*.11,t*.24)).r;
	float small=texture(turbulence,uv*.92+vec2(mid*.14,twist*.084)).r;
	vec2 xy=UV-vec2(.5);
	xy.x+=.071*sin(11.*xy.y+t*6.+phase.y);
	float radial=clamp(1.-dot(xy,xy)*4.3,0.,1.);
	float den=smoothstep(.356,.695,.42*mid+.22*twist+.36*small);
	float thread=texture(turbulence,uv*vec2(1.67,1.29)+vec2(-.53*twist,.31*mid+t*.2)).r;
	den*=mix(.29,1.33,smoothstep(.22,.71,thread));
	float above=(phase.y-source_height)/rise;
	ALPHA = radial*radial*den*pressure.a*.168*smoothstep(-.103,.044,above)*(1.-smoothstep(.844,1.194,above));
	ALBEDO=mix(vec3(.58,.60,.64),vec3(1.12,.90,.64),clamp(1.034-above,.0,1.)*(1.-smoothstep(1.1,2.8,rise)));
}
