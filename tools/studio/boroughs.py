"""Built from Outworks-Study.png and Citadel-Study.png.
All dimensions below are metres, origin at street threshold; +Z faces out.
Plate pixels are never sampled. Split street frontage from shell so impact
simulation and the door hinge move the actual evaluated Blender geometry.
"""
from pathlib import Path
import sys,math,random
sys.path.insert(0,str(Path(__file__).parent))
from geo import *
import winter as W
from math import cos,sin,sqrt,pi,atan2
R=random.Random(46213)
def box(p,x,y,z,w,h,d,m='Steel',b=.0,a=0.,name='Trim'):
    p.box(name,(x,y,z),(w,h,d),m,b,(0,0,a) if a else None)
def posts(p,x,z,h,w=.18,m='Steel'):
    box(p,x,h*.5,z,w,h,w,m,.009,name='Upright')
    box(p,x,.24,z,w+.16,.48,w+.16,'Plinth',.023)
    for y in [.59,h-.422,h-.303,h-.096]:
        box(p,x,y,z,w+.106,.073,w+.106,'Seam',.009)
    for s in (-1,1):
        p.frame('Spandrel',(x,h-.95,z),(x+.794*s,h,z),w*.44,w*.65,m)
def escutcheon(p,x,y,z,w,h,dark=False):
    box(p,x,y,z,w+.147,h+.139,.147,'Seam',.021)
    box(p,x,y,z+.081,w,h,.054,'Blue' if dark else 'Lime',.013)
    for i in (-1,1):
        box(p,x,y+i*(h*.5-.067),z+.116,w-.094,.022,.009,'Oxide' if not dark else 'Coach')
        for j in (-1,1):
            p.rod('Screws',(x+i*(w*.5-.089),y+j*(h*.5-.128),z+.114),(x+i*(w*.5-.089),y+j*(h*.5-.128),z+.144),.024,'Steel',8)
    drift(p,x,y+h*.5+.09,z,w+.176,.23,.031)
def drift(p,x,y,z,w,d,t=.078,icicles=False,steps=None):
    steps=steps or min(42,max(6,int(w*4.4)))
    phase=R.uniform(-4.,4.)
    def fn(a,b):
        h=.412*sin(11.74*a+phase)+.21*cos(27.*a+3.66*b)+.166*sin(47*a-4*b)
        pad=1.-abs(2*b-1)**5
        return (x+(a-.5)*w,y+t*(.54+h*.453+pad*.44)-(.039+.201*t)*abs(2*b-1)**7,z+(b-.5)*d+.031*cos(a*31+phase))
    p.sheet('Blown snow',steps,4,fn,'Snow',True)
    for side in (0,1):
        p.sheet('Cornice',steps,1,lambda a,b:(fn(a,side)[0],fn(a,side)[1]-b*(.043+.46*t+.027*cos(45*a+phase)),fn(a,side)[2]+(side-.5)*b*.033),'Snow',side==1)
    if icicles:
        for j in range(int(w*3.81)):
            a=R.uniform(0.,1.)
            if sin(23.*a+phase)<-.343:continue
            q=V(fn(a,1))
            p.rod('Icicles',q,q+V((R.uniform(-.018,.018),-R.uniform(.11,.56),.013)),R.uniform(.012,.031),'Ice',6,.002)
def pane(p,x,y,z,w,h,surface='ClearPane'):
    p.sheet('Thin glass',1,1,lambda u,v:(x+w*(u-.5),y+h*(v-.5),z),surface)
def curtain(p,x,low,z,w,h,side,seed,tone):
    def fold(u,v):
        phase=seed+u*26.7+.422*v
        fall=1.-.262*sin(2.34*v)
        return (x+side*w*u*fall,low+h*(v-.018*(1-v)*cos(phase)),z+.047*cos(phase)-.043*sin(3.24*v))
    p.sheet('Curtain',22,6,fold,tone,side<0)
def room(p,x,y,z,w,h,mat,light,arch,over):
    # Separate back wall and display from the front face on upper storeys.
    # Deterministic fittings keep both sides of a building different.
    rand=random.Random(round(1337*x+346*y+117*z))
    box(p,x,y,z-.014,w+.113,h+.114,.092,'Shadow',.01,name='Reveal')
    box(p,x,y,z+.049,w,h,.027,light)
    if arch:
        p.sheet('Fanlight',32,1,lambda u,v:(x+w*(u-.5),y+.5*h+v*over*sqrt(max(0.,1.-(2*u-1)**2)),z+.05),light)
    for v in [-1.,1.]:
        box(p,x+v*(w*.5+.021),y,z+.149,.067,h+.14,.312,mat)
        box(p,x,y+v*(h*.5+.027),z+.148,w+.137,.076,.309,mat)
    if w>1.13 and h>1.1:
        for side in [-1,1]:
            if rand.random()>.22:
                curtain(p,x+side*(w*.5-.032),y-h*.461,z+.125,w*rand.uniform(.103,.339),h*.97,-side,rand.random()*9.,rand.choice(['Redcloth','Felt','Linen','Bluecloth']))
        if rand.random()>.19:
            for i in range(rand.randint(2,6)):
                a=x+w*rand.uniform(-.27,.27)
                v=V((a,y-h*.5+.012,z+.213))
                r=rand.uniform(.028,.071)
                t=v+UP*rand.uniform(.118,.302)
                p.rod('Jar',v,t,r,rand.choice(['Steel','Blue','Felt','Coach','Paint']),9)
                p.rod('Lid',t,t+UP*.034,r*1.072,'Gold',9)
def grid(p,x,y,z,w,h,n=4,rows=3,mat='Timber',light='Warm',over=.0,arch=False,open_view=False):
    if open_view:
        glass='MistPane' if light=='Steamglass' else 'ClearPane'
        # Full wall thickness includes the plaster return and inner casing.
        for j in (-1.,1.):
            box(p,x+j*w*.5,y,z*.5-.117,.097,h+.06,z+.411,mat,.005,name='Jamb')
            box(p,x,y+j*h*.5,z*.5-.121,w+.076,.089,z+.424,mat,.008,name='Lintel')
            box(p,x+j*w*.5,y,-.341,.134,h+.154,.087,mat,.009)
        if arch:
            p.sheet('Fanlight',24,1,lambda u,v:(x+w*(u-.5),y+.5*h+v*over*sqrt(max(0.,1.-(2*u-1)**2)),z+.079),glass)
    else:
        room(p,x,y,z,w,h,mat,light,arch,over)
        z+=.181
        glass='ClearPane'
    pane(p,x,y,z+.079,w,h,glass)
    for i in range(n+1):
        tx=(i/n-.5)*w
        rise=0 if not arch else sqrt(max(.0,1.-(2.*tx/w)**2))*over
        box(p,x+tx,y+rise*.5,z+.113,.062 if i in (0,n) else .035,h+.094+rise,.086,mat,.0,name='Mullions')
    for i in range(rows+1):
        box(p,x,y+(i/rows-.5)*h,z+.114,w+.067,.089 if i in [0,rows] else .047,.097,mat)
    if arch:
        p.path('Stilted arch',[(x+w*.5*cos(pi*j/26),y+h*.5+over*sin(pi*j/26),z+.137) for j in range(27)],.08,mat,10)
        p.path('Quoins',[(x+(w*.5+.152)*cos(pi*j/26),y+h*.5+(over+.133)*sin(pi*j/26),z+.097) for j in range(27)],.122,'Lime',9)
    for v in (-1,1):
        if v>0 and arch:continue
        box(p,x,y+v*(h*.5+.069),z+.106,w+.242,.129,.213,mat,.009)
    drift(p,x,y-h*.5+.004,z+.18,w+.199,.2,.038,False,7)
