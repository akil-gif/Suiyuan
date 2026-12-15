"""HX-07 • south district heating skid. Original set, metres, +Z is the service face.
These are real meshes. Parallel collection includes parts only read at arm’s length.
"""
from pathlib import Path
import sys,math,random
sys.path.insert(0,str(Path(__file__).parent))
from geo import *
from math import sin,cos,pi,sqrt,atan2
import winter
X=V((1,0,0));YUP=V((0,1,0));Z=V((0,0,1))
R=random.Random(156801)
STATION=(-.084,0.,112.302)
CODES.update({
    'HX Iron':('27343c','metal_plate_02',.406,.744),
    'HX Body':('235665','rusty_painted_metal',.419,.292),
    'HX Vermilion':('9f3320','rusty_painted_metal',.445,.264),
    'HX Oxide':('633529','rust_coarse_01',.644,.325),
    'HX Zinc':('738187','metal_plate_02',.383,.767),
    'HX Spun':('b8b7a9','metal_plate_02',.243,.882),
    'HX Brass':('bc8643','metal_plate_02',.334,.787),
    'HX Bronze':('935930','metal_plate_02',.477,.766),
    'HX Black':('161d1f',None,.57,.112),
    'HX Paper':('dec192',None,.732,.022),
    'HX Mask':('e5b75e',None,.487,.18),
    'HX Pearl':('c9d0c3',None,.512,.121),
    'HX Dip':('d14b26',None,.37,.117),
    'GaugeGlass':('dce9e2',None,.045,.0),
    'HX Enamel':('203f49','metal_plate_02',.334,.129),
})
BLUE='HX Body';IRON='HX Iron';RED='HX Vermilion';SIL='HX Spun';BRONZE='HX Bronze'
BRASS='HX Brass';ZINC='HX Zinc';OXIDE='HX Oxide';RUBBER='HX Black'
CREAM='HX Pearl';LABEL='HX Mask';PAPER='HX Paper';INK='HX Black';NYLON='HX Dip'
for item in (IRON,BLUE,RED,ZINC,SIL,BRONZE,BRASS):SCALE[item]=1.271

def axes(direction):
    d=V(direction).normalized()
    u=(YUP if abs(d.y)<.93 else Z).cross(d).normalized()
    return u,d.cross(u),d

def spun(p,name,point,axis,profile,metal,n=32,caps=True,rounding=True):
    """Turn a profile onto a cylinder. Keep face normals flat on the end rings."""
    o=V(point)
    u,v,d=axes(axis)
    pts=[];fac=[]
    for i,(h,r) in enumerate(profile):
        for j in range(n):
            a=TAU*j/n
            pts.append(o+h*d+(cos(a)*u+sin(a)*v)*r)
            if i:
                k=n*(i-1)
                q=(j+1)%n
                fac.append((k+j,k+q,k+q+n,k+j+n))
    p.add(name,pts,fac,metal,0.,rounding)
    if caps:
        p.add(name,[*pts[:n],*pts[-n:]],[tuple(reversed(range(n))),tuple(range(n,n*2))],metal)

def bar(p,name,o,axis,low,high,r,m,n=16,fillet=0.):
    e=min(fillet,.47*(high-low),.47*r)
    if e>0:
        section=[(low,r-e),(low+e*.29,r-.286*e),(low+e,r),(high-e,r),(high-.29*e,r-.286*e),(high,r-e)]
    else:section=[(low,r),(high,r)]
    spun(p,name,o,axis,section,m,n,rounding=n>=9)
def hoop(p,name,c,axis,major,r,m,n=36,sides=8,grip=.0):
    u,v,d=axes(axis)
    def tor(a,b):
        ang=a*TAU
        return V(c)+(u*cos(ang)+v*sin(ang))*(major+grip*cos(ang*12.)+r*cos(TAU*b))+d*r*sin(TAU*b)
    p.sheet(name,n,sides,tor,m)
