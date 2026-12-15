"""Hand-shaped outer market canopies, shared steam mains, laced cords,
street lamps and taped repairs. Uses the same stall number/centre as the sim."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from geo import *
from math import sin,cos,pi,sqrt,exp
randomizer=random.Random(741463)

def canopy(group,sign,z,kind,mat):
    rng=random.Random(14510+kind*747)
    face=9.625 if sign==1 else 2.775
    p=Parts(coll('Bay '+str(kind+1),group),(face,0,z),(0,0,1),(0,1,0),(sign,0,0))
    phi=rng.uniform(-pi,pi)
    height=rng.uniform(2.612,2.707)
    throw=4.542
    width=5.534
    def hem(x):
        return height+.028*sin(3.87*x+phi)+.016*sin(11.9*x+phi)+.009*cos(29.72*x+phi)-.058*cos(.872*x+phi)
    def drape(x):
        return .035*sin(6.022*x+phi)+.012*sin(18.23*x-phi)+.023*sin(3.86*x+1.66)
    def top(x,t):
        bow=sin(pi*t)
        y=hem(x)+t*.89-bow*(.162+.069*sin(2.353*x+.319*t+phi))
        y+=.018*sin(19.*x+1.623*t+phi)*bow+.014*sin(31.*x+4.03*t)*sin(t*pi*4.)
        return (x,y,t*throw+.81*drape(x)*(1.-t))
    def hang(x,t):
        v=(.318 if kind==3 else .222)+.062*cos(3.13*x+phi)+.04*sin(x*5.81)+.022*sin(x*16.47-phi)+.014*sin(23.*x)
        y=hem(x)-t*v+.018*sin(6.31*x-phi)*t
        z=.81*drape(x)-.048*t-.068*sin(pi*t)+t*(.021*sin(x*11.51)+.019*sin(x*33.53))
        if kind==3:
            z+=.024*sin(4.21*x+7.63*t)*sin(pi*t)+.043*t*t*cos(2.996*x+phi)
        return (x+.011*sin(5.88*x-phi)*t,y,z)
    # One shared knot grid for the roof and its accumulation layer. Independent
    # grids let lower snow triangles slice through the underside at deep folds.
    U,W=144,32
    p.sheet('Waxed canopy',U,W,lambda u,v:top((u-.5)*width,v),mat,True)
    p.sheet('Hem flap',U,9,lambda u,v:hang((u-.5)*width,v),mat)
    p.path('Selvedge',[V(hang((j/U-.5)*width,1.))-SOUTH*.002 for j in range(U+1)],.009,mat,7)
    for s in (-1,1):
        p.path('Weatherproof tape',[V(top(width*.5*s,j/W)) for j in range(W+1)],.013,mat,7)
        p.path('Return fold',[V(hang(width*.5*s,j/9)) for j in range(10)],.009,'Harness',7)
    p.path('Pitched binding',[V(top((j/U-.5)*width,.0))-UP*.003 for j in range(U+1)],.013,mat,7)
    # Split and mended pairs of top-stitching across the hanging valance.
    for i in range(165):
        if rng.random()<.095:continue
        u=(i+.15)/165.-.5
        p.rod('Reinforcing thread',V(hang(width*u,.895))-SOUTH*.007,
              V(hang(width*(u+.0038),.895))-SOUTH*.007,.0019,'Linen',4)
    for i in range(39 if kind==3 else 14):
        x=rng.choice([-2.684,1.324,-.879,2.68])+rng.uniform(-.086,.081)
        lip=V(hang(x,1.))
        p.rod('Unravelling weft',lip,lip-UP*rng.uniform(.011,.058)+SOUTH*rng.uniform(-.027,.014),
            rng.uniform(.0009,.0026),rng.choice(['Linen','Felt',mat]),4,.00032)
    for k in range(5):
        x=(k/4-.5)*width
        p.path('Sewn join',[V(top(x,t/20))+UP*.008 for t in range(21)],.0067,'Harness',6)
        p.path('Tension seam',[V(hang(x,t/5))-SOUTH*.008 for t in range(6)],.005,'Harness',6)
        # Bowed tubes, pitched along the roof and anchored to the end plates.
        p.path('Awning rib',[V(top(x,t/W))-UP*.04 for t in range(W+1)],.031,'Steel',8)
        p.rod('Rafter hanger',(x,hem(x)-.049,.0),(x,2.431,1.26),.018,'Oxide',8)
    for offset in [.056,.964]:
        p.path('Edge binding',[V(hang((j/101.-.5)*width,offset))-SOUTH*.006 for j in range(102)],.0072,'Harness',6)
    for i in range(26):
        x=(i/25.-.5)*(width-.098)
        a=V(hang(x,.76))
        p.rod('Eyelet',a+SOUTH*.007,a-SOUTH*.014,.015,'Gold',8)
        if i%4==0:
            b=V(hang(x,.96))
            p.path('Lashing',[a-SOUTH*.014,b-SOUTH*.017,b-UP*.031,b-SOUTH*.011+EAST*.025,a+EAST*.034],.0042,'Timber',6)
    # The front edge has a compact ice roll, a bare stripe and a powder layer
    # against the wall. The crown falls back to a feathered 9 mm edge.
    def snow(u,v):
        x=(u-.5)*width
        crest=.761+.231*sin(4.39*x-phi)+.094*cos(11.08*x)+.129*sin(23.61*x+phi)+.067*cos(47.91*x+.79)
        crest=max(.19,crest)
        a,b,c=top(x,0)
        if v<.5:
            theta=pi*v*2
            curl=(.053+.033*sin(theta))*crest
            return (x,b+(-.046+.09*(1.-cos(theta)))*crest+.0081*sin(x*76.+v*6.),c-curl+.011*sin(38.7*x+v*9.))
        t=(v-.5)*2
        depth=.298+.105*cos(5.557*x+phi)+.069*sin(2.61*x)
        a,b,c=top(x,t*depth/throw)
        h=.039+(.119-.039)*(1.-t*t)*crest+.013*sin(t*pi)
        return (a,b+h,c-.053*crest*(1.-t)**4)
    p.sheet('Overhanging snow',U,14,snow,'Snow',True)
    def ridge(u,v):
        x=(u-.5)*width
        t=(8.+v*(W-8))/W
        a,b,c=top(x,t)
        drifts=.063+.023*sin(x*3.23-phi)+.014*sin(13.45*x+5.*v)
        f=.37+.63*sin(v*pi*.87)
        return (a,b+.012+f*drifts+.004*sin(43.15*x+17.63*v),c)
    p.sheet('Sheltered drift',U,W-8,ridge,'Snow',True)
    for near in (0.,1.):
        p.sheet('Drift edge',U,2,lambda u,t:V(ridge(u,near)).lerp(V(top((u-.5)*width,.25+.75*near))+UP*.003,t),'Snow',near==1.)
    for i in range(17):
        x=rng.uniform(-.478,.478)
        length=rng.uniform(.09,.338)
        for j in range(rng.randrange(1,5)):
            u=.5+x+j*.0041
            q=V(snow(u,.053))
            ln=length*rng.uniform(.36,1.31)
            r=rng.uniform(.009,.021)+ln*.017
            tip=q+V((.011*rng.random(),-ln,-.023*rng.random()))
            p.path('Frozen runoff',[q+UP*.044,q,q.lerp(tip,.3)-SOUTH*.006,tip],r,'Ice',7,.001)
    for s in [-1,1]:
        x=s*2.568
        p.path('Corner brace',[(x,2.013,1.282),(x,2.35,1.193),(x,2.623,.129)],.026,'Oxide',8)
        p.box('Wall plates',(x,3.376,4.369),(.216,.399,.114),'Steel',.007)
        p.path('Timber rafter',[V(top(x,q/W))-UP*.096 for q in range(W+1)],.046,'Timber',9)
        for k in range(4):
            q=V(top(x,.21+.226*k))
            p.rod('Fastener',q-UP*.023,q+UP*.021,.021,'Steel',7)
        p.path('Guy wire',[(x,2.671,.028),(x,3.194,1.739),(x,3.956,4.492)],.0072,'Steel',5)
        for j in range(2):
            x1=s*(1.2-.15*j)
            h=2.721+.146*j
            p.rod('Lamp stringer',V(top(x1,1.33/throw))-UP*.027,(x1,2.489,1.26),.013,'Seam')
    p.rod('Lamp rail',(-2.586,2.489,1.26),(2.586,2.489,1.26),.038,'Steel')
    p.path('Old cable',[(-2.477+4.954*k/32,2.473-.07*sin(pi*k/32)**2,1.18+.051*cos(13.74*k/32)) for k in range(33)],.009,'Harness',6)
    # Visible patches and old repairs underneath, pinned at the corners.
    for j in range(rng.randrange(2,5)):
        x0=rng.uniform(-2.14,1.77)
        t0=rng.uniform(.161,.579)
        size=rng.uniform(.376,.62)
        p.sheet('Darn',7,7,lambda u,v:V(top(x0+size*u,t0+.117*v))-UP*.014,rng.choice([mat,'Felt','Redcloth']))
    p.finish()

def laundry(group):
    p=Parts(coll('Wash lines',group))
    rng=random.Random(4194)
    for line in range(2):
        a,b=(V((11.418,4.578,96.939)),V((10.458,4.634,106.55))) if line==0 else (V((3.941,5.497,93.22)),V((11.441,5.91,94.51)))
        if line==1:continue
        axis=(b-a).normalized()
        cross=axis.cross(UP)
        def cord(t):return a.lerp(b,t)-UP*(.678*4.*t*(1.-t))
        p.path('Cord',[cord(k/40.) for k in range(41)],.009,'Harness',6)
        for n in (a,b):
            p.rod('Prop',n-UP*1.235,n+UP*.158,.024,'Timber')
            p.rod('Prop brace',n-UP*.506,n-UP*1.382+EAST*.463,.016,'Steel')
        for k in range(8):
            t=.071+k*.122+rng.uniform(-.017,.017)
            w=rng.uniform(.47,.871)
            h=rng.uniform(.56,.862)
            seed=rng.random()*TAU
            m=rng.choice(['Linen','Felt','Redcloth','Bluecloth','Bluecloth'])
            for direction in [-1.,1.]:
                q=cord(t+direction*w*.031)
                p.box('Clothes pin',q+UP*.019,(.051,.109,.029),'Timber',.003,(.119*direction,.0,.026))
            def fabric(u,v):
                x=(u-.5)*w
                cling=.021*sin(27.27*u+seed)+.035*sin(13.38*u+1.763*v+seed)
                wind=sin(pi*.5*v)*(.16+.075*cos(9.43*u+seed))+.011*sin(7.*u+seed)
                lower=v*h+.044*v*cos(u*13.+seed)+.035*sin(3.14*u)
                if k%4==1:lower*=.52+.48*min(1.,abs(7.5*(u-.5)))
                return cord(t+x/9.646)-UP*lower+cross*(wind+cling)
            p.sheet('Line-dried laundry',24,10,fabric,m)
            p.path('Sewn hem',[V(fabric(u/18.,1.)) for u in range(19)],.005,'Harness',5)
            if k%3==0:
                for s in [-1,1]:
                    sleeve=V(fabric(.0 if s<0 else 1.,.139))
                    p.path('Pinned sleeve',[sleeve,sleeve+axis*s*.139-UP*.136,sleeve+axis*s*.204-UP*.37],.107,m,8,.077)
    p.finish()

def steam(group):
    """Parallel supply and return with slip saddles on wall-mounted trusses."""
    import heating as H
    p=Parts(coll('Insulated supply and return',group))
    rng=random.Random(87131)
    x=1.11
    heights=(3.817,4.196)
    loops=(91.742,100.298,115.102)
    takeoff=(113.156,111.448)
    start,end=84.178,119.751
    # Full elbows at each slip bend. Service couplings are located on
    # straight sections, clear of both sets of bends and the expansion legs.
    clear=[(84.47,91.542),(93.182,100.098),(101.738,114.902),(116.542,119.43)]
    for j,h in enumerate(heights):
        path=[(-1.891,h,start),(x,h,start)]
        for z in loops:
            path.extend([(x,h,z),(x-.62,h,z),(x-.62,h,z+1.24),(x,h,z+1.24)])
        path.extend([(x,h,end),(-1.913,h,end)])
        H.tube(p,'Insulation',path,.119,'Steel' if j==0 else 'Seam',24,.216)
        for a,b in clear:
            sections=max(1,round((b-a)/1.423))
            step=(b-a)/sections
            for i in range(sections):
                lo=a+i*step
                mid=lo+.5*step
                if abs(mid-takeoff[j])<step*.5+.188:continue
                c=V((x,h,lo))
                m='Roof' if (i+j)%5==3 else 'Steel' if (i+j)%3 else 'Shutter'
                H.bar(p,'Aluminium wrapper',c,H.Z,.016,step-.016,.123,m,24)
                for t in [.039,step-.039]:
                    H.bar(p,'Steel band',c,H.Z,t-.011,t+.011,.131,'Seam',18)
                    p.box('Buckle',c+V((.134,-.028,t)),(.015,.042,.037),'Oxide',.003)
                p.box('Long seam',c+V((.11,-.056,step*.5)),(.012,.014,step-.034),'Steel',.003)
                if (i+j)%3==0:
                    H.bar(p,'Supply marking',c,H.Z,step*.31,step*.31+.065,.125,'Paint' if j==0 else 'Blue',24)
            # Broken snow lies on the upper main. The return is exposed to
            # the heat of the supply line and only has residual frost.
            if j:
                for k in range(int((b-a)*.94)):
                    u0=a+k*1.052+.016
                    u1=min(b,u0+rng.uniform(.267,.984))
                    if u1<u0:continue
                    phase=rng.uniform(.0,6.)
                    def ridge(u,v):
                        angle=pi*(.185+.63*u)
                        d=sin(pi*v)**.356
                        r=.118+(.038+.016*sin(16*v+phase)+.009*cos(39*v)+.005*sin(96*v+phase))*sin(pi*u)**.42*d
                        return (x+r*cos(angle),h+r*sin(angle),u0+(u1-u0)*v)
                    p.sheet('Windward ice',8,26,ridge,'Snow')
        for z in [89.061,96.918,104.226,109.077,117.53]:
            c=V((x,h,z+.376*j))
            H.bar(p,'Insulation splice',c,H.Z,-.096,.096,.147,'Oxide',24,.003)
            for sign in (-1,1):
                H.bar(p,'Coupling',c,H.Z,.075*sign-.014,.075*sign+.014,.168,'Seam',24)
                for k in range(8):
                    a=TAU*(k+.5)/8
                    v=c+V((.153*cos(a),.153*sin(a),.089*sign))
                    H.bolt(p,v,H.Z*sign,.0087)
        # An offset takeoff on each pipe meets a separate riser on HX-07.
        q=V((x,h,takeoff[j]))
        H.bar(p,'Weld collar',q,H.Z,-.144,.144,.139,'Blue' if j else 'Paint',24,.004)
        H.bar(p,'Reducing tee',q,H.X,-.234,-.092,.076,'Steel',18)
        H.flange(p,p,q-H.X*.242,H.X,.104,'Steel',8,False)
    plots=json.loads((SOURCE/'plots.json').read_text(encoding='utf8'))
    # Use actual jamb coordinates of this particular row instead of a guessed
    # wall plane. None of the hangers sit in the gap between two buildings.
    for k,z in enumerate((84.757,88.859,91.311,94.422,97.039,99.471,102.332,104.407,106.408,109.77,111.928,114.788,117.149,119.286)):
        item=next(t for t in plots if t[0]<0 and abs(t[2]-z)<t[3]*.5)
        a=item[1]-.036
        # Clear the rolled canvas edge and the workshop's light fittings.
        p.box('Wall end',(a,3.674,z),(.159,.852,.255),'Seam',.013)
        for dy in (-.314,.314):
            for dz in [-.084,.084]:
                H.bolt(p,(a+.0795,3.674+dy,z+dz),H.X,.018,True)
        reach=1.373-a
        for h in (3.564,3.653):
            p.box('Rolled beam',(a+reach*.5,h,z),(reach,.016,.142),'Steel',.003)
        p.box('Rolled web',(a+reach*.5,3.607,z),(reach,.081,.016),'Oxide')
        # Suspension stays carry the outer load above the fabric.
        p.frame('Tension stay',(a+.066,4.04,z),(x-.298,3.667,z),.038,.071,'Steel',.002)
        p.box('Rack foot',(x,3.683,z),(.279,.047,.082),'Seam',.004)
        p.box('Rack head',(x,4.374,z),(.456,.049,.107),'Steel',.004)
        for side in [-1,1]:
            p.box('Saddle rail',(x+side*.197,4.013,z),(.031,.751,.077),'Oxide',.004)
            H.bolt(p,(x+side*.197,4.399,z),UP,.016,True)
        for h in heights:
            H.bar(p,'Saddle clamp',(x,h,z),H.Z,-.033,.033,.138,'Seam',22)
            for side in [-1,1]:
                p.box('Split lug',(x+side*.155,h,z),(.052,.034,.048),'Steel',.002)
                H.bolt(p,(x+side*.155,h+.018,z),UP,.009)
    p.finish()

def shared_layout():
    # The same surveyed anchors are consumed by the interactive scene.
    return json.loads((ROOT/'game'/'services.json').read_text(encoding='utf8'))

def standards(group):
    import heating as H
    lines=shared_layout()
    def place(x,z,side,offset,y):
        return V((x+side*offset,y,z))
    for line in lines['feeders']:
        side=line['dir']
        x=line['x']
        pts=line['sites']
        for j,site in enumerate(pts):
            z,y,reach=site
            p=Parts(group,(x,0.,z),(side,0,0),(0,1,0),(0,0,1))
            # Do not scale the pole to shorten the lamp arm.
            top=5.617+.071*sin(.701*z)
            H.spun(p,'Column',(.0,.0,.0),UP,[(.0,.087),(.447,.083),(.506,.071),(top-.192,.051),(top,.048)],'Steel',16)
            H.spun(p,'Post shoe',(0,0,0),UP,[(.0,.157),(.062,.157),(.066,.143),(.094,.12),(.411,.107),(.49,.086)],'Oxide',16)
            for k in range(6):
                a=k*pi/3.
                H.bolt(p,(.131*cos(a),.062,.131*sin(a)),UP,.012,True)
            H.bar(p,'Terminal cap',(0.,top,0.),UP,-.031,.029,.061,'Seam',16,.007)
            p.box('Crossarm',(0.,top-.228,.0),(.923,.083,.102),'Timber',.005)
            for s in [-1,1]:
                q=V((.338*s,top-.1865,.0))
                H.bar(p,'Pin',q,UP,.0,.151,.015,'Steel',10)
                for m in range(3):
                    H.bar(p,'Ceramic insulator',q,UP,.028+.036*m,.048+.036*m,.042,'Coach',12,.003)
                p.frame('Crossarm brace',(.0,top-.49,0.),(s*.318,top-.258,0.),.021,.032,'Steel',.001)
            if reach>0.:
                for dh in (-.803,-.313):
                    H.bar(p,'Socket',(.0,y+dh,0.),UP,-.048,.048,.084,'Seam',14)
                    H.bolt(p,(.081,y+dh,.0),H.X,.014)
                path=[(.0,y-.831,0),(.132,y-.761,0),(.164,y-.417,0)]
                for k in range(1,17):
                    t=(k/17)*pi
                    path.append((.164+(reach-.164)*(.5-.5*cos(t)),y-.417+.497*sin(t),0))
                path.append((reach,y-.284,0.))
                p.path('Curved arm',path,.028,'Steel',14)
                p.frame('Pinned stay',(.09,y-.743,.0),(.172+(reach-.164)*.701,y+.04,.0),.027,.031,'Oxide',.002)
                p.path('Braided feed',[(.041,top-.108,.047),(.098,y-.262,.057),(.38*reach,y-.139,.03),
                                       (.7*reach,y-.117,.046),(reach,y-.274,.016)],.0076,'Harness',6)
                origin=V((reach,y,.0))
                H.bar(p,'Cord grip',origin,UP,-.326,-.229,.046,'Seam',12,.004)
                H.spun(p,'Bell shade',origin,UP,[(-.423,.263),(-.412,.264),(-.374,.19),(-.343,.144),(-.316,.113),(-.29,.081),(-.279,.051)],'Blue',32,False)
                H.hoop(p,'Rolled rim',origin-UP*.415,UP,.262,.009,'Steel',34,7)
                H.spun(p,'Milk glass',origin,UP,[(-.514,.042),(-.508,.088),(-.472,.153),(-.421,.191),(-.397,.153)],'Filament',32)
                for v in range(5):
                    a=TAU*v/5+.086
                    arm=V((cos(a),.0,sin(a)))
                    p.path('Wire cage',[origin+arm*r+UP*h for r,h in ((.236,-.412),(.192,-.483),(.112,-.523),(.041,-.535))],.0037,'Seam',6)
                H.bar(p,'Tip',origin,UP,-.544,-.515,.043,'Seam',12,.003)
                for k in range(2):
                    def cap(u,v):
                        a=u*pi*.8+1.08+k*pi
                        r=.064+.178*v
                        t=.018*sin(pi*u)*sin(pi*v)
                        return V((reach+r*cos(a),y-.276-v*.11+t,r*sin(a)))
                    p.sheet('Flurry',19,5,cap,'Snow',True)
            p.finish()
        p=Parts(group)
        for station,next_station in zip(pts,pts[1:]):
            za,zb=station[0],next_station[0]
            for e in (-1,1):
                a=place(x,za,side,e*.338,5.56+.071*sin(.701*za))
                b=place(x,zb,side,e*.338,5.56+.071*sin(.701*zb))
                sag=(zb-za)*(.032+.004*e)
                p.path('Sagging feed',[a.lerp(b,t)-UP*(sag*4*t*(1.-t)) for t in np.linspace(.0,1.,27)],.0108,'Harness',7)
        # Service drop is anchored in an insulator fixed to each end wall.
        for z in (pts[0][0],pts[-1][0]):
            h=5.56+.071*sin(.701*z)
            wall=((-1.63 if z<96 else -1.711) if side==1 else 13.985)
            for e in (-1,1):
                a=V((x+.338*e,h,z));b=V((wall,3.29,z+(1.481 if z<96 else -1.43)-.28*e))
                p.path('Feed to wall',[a.lerp(b,t)-UP*(.634*4.*t*(1.-t)) for t in np.linspace(.0,1.,21)],.012,'Harness',7)
                p.box('Feed box',b,(.272,.283,.219),'Steel',.009)
        p.finish()

def main():
    new_scene()
    group=coll('Market · wet canvas and utility runs')
    for i,(side,z,m) in enumerate([(1,86.5,'Redcloth'),(1,93.2,'Bluecloth'),(1,102.2,'Felt'),(1,112.,'Redcloth'),
        (-1,89.,'Felt'),(-1,96.,'Redcloth'),(-1,105.,'Bluecloth'),(-1,116.8,'Felt')]):
        canopy(group,side,z,i,m)
    laundry(group)
    steam(group)
    poles=coll('Swan-neck lamps',group)
    standards(poles)
    from winter import shade_materials
    from oilskin import coat_canvas
    shade_materials()
    coat_canvas()
    publish(group,'Market_Canopy')
    camera('Kiosk eaves',(7.542,1.568,116.89),(10.42,2.46,111.91),40.1,5.1)
    light('Winter sun',(17.,32.,107.),'dce8f8',1.73,1.,(0.,14.,55.),'SUN')
    light('Lantern',(10.48,2.28,113.46),'ffbb67',71,.11,kind='POINT')
    save(LIBRARY/'Market_Canvas.blend')
if __name__=='__main__':main()