def lightcap(p,x,y,z,top):
    if top>y:p.rod('Cord',(x,top,z),(x,y,z),.019,'Rubber',6)
    p.rod('Pendant',(x,y+.18,z),(x,y-.016,z),.071,'Seam',12,.265)
    p.rod('Skirt',(x,y-.016,z),(x,y-.053,z),.266,'Steel',16)
    p.rod('Porcelain',(x,y-.057,z),(x,y-.067,z),.239,'Filament',16)
    p.rod('Bulb',(x,y-.058,z),(x,y-.179,z),.078,'Heat',16,.041)
def linepipe(p,points,r=.16,dye='Steel',wrap=True):
    pts=[V(v) for v in points]
    p.path('Supply line',pts,r,dye,16)
    if wrap:
        for start,end in zip(pts,pts[1:]):
            d=end-start
            if d.length<r*3:continue
            for i in range(1,2+int(d.length/1.574)):
                v=start+d*(i/(2+int(d.length/1.574)))
                t=d.normalized()*.038
                p.rod('Collar',v-t,v+t,r*1.153,'Seam',16)
def rail(p,x0,x1,y,z,h=.948,mat='Steel'):
    n=max(3,int(abs(x1-x0)/.186))
    for i in range(n+1):
        thick=.069 if i%7==0 or i==n else .026
        box(p,x0+(x1-x0)*i/n,y+h*.5,z,thick,h,thick,mat)
    for dy in [.142,h-.137,h]:
        box(p,(x0+x1)*.5,y+dy,z,abs(x1-x0)+.08,.054,.078,mat)
    drift(p,(x0+x1)*.5,y+h+.038,z,abs(x1-x0),.086,.035)
def trough(p,x,y,z,w=1.147,d=.69,h=.54):
    for s in [-1,1]:
        for t in [-1,1]:box(p,x+s*(w*.5-.063),y+h*.5,z+t*(d*.5-.063),.074,h,.074,'Timber')
        for j in range(4):
            h0=y+h*(j+.5)/4.
            box(p,x,h0,z+s*d*.5,w,h*.197,.042,'Boards',.003)
            box(p,x+s*w*.5,h0,z,.041,h*.2,d,'Timber',.003)
    box(p,x,y+.035,z,w,.061,d,'Timber')
def sacks(p,x,y,z,n=4):
    for i in range(n):
        xx=x+R.uniform(-.089,.058);zz=z+R.uniform(-.083,.079)
        p.loft('Sacks',[(xx,y+.284*i,zz,.827,.469,.081),
            (xx-.016,y+.284*i+.147,zz,1.031,.624,.177),
            (xx+.069,y+.284*i+.248,zz,.953,.574,.136),
            (xx-.029,y+.284*i+.307,zz,.649,.373,.16)],'Linen' if i%3!=1 else 'Felt',.028)
        p.rod('Binding',(xx-.33,y+.284*i+.126,zz+.302),(xx+.327,y+.284*i+.153,zz+.303),.013,'Harness')
    drift(p,xx,y+.284*n+.014,zz,.729,.446,.049)
def clothes(p,x0,x1,y,z,winter=False):
    def cord(t):return V((x0+t*(x1-x0),y-.304*sin(t*pi),z+.073*cos(t*pi)))
    p.path('Line',[cord(i/16) for i in range(17)],.011,'Harness',6)
    for i in range(6):
        width=.333+R.random()*.274
        height=.532+R.random()*.51
        mid=(i+1)/7
        c=cord(mid);phase=R.random()*6
        def fold(a,b):
            pleat=sin(14.61*a+2.19*b+phase)
            return c+V(((a-.5)*width*(1.+.21*b)-.069*b,-b*height+.048*sin(a*6.6)*b,.059*pleat+.075*b*b))
        fabric=['Linen','Redcloth','Felt','Bluecloth','Linen','Harness'][i]
        for rev in (True,False):p.sheet('Washing',10,5,fold,fabric,rev)
        for s in [-1,1]:box(p,c.x+s*.14,c.y,c.z,.026,.11,.025,'Timber')
def truss(p,width,y,z,cap,mat,depth=.13):
    def point(i,off=0.):
        a=pi*i/28.
        return V(((width-off)*cos(a),y+(cap-off)*sin(a),z))
    for off in [0.,.405]:
        p.path('Rib',[point(i,off) for i in range(29)],depth if not off else depth*.71,mat,9)
    for i in range(28):
        p.frame('Lacing',point(i),point(i+1,.405),.057,.094,mat)
        if i%2==0:
            p.frame('Stanchion',point(i),point(i,.405),.069,.121,mat)
            q=point(i,.13)
            p.rod('Rivet',q+V((0,0,-.082)),q+V((0,0,.108)),.044,'Silver',8)
def cover(p,width,y,z0,z1,h,mat='Roof',glass=False):
    mid=(z0+z1)*.5
    def arch(u,v):
        a=u*pi
        r=.028*sin(98*a) if not glass else 0.
        return V(((width+r)*cos(a),y+(h+r)*sin(a),z0+(z1-z0)*v))
    for rev in ([True] if glass else [False,True]):p.sheet('Barrel roof',196 if not glass else 52,3,arch,mat,rev)
    def frost(u,v):return arch(u,v)+V((0,.11+.044*sin(24*u+5*v)+.025*sin(37*v-5*u),.0))
    if not glass:
        p.sheet('Snow arc',60,9,frost,'Snow')
    for i in range(19):
        q=arch(i/18,.5)
        box(p,q.x,q.y,mid,.092,.097,z1-z0+.12,'Seam')
    for s in [-1,1]:
        box(p,width*s,y-.111,mid,.189,.209,z1-z0+.273,'Steel')
        drift(p,width*s,y,mid,.225,z1-z0+.274,.131)
    for j in range(6 if glass else 4):
        coordz=z0+(z1-z0)*j/(5 if glass else 3)
        truss(p,width,y,coordz,h,'Blue' if glass else 'Oxide',.084 if glass else .127)
        if glass:
            p.path('Snow',[V((0,.123,.0))+arch(i/42,j/5) for i in range(43)],.056,'Snow',7)
    if not glass:
        p.path('Arch snow',[frost(i/47,1.) for i in range(48)],.117,'Snow',8)
        for j in range(34):
            v=arch(R.uniform(.0,1.),1.)+V((0,0,.069))
            p.rod('Drips',v,v+V((.006,-R.uniform(.113,.611),.024)),.023,'Ice',5,.002)
def front(p,sign,half,finish,holes,door=.83):
    def wall(a,b,low,high):
        if b-a<.004 or high-low<.004:return
        box(p,sign*(a+b)*.5,(high+low)*.5,-.159,b-a,high-low,.312,finish,.008,name='Street infill')
        if low==0.:
            h=min(.486,high)
            box(p,sign*(a+b)*.5,h*.5,.037,b-a,h,.169,'Plinth',.007)
    last=door
    for cx,y,w,h in holes:
        a,b=cx-w*.5,cx+w*.5
        wall(last,a,0.,2.978)
        wall(a,b,0.,y-h*.5)
        wall(a,b,y+h*.5,2.978)
        last=b
    wall(last,half,0.,2.978)
    box(p,sign*(half-.172),1.493,.063,.351,2.991,.324,'Steel' if finish in ('Roof','Shutter') else 'Brick',.017)
    box(p,sign*(door+.084),1.51,.061,.162,3.02,.257,'Seam',.009)