def tube(p,name,way,width,m,n=24,bend=.113):
    # Trim both adjacent straight sections and share arc endpoints. Each
    # circular elbow has constant radius, including around a right angle.
    q=list(map(V,way))
    nodes=[q[0]]
    for a,b,c in zip(q,q[1:],q[2:]):
        l=(a-b).normalized();r=(c-b).normalized()
        if abs(l.dot(r))<.00001:
            cr=min(bend,(a-b).length*.49,(c-b).length*.49)
            corner=b+(l+r)*cr
            nodes.extend([corner-cr*(r*cos(i*pi/16.)+l*sin(i*pi/16.)) for i in range(9)])
        else:nodes.append(b)
    nodes.append(q[-1])
    p.path(name,nodes,width,m,n)

def bolt(p,at,axis,r=.013,protrude=False,hero=False):
    o=V(at);d=V(axis)
    n=16 if hero else 10
    bar(p,'Lock washer',o,d,.0,r*.25,r*1.43,IRON,n)
    spun(p,'Hex cap',o,d,[(.234*r,.84*r),(.346*r,1.08*r),(.99*r,1.08*r),(1.13*r,.891*r)],ZINC,6,rounding=False)
    if protrude:
        bar(p,'Stud',o,d,1.125*r,1.627*r,.594*r,BRONZE if not hero else SIL,n)
        if hero:
            for j in range(3):hoop(p,'Thread',o+d*(r*(1.148+.132*j)),d,.573*r,.039*r,IRON,14,4)
def flange(p,q,c,axis,r=.081,mat=BLUE,count=8,detail=True):
    c=V(c);u,v,d=axes(axis)
    bar(p,'Compressed fibre',c,d,-.008,.008,r*.85,RUBBER,24)
    for sign in (-1,1):
        t=d*sign
        spun(p,'Bolting rim',c,t,[(.004,r*.927),(.007,r),(.024,r),(.028,r*.957),(.028,r*.69),(.039,r*.602),(.046,r*.58)],mat,32)
        for j in range(count):
            a=TAU*(j+.5)/count
            h=c+t*.028+(u*cos(a)+v*sin(a))*r*.805
            bolt(q,h,t,r*.079,sign>0,detail)

def label(p,name,text,pos,size,finish=CREAM,depth=.00087,rot=0.,condense=1.,surface=None):
    """Tessellated real outlines. No projected signs, no runtime font dependency."""
    cv=bpy.data.curves.new(name,'FONT')
    cv.body=text
    cv.align_x='CENTER';cv.align_y='CENTER'
    cv.space_character=1.028
    cv.size=size;cv.resolution_u=3
    cv.extrude=depth*.5
    cv.font=bpy.data.fonts.get('South Text') or bpy.data.fonts.load(str(ROOT/'game/fonts/SuiyuanText.ttf'))
    cv.font.name='South Text'
    o=link(name,cv,p.group)
    bpy.context.view_layer.update()
    q=o.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh=q.to_mesh()
    if not mesh or not mesh.polygons:raise ValueError(text)
    mesh.calc_loop_triangles()
    pts=[V(pos)+X*(cos(rot)*v.co.x*condense-sin(rot)*v.co.y)+YUP*(cos(rot)*v.co.y+sin(rot)*v.co.x*condense)+Z*v.co.z for v in mesh.vertices]
    if surface is not None:pts=[surface(pt) for pt in pts]
    p.add(name,pts,[t.vertices[:] for t in mesh.loop_triangles],finish)
    q.to_mesh_clear();bpy.data.objects.remove(o,do_unlink=True)
    bpy.data.curves.remove(cv)

def plate(p,name,centre,w,h,d,chamfer,material,b=.002):
    x,y,z=centre
    a=w*.5;c=h*.5;r=chamfer
    line=[(-a+r,-c),(a-r,-c),(a,-c+r),(a,c-r),(a-r,c),(-a+r,c),(-a,c-r),(-a,-c+r)]
    pts=[(x+u,y+v,z+t*d*.5) for t in (-1,1) for u,v in line]
    faces=[tuple(range(7,-1,-1)),tuple(range(8,16))]
    for j in range(8):
        i=(j+1)%8
        faces.append((j,i,8+i,8+j))
    p.add(name,pts,faces,material,b)

