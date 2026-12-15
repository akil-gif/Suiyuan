"""Ploughed winter verges in metres. The positive cross axis always points toward
the houses. Heights are sampled once, then editable as continuous Blender nets."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from geo import *

def cubic(v):
    t=np.clip(v,0.,1.)
    return t*t*(3.-2.*t)

def smooth(a,n):
    for _ in range(n):
        b=np.pad(a,((1,1),(1,1)),mode='reflect')
        a=(b[1:-1,1:-1]*4.+b[1:-1,:-2]+b[1:-1,2:]+b[2:,1:-1]+b[:-2,1:-1])*.125
    return a

def field(r,x,z,sx,sz):
    # Continuous knots, with a different coordinate scale across the cut.
    u=(x-x.min())/sx+.5
    v=(z-z.min())/sz+.5
    val=r.uniform(-1,1,(int(v.max())+2,int(u.max())+2))
    i,j=u.astype(int),v.astype(int)
    du,dv=cubic(u-i),cubic(v-j)
    return (1-dv)*((1-du)*val[j,i]+du*val[j,i+1])+dv*((1-du)*val[j+1,i]+du*val[j+1,i+1])

def verge(group,side):
    east=side>0
    r=np.random.default_rng(4153 if east else 3672)
    lo,hi=(83.17,120.22) if east else (85.58,120.31)
    n=round((hi-lo)*29)
    x,z=np.meshgrid(np.linspace(-1.08,.847,58),np.linspace(lo,hi,n))
    blade=field(r,x,z,10.,1.64)
    scallop=field(r,x,z,3.,.613)
    curl=field(r,x,z,.355,.691)
    crunch=field(r,x,z,.127,.221)
    grain=field(r,x,z,.063,.072)
    rolls=field(r,x,z,.57,1.461)
    wind=field(r,x,z,4.,3.238)
    # Dropped kerbs are cleared from the road to each working counter.
    routes=[(86.38,.85),(93.11,1.16),(102.36,.84),(111.95,1.97)] if east else [(89.,1.06),(96.1,.81),(104.96,1.53),(116.71,1.29)]
    inlets=[86.63,95.23,102.36,111.71,118.97] if east else [89.12,94.47,104.62,110.33,116.76]
    kept=cubic((z-lo)/1.14)*cubic((hi-z)/.972)
    tossed=np.zeros_like(x)
    for mid,radius in routes:
        along=np.abs(z-mid+.126*curl+.104*x+crunch*.05)-radius
        kept*=cubic((along+.143)/.654)
        tossed+=np.exp(-((along-.684)/.628)**2)
    for mid in inlets:
        kept*=cubic(np.hypot((x+.28)/.765,(z-mid+.044*crunch)/.851)-.43)
    drift=x-(.035+.127*blade+.092*scallop+.032*crunch+.015*grain)
    swell=.962+.286*blade+.174*scallop+.194*curl+.176*wind
    radius=np.where(drift<0.,.442,.339)*np.maximum(.59,swell)
    d=drift/np.maximum(.143,radius)
    # Curved crest, steep plough face and a shallow trailing fan in the gutter.
    body=np.exp(-np.abs(d)**2.44*1.434)
    fan=np.exp(-((x+.144-.117*curl)/.491)**2)
    height=(.121+.071*wind+.058*rolls+.057*curl+.066*tossed+.033*crunch)*body
    height+=fan*(.041+.016*blade+.017*crunch+.026*grain)
    height+=.016*grain*body+.028*crunch*np.maximum(body,fan)
    for k in range(689):
        # Small packed lobes share the continuous surface. No detached spheres.
        iz=int(r.integers(0,len(z)))
        ix=int(np.clip(r.normal(24,8),4,53))
        a,b=r.uniform(.041,.164),r.uniform(.048,.218)
        amplitude=r.uniform(-.034,.077)*min(1.,a*14.)
        ss=np.s_[max(0,iz-12):iz+13,max(0,ix-9):ix+10]
        dd=((z[ss]-z[iz,ix])/b)**2+((x[ss]-x[iz,ix])/a)**2
        height[ss]+=amplitude*np.exp(-dd*1.361)
    height*=kept*cubic((x+1.073)/.349)*cubic((.837-x)/.293)
    h=smooth(np.clip(height,0.,.383),2)-.012
    # Granular breakup stays on the exposed side of the windrows.
    h+=cubic((h+.009)/.042)*(.0068*grain+.0092*crunch)*cubic((.32-x)/.58)
    # Keep editable quads and smooth per-vertex normals. Edges sink below grade.
    label=('East' if east else 'West')+' · shovel banks'
    idx=np.arange(x.size,dtype=np.int32).reshape(x.shape)
    a,b,c,d=idx[:-1,:-1],idx[:-1,1:],idx[1:,1:],idx[1:,:-1]
    m=np.maximum.reduce([h[:-1,:-1],h[:-1,1:],h[1:,1:],h[1:,:-1]])>-.0119
    faces=np.stack((a,d,c,b) if east else (a,b,c,d),axis=2)[m]
    unique,ids=np.unique(faces.ravel(),return_inverse=True)
    xx=(9.711 if east else 2.704)+side*x
    points=np.stack((xx,-z,h),axis=2).reshape(-1,3)[unique]
    net=bpy.data.meshes.new(label)
    net.from_pydata(points.tolist(),[],ids.reshape(-1,4).tolist())
    net.update()
    net.polygons.foreach_set('use_smooth',np.full(len(net.polygons),True,dtype=bool))
    uv=net.uv_layers.new(name='UVMap')
    order=get(net.loops,'vertex_index',None,1,np.int32).ravel()
    uv.data.foreach_set('uv',np.ascontiguousarray(points[order,:2]*.62,dtype=np.float32).ravel())
    # Local wear goes up nearest the wheel lane and at the mouth of the drains.
    mud=np.clip(.552-.309*x+.206*crunch+.184*rolls+.112*grain-h*1.934,.064,.931)
    base=np.array(lin('d7e2ec'))
    silt=np.array(lin('534b46'))
    colors=base+(silt-base)*mud.reshape(-1,1)[unique]
    col=net.color_attributes.new(name='Tint',type='FLOAT_COLOR',domain='POINT')
    col.data.foreach_set('color',np.ascontiguousarray(np.c_[colors,np.ones(len(colors))],dtype=np.float32).ravel())
    material=mat('Snowbank','d2d8de','snow_02',.784,.0,tint=True,bump=.283)
    amp=next(n for n in material.node_tree.nodes if n.type=='VECT_MATH')
    amp.inputs['Scale'].default_value=1.27
    material['sy_surface']='Snowbank'
    net.materials.append(material)
    item=link(label,net,group)
    print(label,len(net.polygons),'quads. Peak',round(h.max(),3),'m',flush=True)
    return item

def build():
    new_scene()
    both=coll('South market · snowbanks')
    for side in [-1,1]:verge(both,side)
    publish(both,'Snowbanks')
    camera('Snow study',(7.836,1.15,117.886),(9.982,.14,116.24),31.)
    light('Slanting sky',(7.3,2.74,114.03),'afbfe4',75,1.67,(9.6,.0,116.))
    light('Shop light',(10.6,2.42,114.61),'ffbd78',66,.37,(9.6,.0,116.))
    from source_geometry import snow_floor
    snow_floor()
    next(o for o in bpy.context.scene.objects if o.name=='Presentation floor').location=coord((8,.0,116))
    save(LIBRARY/'Snowbanks.blend')
    if 'render' in ARGS:preview('Snowbanks',1152,8)
if __name__=='__main__':build()