def swing(p,mat,key):
    # Continuous stile, mortises, lower panel, independently glazed fanlights.
    industrial=key in ('ColdHouse','Salvage')
    public=key in ('SouthClock','Bath','Clinic')
    sill=.523 if public else (.936 if industrial else 1.042)
    cap=2.132 if industrial else 2.198
    sash='Gold' if key=='Bath' else ('Seam' if industrial else 'Timber')
    box(p,0,sill*.5,0,1.547,sill,.132,mat,.011)
    box(p,0,(cap+2.322)*.5,0,1.547,2.322-cap,.132,mat,.009)
    for i in [-1,0,1]:
        box(p,i*.717,(sill+cap)*.5,0,.113 if i else .072,cap-sill,.117,mat,.009)
    for j in range(2):
        x=(j-.5)*.702
        for sign in (-1,1):
            box(p,x,sill*.52,sign*.072,.584,sill*.733,.067,'Boards' if mat!='Blue' else 'Blue',.013)
            box(p,x,sill*.905,sign*.098,.598,.029,.044,sash)
            box(p,x,.076,sign*.096,.641,.099,.031,'Steel')
        pane(p,x,(sill+cap)*.5,.017,.658,cap-sill,'MistPane' if industrial or key=='Bath' else 'ClearPane')
        rows=2 if industrial else 3 if key in ('WestInn','Seed','Clinic') else 4
        for i in range(1,rows):
            box(p,x,sill+(cap-sill)*i/rows,.032,.665,.038,.063,sash)
        if key in ('SouthClock','Seed','WestInn'):
            box(p,x,(cap+sill)*.5,.032,.031,cap-sill,.051,sash)
        if industrial:
            for i in range(4):
                box(p,x+(i-1.5)*.143,(sill+cap)*.5,.087,.021,cap-sill,.029,'Steel')
    for sign in [-1,1]:
        x=.708
        p.rod('Handle',(x,.896,sign*.164),(x,1.265,sign*.164),.028,'Gold',12)
        for y in [.91,1.251]:p.rod('Rose',(x,y,sign*.063),(x,y,sign*.172),.029,'Gold',12)
    for y in (.197,1.127,2.081):
        p.rod('Hinge',(-.774,y,.054),(-.774,y+.166,.054),.021,'Steel',9)
def inside_windows(p,s,key):
    # Insets sit behind the real opening. They move with that bay if breached.
    if key=='SouthClock':
        x=2.51*s
        if s>0:
            box(p,x,.523,-.599,2.887,1.046,.525,'Boards',.014)
            box(p,x,1.081,-.599,3.091,.074,.647,'Timber',.016)
            for j in range(8):
                x0=x+(j-3.5)*.344
                box(p,x0,.585,-.321,.297,.714,.02,'Timber')
                box(p,x0,.49,-.296,.069,.072,.021,'Gold')
            for j in range(4):
                box(p,x-.327,1.126+j*.032,-.453,.292,.03,.281,'Linen',.004,a=.006*j)
            box(p,x+.627,1.254,-.602,.437,.29,.336,'Blue',.017)
            for j in range(6):box(p,x+.474+j*.062,1.412,-.493,.039,.031,.096,'Gold')
        else:
            box(p,x,1.931,-.816,2.343,.654,.081,'Seam',.018)
            for j in range(6):
                for i in range(3):
                    box(p,x+(j-2.5)*.361,1.901+(i-1)*.153,-.764,.33,.113,.021,'Timber')
                    for k in range(3):
                        box(p,x+(j-2.5)*.361+(k-1)*.08,1.906+(i-1)*.153,-.749,.046,.042,.017,'Coach')
            for i in [-1.,1.]:p.rod('Chain',(x+i*.896,2.23,-.811),(x+i*.896,6.397,-.811),.012,'Seam',6)
    elif key=='ColdHouse':
        for i in range(3):
            for j in range(3-i):
                x=s*(1.432+.389*j+.123*i)
                box(p,x,.519+i*.459,-.521,.38,.442,.771,'Ice',.042)
        for i in (0,1):
            a=V((s*(1.259+.539*i),2.36,-.527))
            p.rod('Cold light',a,a+EAST*(.422*s),.041,'Heat',9)
    elif key=='Clinic':
        x=2.822*s
        if s>0:
            curtain(p,x+1.,.827,-.391,1.682,1.765,-1,2.31,'Linen')
        else:
            for j in range(3):
                y=.863+j*.42
                box(p,x,y,-.57,2.16,.043,.431,'Boards',.007)
                for i in range(9):
                    if R.random()<.167:continue
                    a=V((x+(i-4)*.227,y+.021,-.508))
                    vial(p,a,.052+.031*R.random(),.169+.129*R.random(),i%3==1)
            for i in [-1,1]:box(p,x+i*1.011,1.405,-.544,.066,1.823,.064,'Steel')
    elif key in ('CarHome','WestInn'):
        x=(2.989 if key=='WestInn' else 3.451)*s
        width=1.461 if key=='WestInn' else 1.254
        if key=='WestInn':
            for i in [-1,1]:
                curtain(p,x+i*width,.714,-.411,R.uniform(.443,1.027),1.712,-i,i*1.34,'Redcloth' if s<0 else 'Linen')
            y=.949
            box(p,x,y,-.604,2.288,.087,.614,'Timber',.009)
            for i in (-1,1):
                box(p,x+i,.471,-.622,.087,.943,.424,'Boards')
            for j in range(6):
                vial(p,V((x+R.uniform(-.786,.786),y+.05,-.514)),.044+R.random()*.049,.126+R.random()*.26,j%2==0)
        else:
            for j in range(2):
                y=.828+j*.626
                box(p,x,y,-.59,2.617,.074,.619,'Steel')
                for k in range(8):
                    x0=x+(k-3.5)*.311
                    h=R.uniform(.231,.491)
                    m=R.choice(['Blue','Paint','Steel','Coach'])
                    p.rod('Oil cans',(x0,y+.035,-.469),(x0,y+h,-.469),.114,m,11)
                    p.rod('Oil cans',(x0,y+h,-.469),(x0,y+h+.024,-.469),.121,'Silver',11)
                    p.rod('Oil cans',(x0,y+.117,-.469),(x0,y+.165,-.469),.116,'Linen',11)
    elif key=='Bath':
        for j in range(2):
            linepipe(p,[(s*(2.452+.171*j),1.316,-.685),(s*(2.452+.171*j),4.134,-.685)],.056,'Gold')
        curtain(p,s*5.31,1.18,-.47,1.288,1.874,-s,.125,'Linen')
def vial(p,a,r,h,flask):
    b=a+UP*h*.697
    dye='Oxide' if flask else 'Coach'
    p.rod('Glazed storage',a,b,r,dye,11)
    p.rod('Glazed storage',b,b+UP*(h*.153),r,dye,11,r*.61)
    p.rod('Glazed storage',a+UP*h*.85,a+UP*h,r*.61,dye,11)
    p.rod('Cork',a+UP*h,a+UP*(h+.02),r*.68,'Timber',9)
    p.rod('Band',a+UP*h*.173,a+UP*h*.523,r+.001,'Linen' if flask else 'Blue',11)