def gauge(p,q,c,reading,temp=False):
    c=V(c)
    # Pressed case with an embossed steel bezel, pins, glass and a separate
    # black hand. Major and minor ticks are individually milled.
    spun(p,'Instrument case',c,Z,[(-.091,.091),(-.08,.108),(-.069,.109),(-.054,.114),(-.013,.114),(.0,.117)],IRON,56)
    bar(p,'Face',c,Z,-.0001,.004,.107,PAPER,56)
    hoop(p,'Chromed bezel',c+Z*.007,Z,.1082,.0102,SIL,64,10)
    hoop(q,'Rubber seal',c+Z*.01,Z,.098,.0037,RUBBER,56,6)
    hoop(q,'Fillet',c+Z*.017,Z,.107,.00165,BRASS,60,6)
    # Transparent lens is one surface in the game. Blender adds the glass back.
    pts=[c+V((.0982*cos(j*TAU/56),.0982*sin(j*TAU/56),.016)) for j in range(56)]
    q.add('Watch crystal',pts,[tuple(range(56))],'GaugeGlass')
    def ray(t):
        a=pi*(1.243-1.486*t)
        return V((cos(a),sin(a),0.))
    for k in range(61):
        t=k/60.
        l=.0112 if k%10==0 else .0084 if k%5==0 else .00443
        v=ray(t)
        q.frame('Scale graduation',c+v*(.091-l)+Z*.0052,c+v*.091+Z*.0052,.0019 if k%5==0 else .00079,.0009,NYLON if k>49 else INK)
        if k%10==0:
            s=str(k*2) if temp else ('0' if k==0 else '%.1f'%(k*.02))
            label(q,'Scale',s,c+v*.0668+Z*.0057,.0341,INK,.00042)
    label(q,'Units','°C' if temp else 'MPa',c+V((.0,-.032,.0058)),.035,INK,.00046)
    label(q,'Foundry','燧原',c+V((0.,.033,.0054)),.0292,INK,.00047)
    v=ray(reading);s=v.cross(Z)
    at=c+Z*.009
    q.add('Needle',[at-.024*v+s*.0053,at+.083*v+s*.001,at+.083*v-s*.001,at-.024*v-s*.0053],[(0,1,2,3)],INK)
    bar(q,'Pointer boss',c,Z,.004,.013,.009,BRASS,20,.001)
    for sign in (-1,1):bar(q,'Dial studs',c+X*.046*sign,Z,.004,.0063,.0026,ZINC,9)
    bar(p,'Socket',c-Z*.048,YUP,-.164,-.097,.019,BRASS,6)
    bar(p,'Gland',c-Z*.048,YUP,-.174,-.143,.026,ZINC,6)

def handwheel(p,q,c,r=.179,m=RED):
    c=V(c)
    hoop(p,'Valve wheel',c,Z,r,.0161,m,84,12,.00217)
    hoop(q,'Raised casting',c+Z*.0139,Z,r,.0038,m,84,6,.00217)
    for i in range(5):
        a=TAU*(i+.53)/5
        u=X*cos(a)+YUP*sin(a)
        p.path('Cast spoke',[c+u*.024-Z*.042,c+u*.062-Z*.019,c+u*.112-Z*.007,c+u*(r-.008)],.0156,m,12,.0113)
        bar(q,'Finger stop',c+u*r,Z,-.037,-.009,.012,m,12,.002)
    spun(p,'Wheel hub',c,Z,[(-.083,.039),(-.071,.043),(-.026,.042),(-.008,.031),(-.003,.028)],m)
    bolt(q,c-Z*.003,Z,.023,True,True)
    # A few exposed wear marks on the outer rim.
    for j in range(27):
        a=R.uniform(.0,TAU)
        u=X*cos(a)+YUP*sin(a);v=u.cross(Z)
        center=c+u*(r+.00217*cos(12.*a))+Z*.0163
        q.rod('Polished edge',center-v*R.uniform(.001,.008),center+v*R.uniform(.001,.006),R.uniform(.00037,.00119),ZINC,6)

def bearing(p,q,x,y,z,r):
    c=V((x,y,z))
    for s in [-1,1]:
        t=YUP*s
        spun(p,'Valve chest',c,t,[(0.,r*1.396),(.023,r*1.35),(.072,r*1.05),(.104,r*1.04),(.118,r*1.18)],BLUE,24)
        flange(p,q,c+t*.132,YUP,.099,IRON,8,False)
    spun(p,'Bonnet',c,Z,[(.054,.064),(.111,.069),(.128,.072),(.131,.065),(.162,.048),(.193,.036)],RED,24)
    for k in range(6):
        v=TAU*k/6
        bolt(q,c+Z*.132+X*(.054*cos(v))+YUP*(.054*sin(v)),Z,.007)
    bar(p,'Stem',c,Z,.181,.312,.0185,SIL,20)
    for k in range(13):
        hoop(q,'Stem thread',c+Z*(.201+.006*k),Z,.018,.0016,BRASS,18,5)
    bar(p,'Packing gland',c,Z,.182,.207,.034,BRASS,6)
    handwheel(p,q,c+Z*.337,.165,RED if x<0 else BLUE)
