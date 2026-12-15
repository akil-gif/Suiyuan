"""South market kitchen. True-profile spun metal, forged brackets, dimensional
joinery and carved bamboo in metric coordinates. All finishes use 3D fields,
with no image input, screen projection or camera-dependent geometry.
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from atelier import *
from geo import Parts
from math import sin,cos,pi,exp,sqrt
rng=random.Random(66191)
def finish(name,swatch,metal,rough,period,grain=(1,1,1),relief=.00031,tag='Steel',soot=False):
    m=mat(name,swatch[1],None,rough,metal)
    m['sy_surface']=tag
    n=m.node_tree.nodes;wire=m.node_tree.links.new
    p=n['Principled BSDF'];p.location=(1030,85);n['Material Output'].location=(1336,85)
    def node(key,x,y):
        a=n.new('ShaderNode'+key);a.location=(x,y);return a
    def linkto(val,port):
        if isinstance(val,bpy.types.NodeSocket):wire(val,port)
        else:port.default_value=val
    def math2(op,a,b,x,y):
        r=node('Math',x,y);r.operation=op
        linkto(a,r.inputs[0]);linkto(b,r.inputs[1]);return r.outputs[0]
    def noise(port,scale,detail,x,y,warping=.17):
        v=node('TexNoise',x,y)
        v.inputs['Scale'].default_value=scale;v.inputs['Detail'].default_value=detail
        v.inputs['Roughness'].default_value=.647;v.inputs['Distortion'].default_value=warping
        wire(port,v.inputs['Vector']);return v.outputs[0]
    tc=node('TexCoord',-1490,368)
    source=tc.outputs['Object']
    stretch=node('VectorMath',-1198,389);stretch.operation='MULTIPLY';stretch.inputs[1].default_value=grain
    wire(source,stretch.inputs[0])
    a=noise(stretch.outputs[0],period,6.74,-973,408,.523)
    dent=noise(source,period*.206,4.69,-973,-47,.597)
    fine=noise(stretch.outputs[0],period*13.,2.896,-973,-520,.183)
    field=math2('MULTIPLY_ADD',a,.683,-684,422)
    # Mix the large stain with the fibre pattern.
    wire(math2('MULTIPLY',dent,.317,-715,157),field.node.inputs[2])
    ramp=node('ValToRGB',-297,486)
    ramp.color_ramp.interpolation='EASE'
    ramp.color_ramp.elements[0].position=.313
    ramp.color_ramp.elements[1].position=.695
    ramp.color_ramp.elements.new(.497)
    for c,code in zip(ramp.color_ramp.elements,swatch):c.color=(*lin(code),1.)
    wire(field,ramp.inputs[0])
    text=ramp.outputs[0]
    tarnish=node('MapRange',-68,-80)
    tarnish.inputs[1].default_value=.314;tarnish.inputs[2].default_value=.678
    tarnish.inputs[3].default_value=min(.94,rough+.278);tarnish.inputs[4].default_value=max(.063,rough-.163)
    wire(a,tarnish.inputs[0]);gloss=tarnish.outputs[0]
    if soot:
        pos=node('SeparateXYZ',-924,814);wire(source,pos.inputs[0])
        scorch=node('MapRange',-66,852)
        scorch.inputs[1].default_value=1.135;scorch.inputs[2].default_value=1.209
        scorch.inputs[3].default_value=.958;scorch.inputs[4].default_value=.018
        offset=math2('MULTIPLY',math2('SUBTRACT',a,.5,-613,979),.638,-447,965)
        wire(math2('ADD',pos.outputs[2],offset,-244,883),scorch.inputs[0])
        mix=node('MixRGB',413,707);wire(text,mix.inputs[1]);mix.inputs[2].default_value=(.014,.009,.007,1.)
        wire(scorch.outputs[0],mix.inputs[0]);text=mix.outputs[0]
        wire(math2('SUBTRACT',metal,math2('MULTIPLY',scorch.outputs[0],.769,181,952),577,931),p.inputs['Metallic'])
        gloss=math2('ADD',gloss,math2('MULTIPLY',scorch.outputs[0],.37,184,159),494,67)
    wire(text,p.inputs['Base Color']);wire(gloss,p.inputs['Roughness'])
    last=None
    for h,layer,factor,x in [(relief,a,.467,176),(relief*.238,fine,.356,513)]:
        bump=node('Bump',x,-338)
        bump.inputs['Distance'].default_value=h;bump.inputs['Strength'].default_value=factor
        wire(layer,bump.inputs['Height'])
        if last:wire(last,bump.inputs['Normal'])
        last=bump.outputs['Normal']
    wire(last,p.inputs['Normal'])
    if tag in ('Timber','Bamboo','Boards'):
        p.inputs['Coat Weight'].default_value=.247 if tag!='Bamboo' else .102
        p.inputs['Coat Roughness'].default_value=.288
    return m

def surfaces():
    return {
        'Stock':finish('Scalded nickel · soot from the hearth',('231710','948172','ccbb9b'),.883,.36,60.,(1.,1.,.74),.00067,soot=True),
        'Polish':finish('Hand worn lip',('44382e','a4a098','e5d8bf'),.912,.256,194.,(1.,1.,2.9),.000203),
        'Inside':finish('Scrubbed steel',('62605a','99917d','dfd0b7'),.889,.317,223.,(1.,1.,4.5),.000144),
        'Smut':finish('Blackened iron',('121012','2e2925','796553'),.549,.684,41.,relief=.00123,tag='Seam'),
        'Brass':finish('Verdigris · handles',('3b3e30','9e643a','eaaf64'),.829,.387,47.,relief=.00043,tag='Gold'),
        'Patina':finish('Oxide scale',('30201d','6e3e29','a9804c'),.369,.649,67.,relief=.0009,tag='Oxide'),
        'Wood':finish('Saturated elm',('1a110b','59402c','9e7958'),.0,.453,23.,(3.19,.149,2.78),.00093,'Timber'),
        'Edge':finish('Hewn end grain',('352213','825130','d9aa69'),.0,.5,26.,(.222,2.87,3.85),.00117,'Timber'),
        'Heart':finish('Cleaved fir',('150f0d','4e3323','98744a'),.0,.602,32.,(3.18,2.08,.109),.00144,'Boards'),
        'Bamboo':finish('Split bamboo · glazed with oil',('79512b','d5aa6a','f5d99e'),.0,.425,344.,(1.79,1.79,.058),.000126,'Bamboo'),
        'Tea':finish('Tea-stained bamboo',('4b3317','b27c42','ffe6ac'),.0,.55,394.,(1.87,1.87,.055),.000171,'Bamboo'),
        'Glaze':finish('Stoneware · speckled ash',('a37b52','deceb0','f6ecd4'),.029,.19,167.,relief=.000129,tag='Supper'),
        'Ink':finish('Cobalt glaze',('142439','254064','58749b'),.018,.26,231.,relief=.00012,tag='Cool'),
        'Dough':finish('Wheat noodles',('95622c','d89947','fee6a3'),0.,.258,110.,relief=.000114,tag='Linen'),
        'Stockliquid':finish('Dark stock · oil film',('211208','653714','b27634'),0.,.16,22.,relief=.00048,tag='Amber'),
        'Leek':finish('Leek greens',('243317','47662e','87a644'),.0,.26,313.,relief=.00016,tag='Bluecloth'),
        'Bubble':mat('Foam and oil','e5bd72',None,.083,.11),
        'Fuel':mat('Charcoal core','df4011',None,.63,.0,2.71),
        'Gap':mat('Fissure','130b07',None,.914)
    }

def revolved(p,name,position,profile,label,n=96,w=.0,wobble=0.,relative=.0):
    # Tangents run around Y. A path up the outside and down the inside is
    # rolled from a single sheet with a returned edge and visible thickness.
    pts=[];faces=[]
    x,y,z=position
    for j,(r,h) in enumerate(profile):
        for i in range(n):
            a=i*TAU/n
            c=cos(a);s=sin(a)
            dent=-.0069*exp(-((a-2.875)/.209)**2-((h+relative-.094)/.052)**2)
            dent-=.0113*exp(-((a-1.886)/.283)**2-((h+relative-.171)/.041)**2)
            dent+=.0017*sin(5*a+.61)*sin((h+relative)*17.3)+.0012*cos(11*a+.7)*cos(11.2*(h+relative))
            rr=r+w*dent+wobble*(.693*sin(4*a+1.23)+.293*cos(9*a+.51)+.138*cos(18*a+h*8.45))
            if r<.008:rr=r
            pts.append((x+c*rr,y+h+(w*.000857+wobble*.59)*sin(8.*a+.391),z+s*rr))
            if j:
                k=(j-1)*n+i;l=(j-1)*n+(i+1)%n
                faces.append((k,k+n,l+n,l))
    p.add(name,pts,faces,label,0.,True)
def disk(p,name,center,r,height,key,segments=32):
    p.rod(name,V(center)-UP*height*.5,V(center)+UP*height*.5,r,key,segments)
def torus(p,name,c,r,t,key,n=72,bead=9,w=0.):
    profile=[(r+t*cos(TAU*j/bead),t*sin(TAU*j/bead)) for j in range(bead+1)]
    revolved(p,name,c,profile,key,n,w)

def finish_parts(p,m):
    # Use original metric control geometry in both engines. Keep the authored
    # surface grouping intact after procedural shading and modifiers.
    from geo import CODES
    for name in m:
        CODES[name]=('686058',None,.51,.09)
    for name,surf in m.items():
        surf['sy_surface']='Stove_'+name
    objs=p.finish()
    for o in objs:
        key=o.data.materials[0].name
        if key in m:o.data.materials[0]=m[key]
        else:raise LookupError(key)
    return objs

def vessel(group,m):
    p=Parts(coll('01 · Stock pot and firebox',group))
    c=V((11.12,1.125,112.0))
    prof=[(.001,.0),(.229,.0),(.239,.001),(.25,.005),(.257,.014),(.264,.027)]
    for i in range(1,49):
        k=i/48
        prof.append((.264+.023*k+.0027*sin(pi*k),.027+.171*k))
    prof.extend([(.289,.204),(.293,.209),(.294,.212)])
    revolved(p,'Hand raised shell',c,prof,'Stock',192,1.)
    revolved(p,'Rolled return',c,[(.294,.212),(.298,.214),(.2987,.2175),(.298,.221),(.296,.2225),(.291,.223),(.288,.222),(.285,.218),(.284,.213),(.284,.207)],'Polish',192,1.)
    revolved(p,'Scoured inside',c,[(.284,.207),(.282,.194),(.281,.18),(.269,.096),(.257,.038),(.249,.021),(.227,.013),(.001,.013)],'Inside',192,1.)
    revolved(p,'Foot ring',c,[(.24,.0),(.258,.0),(.259,.004),(.259,.008),(.254,.011),(.249,.006)],'Smut',160)
    for side in [-1,1]:
        for s in [-1,1]:
            x=s*.087
            at=c+V((x,.154,side*.271))
            p.box('Handle lug',at,(.048,.056,.009),'Polish',.004,(.0,s*side*.316,.0))
            p.path('Forged braces',[at-UP*.014,at+V((0,.009,side*.042)),at+V((0,.011,side*.076))],.0077,'Inside',12)
            for y in [-.012,.012]:
                base=at+UP*y+SOUTH*side*.004
                p.rod('Hammer rivets',base,base+SOUTH*side*.007,.0078,'Brass',14,.006)
        p.path('Hot grip',[c+V((x,y,side*z)) for x,y,z in [(-.087,.165,.33),(-.087,.165,.348),(-.082,.165,.357),(-.066,.165,.361),(.066,.165,.361),(.082,.165,.357),(.087,.165,.348),(.087,.165,.33)]],.0101,'Polish',14)
        p.rod('Bakelite',c+V((-.068,.165,.36*side)),c+V((.068,.165,.36*side)),.01555,'Smut',16)
        for j in range(12):
            x=-.061+j*.0111
            p.rod('Turned rings',c+V((x,.165,.36*side)),c+V((x+.0025,.165,.36*side)),.01619,'Smut',14)
    r=c-UP*.129
    revolved(p,'Hearth',r,[(.21,.0),(.273,.0),(.279,.005),(.28,.011),(.277,.023),(.274,.027),(.273,.073),(.27,.077),(.242,.077),(.22,.042)],'Smut',128,0,.00084)
    for y in [.019,.067]:torus(p,'Crimp',r+UP*y,.275,.003,'Patina',112)
    disk(p,'Coals',r+UP*.085,.217,.017,'Fuel',64)
    for i in range(28):
        a=TAU*i/28.
        v=V((cos(a),0,sin(a)))
        p.box('Air grate',r+v*.237+UP*.098,(.074,.061,.021),'Smut',.003,(.0,-a,.0))
        p.rod('Firebox rivets',r+v*.272+UP*.042,r+v*.278+UP*.042,.0064,'Patina',8,.0049)
    torus(p,'Stove crown',r+UP*.122,.254,.008,'Smut',112)
    boil=c+UP*.177
    revolved(p,'Simmer',boil,[(.2817,-.002),(.2818,.0006),(.274,.0),(.234,.0008),(.185,.0),(.119,-.00016),(.001,.0)],'Stockliquid',192,1.,0.,.177)
    for j in range(273):
        a=rng.random()*TAU
        rad=.266-rng.random()**2*.142
        b=boil+V((cos(a)*rad,.0005,sin(a)*rad))
        radius=rng.uniform(.0014,.0053)
        revolved(p,'Simmer bubbles',b,[(radius,-.001),(radius,.00036),(radius*.76,radius*.6),(.0002,radius*.916)],'Bubble' if j%6==0 else 'Stockliquid',7)
    finish_parts(p,m)

def boards(group,m):
    p=Parts(coll('02 · Carved elm counter',group))
    for j in range(4):
        x=10.86+j*.2
        length=4.682+rng.random()*.056
        w=.0984-rng.random()*.0013
        # Continuous cross section including a real chamfer, irregular sawn ends
        # and four swelling nail beds on each board.
        verts=[];faces=[]
        section=[(-w+.004,-.087),(-w,-.082),(-w,-.005),(-w+.0016,-.0018),(-w+.005,-.00043)]
        section.extend([(a*w,0) for a in [-.85,-.66,-.42,-.17,.14,.373,.614,.76,.88]])
        section+=[(w-.004,-.00061),(w-.0011,-.002),(w,-.006),(w,-.082),(w-.005,-.087)]
        K=len(section)
        for k in range(361):
            t=k/360.
            z=112.+length*(t-.5)
            for i,(dx,dy) in enumerate(section):
                warp=.00063*sin(7.413*z+3.54*j)+.00043*cos(41*dx-2*z)+.000314*sin(z*32+dx*153)
                edge=(min(i,K-i)<5)
                tear=.0014*sin(21*z+j)+rng.uniform(-.00094,.00094) if edge else 0.
                verts.append((x+dx+tear,.99567+dy+warp, z+rng.uniform(-.005,.005) if k in (0,360) else z))
                if k:
                    a=(k-1)*K+i;b=(k-1)*K+(i+1)%K
                    faces.append((a,a+K,b+K,b))
        faces.extend([tuple(range(K)),tuple(reversed(range(K*360,K*361)))])
        p.add('Elm slab %02d'%j,verts,faces,'Wood',0.,True)
        for end in [-1.,1.]:
            for side in [-1.,1.]:
                v=V((x+.057*side,.996,112.+end*(length*.5-.053)))
                disk(p,'Countersink',v,.0084,.0022,'Gap',14)
                disk(p,'Clout nails',v+UP*.00126,.0056,.0021,'Inside',13)
                a=rng.uniform(-1.41,1.41)
                p.box('Slot',v+UP*.00242,(.00871,.00056,.0013),'Gap',0.,(0,a,0))
                if rng.random()<.75:
                    p.path('Split',[(v.x+.002*sin(k*1.32),v.y+.001,v.z+end*(k*.013-.091)) for k in range(11)],.0011,'Gap',4,.00024)
    for k in range(16):
        z=109.829+k*.289
        p.box('Vertical cladding',(10.866+rng.uniform(-.004,.004),.625,z),(.048,.557,.284),'Heart',.003,(.0,rng.uniform(-.012,.012),.0))
        p.box('Inset toe kick',(11.089,.174,z),(.043,.343,.284),'Heart',.002)
        for y in [.431,.792]:
            p.rod('Coach bolt',(10.765,y,z),(10.776,y,z),.013,'Patina',6)
    for y in [.431,.792]:
        p.box('Band iron',(10.805,y,112.),(.056,.071,4.637),'Smut',.004)
    for d in [-1,1]:
        for s in [-1,1]:
            p.box('Post',(11.16+.289*d,.457,112.+2.181*s),(.138,.914,.113),'Heart',.005)
        p.box('End board',(11.16,.448,112.+d*2.264),(.628,.896,.073),'Edge',.007)
    p.box('Apron soffit',(10.97,.33,112.),(.276,.038,4.59),'Heart',.003)
    p.box('Counter rail',(10.767,.936,112.),(.027,.067,4.71),'Wood',.005)
    # Raised rivets along the wear strip.
    for j in range(21):
        z=109.747+j*.2248
        p.rod('Rail nails',(10.751,.938,z),(10.755,.938,z),.0051,'Inside',11)
    finish_parts(p,m)
def utensils(group,m):
    p=Parts(coll('03 · Bamboo and battered tin',group))
    for i,(x,z) in enumerate([(10.966,112.571),(11.159,112.824)]):
        c=V((x,.997, z))
        h=.168-i*.025
        revolved(p,'Brush tin',c,[(.001,.0),(.052,.0),(.056,.003),(.057,.011),(.057,h-.006),(.057,h),(.055,h),(.055,.006),(.001,.006)],'Inside',90,.165,.00044)
        for y in [.005,.011,h-.011,h-.003]:torus(p,'Rolled tin flange',c+UP*y,.057,.0028,'Polish',72)
        if i:continue
        # Each chopstick has its own squared shoulder, turned narrow tip,
        # independently split grain, and a small flared end. The sticks
        # expand from a hexagonal packing and fit the mouth of the tin.
        for j in range(-4,5):
            for k in range(-4,5):
                a=.00925*(j+.5*k);b=k*.00801
                if a*a+b*b>.0368**2:continue
                theta=rng.uniform(-1.5,1.5)
                high=.252+rng.uniform(-.006,.015)
                profile=[(.0,.0017),(.003,.00215),(.057,.00261),(.117,.00333),(.197,.00368),(high-.003,.0039),(high-.0006,.00374),(high,.00321)]
                verts=[];faces=[]
                for row,(y,r) in enumerate(profile):
                    for v in range(12):
                        t=TAU*v/12+theta
                        grow=1.+y*1.504
                        verts.append((x+a*grow+r*cos(t),c.y+.006+y,z+b*grow+r*sin(t)))
                        if row:
                            n=12*(row-1)+v;u=12*(row-1)+(v+1)%12
                            faces.append((n,n+12,u+12,u))
                faces+=[tuple(range(12)),tuple(range(len(verts)-1,len(verts)-13,-1))]
                p.add('Hand cut sticks',verts,faces,'Tea' if rng.random()<.31 else 'Bamboo',0.,True)
    # Onions, pepper flakes and broken beads of oil float on the meniscus.
    for i in range(115):
        a=rng.random()*TAU
        r=.264*sqrt(rng.random())
        at=V((11.12+r*cos(a),1.3029,112.+r*sin(a)))
        if i%3==0:
            torus(p,'Chopped scallions',at,.0042+rng.random()*.0024,.0013,'Leek',10,5)
        elif i%7 in [1,3]:
            p.box('Fried onion',at,(.012,.0026,.0054),'Dough',0.,(rng.uniform(-.23,.23),a,.054))
        else:
            p.box('Black pepper',at,(.0028,.00194,.0031),'Smut',0.,(.294,a,-.143))
    for i in range(168):
        q=rng.choice([-1.,1.])
        at=V((10.803+rng.random()*.639,.99615,112.+q*(.148+rng.random()*.711)))
        r=.00068+rng.random()**3*.0042
        revolved(p,'Spilt broth',at,[(r,-.00084),(r,.0004),(.00013,.00069)],'Stockliquid' if i%4 else 'Smut',6)
    for j in range(31):
        z=111.87+rng.random()*.831
        p.path('Chopping marks',[(10.811+.0032*i,.99624+.00027*sin(i*1.27),z+.0011*i) for i in range(10)],.00028,'Heart',4,.000071)
    finish_parts(p,m)
def setup_sky(s):
    s.world.node_tree.nodes.get('Background').inputs[0].default_value=(.23,.315,.496,1.)
    s.world.node_tree.nodes.get('Background').inputs[1].default_value=.338
    light('Under canvas',(10.87,2.335,112.943),'ffbb76',43.,.41,(11.07,1.19,112.))
    light('Snow bounce',(9.353,2.751,110.909),'a5cfff',77.,1.93,(11.14,1.165,112.))
    light('Long window',(11.872,1.894,111.291),'ffcd88',22.,.81,(10.831,1.11,112.6))
    light('Street reflection',(10.071,1.413,112.933),'d8eaff',5.,.853,(11.12,1.26,112.03))
    light('Ember',(11.12,1.105,112.),'ff6917',1.392,.135,kind='POINT')
    s.cycles.max_bounces=5
    s.cycles.sample_clamp_indirect=4.5
    s.render.use_persistent_data=True
def main():
    s=new_scene()
    group=coll('Hot soup · hand built')
    m=surfaces()
    vessel(group,m)
    boards(group,m)
    utensils(group,m)
    setup_sky(s)
    close=camera('01 · At the counter',(10.141,1.639,112.993),(11.067,1.195,112.074),30.1,1.277,7.36)
    oblique=camera('02 · From the wicket',(11.742,1.956,110.858),(11.036,1.169,112.026),32.2,1.564,7.6)
    s.camera=close
    s.render.resolution_x=1920;s.render.resolution_y=1080;s.cycles.samples=64
    print('SOLID PROPS',len(group.all_objects),'objects,',sum(len(o.data.polygons) for o in group.all_objects),'control polygons,',sum(1 for im in bpy.data.images if im.source=='FILE' and im.filepath),'file textures',flush=True)
    save(LIBRARY/'Foundry.blend')
    if 'publish' in ARGS:publish(group,'HotSoup')
    if 'wire' in ARGS:
        wire=mat('Iron oxide · topology','c0c6cb',None,.658)
        nodes=wire.node_tree.nodes
        edge=nodes.new('ShaderNodeWireframe');edge.use_pixel_size=True;edge.inputs[0].default_value=.717
        blend=nodes.new('ShaderNodeMixRGB');blend.inputs[1].default_value=(.614,.59,.543,1)
        blend.inputs[2].default_value=(.011,.021,.029,1)
        wire.node_tree.links.new(edge.outputs['Fac'],blend.inputs[0])
        wire.node_tree.links.new(blend.outputs[0],nodes['Principled BSDF'].inputs[0])
        for obj in group.all_objects:obj.data.materials[0]=wire
        close.data.dof.use_dof=False
        preview('Foundry-wire',1536,9)
        return
    if 'clay' in ARGS:
        gray=mat('Porcelain study','beb5ac',None,.69)
        for obj in group.all_objects:
            obj.data.materials[0]=gray
        preview('Foundry-clay',1152,10)
        return
    if 'render' in ARGS:
        preview('Foundry',1120 if 'draft' in ARGS else 1920,8 if 'draft' in ARGS else 48)
    if 'reverse' in ARGS:
        s.camera=oblique
        preview('Foundry-reverse',1120 if 'draft' in ARGS else 1600,8 if 'draft' in ARGS else 32)
if __name__=='__main__': main()