def shell(p,key,half,depth,top,mat,upper,roof=True):
    # Intact floors are separate from the destructible window reveals.
    box(p,0,.004,-depth*.5,half*2-.11,.03,depth-.149,'Plinth' if mat in ('Shutter','Roof') else 'Boards')
    box(p,0,2.665,-.129,1.681,.642,.35,mat)
    box(p,0,2.327,.102,1.736,.091,.173,'Seam')
    box(p,0,(top+2.969)*.5,-.177,half*2,top-2.969,.34,mat)
    box(p,0,(top+2.969)*.5,-depth+.144,half*2,top-2.969,.282,mat)
    for s in [-1,1]:
        box(p,s*(half-.141),(top+2.969)*.5,-depth*.5,.282,top-2.969,depth,mat)
        box(p,s*(half-.11),(top+2.96)*.5,-.073,.336,top-2.96,.328,'Seam',.014)
        for z in [-1.89,-depth+.413]:
            linepipe(p,[(s*(half+.123),.29,z),(s*(half+.123),top-.37,z),(s*(half+.227),top-.093,z)],.078,'Steel')
        for j in range(3):
            z=-depth*(j+.5)/3.
            for k in range(upper):
                y=4.34+k*2.982
                if y+.884>top:continue
                box(p,s*(half+.036),y,z,.087,1.624,2.124,'Warm' if (k+j)%3==0 else 'Cool')
                for n in range(5):box(p,s*(half+.103),y,z+(n-2)*.534,.126,1.769,.056,'Seam')
                for n in range(3):box(p,s*(half+.102),y+(n-1)*.834,z,.119,.071,2.255,'Seam')
                box(p,s*(half+.128),y-.931,z,.416,.087,2.509,'Snow')
    if roof:
        box(p,0,top,-depth*.5,half*2+.447,.236,depth+.49,'Roof',.037)
        box(p,0,top+.144,-depth*.5,half*2+.461,.13,depth+.51,'Snow',.047)
        drift(p,0,top+.227,.169,half*2+.389,.277,.093,True)
    if key not in ['Salvage','ColdHouse','SouthClock','Bath']:
        for floor in range(upper+1):
            y=2.974+floor*2.982
            if y<top:box(p,0,y,-depth*.5,half*2-.079,.137,depth-.071,'Timber')
    for i in range(4):
        z=-depth*(i+.47)/4.
        y=top-.277 if key in ['Salvage','ColdHouse','SouthClock','Bath'] else 2.761
        box(p,0,y,z,half*2-.216,.201,.178,'Steel' if mat in ['Roof','Shutter'] else 'Timber')
        for s in [-1,1]:box(p,s*(half-.41),(y-.029)*.5,z,.171,y-.029,.169,'Steel' if mat in ['Roof','Shutter'] else 'Timber')
        if i%2==1:lightcap(p,(i-2)*1.47,min(y-.331,3.496),z,y)
def clock(p,x,y,z,r):
    def face(z0,z1,rad,mat,n=48):p.rod('Clock',(x,y,z0),(x,y,z1),rad,mat,n)
    face(z,z+.112,r+.144,'Seam')
    face(z+.112,z+.178,r+.066,'Gold')
    face(z+.178,z+.212,r,'Warm')
    for j in range(60):
        angle=TAU*j/60
        n=V((sin(angle),cos(angle),0))
        pivot=V((x,y,z+.237))
        p.rod('Index',pivot+n*r*(.718 if j%5==0 else .874),pivot+n*r*.951,.032 if j%5==0 else .014,'Shadow',6)
    for angle,rr in [(.95,.84),(-1.96,.58)]:
        n=V((sin(angle),cos(angle),0))
        p.rod('Hand',pivot-n*.165,pivot+n*rr*r,.045,'Shadow',9)
    face(z+.23,z+.278,.117,'Gold',16)
def south(p,l,r,b):
    # Shed on top of a waiting hall. Three-sided clerestory, open yard.
    shell(p,'SouthClock',6.2,8.8,6.64,'Lime',1)
    for s,q in [(-1,l),(1,r)]:
        front(q,s,6.2,'Lime',[(2.511,1.565,2.669,1.953),(4.92,1.578,1.134,1.892)])
        inside_windows(q,s,'SouthClock')
        grid(q,s*2.511,1.565,.069,2.669,1.953,5,3,'Timber','Warm',open_view=True)
        grid(q,s*4.92,1.578,.084,1.134,1.892,2,3,'Seam','Cool',.397,True,open_view=True)
        grid(p,s*2.831,4.979,.049,1.126,.821,3,1,'Steel','Warm')
        for j in range(3):
            x=5.768*s
            z=1.621+j*1.924
            if j!=1:posts(p,x,z,3.911,.214,'Oxide')
            p.frame('Arch knee',(x,2.961,z),(x-s*1.072,4.579,z),.139,.171,'Oxide')
        box(p,x,3.744,2.682,.224,.239,5.654,'Oxide')
        lightcap(p,s*3.781,3.527,1.837,6.32)
        lightcap(p,s*5.672,2.874,4.381,3.657)
        rail(p,s*1.747,s*5.654,.012,4.673,1.07,'Seam')
        rail(p,s*1.747,s*4.065,.012,2.336,1.07,'Seam')
        for j in [0,1,2]:
            box(p,s*3.233,.454,-2.02-j*1.52,2.616,.109,.536,'Timber',.022)
            for k in [-1,1]:box(p,s*3.233+k*1.065,.231,-2.02-j*1.52,.106,.452,.411,'Steel')
            for k in [0,1]:box(p,s*3.233,.691+k*.199,-2.274-j*1.52,2.641,.157,.086,'Boards',.014)
    cover(p,5.792,3.779,-.26,5.463,3.804,'Paint')
    for j in range(23):
        a=pi*j/22.
        q=V((5.811*cos(a),3.779+3.841*sin(a),5.507))
        p.rod('Pins',q,q+V((0,0,.117)),.043,'Silver',8)
    clock(p,0,5.298,.006,1.0)
    escutcheon(p,0,3.464,.16,4.53,.896)
    lightcap(p,0,6.646,1.65,7.418)
    for k in [-1,1]:
        box(p,4.932*k,1.093,-7.892,.684,2.139,.793,'Blue',.021)
        box(p,4.938*k,1.415,-7.438,.493,.57,.119,'BlackGlass',.013)
        box(p,4.938*k,.937,-7.42,.531,.119,.259,'Gold',.011)
    for x,z,w,d,h in [(-6.542,4.807,3.323,1.155,.231),(5.591,5.118,3.245,.893,.167),(-3.681,5.261,2.037,.487,.074),(6.515,1.367,1.824,2.893,.324)]:
        W.accumulation(p,x,z,w,d,h,int(x*747))
    W.pile(p,5.029,.019,1.341,.87,3)
    W.bucket(p,4.04,.011,1.132)
    W.spall(p,-5.79,5.711,3.079,6.457,-.015,8,.371,'Mortar',.125)