def skids(p,q):
    # Stone sleepers, two continuous channels with projecting anchor feet.
    for x in (-.421,.421):
        p.box('Kerbstone',(x,.054,-.603),(.323,.108,1.498),'Cast',.012)
        p.box('Web',(x,.16,-.603),(.021,.109,1.466),IRON,.003)
        for y in (.115,.209):
            p.box('Sole',(x,y,-.603),(.212,.014,1.483),IRON,.00322)
        for z in (-1.29,.058):
            for s in (-1,1):
                v=V((x+.078*s,.122,z))
                bolt(q,v,YUP,.014,True)
                p.box('Coped flange',(x+s*.0415,.164,z-.057),(.066,.083,.011),OXIDE,.002)
    for z in (-1.094,-.03):
        p.box('Frame tie',(0,.261,z),(1.131,.087,.153),BLUE,.008)
        for x in [-.447,.447]:p.box('Pedestal',(x,.347,z),(.141,.173,.121),IRON,.007)
def stack(p,q):
    # Corrugated pack and individual nitrile separators, static frame and
    # the sliding pressure plate. Four fluid ports stay clear of the side rods.
    for z in (-.043,-.976):
        plate(p,'Pressure plate',(0,1.054,z),1.045,1.417,.086,.088,BLUE,.009)
        for sign in (-1,1):
            p.box('Cast cheek',(sign*.485,1.048,z),(.122,1.331,.103),BLUE,.009)
            for y in (.478,.837,1.217,1.597):
                c=V((sign*.477,y,0.))
                if z<-.2:
                    bar(p,'Tie rod',c,Z,-1.209,.148,.0217,ZINC,14)
                t=Z if z>-.2 else -Z
                contact=c+Z*(z+.0515*t.z)
                bar(p,'Collar',contact,t,.0,.022,.056,IRON,24,.004)
                bolt(q,contact+t*.022,t,.034,True,True)
                if z>-.2:
                    for j in range(7):
                        hoop(q,'Thread',contact+t*(.082+j*.0073),Z,.0214,.00191,SIL,25,4)
                else:bar(q,'Grease cap',contact,t,.122,.194,.029,RUBBER,14,.003)
    for i in range(50):
        z=-.0935-i*.01692
        plate(p,'Plate pack',(0,1.052,z),.786,1.316,.0149,.045,ZINC if i%8 else BRONZE,.0028)
        plate(p,'Gasket',(0,1.052,z-.00846),.773,1.312,.00204,.056,RUBBER,0.)
        for sign in (-1,1):
            for y in [.526,1.351,1.512,.775]:
                q.box('Formed flange',(sign*.395,y+.008*(i%2),z),(.012,.083,.011),IRON,.001)
    for y in (.365,1.757):
        p.box('Guide rail',(0,y,-.704),(.093,.074,1.527),IRON,.007)
        for dx in (-.051,.051):
            p.box('Guide angle',(dx,y,-.704),(.014,.11,1.554),ZINC,.003)
    p.box('Rear stand',(0,.988,-1.329),(.149,1.54,.121),BLUE,.006)
    p.box('Rear foot',(0,.257,-1.329),(1.05,.077,.153),IRON,.006)
    # Service ID in a recessed frame, letters cast in relief.
    plate(p,'Lower tablet',(0,1.051,.012),.743,.303,.022,.031,IRON,.004)
    plate(p,'Backing enamel',(0,1.051,.026),.701,.27,.011,.021,'HX Enamel',.003)
    for s in (-1,1):
        for k in (-1,1):
            bolt(q,(.305*s,1.051+k*.093,.0315),Z,.009,False,True)
    label(q,'Suiyuan works','南门供热站',(.0,1.132,.032),.123,CREAM,.00097)
    label(q,'Unit','HX  07',(.0,1.003,.032),.236,CREAM,.0011)
    for sign in (-1,1):
        q.box('Printed rule',(sign*.217,1.13,.032),(.115,.004,.001),CREAM)
    # Small manufacturer plate with rim and service data.
    plate(p,'Maker',(0,.756,.006),.209,.119,.012,.008,BRASS,.0017)
    plate(p,'Maker inset',(0,.756,.012),.198,.107,.0013,.006,IRON,.0004)
    label(q,'Serial','燧原  热力',(.0,.778,.0135),.0573,PAPER,.00037)
    label(q,'Serial','SY - 4916',(.0,.735,.0135),.0425,PAPER,.00037)
    for i in (-1,1):
        for j in (-1,1):
            bar(q,'Stud',(.086*i,.756+.037*j,.012),Z,.0,.0031,.0041,ZINC,10)
