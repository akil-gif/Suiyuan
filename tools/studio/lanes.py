"""Four working façades after Lanes-Study.png.
The factory and canteen doorways are deliberately off axis. Keep export
origins in step with heritage.gd, including the swinging door's midpoint.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from boroughs import *
from winter import hewn,cord,bar,pins,lantern,hoop,bucket,table,accumulation,spall,relief
import winter as W
import refectory as hall
from signage import label
def fabric(p,w,low,high,z0,z1,mid,mat):
    def f(u,v):
        x=w*(u-.5)+mid
        # The cloth is fixed on each of four rafters. Gravity acts in the
        # three clear spans, including the free edge between the tie points.
        hollow=abs(sin(pi*u*3))**1.38
        bias=.61+.38*sin(5.08*u+.77)
        ripple=.027*sin(50.331*u+v*4.341)+.011*cos(133.1*u-8*v)+.004*sin(314*u+6*v)
        sag=(.048+.049*v+(.115+.039*bias)*sin(pi*v))*hollow
        height=high+(low-high)*v-sag+ripple*hollow*(.52+.78*v)
        return V((x+.014*sin(v*11.42+u*3.64)*hollow,height,z0+v*(z1-z0)+v*v*.026*sin(31*u)*hollow))
    p.sheet('Oilskin',192,45,f,mat,True)
    def tail(u,v):
        lift=.087+.016*sin(12.4*u)+.083*(sin(3*pi*u)**2)+.009*cos(121*u)
        return f(u,1)+V((.004*v,-v*lift,.023*v+.018*v*sin(46*u)+.007*v*sin(167*u)))
    p.sheet('Hem',192,7,tail,mat,True)
    p.path('Roped hem',[tail(i/192.,.967) for i in range(193)],.0067,mat,7)
    for s in (.113,.341,.529,.804):
        for offset in (-.0013,.0013):
            p.path('Bound seam',[f(s+offset,j/53)-UP*.0018 for j in range(54)],.0024,'Harness',5)
    for t in range(4):
        a=t/3
        p.path('Sewn ridge',[f(a,k/26) for k in range(27)],.018,'Harness',6)
        hewn(p,f(a,.0)-UP*.074,f(a,1.)-UP*.076,.087,.073,'Timber',12)
        q=f(a,1)
        p.rod('Eyelet',q,q+SOUTH*.041,.028,'Gold',10)
        if t in (0,3):
            ground=(q.x+.156*(t/1.5-1),.01,q.z+.11)
            hewn(p,ground,q,.078,.081,'Boards',10)
            for n in range(6):hoop(p,q.x,q.y-.085-n*.022,q.z,.064,.009,'Harness',False,9)
    for j in range(34):
        # Attach a nonrectangular skirt directly to the triangulated support
        # mesh. Match its linear interpolation, including at the free edge.
        a0=R.uniform(.042,.958)
        b0=R.uniform(.079,.911)
        sx=min(a0,.996-a0,R.uniform(.009,.063))
        sz=min(b0,.992-b0,R.uniform(.047,.156))
        layer=R.uniform(.026,.083)
        def patch(u,v):
            angle=u*math.tau
            radius=(.867+.071*sin(3.*angle+j)+.058*sin(7.*angle))*v
            a=a0+sx*cos(angle)*radius
            b=b0+sz*sin(angle)*radius
            i=int(a*192);k=int(b*45)
            da=a*192-i;db=b*45-k
            corner=f(i/192.,k/45.)*(1.-max(da,db))+f((i+1)/192.,(k+1)/45.)*min(da,db)
            corner+=f((i+int(da>=db))/192.,(k+int(da<db))/45.)*abs(da-db)
            return corner+UP*(layer*(1.-v*v)**.64*(1.+.101*sin(angle*6.)*v))
        vertices=[patch(0.,0.)]+[patch(j/30.,v/8.) for v in range(1,9) for j in range(30)]
        faces=[(0,1+(i+1)%30,1+i) for i in range(30)]
        for k in range(7):
            for i in range(30):
                a=1+k*30+i;b=1+k*30+(i+1)%30
                faces.append((a,b,b+30,a+30))
        p.add('Wet snow',vertices,faces,'Snow',smooth=True)
    for j in range(56):
        t=R.random()
        if sin(t*34.)<-.21:continue
        q=tail(t,1)
        p.rod('Runoff',q,q+V((R.uniform(-.009,.01),-R.uniform(.069,.416),.008)),.017,'Ice',6,.002)
def chimney(p,x,y,z,h,d=.683):
    bar(p,x,y+h*.5,z,d,h,d,'Brick',.019)
    for off,size in [(.07,.097),(.258,.034),(.327,.061)]:
        bar(p,x,y+h-off,z,d+size*2,.082,d+size*2,'RustBrick',.013)
    bar(p,x,y+h+.028,z,d+.17,.106,d+.17,'Snow',.032)
    bar(p,x,y+h+.091,z,d*.614,.041,d*.614,'Shadow')
def bricks(p,x0,x1,y0,y1,z,seed,pitch=.104):
    # Broken external wythe with a 9 mm recessed mortar joint.
    rng=random.Random(seed)
    n=max(1,round((y1-y0)/pitch));dy=(y1-y0)/n;dx=dy*2.733
    for j in range(n):
        y=y0+(j+.5)*dy
        a=x0
        while a<x1-.021:
            b=min(a+dx*((.503 if j%2 and a==x0 else 1.)+rng.uniform(-.086,.065)),x1)
            if b-a>.029:
                height=dy-rng.uniform(.007,.014)
                thick=rng.uniform(.032,.061)
                surface=['RustBrick','RustBrick','RustBrick','Mortar','Brick'][rng.randrange(5)]
                x=(b+a)*.5
                pts=[]
                for side in [-1,1]:
                    for xsign,ysign in [(-1,-1),(1,-1),(1,1),(-1,1)]:
                        pos=x+xsign*((b-a)*.5-.005)+rng.uniform(-.003,.003)
                        lift=y+ysign*height*.5+rng.uniform(-.003,.003)
                        zz=z+side*thick*.5+relief('brick_wall_07',pos*.41,lift*.41)*.011
                        pts.append((pos,lift,zz))
                p.add('Pointed brick',pts,[(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(3,2,1,0)],surface,.0038)
            a=b
def base(p,l,r,key,entry,height,wall,holes,upper=0):
    # First-storey returns are shared with physical breakable panels.
    if key!='Canteen':bar(p,0,.012,-4.401,12.263,.044,8.653,'Plinth' if key in ['Fish','Pump'] else 'Boards')
    bar(p,entry,2.655,-.156,1.68,.661,.346,wall)
    bar(p,entry,2.33,.073,1.789,.101,.137,'Timber')
    for s,q,a,b in [(-1,l,-6.2,entry-.83),(1,r,entry+.83,6.2)]:
        def strip(x0,x1,y0,y1):
            if x1-x0<.011 or y1-y0<.007:return
            bar(q,(x0+x1)/2,(y0+y1)/2,-.168,x1-x0,y1-y0,.333,wall,.006)
            if y0<.01:
                h=min(.427,y1-y0)
                bar(q,(x0+x1)/2,h*.5,.028,x1-x0,h,.148,'Plinth',.011)
        last=a
        for x,y,w,h,cols,rows,frame,glass in holes:
            if x<a or x>b:continue
            strip(last,x-w*.5,.0,2.978)
            strip(x-w*.5,x+w*.5,.0,y-h*.5)
            strip(x-w*.5,x+w*.5,y+h*.5,2.978)
            grid(q,x,y,.076,w,h,cols,rows,frame,glass,open_view=True)
            last=x+w*.5
        strip(last,b,.0,2.978)
        hewn(q,(entry+s*.859,.001,.067),(entry+s*.859,2.978,.064),.149,.241,'Timber',17)
        hewn(q,(s*6.052,.017,.047),(s*6.052,height if upper==0 else 2.98,.041),.223,.246,'Timber',18)
    if height>2.98:
        for z in [-.162,-8.644]:bar(p,0,(height+2.976)*.5,z,12.411,height-2.976,.329,wall)
        for s in [-1,1]:
            bar(p,s*6.039,(height+2.971)*.5,-4.4,.329,height-2.971,8.8,wall)
            if upper:
                for j in range(3):
                    z=-1.483-2.901*j
                    bar(p,s*6.229,4.616,z,.086,1.626,1.577,'Warm' if j==1 else 'Cool')
                    for t in range(4):bar(p,6.289*s,4.616,z+(t-1.5)*.526,.053,1.728,.041,'Timber')
                    for t in range(3):bar(p,6.291*s,4.62+(t-1)*.807,z,.073,.064,1.692,'Boards')
    for j in range(5):
        z=-.821-1.823*j
        hewn(p,(-6.105,2.76,z),(6.12,2.775,z),.164,.154,'Timber',18,.0079)
        for s in (-1,1):hewn(p,(5.818*s,.017,z),(5.818*s,2.745,z),.187,.177,'Timber',9)
        if j%2 and key!='Canteen':lantern(p,.0,2.231,z,2.724)
    if upper:bar(p,.0,2.975,-4.4,12.291,.176,8.832,'Boards')
    for j in [-1,1]:
        for z in [-1.263,-7.374]:
            linepipe(p,[(j*6.377,.167,z+.161),(j*6.383,.423,z),(j*6.383,height-.192,z),(j*6.442,height,z)],.089,'Steel')
def ridge(p,w,d,top,rise,hip=.0,seed=4):
    # Long eave parallel to the street. Planks run downhill on each slope.
    back=-d-.68;front=.824;mid=(back+front)*.5
    span=(front-back)*.5
    for side in [-1,1]:
        def plane(u,v):
            x=(u-.5)*(w+1.21-hip*v*2)
            return V((x,top+v*rise,mid+side*span*(1.-v)))
        p.sheet('Pitch',32,6,plane,'Roof',side<0,False)
        def frost(u,v):
            a,b,c=plane(u,v)
            h=relief('snow_03',a*.482,c*.446)
            return a,b+.156+.059*sin(2.062*a+c*.636)+.146*h+.031*cos(11.76*a+6.981*c),c+.052*cos(6*a)*(1.-v)
        p.sheet('Snowpack',131,42,frost,'Snow',side<0)
        p.sheet('Snow fringe',131,3,lambda u,v:V(frost(u,.0)).lerp(plane(u,.0)-UP*.044,v),'Snow',side>0)
        hewn(p,plane(.0,.0)-UP*.036,plane(1.,.0)-UP*.064,.164,.168,'Boards',29,.009)
        for j in range(27):
            q=plane((j+.52)/27,.0)
            end=plane((j+.52)/27,1.)
            p.frame('Rafter',q-UP*.071,end-UP*.071,.126,.103,'Timber')
            for i in range(4):
                v=q+EAST*R.uniform(-.222,.219)
                if R.random()<.381:continue
                p.rod('Eave ice',v+SOUTH*.063,v+V((.014,-R.uniform(.097,.487),.072)),R.uniform(.011,.033),'Ice',6,.0017)
    for s in (-1,1):
        x=s*w*.5
        p.add('Gable',[(x,top-.023,0),(x,top-.023,-d),(x-s*hip,top+rise,mid)],[(0,1,2)],'Brick')
        if hip:
            a=V((s*(w+1.21)*.5,top,front));b=V((a.x,top,back));c=V((a.x-s*hip,top+rise,mid))
            p.add('Hipped roof',[a+UP*.151,b+UP*.151,c+UP*.178],[(0,1,2)],'Snow')
    hewn(p,(-w*.5+hip-.61,top+rise+.091,mid),(w*.5-hip+.61,top+rise+.091,mid),.221,.244,'Roof',32)
def steamer(p,x,y,z,r,count):
    for j in range(count):
        a=V((x+R.uniform(-.013,.013),y+j*.128,z+R.uniform(-.013,.013)))
        p.rod('Bamboo splints',a,a+UP*.124,r,'Cut',29)
        for k in [.013,.105]:hoop(p,a.x,a.y+k,a.z,r+.001,.008,'Timber',False,29)
        for i in range(7):
            th=(i*.897+j*2.661)
            v=a+V((cos(th)*r,.007,sin(th)*r))
            p.rod('Bamboo pin',v,v+UP*.108,.006,'Gold',6)
    lid=a+UP*.127
    for j in range(15):
        delta=r*(j-7)/7.4
        length=sqrt(r*r-delta*delta)
        bar(p,lid.x,lid.y+.004,lid.z+delta,2.*length,.012,r*.128,'Cut')
    p.path('Lift',[lid+V((-.054,.01,0)),lid+V((-.042,.054,0)),lid+V((.032,.052,0)),lid+V((.05,.01,0))],.011,'Timber',7)
def canteen(p,l,r):
    base(p,l,r,'Canteen',-4.396,3.371,'Brick',[(-.433,1.609,3.314,1.851,6,3,'Timber','ClearPane'),(3.457,1.603,3.747,1.857,6,3,'Timber','ClearPane')])
    ridge(p,12.4,8.8,3.383,1.18)
    for x in [-5.381,4.299]:chimney(p,x,3.482,-3.133,1.942,.611)
    for a,b in [(-6.13,-5.28),(-3.49,-2.146),(-2.046,5.634)]:
        bricks(l if b<-5. else r,a,b,.437,.653 if a>-2.11 else 2.947,.009,round(a*573))
    spall(r,5.384,5.926,.412,2.889,-.01,72,.587,'Lime')
    for i in range(6):
        x=-3.012+i*.135
        hewn(r,(x,.846,.217),(x,2.676,.217),.137,.062,'Cut',13,.0031)
    pins(r,-2.668,1.777,.251,.621,1.638,.021)
    for x in [-2.941,-2.394]:
        bar(r,x,2.847,.094,.053,.051,.427,'Steel',.005)
        p.rod('Chain',(x,2.59,.216),(x,2.848,.216),.013,'Seam')
    fabric(p,7.997,2.665,3.322,-.069,2.645,1.815,'Redcloth')
    for x in [-1.719,3.911]:lantern(p,x,2.18,2.23,2.713)
    table(p,-.301,.027,1.231,2.542,.681,.771,'Timber')
    for zz in [.567,1.893]:table(p,-.33,.024,zz,2.416,.37,.451,'Boards')
    table(p,3.587,.023,1.933,3.266,.922,.94,'Cut')
    for j in range(17):
        x=2.061+j*.191
        hewn(p,(x,.023,2.368),(x,.923,2.368),.186,.049,'Roof',5)
    for yy in [.122,.84]:
        bar(p,3.587,yy,2.412,3.273,.055,.047,'Steel',.003)
        pins(p,3.587,yy,2.432,3.172,.02)
    for x,z,rr,n in [(4.57,1.982,.286,5),(3.95,2.049,.23,3),(2.421,1.859,.242,2)]:steamer(p,x,.966,z,rr,n)
    p.rod('Broth pot',(3.164,.973,1.939),(3.164,1.346,1.939),.311,'Silver',32,.342)
    hoop(p,3.164,1.353,1.939,.341,.016,'Steel',False,36)
    p.rod('Tea',(3.164,1.346,1.939),(3.164,1.349,1.939),.322,'Oxide',32)
    for side in [-1,1]:
        p.rod('Lug',(3.164+side*.312,1.268,1.94),(3.164+side*.457,1.268,1.94),.036,'Seam',8)
    for x in [-3.226,-2.698,5.511]:bucket(p,x,.014,1.084,.21,.461,tilt=R.random()*1.33)
    for x in [-.562,2.961]:
        for z in [-1.647,-4.88]:
            table(p,x,.039,z,2.42,.846,.737,'TableOak')
            for zz in [-.818,.803]:table(p,x,.044,z+zz,2.241,.382,.427,'SnowFir')
    for s in [-1,1]:
        accumulation(p,5.725*s,1.818,2.801,1.351,.259,66+4*s,wind=-.13)
    accumulation(p,2.942,3.576,3.853,.711,.086,641,wind=.095)
    accumulation(p,-4.414,5.476,4.133,1.043,.197,843,wind=.023)
    W.bicycle(p,-6.456,.02,2.621,1)
    cord(p,(-5.796,3.013,.23),(5.894,3.237,.325),.339,.016,'Rubber')
def fish_body(p,x,y,z,length,salt):
    # Silvery winter catch suspended by the tail on a string.
    dye='Silver' if salt%3 else 'Ice'
    def cross(t):
        return V((x+.052*sin(t*3.41+salt),y-length*t,z+.027*cos(t*4+salt)))
    rings=[(0.,.011),(.147,.029),(.563,.079),(.811,.074),(.958,.042),(1.,.008)]
    for (a,r0),(b,r1) in zip(rings,rings[1:]):p.rod('Fish',cross(a),cross(b),r0,dye,9,r1)
    q=cross(.154)
    p.add('Fins',[q,cross(0.)+V((-.082,.049,0)),cross(.025),cross(0.)+V((.067,.039,0))],[(0,1,2),(0,2,3)],'Blue')
    p.rod('Eyes',cross(.874)+SOUTH*.051,cross(.874)+SOUTH*.066,.013,'Shadow',6)
def fish(p,l,r):
    base(p,l,r,'Fish',-4.396,3.694,'Shutter',[(-.332,1.52,3.063,2.297,5,3,'Steel','ClearPane'),(3.53,1.523,3.35,2.31,5,3,'Steel','ClearPane')])
    pitched(p,6.2,8.8,3.729,2.716,'Blue')
    for i in range(36):
        x=(i-17.5)*.339
        h=2.46-abs(x)*.39
        bar(p,x,3.674+h*.5,.043,.324,h,.084,'Blue' if i%4 else 'Shutter')
        bar(p,x-.147,3.69+h*.5,.098,.041,h,.036,'Steel')
    escutcheon(p,.021,4.64,.18,2.397,1.1)
    bar(p,1.36,3.019,1.369,9.724,.142,3.742,'Roof',.014,(.159,0,0))
    for x in [-3.14,.215,5.836]:
        hewn(p,(x,.024,2.959),(x,2.721,2.976),.173,.161,'Boards',12)
        for s in [-1,1]:hewn(p,(x,2.104,2.967),(x+s*.671,2.659,2.974),.089,.113,'Boards',3)
    hewn(p,(-3.425,2.621,3.049),(6.179,2.677,3.044),.153,.147,'Boards',22)
    W.ragged_roof(p,1.331,2.789,3.045,9.681,.382,.14)
    for x in [-4.397,-.562,4.841]:lantern(p,x,2.352,1.151,3.32)
    def net(u,v):
        return (-2.997+4.426*u,2.694-.617*abs(sin(u*2*pi))-v*(.301+.232*abs(sin(u*2*pi))),2.796+.148*cos(17*u)+.14*v**2)
    for j in range(34):p.path('Mesh',[net(j/33,k/5) for k in range(6)],.007,'Linen',4)
    for j in range(8):p.path('Mesh',[net(k/56,j/7) for k in range(57)],.008,'Harness',4)
    for side in [-1,1]:
        mid=-1.466 if side<0 else 3.897
        hewn(p,(mid-1.373,2.146,1.772),(mid+1.372,2.175,1.773),.042,.046,'Boards',8)
        for j in range(9):
            x=mid+(j-4)*.281
            y=2.037+R.random()*.041
            p.rod('Bind',(x,2.176,1.774),(x,y-.035,1.774),.008,'Harness',5)
            fish_body(p,x,y,1.774,R.uniform(.426,.79),j)
        for j in range(2):
            x=mid+(j-.5)*1.246
            trough(p,x,.012,2.117,1.187,.959,.737)
            for k in range(7):
                W.cob(p,x+R.uniform(-.486,.431),.539,2.153+R.uniform(-.263,.252),.198,.24,.221,'Ice' if k%2 else 'Snow',.1,n=7)
    for j in range(7):hoop(p,-2.591,1.141,.227+.036*j,.411+.039*sin(j),.024,'Blue',True,22)
    table(p,3.126,.047,-3.267,3.239,1.237,.991,'Boards')
    for i in range(3):trough(p,3.114+(i-1)*1.024,1.04,-3.282,.968,.677,.431)
    for j in range(4):bucket(p,-1.943+j*.617,.047,-3.661,.261,.519,'Steel')
    for x in [-5.944,4.991]:accumulation(p,x,3.141,2.791,.923,.206,round(x*376))
    accumulation(p,-1.392,2.88,3.631,.711,.094,43)
def pump(p,l,r):
    base(p,l,r,'Pump',4.071,4.698,'Cast',[(-1.441,1.766,5.331,2.068,10,4,'Steel','ClearPane')])
    bar(p,0,4.692,-4.4,12.952,.219,9.329,'Slab',.037)
    bar(p,0,4.854,-4.4,12.83,.147,9.261,'Snow',.038)
    W.ragged_roof(p,0,4.797,.297,12.989,.536,.171)
    rail(p,-6.097,6.061,4.935,.187,.997,'Steel')
    for i in range(7):
        bar(p,-5.987+i*1.893,4.148,.096,.178,1.169,.23,'Slab',.01)
    bricks(l,-5.851,-4.217,.422,2.674,.009,18)
    bricks(l,-4.217,2.471,.422,.731,.009,19)
    spall(l,1.341,3.116,.596,2.739,.0,372,.59,'Lime')
    escutcheon(p,-1.08,3.593,.227,2.322,.927)
    for i in [-1,1]:bar(p,-4.893+.246*i,3.241,.326,.043,6.41,.047,'Steel')
    for i in range(22):
        y=.211+.284*i
        bar(p,-4.893,y,.312,.535,.044,.071,'Steel')
        if i%3==0 and i>3:
            p.path('Hoops',[(-4.891+.427*cos(t*pi/18),y,.184+.61*sin(t*pi/18)) for t in range(19)],.026,'Steel',7)
    # Masonry chimney with battered courses and iron bands.
    x,z=3.476,-3.487
    for i in range(41):
        y=4.904+.209*i
        rad=1.167-.00893*i
        p.rod('Stack',(x,y,z),(x,y+.207,z),rad,'Brick',32,rad-.007)
        if i%6==0:p.rod('Bands',(x,y,z),(x,y+.088,z),rad+.039,'Seam',32)
    p.rod('Flue',(x,13.44,z),(x,13.622,z),.942,'RustBrick',32)
    for s in [-1,1]:p.rod('Service rungs',(x+1.168,5.012,z+.204*s),(x+.852,13.713,z+.204*s),.021,'Steel',8)
    for i in range(28):
        y=5.286+i*.3
        bar(p,x+1.153-.011*i,y,z,.037,.038,.419,'Seam')
    linepipe(p,[(-5.287,.03,2.494),(-5.287,.706,2.494),(-5.219,.872,2.494),(-5.056,.998,2.494),(-4.877,1.017,2.494),(1.456,1.017,2.494),(1.68,1.116,2.494),(1.802,1.293,2.494),(1.801,1.588,2.494),(1.801,1.774,2.354),(1.801,1.811,2.101),(1.801,1.811,-.571)],.269,'Oxide')
    for x in [-4.503,-1.632,1.014]:
        bar(p,x,.427,2.494,.382,.81,.543,'Cast',.016)
        p.rod('Casing',(x-.11,1.018,2.494),(x+.11,1.018,2.494),.328,'Seam',21)
        p.rod('Spindle',(x,1.319,2.494),(x,1.669,2.494),.061,'Steel',9)
        hoop(p,x,1.683,2.494,.201,.029,'Paint',False,12)
        for j in range(3):
            a=j*TAU/3
            p.rod('Spoke',(x,1.683,2.494),(x+.199*cos(a),1.683,2.494+.199*sin(a)),.017,'Paint',6)
    accumulation(p,-1.751,2.492,6.087,.394,.083,358,base=1.27)
    for i in range(2):
        x=-3.061+i*3.217
        linepipe(p,[(x,.144,-3.201),(x,1.931,-3.201),(x+.215,2.096,-3.201),(x+1.418,2.101,-3.201),(x+1.537,1.906,-3.201),(x+1.537,.355,-3.201)],.146,'Steel')
        p.rod('Pump',(x,.917,-3.327),(x,.917,-2.434),.594,'Blue',26)
        p.rod('Cover',(x,.917,-2.434),(x,.917,-2.32),.471,'Steel',22)
        bar(p,x,.223,-2.945,1.628,.441,1.412,'Slab',.02)
        for j in range(13):
            a=j*TAU/13
            v=V((x+.416*sin(a),.917+.416*cos(a),-2.328))
            p.rod('Lugs',v,v+SOUTH*.044,.036,'Gold',6)
    lantern(p,4.073,2.582,.577,3.012)
    bar(p,4.07,3.051,.452,2.815,.119,1.218,'Steel',.016)
    for x in [-4.41,1.118,5.719]:accumulation(p,x,1.514,2.2,1.44,.241,round(492*x),wind=.089)
    accumulation(p,-2.07,3.013,6.446,.83,.117,327)
def dorm(p,l,r):
    base(p,l,r,'Dorm',-4.396,6.061,'Mortar',[(.31,1.559,1.976,1.693,3,2,'Boards','ClearPane'),(3.62,1.675,2.103,1.648,3,2,'Boards','ClearPane')],upper=1)
    ridge(p,12.4,8.8,6.182,1.943,1.327)
    for x in [-4.783,-1.461,2.531,4.687]:chimney(p,x,6.527,-4.369,R.uniform(1.842,2.471),.561)
    for j in range(12):
        x=-3.543+.813*j
        hewn(p,(x,2.869,.029),(x,2.857,1.841),.142,.153,'Boards')
    for j in range(8):
        z=.112+j*.211
        hewn(p,(-3.817,2.991,z),(6.261,2.991,z),.107,.206,'Timber',26)
    rag_x=[-3.61,-.314,2.807,5.981]
    for x in rag_x:
        hewn(p,(x,.017,1.527),(x,6.165,1.521),.168,.168,'Timber',21)
        for h in [2.83,5.951]:
            for s in [-1,1]:hewn(p,(x,h-.617,1.531),(x+s*.672,h-.071,1.53),.087,.086,'Timber',4)
    rail(p,-.391,5.876,3.018,1.532,.942,'Timber')
    clothes(p,-.27,5.717,5.417,1.484)
    grid(p,.992,4.697,.045,1.616,1.678,3,2,'Timber','Warm')
    grid(p,4.367,4.754,.053,1.459,1.659,3,2,'Timber','Cool')
    bay(p,-2.105,3.187,.461,2.968,2.711,'Timber','Warm')
    W.ragged_roof(p,1.307,3.013,1.717,9.987,.343,.139)
    for i in [-1,1]:
        a=V((-4.394,3.419,.772))
        p.frame('Porch',a,a+V((i*1.327,-.751,0)),.161,1.964,'Timber',.01)
        p.frame('Snow',a+UP*.144,a+V((i*1.36,-.616,0)),.156,2.011,'Snow',.01)
        hewn(p,(-4.391+i*1.071,.022,1.427),(-4.391+i*1.071,2.821,1.427),.147,.171,'Timber')
    lantern(p,-4.397,2.429,1.077,3.213)
    W.firewood(p,-1.88,.016,.996,2.236,1.53)
    for x in [.94,1.479,4.87]:bucket(p,x,.035,1.02,.214,.512,'Steel',.471)
    W.bicycle(p,4.182,.03,1.929,-1)
    W.pile(p,2.076,.037,1.196,.913,2)
    table(p,3.683,.038,-2.993,2.17,.852,.757)
    table(p,3.634,.041,-3.916,1.939,.442,.426,'Timber',True)
    for j in range(2):
        x=-2.499+j*2.311
        bar(p,x,.332,-3.28,1.827,.583,1.286,'Boards',.029)
        bar(p,x,.632,-3.28,1.796,.149,1.266,'Linen',.057)
        bar(p,x-.612,.759,-3.28,.385,.186,.783,'Linen',.074)
        bar(p,x+.113,.756,-3.261,1.036,.156,1.341,'Redcloth' if j else 'Bluecloth',.064)
    for x in [-5.812,-1.277,4.194]:
        accumulation(p,x,1.816,2.469,1.179,.172,round(909*x))
    spall(r,-3.184,-.841,.459,2.87,.003,15,.44,'Lime')
    spall(r,1.502,2.487,.451,2.861,.003,116,.493,'Lime')
    bar(p,1.977,2.06,.118,.606,.582,.074,'Blue',.016)
    pins(p,1.977,2.06,.157,.527,.467)
def make():
    sc=new_scene()
    defs=[('Canteen',canteen,'Boards',-4.396),('Fish',fish,'Blue',-4.396),('Pump',pump,'Blue',4.071),('Dorm',dorm,'Boards',-4.396)]
    for i,(key,fn,dye,dx) in enumerate(defs):
        R.seed(8619+i*173)
        W.R.seed(7139+i*53)
        root=coll(key)
        layers=[Parts(coll(key+suffix,root)) for suffix in ['_Frame','_West','_East','_Door']]
        fn(*layers[:3])
        swing(layers[3],dye,key)
        shift=V(((i-1.5)*22.,0.,0.))
        for layer,name in zip(layers,['','_L','_R','_D']):
            layer.finish()
            deliver(layer.group,'Block_'+key+name,shift+(EAST*dx if name=='_D' else ZERO),[])
        proxy=Parts(coll('Returns · '+key,root),shift)
        for s in (-1,1):bar(proxy,s*6.022,1.481,-4.401,.341,2.96,8.8,'Brick')
        bar(proxy,0,1.481,-8.621,12.4,2.96,.34,'Brick')
        proxy.finish()
        camera('Reference · '+key,shift+V((-3.641,1.537,12.275)),shift+V((.0,2.491,.584)),39.54)
        print('LANE',key,flush=True)
    hall.weather()
    from oilskin import coat_canvas
    coat_canvas()
    sc.camera=bpy.data.objects['Reference · Canteen']
    save(LIBRARY/'Lanes.blend')
if __name__=='__main__':make()