def cold(p,l,r,b):
    shell(p,'ColdHouse',6.2,8.8,5.282,'Shutter',1,False)
    for i in range(3):
        x=-6.2+i*4.137
        end=x+4.146
        p.frame('Sawtooth',(x,5.31,-4.4),(end,7.277,-4.4),.14,9.073,'Roof')
        p.frame('Frost',(x,5.403,-4.4),(end,7.386,-4.4),.119,9.108,'Snow')
        box(p,end,6.227,-4.4,.132,2.089,8.81,'Cool')
        for zz in [-8.801,.026]:
            p.add('Sawtooth glazing',[(x,5.274,zz),(end,5.274,zz),(end,7.294,zz)],[(0,1,2) if zz>.0 else (2,1,0)],'Warm')
        for j in range(8):
            xx=x+(j+1)*.517
            h=(j+1)*.247
            box(p,xx,5.279+h*.5,.074,.051,h,.078,'Seam')
            box(p,end+.079,6.248,-(j+.5)*1.103,.1,2.006,.061,'Steel')
        for j in range(3):
            box(p,end-1.537+j*.512,5.776+.492*j,.076,3.087-j*1.024,.045,.087,'Seam')
        box(p,end,7.302,-4.4,.21,.148,9.243,'Steel')
    box(p,0,5.259,-.126,12.944,.224,.473,'Seam')
    drift(p,0,5.394,-.026,12.912,.389,.109,True)
    for s,q in [(-1,l),(1,r)]:
        front(q,s,6.2,'Shutter',[(1.817,1.427,1.405,2.342)])
        inside_windows(q,s,'ColdHouse')
        grid(q,s*1.817,1.427,.023,1.405,2.342,3,4,'Steel','Cool',open_view=True)
        box(q,s*3.81,1.49,.227,2.271,2.977,.172,'Blue',.027)
        for j in range(8):
            box(q,s*3.809+(j-3.5)*.276,1.489,.346,.039,2.937,.051,'Shutter')
        for j in [-1,1]:
            q.frame('Gate brace',(s*2.712,1.533,.373),(s*4.872,1.501+j*1.407,.373),.075,.078,'Steel')
        box(p,s*4.036,3.091,.224,3.71,.148,.407,'Oxide')
        box(p,s*3.699,2.861,.548,1.645,.148,.344,'Steel')
        box(p,s*3.699,2.777,.561,1.373,.041,.229,'Filament')
        trough(p,s*4.641,0,1.031,1.31,.982)
        for j in range(5):
            x=s*4.65+R.uniform(-.454,.456)
            p.box('Ice',(x,.507+j*.108,1.018),(.635,.281,.533),'Ice',.042,(.042*i,R.uniform(-.13,.19),.06*j))
    escutcheon(p,.259,4.129,.183,4.071,1.177)
    for i in range(3):
        for j in range(5-i):
            box(p,2.774+j*.536,.36+i*.706,-3.2,.51,.68,1.174,'Ice',.049)
    linepipe(p,[(-5.616,.15,1.272),(-5.616,3.369,1.272),(-5.583,3.684,1.27),(-5.414,3.846,1.268),(-5.112,3.925,1.27),(-2.228,3.925,1.27),(-1.99,3.846,1.27),(-1.951,3.776,1.126),(-1.941,3.776,-.202)],.296,'Silver')
    x=-7.029
    p.rod('Vessel',(x,.312,.43),(x,6.562,.43),.932,'Steel',32)
    p.rod('Dome',(x,6.49,.43),(x,6.957,.43),.953,'Silver',32,.326)
    p.rod('Snow',(x,6.546,.43),(x,6.995,.43),1.014,'Snow',32,.308)
    for h in [.48,.721,2.551,4.996,6.484]:
        p.rod('Lapped plate',(x,h,.43),(x,h+.098,.43),.99,'Seam',32)
    for j in range(27):
        a=TAU*j/27
        e=V((x+.958*cos(a),6.613,.43+.968*sin(a)))
        p.rod('Ice fringe',e,e+V((0,-R.uniform(.126,.681),0)),.034,'Ice',6,.004)
    linepipe(p,[(x,6.733,.43),(x,7.648,.43),(x+.109,7.82,.43),(x+.241,7.86,.43),(-5.311,7.86,.43),(-5.26,7.481,.43),(-5.26,5.41,.43)],.101)
    for sign in [-1,1]:
        box(p,x-1.034,3.842,.431+.324*sign,.052,7.67,.067,'Oxide')
    for j in range(24):
        y=.239+.318*j
        box(p,x-1.034,y,.43,.048,.049,.712,'Steel')
        if j%4==0:p.path('Hoops',[(x-1.066-.421*cos(a),y,.43+.433*sin(a)) for a in [k*pi/16-pi*.5 for k in range(17)]],.034,'Seam',7)
    # The net hangs as a shallow double catenary between hooks.
    def net(u,v):return (-5.44+2.478*u,.364+(1-v)*(1.914-.614*sin(pi*u)),1.87+.084*sin(u*23.45)+.314*v*v)
    for j in range(24):
        p.path('Fishnet',[net(j/23,i/13) for i in range(14)],.009,'Harness',5)
        p.path('Fishnet',[net(i/16,j/23) for i in range(17)],.008,'Felt',5)
    p.path('Rope',[net(i/26,0) for i in range(27)],.032,'Timber')
    W.pile(p,5.751,.037,2.261,.933,2)
    W.bucket(p,-2.526,.019,2.414,.225,.431,tilt=.741)
    W.bucket(p,-2.919,.019,2.618,.186,.371,tilt=.33)
    for x,z,w,d,h in [(-6.532,2.136,2.932,1.236,.271),(5.162,2.754,3.083,1.201,.158),(4.079,4.639,2.81,.743,.161)]:W.accumulation(p,x,z,w,d,h,int(151*x))
def pitched(p,w,d,y,rise,mat='Roof'):
    for s in [-1,1]:
        for a,m in [(0.,mat),(.139,'Snow')]:
            p.frame('Purlin',(0,y+rise+a,-d*.5),(s*(w+.393),y+a,-d*.5),.151,d+1.189,m,.0)
        for j in range(12):
            t=(j+.3)/12
            box(p,s*(w+.393)*t,y+rise*(1.-t)+.215,-d*.5,.064,.049,d+1.09,'Snow')
        p.frame('Fascia',(0,y+rise,.578),(s*(w+.435),y,.578),.214,.193,'Timber',.018)
        p.frame('Snow',(0,y+rise+.186,.583),(s*(w+.442),y+.186,.583),.142,.224,'Snow',.023)
        for j in range(28):
            t=R.uniform(.0,1.)
            q=V((s*(w+.381)*t,y+(1-t)*rise,.657))
            p.rod('Rime',q,q+V((0.,-R.uniform(.095,.523),.028)),R.uniform(.013,.035),'Ice',5,.004)
    for z in [-d,.0]:
        p.add('Gable',[(-w,y-.23,z),(w,y-.23,z),(0,y+rise-.151,z)],[(0,1,2) if z==0 else (2,1,0)],mat)
def tyre(p,x,y,z,r=.51):
    for j in range(3):
        p.path('Tyre',[(x+r*.78*sin(i*TAU/27),y+.077*j,z+r*.78*cos(i*TAU/27)) for i in range(28)],.123,'Rubber',9)
    for j in range(24):
        a=j*pi/12
        p.box('Tread',(x+.516*sin(a),y+.076,z+.516*cos(a)),(.114,.212,.048),'Rubber',.0,(0,a,.183))