def plumbing(p,q):
    for sign in (-1,1):
        x=.854*sign
        mat=RED if sign<0 else BLUE
        for y in (.579,1.439):
            v=V((.221*sign,y,0))
            # Main line to exchanger, with welded long-radius bends.
            if y>1:
                path=[v,v+Z*.319,(x,y,.319),(x,3.817 if sign<0 else 4.196,.319)]
                path.append((x,3.817 if sign<0 else 4.196,1.194))
            else:path=[v,v+Z*.29,(x,y,.29),(x,y,-1.792)]
            tube(p,'Circulating line',path,.059,IRON,24,.141)
            flange(p,q,v+Z*.115,Z,.114,mat,8,True)
            center=V((sign*.488,y,.319 if y>1 else .29))
            hoop(p,'Weld',center,X,.058,.0039,BRONZE,30)
            for k in [0,1]:
                t=center+sign*X*(.045+.108*k)
                bar(q,'Circuit colour',t,X,-.016,.016,.061,mat,22)
                hoop(q,'Joint',t+X*.018,X,.0597,.00149,SIL,24,6)
            if y>1:
                # Pressure tapping from the top of the horizontal inlet.
                top=center+YUP*.321
                tube(p,'Pressure impulse',[center+YUP*.049,center+YUP*.127,center+YUP*.127+Z*.047,center+YUP*.19+Z*.047],.01,BRONZE,12,.023)
                bar(q,'Adapter',center,YUP,.055,.095,.023,BRASS,6)
                gauge(p,q,top+Z*.095,.668 if sign<0 else .396,sign<0)
            else:flange(p,q,(x,y,-.218),Z,.104,mat,8,False)
        # Upper and lower legs are distinct circuits, no false pipe joints.
        bearing(p,q,x,1.869,.319,.058)
        bar(p,'Insulated vertical',(x,0,.319),YUP,2.153,3.484,.087,'Steel',24,.005)
        for y in (2.176,2.971,3.451):
            bar(p,'Insulation clips',(x,y,.319),YUP,-.021,.021,.091,ZINC,24)
            p.box('Clasp',(x,y,.41),(.067,.03,.021),BRONZE,.003)
        p.box('Bracket',(x,2.39,-.677),(.082,.067,1.801),IRON,.003)
        p.box('Tie',(x,2.385,-1.549),(.19,.271,.071),IRON,.009)
        for y in (2.303,2.464):bolt(q,(x,y,-1.51),Z,.016)
        p.frame('Hanger',(x,1.946,-1.548),(x,2.358,-.153),.059,.043,IRON,.003)
        p.box('Drip leg',(x,.58,-1.635),(.281,.173,.255),'Cast',.008)
        # Contoured backing plate at the wall penetration.
        bar(p,'Through wall',(x,.579,-1.366),Z,-.34,-.18,.127,IRON,28,.007)
    for x in (-1.024,1.024):
        p.box('Saddle',(x,.338,-.43),(.054,.676,.042),IRON,.003)
        p.box('Plate foot',(x,.027,-.43),(.146,.054,.199),OXIDE,.008)
        p.box('Angle',(x*.92,.503,-.43),(.21,.038,.072),IRON,.002)
        bar(p,'Band',(x*.834,.579,-.43),Z,-.021,.021,.077,OXIDE,16)
