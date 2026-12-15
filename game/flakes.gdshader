shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled;
uniform sampler2D intercepts:filter_nearest,repeat_disable;
uniform sampler2D roof_grid:filter_nearest,repeat_disable,hint_default_black;
uniform vec4 parcel;
uniform vec4 limits;
uniform vec4 shuttle;
uniform vec4 line;
uniform vec4 t1;
uniform float elapsed;
uniform vec2 drift;
uniform vec2 wind;
uniform float diameter;
uniform float shell;
uniform float history_filter=0.;
uniform float storm=.32;
uniform float power=1.;
varying vec4 tint;
varying vec3 shape;

float ceiling_at(vec3 q){
	float h=textureLod(roof_grid,q.xz/448.+.5,0.).r;
	vec2 uv=(q.xz-parcel.xy)/parcel.zw;
	if(all(greaterThan(uv,vec2(0.)))&&all(lessThan(uv,vec2(1.)))){
		h=max(h,textureLod(intercepts,uv,0.).r);
	}
	if(length(q.xz)<50.6){
		h=max(h,30.);
		vec2 roof=vec2(abs(q.x)-17.,q.z-42.1);
		if(abs(roof.x)<9.45&&abs(roof.y)<4.1)
			h=max(h,32.56+sqrt(max(0.,16.81-roof.y*roof.y)));
	}
	if(abs(q.z)<4.67&&abs(q.x)>49.&&abs(q.x)<129.)
		h=max(h,clamp((129.-abs(q.x))*.379,0.,30.));
	return h;
}
bool inside_bus(vec2 p,vec4 car){
	vec2 dv=p-car.xy;
	return abs(dot(dv,car.zw))<1.077 && abs(dot(dv,vec2(-car.w,car.z)))<2.747;
}
float spill(vec3 q,vec3 bulb){
	vec3 d=q-bulb;
	return 1./(.69+dot(d,d));
}
void vertex(){
	vec4 r=INSTANCE_CUSTOM;
	vec3 volume=vec3(limits.x,limits.y,limits.x);
	float phi=6.2831853*r.z;
	float particle=r.w*r.w;
	float flutter=phi+elapsed*(1.583+r.x*2.111);
	float glide=.647+.462*particle+.228*r.y;
	float terminal=.61+.266*r.y+.74*particle;
	vec3 velocity=vec3(wind.x*glide,-terminal,wind.y*glide);
	vec3 particle_pos=r.xyz*volume+vec3(drift.x*glide,-elapsed*terminal,drift.y*glide);
	particle_pos.xz+=vec2(sin(flutter)*.113+cos(.713*flutter+phi)*.171,
		cos(.937*flutter+phi)*.131+sin(.53*flutter)*.217);
	particle_pos.y+=.074*sin(.807*flutter+phi);
	velocity.xz+=vec2(.197*cos(flutter),-.184*sin(.937*flutter+phi));
	// Independent world positions. A common pressure wave curls the stream.
	vec3 eye=CAMERA_POSITION_WORLD;
	vec3 q=eye+mod(particle_pos-eye+volume*.5,volume)-volume*.5;
	float gust=sin(q.z*.46+q.y*.118-elapsed*.792)+.52*cos(.424*q.x+.27*q.y-elapsed*.495);
	q.x+=gust*(.186+.381*storm);
	velocity.x+=(-.79*cos(q.z*.46+q.y*.118-elapsed*.792)+.248*sin(.424*q.x+.27*q.y-elapsed*.495))*(.186+.381*storm);
	velocity.y-=.149*cos(q.z*.566-elapsed*.855+q.x*.154);
	q.y+=sin(q.z*.566-elapsed*.855+q.x*.154)*.129;
	vec3 view=(VIEW_MATRIX*vec4(q,1.)).xyz;
	float depth=length(view);
	float front=smoothstep(limits.z,limits.z+min(.143*limits.w,.447+limits.z*.34),depth);
	float back=1.-smoothstep(.762*limits.w,limits.w,depth);
	float density=.557+.416*storm+.048*shell;
	float fade=front*back*(1.-smoothstep(density-.066,density+.12,fract(r.x*29.236+r.z*9.227)));
	fade*=1.-smoothstep(.423,.498,abs(q.y-eye.y)/volume.y);
	if(view.z>-.12 || abs(view.x)>-view.z*1.82 || abs(view.y)>-view.z*1.3)fade=0.;
	if(fade>.001){
		float ceiling=ceiling_at(q);
		fade*=smoothstep(ceiling+.011,ceiling+.139,q.y);
		if(q.y<3.086&&(inside_bus(q.xz,shuttle)||inside_bus(q.xz,line)))fade=0.;
		if(q.y<1.09 && abs(q.x-t1.x)<.67 && abs(q.z-t1.y)<1.28)fade=0.;
	}
	float spin=.5+.5*sin(flutter*1.33+r.y*5.1);
	float true_width=diameter*(.378+1.216*particle)*(.618+.571*spin);
	float pixel=max(.00005,-view.z*2./(VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1])));
	float close_lens=1.-smoothstep(.26,1.874,depth);
	float blur=close_lens*.0097;
	fade*=smoothstep(.251,1.16,depth)*(.94+.16*shell);
	// The temporal filter rejects a subpixel highlight that moves between
	// samples. Widen only its sampling footprint, leaving physical drift alone.
	float aa_pad=history_filter*smoothstep(.86,3.1,depth)*(.841-.152*shell);
	float width=min(15.2*pixel,max(true_width*(1.+.21*aa_pad)+blur,(2.64+.38*shell+1.81*aa_pad)*pixel));
	float conservation=min(1.,(true_width+.0011)/width);
	vec3 local_speed=mat3(VIEW_MATRIX)*velocity;
	vec2 projected=local_speed.xy-view.xy*local_speed.z/min(view.z,-.126);
	float line_len=min(.028,length(projected)*(.0046+.002*storm)*(.54+.76*r.x));
	vec2 az=normalize(projected+vec2(.0001));
	vec2 axis=vec2(az.y,-az.x);
	float extent=min(19.7*pixel,width*(.841+.313*spin)+line_len);
	shape=vec3(extent/width,r.y,spin);
	vec3 light_color=vec3(.608,.744,.87)*(.746+.387*spin+.063*gust);
	if(fade>.001 && q.y<6.7 && abs(q.x-6.)<13. && abs(q.z-102.)<24.){
		float warm=spill(q,vec3(3.676,4.18,108.148))+spill(q,vec3(9.358,2.791,104.546));
		warm+=spill(q,vec3(3.676,4.37,98.158))+spill(q,vec3(8.704,3.984,89.961));
		float shops=spill(q,vec3(10.35,2.293,113.51))+spill(q,vec3(10.38,2.32,110.51))
			+spill(q,vec3(1.96,2.23,106.53))+spill(q,vec3(1.92,2.31,115.3));
		light_color+=vec3(1.,.563,.216)*(.138+.862*power)*(warm*1.19+shops*.937);
	}
	float atmos=exp(-depth*(.016+.009*storm));
	light_color*=1.+aa_pad*(1.61+.67*spin);
	tint=vec4(light_color,(.441+.312*particle+.168*spin)*fade*pow(conservation,.624-.231*aa_pad)*atmos);
	vec2 corner=axis*(VERTEX.x*width)+az*(VERTEX.y*extent);
	// Project the view-space quad directly. Invisible flakes become zero area.
	POSITION=PROJECTION_MATRIX*vec4(view+vec3(corner,0.)*step(.001,fade),1.);
}
void fragment(){
	vec2 p=UV-.5;
	float d=length(vec2(p.x*(1.+.226*p.y),p.y*min(1.37,.77+.24*shape.x)));
	float soft=exp(-10.42*d*d)*(1.-smoothstep(.293,.505,d));
	float secondary=1.-smoothstep(.054,.226,length(p-vec2(shape.y-.5,.168)*.468));
	ALPHA=clamp((soft*.94+secondary*.164)*tint.a,.0,.903);
	ALBEDO=tint.rgb;
}