def salvage(p,l,r,b):
    shell(p,'Salvage',6.2,8.8,4.911,'Roof',1,False)
    pitched(p,6.2,8.8,5.079,3.32)
    for i in range(23):
        x=(i-11)*.528
        height=4.86-abs(x)*.511
        box(p,x,3.036+height*.5,.028,.531,height,.111,['Paint','Roof','Oxide','Paint','Roof'][R.randrange(5)])
        box(p,x+.237,3.032+height*.5,.112,.043,height,.054,'Seam')
    grid(p,-1.671,5.526,.192,2.878,1.641,6,3,'Seam','Cool')
    escutcheon(p,.0,3.774,.357,4.74,.916)
    for s,q in [(-1,l),(1,r)]:
        front(q,s,6.2,'Roof',[(1.803,1.741,1.45,1.631)])
        inside_windows(q,s,'Salvage')
        for i in range(1,4):
            x=s*(1.998+1.106*i)
            box(q,x,1.492,.291,1.097,2.964,.182,['Oxide','Roof','Paint','Blue'][R.randrange(4)])
            for j in range(5):box(q,x+(j-2)*.215,1.468,.402,.029,2.921,.034,'Seam')
        grid(q,s*1.803,1.741,.475,1.45,1.631,3,2,'Steel','BlackGlass',open_view=True)
        box(p,s*3.141,3.213,.361,6.117,.231,.622,'Seam')
        lightcap(p,s*2.572,2.781,.919,3.294)
    for i in range(2):
        for j in range(i+3):tyre(p,-3.966-i*1.121,.131+.349*j,1.251+.21*i)
    for i in range(2):
        x=3.51+i*1.636
        box(p,x,.147,1.533,1.554,.21,1.3,'Steel')
        for s in (-1,1):
            for j in range(15):box(p,x+(j-7)*.109,.882,1.533+s*.651,.023,1.512,.025,'Steel')
            for j in range(9):box(p,x,.226+.173*j,1.533+s*.658,1.539,.025,.025,'Seam')
        for j in range(22):
            p.rod('Salvage',(x+R.uniform(-.64,.65),.267,.992+R.random()),(x+R.uniform(-.66,.64),R.uniform(.7,1.971),.94+R.random()),R.uniform(.035,.128),['Steel','Silver','Oxide'][j%3],8)
    for i in range(3):
        box(p,-4.64,.227+i*.412,-4.481,1.209,.393,1.962,'Blue',.041)
        tyre(p,4.336,.118+i*.348,-4.223)
    W.accumulation(p,-4.144,2.079,3.961,1.114,.197,291)
    W.accumulation(p,5.523,2.352,3.208,1.11,.161,312)
    W.accumulation(p,-6.178,1.438,1.947,2.48,.261,712)
    W.pole(p,6.541,2.984,5.31,[(4.327,5.854,.571),(5.714,4.832,.565)])
def inn(p,l,r,b):
    shell(p,'WestInn',6.2,8.8,9.041,'Brick',2,False)
    pitched(p,6.2,8.8,9.212,1.657,'Brick')
    for s,q in [(-1,l),(1,r)]:
        front(q,s,6.2,'Brick',[(2.989,1.522,3.027,1.697)])
        inside_windows(q,s,'WestInn')
        grid(q,s*2.989,1.522,.028,3.027,1.697,5,3,'Boards','Warm',open_view=True)
    for y in [2.907,5.881,8.889]:
        box(p,0,y,.852,13.141,.215,2.264,'Boards',.022)
        box(p,0,y-.086,1.933,13.461,.228,.217,'Timber',.013)
        box(p,6.626,y,-3.519,1.819,.227,10.833,'Boards',.022)
        drift(p,0,y+.091,1.914,13.497,.317,.085,True)
        for j in range(17):
            box(p,(j-8)*.813,y-.191,.963,.143,.183,2.389,'Timber')
        for x in [-5.953,-2.232,2.232,5.953]:
            W.hewn(p,(x,y-2.968,1.687),(x,y+.013,1.687),.213,.227,'Timber',18,.009)
            for yy in (y-2.741,y-.39):
                box(p,x,yy,1.687,.236,.071,.245,'Steel',.006)
                W.pins(p,x,yy,1.808,.152,.031,.012)
            for s in (-1,1):p.frame('Brace',(x,y-.817,1.686),(x+s*.756,y-.195,1.686),.11,.121,'Timber')
        if y<8.:
            rail(p,-5.979,5.989,y+.083,1.69,.927,'Boards')
            for x in [-4.842,-1.768,1.527,4.716]:
                grid(p,x,y+1.688,.066,1.896,1.963,4,3,'Boards','Warm' if (x< -4. and y>3.) or (x>4. and y<3.) else 'Cool')
            if y<3.:clothes(p,-1.87,2.346,y+2.471,1.566)
        for j in range(5):
            z=.872-2.261*j
            box(p,7.22,y-1.465,z,.181,2.994,.188,'Timber')
            if y<8.:
                box(p,7.228,y+1.,z-1.096,.088,.104,2.289,'Timber')
                for k in range(8):box(p,7.228,y+.567,z-k*.282,.054,.96,.047,'Timber')
    for h in [3.76,6.69]:
        box(p,4.911,h,1.897,.178,.169,1.564,'Steel')
    def pennant(u,v):
        ripple=.016*sin(u*17.3+v*4.8)+.011*sin(v*13.763-u*8.67)
        return (4.911+(u-.5)*1.443+.011*sin(v*13.356),2.951+v*4.681+.007*cos(u*24.1),2.563+ripple+.016*sin(v*pi))
    p.sheet('Flag',27,52,pennant,'Redcloth')
    for side in [0,1]:p.path('Stitched edge',[pennant(side,k/42.) for k in range(43)],.015,'Linen',6)
    for x in [4.210,5.61]:box(p,x,5.291,2.597,.031,4.606,.016,'Linen')
    for y in [3.004,7.585]:box(p,4.911,y,2.604,1.597,.077,.133,'Timber')
    W.inn_yard(p,l,r)
    box(p,-3.457,10.117,-6.113,.888,2.269,.741,'Brick')
    box(p,-3.457,11.243,-6.113,1.059,.211,.917,'Plinth')
def bay(p,x,y,z,w=2.111,h=2.271,green='Blue',light='Warm',herbs=False):
    # Five planes, including two clipped corners. Opaque lower panelling.
    if not herbs or y>3.:
        box(p,x,y+h*.504,z+.022,w-.136,h*.868,.053,light)
        for i in [-1,1]:
            curtain(p,x+i*(w*.46),y+.17*h,z+.09,w*.246,h*.746,-i,x+2.163,'Linen' if x>0. else 'Felt')
    if herbs:
        for j in [0,1]:
            box(p,x,y+h*(.187+j*.341),z+.446,w*.767,.041,.533,'Boards',.005)
            for i in range(9):
                a=V((x+(i-4)*w*.077,y+h*(.187+j*.341)+.021,z+.423+R.uniform(-.122,.111)))
                p.rod('Clay',a,a+UP*.198,.075,'Oxide',12,.123)
                for n in range(3):
                    tip=a+V((R.uniform(-.151,.154),R.uniform(.429,.926),R.uniform(-.141,.133)))
                    p.rod('Twigs',a+UP*.182,tip,.009,'Leaf',5,.003)
                    for k in range(5):
                        q=(a+UP*.187).lerp(tip,(k+.6)/5.)
                        v=V(((-1)**k*.12,.101,R.uniform(-.086,.104)))
                        p.add('Leaf',[q,q+v*.5+SOUTH*.049+UP*.034,q+v,q+v*.52-SOUTH*.051],[(0,1,2),(2,3,0)],'Leaf')
    line=[(-.5,0),(-.5,.319),(-.317,.916),(.316,.916),(.5,.319),(.5,0)]
    for j in range(len(line)-1):
        a=V((x+w*line[j][0],y,z+line[j][1]))
        b=V((x+w*line[j+1][0],y,z+line[j+1][1]))
        d=(b-a).normalized()
        n=V((-d.z,0,d.x))
        low=a+UP*(.18*h)+n*.031
        right=b+UP*(.18*h)+n*.031
        p.add('Faceted panes',[low,right,right+UP*.731*h,low+UP*.731*h],[(0,1,2,3)],'ClearPane')
        p.frame('Sill',a+UP*.081*h,b+UP*.081*h,.178*h,.097,green,.011)
        for k in range(4):
            dh=[.174,.67,.887,.946][k]*h
            p.frame('Transom',a+UP*dh+n*.072,b+UP*dh+n*.072,.067,.083,green)
        for k in range(5 if j==2 else 2):
            v=a.lerp(b,k/(5 if j==2 else 2))+n*.074
            box(p,v.x,y+h*.48,v.z,.082,h*.965,.082,green)
        if herbs:
            for k in range(3):
                q=a.lerp(b,(k+.5)/3)-n*.14+UP*(.178*h)
                p.rod('Pots',q,q+UP*.213,.089,'Paint',9,.135)
                for k in range(4):
                    tip=q+V((R.uniform(-.218,.197),R.uniform(.391,.909),R.uniform(-.063,.053)))
                    p.rod('Stem',q,tip,.012,'Blue',5,.004)
                    for side in (-1,1):
                        mid=q.lerp(tip,.674)
                        p.rod('Herb',mid,mid+V((side*.116,.148,.019)),.052,'Leaf',6,.009)
    box(p,x,y-.041,z+.483,w+.171,.161,1.192,'Plinth',.019)
    box(p,x,y+.958*h,z+.481,w+.17,.137,1.107,green,.011)
    drift(p,x,y+.96*h+.097,z+.49,w+.237,1.158,.133,True)
    drift(p,x,y+.04,z+1.033,w+.128,.189,.067)
