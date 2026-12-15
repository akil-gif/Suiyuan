"""The same metric street mask controls packed snow, wetness and displacement."""
from source_geometry import *
def smooth(a,b,v):
    t=np.clip((v-a)/(b-a),0.,1.)
    return t*t*(3.-2.*t)
from functools import lru_cache

@lru_cache(maxsize=3)
def field(name):
    # PNG is top-down in the game. Blender pixels and our road UVs begin at
    # the lower left. Convert once here, never on colour-managed material data.
    im=bpy.data.images.load(str(SOURCE/(name+'.png')),check_existing=True)
    im.colorspace_settings.name='Non-Color'
    w,h=im.size
    data=np.empty(w*h*4,np.float32)
    im.pixels.foreach_get(data)
    plane=data.reshape(h,w,4)[:,:,0].copy()
    if name=='packed_snow':
        assert (w,h)==(648,1728) and np.max(plane)>.65
    print(name,w,h,round(float(plane.mean()),4),flush=True)
    return im,plane

def sample(name,u,v,wrap=False):
    grid=field(name)[1]
    h,w=grid.shape
    u=u*w-.5;v=v*h-.5
    a=np.floor(u).astype(np.int32);b=np.floor(v).astype(np.int32)
    x=u-a;y=v-b
    result=((1.-x)*grid[b%h,a%w]+x*grid[b%h,(a+1)%w])*(1.-y)
    result+=((1.-x)*grid[(b+1)%h,a%w]+x*grid[(b+1)%h,(a+1)%w])*y
    if not wrap:result*=((a>=0)&(a<w-1)&(b>=0)&(b<h-1))
    return result.astype(np.float32)

def displaced_normals(p,tri):
    cross=np.cross(p[tri[:,1]]-p[tri[:,0]],p[tri[:,2]]-p[tri[:,0]])
    cross[cross[:,1]<0.]*=-1
    sums=np.stack([np.bincount(tri.ravel(),np.repeat(v,3),minlength=len(p)) for v in cross.T],axis=1)
    sums[sums[:,1]<1.e-10]=[0.,1.,0.]
    return (sums/np.linalg.norm(sums,axis=1,keepdims=True)).astype(np.float32)

def ground(p):
    loc=p.copy()
    x,y,z=loc.T
    side=smooth(29.,16.,abs(z-102.))*smooth(10.,6.8,abs(x-6.17))
    u=(x+2.)/18.;v=(128.-z)/48.
    def noise(rate):return sample('gravel',x*rate,1.-z*rate,True)-.5
    if 'live' in ARGS:a,b,c=noise(.118),noise(.423),noise(.923)
    else:a,b,c=.24*np.sin(x*2.85+z*.631),.19*np.sin(x*5.93+z*7.84),.35*np.sin(x*11.684-z*3.85)
    rag=1.87*a+1.237*b+.811*c
    if 'live' in ARGS:
        def packed(dx,dz):return sample('packed_snow',u+dx/18.,v-dz/48.)
        tread=packed(0.,0.)
        rim=np.maximum.reduce([packed(-.119,.029),packed(.119,-.029),packed(.05,.093),packed(-.05,-.093)])
        ridge=np.clip(rim-tread*1.37,.0,1.)
    else:
        tread=ridge=np.zeros_like(side)
    apron=smooth(88.,82.,z)*.58
    snow=.61+rag*.283-.18*apron
    snow=snow*(1.-side)+side*(.258+.188*rag-.319*tread+.302*ridge+.511*smooth(3.19,4.15,abs(x-6.341)))
    snow*=1.-.93*side*smooth(3.41,4.78,abs(x-6.341))
    wet=.152+side*(.42+.199*tread+.55*a-.386*b+.271*c-.297*ridge)
    wet*=1.-.66*smooth(.21,.94,snow)
    # Ring roads and gate avenues share a snowy verge but carry different
    # sets of wheel tracks. Leave the thresholds clear under intact floors.
    radius=np.hypot(x,z)
    across=np.minimum(np.abs(x),np.abs(z))
    ring=np.minimum(np.abs(radius-182.),np.minimum(abs(radius-125.),abs(radius-80.)))
    street=np.minimum(ring,across)
    yard=smooth(149.,157.,radius)*smooth(30.,17.,across)
    yard=np.maximum(yard,smooth(31.,19.,abs(x+87.))*smooth(26.,13.,abs(z+14.)))
    yard=np.maximum(yard,smooth(33.,20.,abs(x-122.))*smooth(35.,19.,abs(z-17.)))
    comp=np.minimum(abs(street-1.11-.214*np.sin(radius*.43)),abs(abs(across-4.319+.165*np.cos(radius*.71))-.553))
    rut=smooth(.272,.044,comp+.065*rag)
    verge=smooth(2.25,5.67,street+1.113*rag)
    snow0=.181+.183*rag+.751*verge-.133*rut
    snow0*=1.-.61*yard
    wet0=.273+.341*yard+.22*rut+.379*b+.197*rag
    snow=side*snow+np.clip(snow0,.009,1.)*(1.-side)
    wet=side*wet+np.clip(wet0,.0,.968)*(1.-side)
    tread=side*tread+rut*(1.-side)
    snow=np.clip(snow,0,1)
    wet=np.clip(wet,0,1)
    lift=.0047*rag+.0121*ridge+.0145*snow-.0059*tread
    # Meltwater collects in shallow sags. Grain and the surface normal share
    # the same wetness mask so the dry snow is never clear-coated.
    pool=side*smooth(.0027,-.0036,lift)*smooth(.48,.076,snow)
    wet=wet+(.96-wet)*pool*.803
    if 'live' in ARGS:
        shelter=smooth(.018,.33,sample('inside',x/448.+.5,.5-z/448.))
        lift=lift*(1.-shelter)-.017*shelter
        snow*=1.-shelter
        wet*=1.-shelter
    loc[:,1]+=lift
    values=np.column_stack([snow,wet,tread,np.ones_like(x)])
    return loc,values

