"""Transport finishes sampled in rigid local coordinates, in metres."""
from atelier import *

def age(m,kind):
    if kind not in (0,1,3,4,7,12,15) or m.get('roadwear'):return
    m['roadwear']=1
    nodes=m.node_tree.nodes;wire=m.node_tree.links.new
    p=nodes['Principled BSDF']
    original=p.inputs[0].links[0].from_socket
    p.location=(1260,75);nodes['Material Output'].location=(1610,104)
    def node(t,x,y):
        n=nodes.new('ShaderNode'+t);n.location=(x,y);return n
    def plug(s,v):
        if isinstance(v,bpy.types.NodeSocket):wire(v,s)
        else:s.default_value=v
    def remap(x,y,val,low,high,a=0.,b=1.):
        n=node('MapRange',x,y)
        for i,v in enumerate([val,low,high,a,b]):plug(n.inputs[i],v)
        return n.outputs[0]
    def blend(x,y,a,b,t,mode='MIX'):
        n=node('MixRGB',x,y);n.blend_type=mode
        for i,v in enumerate([t,a,b]):plug(n.inputs[i],v)
        return n.outputs[0]
    def noise(y,k):
        n=node('TexNoise',-478,y)
        wire(local,n.inputs['Vector'])
        n.inputs['Scale'].default_value=k
        n.inputs['Detail'].default_value=5.3
        n.inputs['Roughness'].default_value=.68
        return n.outputs[0]
    local=node('TexCoord',-951,971).outputs['Object']
    if kind==7:
        # The centre of each reflector remains fixed while the suspension moves.
        fold=node('VectorMath',-560,805);fold.operation='ABSOLUTE';wire(local,fold.inputs[0])
        offset=node('VectorMath',-301,828);offset.operation='SUBTRACT'
        wire(fold.outputs[0],offset.inputs[0]);offset.inputs[1].default_value=(.338,1.27,.447)
        ratio=node('VectorMath',-60,828);ratio.operation='MULTIPLY'
        wire(offset.outputs[0],ratio.inputs[0]);ratio.inputs[1].default_value=(1.,.0,1.53)
        radius=node('VectorMath',173,838);radius.operation='LENGTH'
        wire(ratio.outputs[0],radius.inputs[0])
        hot=remap(367,738,radius.outputs[1],.009,.08,1.,.0)
        tint=blend(751,514,(.76,.005,.0008,1.),(1.,.124,.015,1.),hot)
        wire(tint,p.inputs['Emission Color'])
        wire(remap(749,183,hot,.0,1.,.099,2.76),p.inputs['Emission Strength'])
        p.inputs['Coat Weight'].default_value=.63
        p.inputs['Coat Roughness'].default_value=.116
        return
    fleck=noise(1462,89.)
    patch=noise(934,8.16)
    worn=blend(-129,1328,patch,fleck,.48)
    chip=remap(127,1454,worn,.546,.602)
    brine=remap(141,1020,worn,.572,.648)
    base=original
    if kind==4:
        # Orange primer rubbed through to the longitudinal grain and old varnish.
        primer=blend(167,417,original,(.441,.132,.028,1.),.513)
        wood=blend(149,119,original,(.207,.126,.079,1.),.49)
        base=blend(410,413,primer,wood,chip)
        wire(remap(709,-226,patch,.367,.662,.299,.791),p.inputs['Roughness'])
    elif kind in (0,15):
        base=blend(394,597,original,(.244,.176,.109,1.),chip)
    elif kind in (3,12):
        base=blend(412,585,original,(.093,.057,.034,1.),chip,'MULTIPLY')
        p.inputs['Sheen Weight'].default_value=.174
    else:
        base=blend(408,461,original,(.107,.078,.051,1.),chip)
    salt=(.341,.365,.391,1.) if kind in (0,1,4,15) else (.275,.259,.235,1.)
    wire(blend(792,641,base,salt,brine),p.inputs[0])
    bump=node('Bump',878,-496)
    bump.inputs['Strength'].default_value=.273
    bump.inputs['Distance'].default_value=.00113
    wire(fleck,bump.inputs['Height'])
    if p.inputs['Normal'].is_linked:wire(p.inputs['Normal'].links[0].from_socket,bump.inputs['Normal'])
    wire(bump.outputs[0],p.inputs['Normal'])

def snow_lips(f):
    # Narrow, wind-scoured, closed sections over the top of the three rails.
    r=np.random.default_rng(475)
    for side in (0,-1,1):
        for start,stop in ((.017,.263),(.298,.598),(.685,.769),(.777,.931),(.968,.993)):
            length=(stop-start)*(1.436 if side else 1.198)
            n=max(5,round(length/.008));points=[];faces=[]
            phase=r.random()*7.
            for i in range(n+1):
                t=i/n
                u=start+t*(stop-start)
                h=.012+.0042*math.sin(i*.83+phase)+.0061*math.sin(i*.227+phase)+r.uniform(-.003,.004)
                envelope=min(t*5.,1.,(1.-t)*7.)**.49
                for k in range(10):
                    a=k*math.pi*.2
                    v=(.011+.015*envelope)*(1.+r.uniform(-.122,.122))*math.cos(a)
                    height=1.023+h*math.sin(a)*envelope+.0014*r.random()
                    points.append((side*(.592-v),height,-.222+1.438*u) if side else (-.6+1.2*u,height,1.194+v))
                    if i:
                        p=(i-1)*10+k;q=(i-1)*10+(k+1)%10
                        face=(p,p+10,q+10,q)
                        faces.append(face[::-1] if side==-1 else face)
            f.add('Crusted rail',points,faces,'Snow',smooth=True)
    for s in (-1,1):
        for i in range(8):
            x=s*(.531+r.uniform(-.055,.061))
            h=r.uniform(.013,.066)
            f.rod('Frozen drops',(x,1.028,1.215),(x+.002,1.026-h,1.216),.0044,'Ice',7,.00094)
