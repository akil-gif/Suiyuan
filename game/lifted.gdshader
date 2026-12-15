shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 line[57];
uniform float radius;
uniform float fade;
void vertex(){
	int key=int(VERTEX.z+.5);
	int s=key%19;
	vec3 delta=line[key+(s<18?1:0)]-line[key-(s>0?1:0)];
	vec3 v=normalize(delta-vec3(0.,.000005,0.));
	vec3 x=normalize(cross(v,vec3(1.,0.,.08)));
	vec3 y=cross(v,x);
	NORMAL=x*VERTEX.x+y*VERTEX.y;
	VERTEX=line[key]+NORMAL*radius*fade*mix(.43,1.,1.-step(.994,UV.y));
}
void fragment(){
	ALBEDO=vec3(.864,.618,.317)*(.86+.09*sin(9.*UV.y)+.05*cos(37.*UV.y));
	CLEARCOAT=.56;
	CLEARCOAT_ROUGHNESS=.164;
	SSS_STRENGTH=.10;
	ROUGHNESS=.297;
	SPECULAR=.43;
}