def safety(p,q):
    # Drip pan, grating, channel, crushed seals and wet grit.
    p.box('Trough',(0.,.034,.427),(1.387,.058,.451),'Seam',.005)
    p.box('Standing water',(0.,.07,.427),(1.331,.014,.389),'BlackGlass',.003)
    for i in range(33):
        x=(i-16)*.041
        p.box('Grating',(x,.095,.427),(.012,.029,.391),IRON,.0021)
    for side in (-1,1):
        p.box('Welded rim',(side*.68,.089,.427),(.027,.051,.428),ZINC,.003)
        p.box('Welded rim',(0,.089,.427+side*.211),(1.337,.051,.027),ZINC,.003)
    for j in range(8):
        x=R.uniform(-.68,.68);z=R.uniform(.691,.786)
        hoop(q,'Gaskets',(x,.007,z),YUP,R.uniform(.012,.022),.004,OXIDE if j%2 else IRON,16,5)
    for k in range(2):
        x=-1.144+k*2.283
        bar(p,'Guard',(x,0,.734),YUP,.006,.764,.048,IRON,24,.006)
        bar(p,'Guard base',(x,0,.734),YUP,.0,.059,.109,'Plinth',16,.003)
        for j in range(3):
            y=.331+j*.142
            bar(p,'Enamel bands',(x,0,.734),YUP,y,y+.067,.049,LABEL,24)
        bar(p,'Cap',(x,0,.734),YUP,.728,.774,.057,ZINC,24,.004)
    p.box('Drip cover',(0.,2.476,-.642),(1.874,.086,1.604),BLUE,.01)
    p.box('Cap rail',(0.,2.434,.156),(1.883,.124,.028),IRON,.004)
    for x in (-.67,.67):
        p.box('Lamp lug',(x,2.355,.09),(.132,.129,.096),IRON,.008)
    p.box('Work light',(0.,2.33,.126),(1.415,.109,.214),IRON,.021)
    p.box('Opal strip',(0.,2.27,.146),(1.347,.038,.164),'Filament',.014)
    for dx in (-.557,-.292,0.,.292,.557):
        p.path('Wire guard',[(dx,2.317,.235),(dx,2.239,.235),(dx,2.239,.045),(dx,2.31,.045)],.0043,ZINC,7)
    p.path('Armoured cord',[(-.712,2.329,.092),(-.769,2.308,.046),(-.851,2.292,-.017),(-.937,2.289,-.41),(-.937,2.279,-1.64)],.013,RUBBER,10)