def health(p,l,r,b,plant=False):
    mat='Mortar' if plant else 'Lime'
    shell(p,'Seed' if plant else 'Clinic',5.,8.33,6.508,mat,1)
    for s,q in [(-1,l),(1,r)]:
        front(q,s,5.,mat,[(2.822,1.541,2.17,1.921)] if not plant else [(2.646,1.683,3.057,2.077)])
        if not plant:inside_windows(q,s,'Clinic')
        if plant:
            bay(q,s*2.646,.204,.141,3.364,2.756,'Blue','Warm',True)
            bay(p,s*2.646,3.135,.141,3.364,2.719,'Blue','Warm',True)
            linepipe(p,[(s*4.701,.193,.357),(s*4.701,3.826,.357),(s*4.701,4.711,.357),(s*4.46,4.95,.357),(s*3.903,4.95,.357)],.111,'Gold')
            trough(p,s*3.63,0.,1.711,1.277,.716,.466)
        else:
            grid(q,2.822*s,1.541,.177,2.17,1.921,4,3,'Timber','Warm',open_view=True)
            grid(p,s*2.821,4.946,.177,2.193,1.659,4,3,'Steel','Cool')
            box(q,1.12*s,1.533,.193,.388,2.817,.193,'Redcloth',.019)
            box(q,s*2.815,.417,.224,2.944,.846,.341,'Blue',.012)
            box(p,s*3.31,.536,1.064,1.546,.136,.417,'Boards',.021)
            for t in [-1,1]:box(p,s*3.31+.6*t,.251,1.064,.16,.483,.304,'Steel')
    if not plant:
        for w,h in [(.398,1.297),(1.297,.399)]:box(p,0.,4.983,.097,w,h,.089,'Blue',.029)
        for x in (-3,3):
            box(p,x,.703,-3.71,2.022,.167,.934,'Linen',.037)
            for xs in [-1,1]:
                for z in [-4.051,-3.38]:box(p,x+xs*.887,.464,z,.057,.927,.064,'Steel')
            box(p,x-.67,.819,-3.737,.513,.182,.666,'Linen',.072)
    else:
        grid(p,0,4.884,.168,1.365,1.693,3,2,'Blue','Warm')
        for j in range(3):
            for s in (-1,1):
                x=s*(2.211+j*.901)
                for k in range(3):
                    trough(p,x,.521*k,-3.17,.874,.781,.46)
    escutcheon(p,0.,3.317,.309,2.43 if plant else 3.52,.893,plant)
    box(p,0.,2.681,.58,2.312,.146,1.213,'Steel',.017)
    lightcap(p,0.,2.413,.881,2.688)
def seed(p,l,r,b):health(p,l,r,b,True)
def clinic(p,l,r,b):health(p,l,r,b,False)
def bath(p,l,r,b):
    shell(p,'Bath',6.2,8.8,6.222,'Brick',1)
    for s,q in [(-1,l),(1,r)]:
        front(q,s,6.2,'Brick',[(3.849,1.983,3.12,1.977)])
        inside_windows(q,s,'Bath')
        grid(q,s*3.849,1.983,.11,3.12,1.977,5,2,'Steel','Steamglass',open_view=True)
        grid(p,s*3.849,3.788,.11,3.12,1.587,5,2,'Steel','Warm',1.114,True)
        box(q,s*3.881,.573,.237,3.918,1.146,.371,'Blue',.019)
        for j in range(18):
            box(q,s*(2.+.219*j),.589,.422,.011,1.139,.027,'Mortar')
        for j in range(6):
            box(q,s*3.914,.11+.178*j,.422,3.933,.013,.028,'Mortar')
        for i in range(3):
            x=s*(1.017+.324*i)
            y=7.69-i*.407
            box(q,x,1.496,.393,.341,2.994,.744,'Lime',.012)
            box(p,x,3.+(y-3.)*.5,.393,.341,y-2.995,.744,'Lime',.012)
            box(p,x,y+.074,.393,.35,.159,.759,'Snow',.017)
            box(p,x,5.032,.779,.051,4.072,.049,'Plinth')
            for j in [2.846,5.951]:box(p,x,j,.397,.406,.133,.818,'Cast')
        for j in range(2):
            x=s*(5.581+j*.444)
            box(p,x,3.217,.091,.426,6.423,.412,'Brick',.011)
        linepipe(p,[(s*6.39,.12,.836),(s*6.39,5.551,.836),(s*6.39,6.123,.481),(s*6.39,6.489,.027),(s*6.39,6.92,-.413),(s*6.39,6.92,-7.178)],.292,'Steel')
        linepipe(p,[(s*4.937,6.12,-4.447),(s*4.937,8.372,-4.447)],.293,'Steel')
        box(p,s*3.873,.502,1.297,2.9,.131,.561,'Boards',.017)
        for t in (-1,1):box(p,s*3.873+t,.244,1.297,.143,.489,.47,'Steel')
        for t in range(4):
            box(p,s*(1.989+t*.887),.952,-3.732,.857,1.891,.841,'Blue',.019)
            box(p,s*(1.989+t*.887),1.663,-3.303,.586,.216,.031,'Silver')
    box(p,0.,5.329,.198,2.374,4.637,.643,'Lime')
    grid(p,0.,4.817,.471,1.769,1.18,4,2,'Steel','Warm',.961,True)
    escutcheon(p,0.,3.63,.774,3.466,.977)
    for j in [0,1,2]:
        box(p,0.,2.694+.123*j,.641,3.862-.196*j,.129,1.593-.164*j,'Lime',.029)
    lightcap(p,0.,2.396,1.182,2.635)
    box(p,0,7.417,.43,.559,1.601,.598,'Lime',.017)
