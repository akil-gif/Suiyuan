// Shared pivots keep head, sleeves, hands and parka together at every gait phase.
uniform float pace = 0.;
uniform float offset = 0.;
uniform float travel = 0.;
uniform int style = 0;
uniform vec3 tint;
uniform float frame_width = 1.0;
uniform float pose = 0.;
uniform float speaking = 0.;

vec2 swivel(vec2 v,float a) {
	float s=sin(a), c=cos(a);
	return vec2(c*v.x-s*v.y,s*v.x+c*v.y);
}
vec2 hinge(vec2 v,vec2 pivot,float a){return pivot+swivel(v-pivot,a);}
float seed(float x){return fract(sin(x*92.77+3.334)*4571.263);}
void motion(inout vec3 p, inout vec3 n, float part,float clock) {
	float t=clock+offset*5.41;
	float moving=step(.08,pace);
	float side=mod(part,2.)*2.-1.;
	float gait=travel/(1.04+.14*pose)+offset*.15915;
	float phase=gait*6.2831853;
	float swing=sin(phase)*moving;
	float breath=sin(t*(1.32+pose*.48))*.0037;
	float lower=(-.032+.013*cos(phase*2.))*moving;
	float glide=-cos(phase)*moving*.021;
	float up=smoothstep(.8,1.34,p.y);
	bool seated=style==6||style==7;
	bool working=style==4;
	if(part==1.||part==2.){
		if(moving>.5){
			float leg=fract(gait+(part==1.?0.:.5));
			float u=clamp((leg-.57)/.43,0.,1.);
			float lift=sin(u*3.141593);
			float z=(.285-leg+smoothstep(0.,1.,u))*(1.04+.14*pose);
			float h=.73+lower-.087*lift;
			float a=-atan(z/h);
			float b=acos(clamp(length(vec2(h,z))/.736,.55,1.));
			float thigh=a-b;
			float knee=2.*b;
			float toe=-(thigh+knee)+lift*.25;
			float w=1.-smoothstep(.43,.547,p.y);
			float foot=1.-smoothstep(.13,.214,p.y);
			p.yz=hinge(p.yz,vec2(.124,.0),toe*foot);
			p.yz=hinge(p.yz,vec2(.50,.012),knee*w);
			p.yz=hinge(p.yz,vec2(.85,0.),thigh);
			n.yz=swivel(n.yz,thigh+knee*w+toe*foot);
			p.y+=lower;
			p.x+=glide*smoothstep(.144,.85,p.y);
			p.x-=side*.025*(1.-smoothstep(.1,.86,p.y));
		}else if(!seated){
			p.z+=side*.05*(pose-.2)*(1.-smoothstep(.14,.9,p.y));
		}
		return;
	}
	if(part==3.||part==4.){
		float turn=.162*side*cos(phase)*moving+sin(t*1.36)*.012;
		if(seated)turn=sin(t*1.23)*.062*side;
		else if(working){
			turn=part==3.?.051*sin(t*1.09)+.019*sin(t*.72):sin(t*.9)*.023;
			if (part==3.) p.x+=sin(t*1.7)*.052*smoothstep(.08,.36,p.z);
		}else{
			float flex=(.08+pose*.23)+moving*(.11+.055*sin(phase)*side);
			float w=1.-smoothstep(1.079,1.24,p.y);
			p.yz=hinge(p.yz,vec2(1.161,-.013),-flex*w);
			n.yz=swivel(n.yz,-flex*w);
			turn+=.04+.08*pose;
			p.x+=side*.014*w*sin(phase+offset);
		}
		p.yz=hinge(p.yz,vec2(1.39,0.),turn);
		n.yz=swivel(n.yz,turn);
	}
	if(part==5.){
		float slow=sin(t*.52+.39*sin(t))*.11+sin(t*.34)*.15;
		float look=mix(slow,slow*.38,moving);
		float tilt=sin(t*.85)*.026+.032*pose;
		if(working){
			look=slow*.47+.12;
			tilt=.136+sin(t*.71)*.081;
		}
		float weight=smoothstep(1.44,1.512,p.y);
		if(seated) {
			look*=.34;
			tilt+=.294;
		}
		p.xz=hinge(p.xz,vec2(0.,.044),look*weight);
		n.xz=swivel(n.xz,look*weight);
		p.yz=hinge(p.yz,vec2(1.524,.045),tilt*weight);
		n.yz=swivel(n.yz,tilt*weight);
		if(seated){
			float lean=style==6?.19:.12;
			p.yz=hinge(p.yz,vec2(.88,0.),lean);
			n.yz=swivel(n.yz,lean);
			p.y-=.264;
		}
	}
	float lean=seated?0.:(working?.042:.018+.059*pose);
	float twist=cos(phase)*moving*.085+sin(t*.68)*.017;
	if(working)twist=sin(t*.72)*.009;
	p.xz=swivel(p.xz,twist*up);
	n.xz=swivel(n.xz,twist*up);
	p.yz=hinge(p.yz,vec2(.87,0.),lean*up);
	n.yz=swivel(n.yz,lean*up);
	p.y+=lower+breath*up;
	p.x+=glide+sin(t*.61)*.006*up;
}