def patina():
    """Separated paint, metal and oxide with directional damage and pits."""
    for key in (BLUE,IRON,RED,ZINC,BRONZE,BRASS,SIL,OXIDE,CREAM,LABEL,NYLON,RUBBER,PAPER,'HX Enamel'):
        mat=bpy.data.materials.get(key)
        if not mat or 'hx_curvature' in mat:continue
        mat['hx_curvature']=True
        n=mat.node_tree.nodes;wire=mat.node_tree.links.new
        b=n['Principled BSDF'];b.location=(1120,80)
        n['Material Output'].location=(1450,80)
        def node(kind,x,y,title):
            o=n.new('ShaderNode'+kind);o.location=x,y;o.label=title
            return o
        def assign(src,tgt):
            if isinstance(src,(int,float,tuple,list)):tgt.default_value=src
            else:wire(src,tgt)
        def mathop(op,a,v,x,y):
            m=node('Math',x,y,op);m.operation=op
            assign(a,m.inputs[0]);assign(v,m.inputs[1]);return m.outputs[0]
        def scale(src,a,v,c,d,x,y,title):
            m=node('MapRange',x,y,title)
            for i,k in enumerate((src,a,v,c,d)):assign(k,m.inputs[i])
            return m.outputs[0]
        def mix(a,v,ratio,x,y,title,blend='MIX'):
            m=node('MixRGB',x,y,title);m.blend_type=blend
            for i,k in enumerate([ratio,a,v]):assign(k,m.inputs[i])
            return m.outputs[0]
        co=node('TexCoord',-1680,1300,'Metric surface')
        def noise(size,y,detail=4.,port=None):
            m=node('TexNoise',-1201,y,'Wear frequency %.0f/m'%size)
            m.inputs['Scale'].default_value=size;m.inputs['Detail'].default_value=detail
            m.inputs['Roughness'].default_value=.698
            wire(co.outputs['Object'] if port is None else port,m.inputs['Vector'])
            return m.outputs[0]
        wash=node('VectorMath',-1446,1559,'Water streaks');wash.operation='MULTIPLY'
        wash.inputs[1].default_value=(4.022,4.624,.481);wire(co.outputs['Object'],wash.inputs[0])
        fleck=noise(116.,936,4.1);fade=noise(5.6,1524,6.5,wash.outputs[0]);small=noise(791.,-993,2.3)
        micro=noise(26.,1972,5.)
        edge=node('NewGeometry',-1471,798,'Pressure on bevels')
        curl=scale(edge.outputs['Pointiness'],.505,.638,.0,.088,-718,800,'Wear on edges')
        stain=mathop('ADD',mathop('MULTIPLY',fade,.241,-846,1453),mathop('MULTIPLY',micro,.223,-851,1682),-557,1432)
        matt=mathop('ADD',mathop('MULTIPLY',fleck,.536,-568,1107),stain,-247,1266)
        coat=key in (BLUE,RED,IRON)
        damage=mathop('ADD',matt,curl,-71,994)
        scratch=scale(damage,.611 if coat else .668,.673 if coat else .798,.0,.819 if coat else .64,142,984,'Islands of oxide')
        c=tuple(mat.diffuse_color)
        raw=b.inputs['Base Color']
        stain_colour=mix(c,raw.links[0].from_socket if raw.is_linked else c,.215 if coat else .138,78,539,'Paint colour')
        stain_colour=mix(stain_colour,(.159,.092,.053,1.),scale(fade,.461,.73,.0,.653,-148,1646,'Rain runs'),292,531,'Lime and rust','MULTIPLY')
        rust=mix((.051,.017,.007,1.),(.223,.102,.049,1.),micro,343,1107,'Undercoat')
        if key in (SIL,ZINC,BRASS):rust=(.072,.044,.028,1.)
        if key in (PAPER,NYLON,CREAM):rust=(.131,.094,.078,1.)
        if key==RUBBER:rust=(.015,.012,.009,1.)
        damaged=mix(stain_colour,rust,scratch,598,642,'Lost paint')
        assign(damaged,raw)
        gloss=CODES[key][2]
        rough=scale(matt,.313,.678,max(.127,gloss-.195),min(.92,gloss+.268),401,302,'Surface polish')
        assign(mathop('ADD',rough,mathop('MULTIPLY',scratch,.17,474,76),817,255),b.inputs['Roughness'])
        if coat:
            b.inputs['Coat Weight'].default_value=.17
            b.inputs['Coat Roughness'].default_value=.285
            assign(scale(scratch,.03,.99,.46 if key==IRON else .13,.041,611,-37,'Exposed oxide'),b.inputs['Metallic'])
        if key in (SIL,BRASS,ZINC):b.inputs['Anisotropic'].default_value=.31
        height=mathop('SUBTRACT',mathop('MULTIPLY',small,.147,75,-1016),mathop('MULTIPLY',scratch,.63,268,-707),516,-737)
        norm=node('Bump',810,-515,'Pits and coating relief')
        norm.inputs['Distance'].default_value=.00054 if coat else .000235
        norm.inputs['Strength'].default_value=.469
        assign(height,norm.inputs['Height'])
        if b.inputs['Normal'].is_linked:wire(b.inputs['Normal'].links[0].from_socket,norm.inputs['Normal'])
        wire(norm.outputs[0],b.inputs['Normal'])
        for part in n:
            if part.type=='NORMAL_MAP':part.inputs['Strength'].default_value=.293 if coat else .141
            if part.type=='BUMP' and part!=norm:part.inputs['Distance'].default_value=.000741