def carriage(p,l,r,b):
    shell(p,'CarHome',6.2,8.8,5.94,'Roof',1,False)
    for s,q in [(-1,l),(1,r)]:
        front(q,s,6.2,'Roof',[(3.451,1.624,2.621,1.763)])
        inside_windows(q,s,'CarHome')
        grid(q,3.451*s,1.624,.156,2.621,1.763,4,3,'Boards','Warm',open_view=True)
    for j in range(2):
        z=-j*3.75
        box(p,0.,4.486,z+.064,12.892,2.971,.461,'Paint' if not j else 'Blue',.164)
        for i in range(25):
            x=.523*(i-12)
            box(p,x,4.524,z+.336,.059,2.678,.11,'Seam')
            for h in [3.314,4.029,5.651]:
                p.rod('Rivet',(x,h,z+.38),(x,h,z+.411),.034,'Steel',7)
        for i in range(6):
            grid(p,(i-2.5)*1.972,4.571,z+.39,1.388,1.334,2,2,'Steel','Cool' if i==4 else 'Warm')
        for h in [3.626,5.478]:box(p,0.,h,z+.405,12.862,.117,.073,'Coach')
        def curve(u,v):
            return V(((u-.5)*13.152,5.863+.702*sin(pi*v),z+.446-3.91*v))
        for reverse in [False,True]:p.sheet('Car curve',5,21,curve,'Roof',reverse)
        p.sheet('Snow',15,13,lambda u,v:curve(u,v)+V((0,.122+.029*sin(21*u),.009)),'Snow')
        for k in range(14):p.path('Rib',[curve(k/13,i/16)+V((0,.073,.0)) for i in range(17)],.071,'Steel',8)
        drift(p,0.,6.034,z+.36,13.085,.352,.136,True)
    box(p,0.,2.966,.963,12.93,.193,2.21,'Timber',.018)
    rail(p,-6.151,2.84,3.027,1.889,1.041,'Timber')
    for x in [-6.08,-2.524,2.257,6.017]:
        posts(p,x,1.684,3.003,.161,'Timber')
    for i in range(15):
        box(p,1.283+i*.311,.117+.196*i,2.429,.323,.151,1.084,'Boards',.017)
        box(p,1.283+i*.311,.602+.196*i,2.901,.057,1.,.046,'Timber')
    p.frame('Handrail',(1.191,1.084,2.912),(5.82,4.021,2.912),.097,.117,'Boards')
    clothes(p,-5.106,1.979,5.384,1.964)
    for k in range(4):tyre(p,-4.918,.14+k*.35,2.557)
    box(p,-5.633,2.781,2.126,.893,2.16,.042,'Redcloth')
    for y in [1.736,3.837]:
        box(p,-5.633,y,2.139,1.03,.061,.072,'Timber')
        box(p,-5.997,y,1.899,.094,.091,.563,'Seam')
    lightcap(p,.061,2.633,1.32,2.949)
def extras():
    # The arcade, its tenement and its four mechanical parts live in North.blend.
    for i in range(4):
        g=coll('Home bay %02d'%i)
        p=Parts(g)
        bay(p,0.,.034,.084,2.314,2.296,['Blue','Timber','Steel','Blue'][i],['Warm','Cool','Warm','BlackGlass'][i])
        for s in (-1,1):
            p.frame('Console',(s*.839,-.008,.89),(s*.839,-.63,.068),.081,.106,'Steel')
            if i%2==0:
                box(p,.891*s,1.816,1.129,.044,1.376,.061,'Timber')
        if i==2:trough(p,0.,.231,1.096,1.518,.319,.374)
        if i==1:clothes(p,-1.67,1.692,1.117,1.294)
        p.finish()
        deliver(g,'Block_Bay'+str(i),V(((i-1.5)*4.,0,28)),[])
    g=coll('Water tank')
    p=Parts(g)
    for i in range(6):
        a=i*TAU/6
        b=a+TAU/6
        p.rod('Leg',(1.74*sin(a),.03,1.74*cos(a)),(1.39*sin(a),2.469,1.39*cos(a)),.083,'Seam',8)
        p.rod('Brace',(1.74*sin(a),.41,1.74*cos(a)),(1.39*sin(b),2.423,1.39*cos(b)),.048,'Steel',6)
    p.rod('Plate',(0,2.36,0),(0,5.441,0),1.494,'Steel',34)
    p.rod('Hat',(0,5.426,0),(0,6.041,0),1.636,'Snow',34,.172)
    for y in [2.336,2.691,3.786,4.947,5.38]:
        p.rod('Rings',(0,y,0),(0,y+.107,0),1.548,'Seam',36)
    linepipe(p,[(0.,0.,0.),(0.,2.47,.0)],.149,'Oxide')
    p.finish()
    deliver(g,'Block_Cistern',V((-12.,0,28)),[])
    g=coll('Door canopy')
    p=Parts(g)
    cover(p,1.366,2.452,-.111,1.508,.912,'Roof')
    for x in [-1.261,1.261]:
        p.frame('Bracket',(x,1.88,.097),(x,2.441,1.26),.087,.111,'Steel')
    lightcap(p,0.,2.773,.962,3.316)
    p.finish()
    deliver(g,'Block_Stoop',V((12,0,28)),[])
# width, depth, roofline, finish, leaf
DISTRICTS={'SouthClock':(south,6.2,8.8,6.64,'Lime','Boards'),
    'ColdHouse':(cold,6.2,8.8,5.28,'Shutter','Blue'),
    'Salvage':(salvage,6.2,8.8,5.04,'Roof','Blue'),
    'WestInn':(inn,6.2,8.8,9.04,'Brick','Boards'),
    'Seed':(seed,5.,8.33,6.51,'Mortar','Blue'),
    'Clinic':(clinic,5.,8.33,6.51,'Lime','Boards'),
    'Bath':(bath,6.2,8.8,6.22,'Brick','Boards'),
    'CarHome':(carriage,6.2,8.8,5.94,'Roof','Blue')}
def deliver(group,name,shift,smalls):
    if not len(group.all_objects):return
    publish(group,name)
    W.solid_glass(group.all_objects)
    for o in group.all_objects:
        o.location+=coord(shift)
        if o.type=='MESH':
            for mod in o.modifiers:
                if mod.type=='BEVEL' and mod.width<.031:mod.segments=2
        smalls.append(o)
def build():
    sc=new_scene()
    stage='inner' if 'inner' in ARGS else 'outer'
    builds=list(DISTRICTS.items())[4:] if stage=='inner' else list(DISTRICTS.items())[:4]
    for i,(name,groupdata) in enumerate(builds):
        fn,half,depth,h,finish,leaf=groupdata
        R.seed(4417+int(sum(map(ord,name))))
        container=coll(name)
        layers=[coll(name+key,container) for key in ('_Frame','_West','_East','_Door')]
        p,l,r,b=[Parts(layer) for layer in layers]
        fn(p,l,r,b)
        swing(b,leaf,name)
        shift=V(((i-1.5)*22.,0.,0.))
        meshes=[]
        for part,key in zip([p,l,r,b],['','_L','_R','_D']):
            part.finish()
            deliver(part.group,'Block_'+name+key,shift,meshes)
        # The game supplies demountable return walls. A muted proxy closes
        # these sides in the modelling file, excluded from the runtime stream.
        proxy=Parts(coll('Returns · '+name,container),shift)
        for s in (-1,1):
            box(proxy,s*(half-.173),1.488,-depth*.5,.339,2.973,depth,finish)
        box(proxy,0,1.488,-depth+.17,half*2,2.973,.338,finish)
        proxy.finish()
        eye=V((5.72,1.842,14.31)) if name!='SouthClock' else V((-6.679,1.842,13.65))
        camera('Street · '+name,shift+eye,shift+V((.0,.433*h+.641,-.73)),42.23)
        light('Yard',shift+V((-4.,8.,6.)),'afcbff',375.,4.,shift+V((0,2,0)))
        light('Facade',shift+V((.1,3.381,2.)),'ffbc78',122.,2.89,shift+V((0,1,0)))
        print('AUTHORED',name,len(meshes),flush=True)
    if stage=='inner':extras()
    W.shade_materials()
    sc.camera=bpy.data.objects.get('Street · '+builds[0][0])
    sc.world.node_tree.nodes.get('Background').inputs[1].default_value=.436
    save(LIBRARY/('UpperCity.blend' if stage=='inner' else 'Outworks.blend'))
if __name__=='__main__':build()
