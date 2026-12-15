shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Complete 3D solids from the workshop. Grain and oxidation are evaluated
// in metres in the object, so even the reverse side has a continuous finish.
uniform int alloy=0;
varying vec3 point;
float hash31(vec3 p){
    p=fract(p*vec3(.1031,.1030,.0973));
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
float field(vec3 p){
    vec3 q=floor(p),t=fract(p);
    t=t*t*(3.-2.*t);
    return mix(mix(mix(hash31(q),hash31(q+vec3(1,0,0)),t.x),
                   mix(hash31(q+vec3(0,1,0)),hash31(q+vec3(1,1,0)),t.x),t.y),
               mix(mix(hash31(q+vec3(0,0,1)),hash31(q+vec3(1,0,1)),t.x),
                   mix(hash31(q+vec3(0,1,1)),hash31(q+vec3(1)),t.x),t.y),t.z);
}
void vertex(){
    point=VERTEX-vec3(11.12,.996,112.);
    if(alloy==13){
        float r=length(point.xz);
        VERTEX.y+=.00071*sin(95.*r-3.*TIME)*sin(62.*point.x+2.7*TIME);
    }
}
void fragment(){
    vec3 p=point;
    float large=field(p*8.49);
    float grain=field(p*47.72+large*1.88);
    float pin=field(p*146.73);
    float noise=.24*large+.418*grain+.342*pin;
    float metallic=.0;
    float rough=.48;
    float gain=.039;
    vec3 c=COLOR.rgb;
    vec3 em=vec3(0.);
    if (alloy==4||alloy==7||alloy==15){
        vec3 s=(alloy==15?vec3(61.,81.,2.81):(alloy==4?vec3(4.,83.,72.):vec3(69.,3.42,63.)));
        vec3 q=p*s+large*2.39+grain*.22;
        float wood=field(q)*.51+field(q*2.17)*.242+field(q*4.13)*.156+pin*.092;
        c=mix(vec3(.119,.078,.056),vec3(.438,.311,.227),smoothstep(.067,.924,wood));
        c*=.748+.361*noise;
        if(alloy==7)c*=.64;
        rough=.408+.285*noise;
        gain=.064;
        CLEARCOAT=.041+.069*grain;
        CLEARCOAT_ROUGHNESS=.544;
    }else if(alloy==0||alloy==14){
        float fibre=field(p*vec3(527,8,597));
        c*=.792+.417*fibre;
        rough=.419+.126*grain;
    }else if(alloy==13||alloy==2){
        c*=.75+.47*grain;
        rough=.238+.114*pin;
        CLEARCOAT=.131;
        CLEARCOAT_ROUGHNESS=.276;
        gain=.038;
        float wave=sin(122.*p.x+31.*large+2.33*TIME)+cos(105.*p.z-1.24*TIME);
        NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(wave,.0,grain-.5)*.041);
    }else if(alloy==5){
        em=vec3(1.02,.109,.009)*(.819+.129*sin(5.6*TIME+4.*noise)+.088*grain);
    }else if(alloy==1||alloy==8||alloy==10||alloy==11||alloy==12||alloy==16){
        metallic=alloy==12?.543:.867;
        rough=.461+.51*(noise-.5);
        if(alloy==11||alloy==8)rough-=.158;
        if(alloy==10||alloy==12)rough+=.212;
        c*=.58+.836*noise;
        if(alloy==16){
            float charred=1.-smoothstep(.137,.218,p.y+.484*(noise-.5));
            float flecks=smoothstep(.55,.738,noise);
            c=mix(c,vec3(.112,.084,.069)*(.47+grain),.93*charred);
            c=mix(c,vec3(.49,.26,.114),.56*flecks);
            metallic*=1.-.76*charred;
            rough+=.295*charred;
            gain=.086;
        }
    }
    vec3 tx=normalize(vec3(.577,.577,.577)+vec3(pin,grain,large));
    NORMAL=normalize(NORMAL+gain*(tx-vec3(.577)));
    ALBEDO=OUTPUT_IS_SRGB?c:pow(max(c,vec3(.002)),vec3(2.2));
    EMISSION=em;
    METALLIC=metallic;
    ROUGHNESS=clamp(rough,.09,.944);
    SPECULAR=(alloy==13||alloy==2)?.253:.385;
}