def crystal(objects):
    g=bpy.data.materials.get('GaugeGlass')
    if not g:return
    n=g.node_tree.nodes;wire=g.node_tree.links.new;b=n.get('Principled BSDF')
    b.inputs['Base Color'].default_value=(.978,.989,.996,1.)
    b.inputs['Transmission Weight'].default_value=1.
    b.inputs['IOR'].default_value=1.51
    lp=n.new('ShaderNodeLightPath');lp.location=(-144,473)
    tr=n.new('ShaderNodeBsdfTransparent');tr.location=(155,333)
    mix=n.new('ShaderNodeMixShader');mix.location=(419,321)
    wire(lp.outputs['Is Shadow Ray'],mix.inputs[0]);wire(b.outputs[0],mix.inputs[1])
    wire(tr.outputs[0],mix.inputs[2]);wire(mix.outputs[0],n['Material Output'].inputs[0])
    n['Material Output'].location=(679,316)
    for obj in objects:
        if obj.type=='MESH' and obj.data.materials[0]==g:
            m=obj.modifiers.new('Fitted glass 1.8mm','SOLIDIFY')
            m.thickness=.0018;m.offset=1

def frame(name='Skid'):
    g=coll(name)
    near=coll('Service lettering and fittings',g)
    body=coll('Operating assembly',g)
    p,q=Parts(body),Parts(near)
    for f in (skids,stack,plumbing,safety):
        p.prefix=f.__name__+' · ';q.prefix=f.__name__+' · '
        f(p,q)
    p.finish();q.finish()
    publish(body,'Block_Heating')
    publish(near,'Block_HeatingDetail')
    winter.solid_glass(g.all_objects)
    crystal(g.all_objects)
    winter.shade_materials()
    patina()
    return g
def fixture_lights(g=None,apply=lambda t:t,studio=False):
    for p,t,e,w,f in [
        ((0.,2.211,.153),'ffcf91',18.3,1.186,(0,.75,.24)),
        ((-1.631,2.803,1.552),'badaff',49.77,1.021,(.234,1.146,.069)),
        ((1.536,.873,1.22),'ffad68',18.081,.85,(.243,.61,.22)),
        ((.907,1.911,-.223),'5f9cef',25.1,.733,(.0,.944,-.711))]:
        lamp=light('Maintenance light' if p[0]==0. else 'Skylight',apply(p),t,e,w,apply(f),group=g)
        lamp.data.shape='RECTANGLE'
        lamp.data.size_y=.108 if p[0]==0 else w*.28
        lamp.visible_transmission=False
        lamp.visible_camera=False
    if studio:light('Soft north',(.254,3.2,5.08),'c7dcff',30.,2.612,(.0,1.33,.0))
def main():
    s=new_scene();frame()
    s.world.node_tree.nodes.get('Background').inputs[1].default_value=.17
    s.cycles.max_bounces=9;s.cycles.glossy_bounces=5;s.cycles.diffuse_bounces=5
    s.cycles.sample_clamp_indirect=8.
    s.cycles.use_adaptive_sampling=True;s.cycles.adaptive_threshold=.023
    s.cycles.samples=96;s.cycles.transparent_max_bounces=12
    # Standalone presentation set is excluded from both published meshes.
    bg=Parts(coll('Stand-alone wall and floor'))
    bg.box('Floor',(0,-.095,0),(26.,.19,19.),'Plinth',.016)
    bg.box('Rear pier',(0,2.123,-1.768),(26.,9.67,.19),'Brick',.006)
    for x in (-1.41,1.41):
        bg.box('Pilaster',(x,2.,-1.61),(.189,4.43,.203),'Cast',.012)
    bg.finish()
    winter.shade_materials()
    fixture_lights(studio=True)
    camera('36 · Detail',(-.891,1.883,1.405),(-.48,1.683,.391),20.94,1.118,7.2)
    camera('35 · Maker',(.491,1.317,1.776),(-.063,1.156,.092),30.7,1.774,7.1)
    hero=camera('34 · Heat exchange',(-1.76,1.239,3.876),(.024,1.182,.005),37.8,4.29,6.8)
    s.render.resolution_x=1920;s.render.resolution_y=1080
    s.render.image_settings.color_depth='16'
    s['site']='South works · 0.084 m behind datum · 112.302 m S'
    s.camera=hero
    save(LIBRARY/'Heating.blend')
    if 'review' in ARGS:
        bpy.ops.wm.open_mainfile(filepath=str(LIBRARY/'Heating.blend'),load_ui=False)
        for k in (34,36,35):
            s=bpy.context.scene
            s.camera=next(o for o in s.objects if o.type=='CAMERA' and o.name.startswith(str(k)+' '))
            preview('Service-%d'%k,1152,15)
if __name__=='__main__':main()