def asphalt():
    name='Ploughed road · salt, compacted snow and thaw'
    if name in bpy.data.materials:return bpy.data.materials[name]
    m=mat(name,'5e6570',None,.42)
    nodes=m.node_tree.nodes;wire=m.node_tree.links.new
    bs=nodes.get('Principled BSDF')
    bs.location=(875,34);nodes['Material Output'].location=(1225,59)
    def node(label,x=0,y=0):
        v=nodes.new('ShaderNode'+label);v.location=(x,y);return v
    def inp(port,val):
        if isinstance(val,bpy.types.NodeSocket):wire(val,port)
        else:port.default_value=val
    def op(fn,a,b,x,y):
        v=node('Math',x,y);v.operation=fn
        inp(v.inputs[0],a);inp(v.inputs[1],b);return v.outputs[0]
    def blend(a,b,fac,x,y,mode='MIX'):
        mix=node('MixRGB',x,y);mix.blend_type=mode
        inp(mix.inputs[0],fac);inp(mix.inputs[1],a);inp(mix.inputs[2],b)
        return mix.outputs[0]
    mask=node('VertexColor',-1521,533);mask.layer_name='Tint'
    sep=node('SeparateXYZ',-1309,537);wire(mask.outputs['Color'],sep.inputs[0])
    uv=node('UVMap',-1841,-180);uv.uv_map='UVMap'
    def scan(key,h,scale):
        mapn=node('VectorMath',-1530,h)
        mapn.operation='SCALE';mapn.inputs['Scale'].default_value=scale
        wire(uv.outputs[0],mapn.inputs[0])
        out=[]
        for i,k in enumerate(['Diffuse','nor_gl','Rough']):
            n=node('TexImage',-1294+285*i,h-i*113)
            n.image=bpy.data.images.load(str(texpath(key,k)),check_existing=True)
            if i:n.image.colorspace_settings.name='Non-Color'
            wire(mapn.outputs[0],n.inputs[0]);out.append(n.outputs[0])
        return out
    road=scan('road_damaged',111,.2137)
    crust=scan('asphalt_snow',-422,.469)
    drift=scan('snow_02',-1086,.562)
    coarse=node('TexNoise',-1183,1099)
    wire(uv.outputs[0],coarse.inputs[0])
    coarse.inputs['Scale'].default_value=4.3;coarse.inputs['Detail'].default_value=6.87;coarse.inputs['Roughness'].default_value=.655
    breakup=op('SUBTRACT',coarse.outputs['Fac'],.5,-915,1155)
    mixheight=op('ADD',sep.outputs[0],op('MULTIPLY',breakup,1.92,-701,1040),-478,979)
    shell=node('MapRange',-221,1038);shell.inputs[1].default_value=.37;shell.inputs[2].default_value=.794
    wire(mixheight,shell.inputs[0])
    old=node('MapRange',-236,720);old.inputs[1].default_value=.051;old.inputs[2].default_value=.49
    wire(mixheight,old.inputs[0])
    pools=node('MapRange',21,824);pools.inputs[1].default_value=.477;pools.inputs[2].default_value=.811
    wire(op('SUBTRACT',sep.outputs[1],op('MULTIPLY',breakup,.906,-416,1434),-113,1344),pools.inputs[0])
    for i,port in enumerate(['Base Color','Normal','Roughness']):
        x=-344;y=286-442*i
        mid=blend(road[i],crust[i],old.outputs[0],x,y)
        ice=blend(mid,drift[i],shell.outputs[0],x+225,y)
        if not i:
            value=blend(ice,(.272,.281,.293,1.),pools.outputs[0],315,y,'MULTIPLY')
        elif i==1:
            normal=node('NormalMap',454,y)
            wire(op('SUBTRACT',.91,op('MULTIPLY',pools.outputs[0],.787,89,-202),283,-242),normal.inputs[0])
            wire(ice,normal.inputs[1])
            value=normal.outputs[0]
            if 'live' in ARGS:
                reg=node('VectorMath',-1143,-1621);reg.operation='MULTIPLY_ADD'
                wire(uv.outputs[0],reg.inputs[0])
                reg.inputs[1].default_value=(1./18.,1./48.,1.)
                reg.inputs[2].default_value=(2./18.,128./48.,0.)
                tread=node('TexImage',-866,-1621)
                tread.image=field('packed_snow')[0];tread.extension='CLIP'
                wire(reg.outputs[0],tread.inputs[0])
                relief=node('Bump',691,-418)
                relief.invert=True
                relief.inputs['Strength'].default_value=.483
                relief.inputs['Distance'].default_value=.0081
                wire(tread.outputs[0],relief.inputs['Height'])
                wire(value,relief.inputs['Normal'])
                value=relief.outputs[0]
        else:
            value=blend(ice,(.117,.117,.117,1.),pools.outputs[0],377,y)
        wire(value,bs.inputs[port])
    wire(op('MULTIPLY',pools.outputs[0],.558,516,663),bs.inputs['Coat Weight'])
    bs.inputs['Coat Roughness'].default_value=.138
    bs.inputs['Coat IOR'].default_value=1.336
    return m
