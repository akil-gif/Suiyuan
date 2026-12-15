"""北廊 · 生活区 / Winter Garden
Front of No. 7 is +Z. The ground floor hinge and each casement are independent
batches. Upper masonry is constructed around the apertures, including the
returns into the old precast shell. Dimensions in metres, Y up on site.
"""
from pathlib import Path
import sys,math
sys.path.insert(0,str(Path(__file__).parent))
from boroughs import *

SPANS=(-6.389,-4.715,-.924,.924,4.715,6.389)
FOOT=4.403
SPRING=4.546
RISE=2.726
NC=24
FACADE=-35.1
# 1 = desk, 2 = tenement, 3 = frosted bathroom. 0 is unlit.
FLATS=((1,2,0,3),(0,0,1,2),(1,1,2,0),(0,3,0,1),
       (1,0,2,1),(0,2,0,0),(1,1,0,3),(0,3,1,2))
WINDOWS=(-3.705,-1.235,1.235,3.705)

def bell(p,x,y,z,top):
    # The steel skirt encloses the bulb from above. Leave the bottom open
    # so the light can reach the ground. All suspension loads meet a rib.
    p.rod('Cord',(x,top,z),(x,y+.21,z),.011,'Harness',8)
    p.rod('Clevis',(x,top-.17,z),(x,top,z),.028,'Steel',10)
    p.rod('Bayonet',(x,y+.129,z),(x,y+.258,z),.053,'Seam',16)
    profile=[(.049,.159),(.077,.159),(.092,.115),(.115,.085),(.241,.022),
             (.264,.002),(.264,-.02),(.258,-.021),(.256,-.002),(.239,.014),(.105,.077),(.055,.117)]
    for i,((r,h),(rr,hh)) in enumerate(zip(profile,profile[1:])):
        p.sheet('Spun enamel',24,1,lambda u,v:(x+(r+(rr-r)*v)*cos(TAU*u),y+h+(hh-h)*v,z+(r+(rr-r)*v)*sin(TAU*u)),
                'Blue' if i<5 else 'Steel' if i<8 else 'Coach')
    p.rod('Lamp ferrule',(x,y+.102,z),(x,y+.048,z),.062,'Gold',16)
    p.rod('Opaline shade',(x,y+.054,z),(x,y-.044,z),.069,'Filament',20,.094)
    p.rod('Opaline shade',(x,y-.044,z),(x,y-.127,z),.094,'Filament',20,.053)
    p.rod('Spun ring',(x,y-.13,z),(x,y-.146,z),.061,'Seam',16)
    for a in range(6):
        dx,dz=cos(a*TAU/6),sin(a*TAU/6)
        p.path('Lamp guard',[(x+dx*r,y+h,z+dz*r) for r,h in [(.124,.058),(.124,-.066),(.052,-.138)]],.004,'Steel',5)

def arch(u,z,off=.0):
    a=u*pi
    # Ellipse with parallel curves at constant normal distance. A simple
    # reduction of both radii would give an incorrect glazing seat at the hip.
    n=V((cos(a)/FOOT,sin(a)/RISE,0.)).normalized()
    return V((FOOT*cos(a),SPRING+RISE*sin(a),z))+off*n
def pier(p,s,z):
    x=s*FOOT
    p.loft('Cast shoe',[(x,.0,z,.374,.394,.026),(x,.087,z,.374,.394,.026),
          (x,.51,z,.294,.31,.025),(x,.565,z,.294,.31,.025)],'Cast',.007)
    for h,w,m in [(.569,.322,'Steel'),(.615,.254,'Seam'),(4.352,.265,'Steel'),(4.469,.318,'Seam')]:
        box(p,x,h,z,w,.048,w,m,.0054,name='Foot and cap')
    # Rolled steel web is readable from the approach, with two return flanges.
    box(p,x,2.558,z,.036,3.874,.211,'Blue',.004,name='Pier web')
    for side in (-1,1):
        box(p,x,2.556,z+side*.112,.208,3.862,.021,'Blue',.003,name='Pier edge')
        for k in [1,2,3]:
            for t in [-1,1]:
                p.rod('Riveted cheeks',(x+t*.059,.641+k*.061,z+side*.117),(x+t*.059,.641+k*.061,z+side*.136),.014,'Steel',8)
        box(p,x+.055*side,4.406,z,.018,.169,.206,'Steel')
    p.frame('Knee brace',(x-s*.047,3.571,z),arch(.125 if s>0 else .875,z,-.38),.106,.131,'Blue',.007)
    for side in [-1,1]:
        plate=[(x-s*.09,3.392,z+side*.084),(x-s*.584,4.35,z+side*.084),(x-s*.09,4.35,z+side*.084)]
        p.add('Triangular gusset',plate,[(0,1,2)],'Blue')
        for dx,dy in [(.146,3.678),(.146,4.247),(.39,4.249),(.146,3.983)]:
            p.rod('Rivets',(x-s*dx,dy,z+side*.071),(x-s*dx,dy,z+side*.103),.021,'Seam',8)
    # Conductor kept outside the wing instead of passing through its post.
    if abs(z)>6.:
        linepipe(p,[(x+s*.936,.09,z),(x+s*.608,.25,z),(x+s*.542,.4,z),(x+s*.542,4.386,z)],.067,'Oxide',False)
        for y in (.47,1.917,3.724):
            p.rod('Rainwater collar',(x+s*.542,y,z),(x+s*.542,y+.059,z),.081,'Steel',12)
            box(p,x+s*.316,y+.024,z,.328,.038,.037,'Seam')

def beam(p,z):
    for i in range(NC):
        for off,w,d,m in [(0.,.132,.15,'Blue'),(-.381,.087,.118,'Steel')]:
            a=arch(i/NC,z,off);b=arch((i+1)/NC,z,off)
            p.frame('Faceted arch',a,b,w,d,m,.005)
        p.frame('Lacing',arch(i/NC,z,-.038),arch((i+1)/NC,z,-.36),.043,.064,'Blue')
        if i%2==0:
            p.frame('Stanchion',arch(i/NC,z),arch(i/NC,z,-.353),.061,.081,'Blue')
        v=arch(i/NC,z,-.065)
        p.rod('Bolts',v+V((0,0,-.09)),v+V((0,0,.09)),.027,'Gold',7)
    # Seats carry snow on the outside of the glass only.
    for i in range(1,NC-1):
        a=arch(i/NC,z,.132);b=arch((i+1)/NC,z,.132)
        p.frame('Snap cap',a,b,.048,.084,'Steel',.004)
        if 4<=i<=19 and not (i in (5,12,14) and z<1):
            p.sheet('Drift on ribs',7,4,lambda u,v:arch((i+u)/NC,z+(v-.5)*.139,
                    .146+(.024+.011*sin(i+u*5.7+z)+.008*cos(u*13.1))*sin(v*pi)), 'Snow',True)

def glazed_span(p,z0,z1,k):
    lanes=math.ceil((z1-z0)/1.4)
    for l in range(lanes):
        a=z0+(z1-z0)*l/lanes
        b=z0+(z1-z0)*(l+1)/lanes
        for i in range(NC):
            t0=(i+.018)/NC;t1=(i+.982)/NC
            pts=[arch(t,z,.108) for t,z in [(t0,a+.017),(t0,b-.017),(t1,b-.017),(t1,a+.017)]]
            p.add('Thin glass',pts,[(3,2,1,0)],'ClearRoof')
            if l:
                p.frame('Glazing bar',arch(i/NC,a,.089),arch((i+1)/NC,a,.089),.048,.047,'Seam')
            if not l:
                p.frame('Glazing gasket',arch(i/NC,z0,.094),arch((i+1)/NC,z0,.094),.039,.144,'Seam')
            if 5<i<19 and R.random()>.63:
                # Broken wedges of refrozen snow tucked against the uphill seals.
                width=R.uniform(.094,.264)
                def crust(u,v):
                    w=v*width*(.77+.19*sin(9*u+i)+.23*cos(29*u+z0)+.08*sin(73*u))*sin(pi*u)**.4
                    q=pts[0].lerp(pts[3],u)
                    q.z+=w
                    q.y+=.006+.018*(1-v)*sin(u*pi)
                    return q
                p.sheet('Melt edge',13,3,crust,'Snow',True)
    for i in range(NC+1):
        q=arch(i/NC,z0,.093)
        p.frame('Longitudinal rail',q,arch(i/NC,z1,.093),.052,.057,'Steel',.003)
    for s in (-1,1):
        x=FOOT*s
        box(p,x,4.491,(z0+z1)*.5,.258,.192,z1-z0,'Blue',.006,name='Tie beam')
        # Raised side roofs clear both levels of projecting shop windows.
        # Upper bay drip cap is at y=6.04 incl. windblown snow.
        if k not in (0,4):
            box(p,x+s*.708,6.285,(z0+z1)*.5,2.308,.089,z1-z0,'Roof',.0,.085*s,'Flashing')
            box(p,s*6.245,6.435,(z0+z1)*.5,.072,.196,z1-z0,'Seam',name='Counter flashing')
            for zz in (z0,(z0+z1)*.5):
                p.frame('Outrigger',(s*3.807,6.116,zz),(s*6.266,6.302,zz),.106,.077,'Blue',.003)
        if k in (0,4):
            for n in (1,2):
                v0=arch((n+3)/NC,z0,-.081)
                v1=arch((n+5)/NC,z1,-.081)
                v0.x*=s;v1.x*=s
                p.rod('Tension diagonal',v0,v1,.013,'Steel',6)

def promenade(p):
    for j,z in enumerate(SPANS):
        for s in (-1,1):pier(p,s,z)
        beam(p,z)
        if j:glazed_span(p,SPANS[j-1],z,j-1)
        # Four pendants flanking the walkway, no optical stack down the axis.
        if j in (1,4):
            for i in (8,16):
                q=arch(i/NC,z,-.407)
                bell(p,q.x,4.767,z,q.y)
    for s in [-1,1]:
        box(p,s*3.888,6.12,.0,.267,.092,9.63,'Seam',.005,name='Valley')
        for z in (-6.389,6.389):
            p.rod('Sump',(s*(FOOT+.542),4.352,z),(s*(FOOT+.542),4.473,z),.091,'Steel',14,.141)
            q=math.copysign(4.715,z)
            p.path('Lead outlet',[(s*3.912,6.09,q),(s*3.919,5.918,q),(s*4.341,5.472,q),
                   (s*4.835,5.438,q),(s*4.945,5.237,q),(s*4.945,5.071,z),(s*4.945,4.458,z)],.067,'Oxide',12)
            p.frame('Outlet brace',(s*4.446,4.54,z),(s*4.941,4.98,z),.057,.083,'Blue',.003)
        # Caps and edge restraints terminate at the two end frames.
        for i in range(NC):
            p.frame('Gable stop',arch(i/NC,s*6.45,.062),arch((i+1)/NC,s*6.45,.062),.129,.044,'Blue',.004)
    pavement(p)

def pavement(p):
    # Tempered retaining course, slate flags and a trench drain. Keep the
    # crown below 13 mm so a boot can bridge the grout without floating.
    from random import Random
    r=Random(62148)
    p.prefix='Threshold · '
    for j in range(34):
        z=(j-16.5)*.3736
        n=12 if j%2 else 11
        for i in range(n):
            a=max(-4.008,(i-n/2)*.729)
            b=min(4.008,(i+1-n/2)*.729)
            w=b-a-r.uniform(.0038,.0082)
            h=r.uniform(.008,.012)
            x=(a+b)*.5
            p.box('Slate flag',(x,h-.034,z),(w,.068,.3688+r.uniform(-.002,.0009)),
                  'Plinth' if r.random()<.81 else 'Pavers',.0038,(0.,r.uniform(-.0024,.0024),0.))
    for s in [-1,1]:
        x=s*4.136
        for j in range(17):
            z=(j-8)*.7472
            box(p,s*4.398,.006,z,.267,.026,.739,'Cast',.003,name='Line of curbs')
            for edge in (-1,1):box(p,x+edge*.11,.0,z,.024,.025,.742,'Steel',.002,name='Drain channel')
            box(p,x,.0,z,.214,.009,.742,'Shadow',name='Catch basin')
            for f in range(14):
                zz=z+(f-6.5)*.0526
                box(p,x,.003,zz,.203,.021,.017,'Steel' if j%5 else 'Oxide',name='Drain slats')
            for i in range(3):
                box(p,s*(4.787+i*.563),.0,z,.552,.019,.738,'Plinth',.003,name='Curb setts')
    for m in range(280):
        x=r.choice([-1,1])*r.uniform(3.08,4.23)
        z=r.uniform(-6.27,6.27)
        d=r.triangular(.005,.044,.015)
        p.box('Gravel',(x,.0116,z),(d,d*r.uniform(.26,.53),.58*d),
              r.choice(['Steel','Timber','Cast','Seam','Ice']),.0,(r.random()*.21,r.uniform(-pi,pi),.24))
    p.prefix=''

def sash(p,x,y,z,w,h,kind,style,snow=True):
    # A rebated outward-facing frame. Each piece of glass ends at its own bead.
    # Leave the middle of the opening physically empty behind the glass.
    a=x-w/2; b=x+w/2
    low=y-h/2; top=y+h/2
    out=style
    for t in (a+.034,b-.034):
        box(p,t,y,z,.068,h,.136,out,.004,name='Rebate')
    for t in (low+.034,top-.034):
        box(p,x,t,z,w-.136,.068,.136,out,.004,name='Rebate')
    for t in (a+.087,b-.087):
        box(p,t,y,z-.026,.038,h-.136,.067,'Timber',.002,name='Liner')
    panes=3 if w>1.62 else 2
    uprights=[a+.105+(w-.21)*i/panes for i in range(panes+1)]
    mid=top-min(.356,h*.318)
    for vx in uprights[1:-1]:
        box(p,vx,y,z,.049,h-.136,.094,out,.003,name='Mullion')
    box(p,x,mid,z,w-.21,.046,.096,out,.003,name='Transom')
    for j,(xa,xb) in enumerate(zip(uprights,uprights[1:])):
        for n,(ya,yb) in enumerate([(low+.068,mid-.023),(mid+.023,top-.068)]):
            l=xa+(.0245 if j>0 else 0.);r=xb-(.0245 if j<panes-1 else 0.)
            c=(l+r)*.5
            pane(p,c,(ya+yb)*.5,z-.014,r-l,yb-ya,'MistPane' if kind==3 else 'ClearPane')
            if h<2.:
                for side in (-1,1):
                    box(p,c+side*((r-l)*.5-.008),(ya+yb)*.5,z+.006,.016,yb-ya,.019,out,.001,name='Putty bead')
                box(p,c,ya+.009,z+.006,r-l-.032,.018,.019,out,name='Putty bead')
    for ty in (.295,.655):
        p.rod('Hinge',(a+.081,low+h*ty,z+.065),(a+.081,low+h*ty+.079,z+.065),.011,'Steel',8)
    box(p,x,low-.037,.028,w+.192,.077,.359,'Cast',.006,name='Sloped sill')
    box(p,x,low+.009,.12,w+.148,.018,.204,'Seam',.003,name='Tin drip')
    if snow:
        # The old folded cornice crossed narrow sills and left a triangular
        # dark line. Seat the underside and roll the exposed edge inward.
        phase=x*1.731+y
        def roll(u,v):
            a=pi*v
            h0=.038+.008*cos(12*u+phase)+.006*sin(23*u-phase)+.003*cos(47*u)
            pad=min(1.,sqrt(max(0.,u*(1.-u)*38.)))
            return (x+(u-.5)*(w+.121),low+.018+h0*pad*sin(a),.111-.113*cos(a)*pad)
        p.sheet('Sill snow',27,7,roll,'Snow',True)
def unit(p,j,i,kind,w,h,y):
    x=WINDOWS[i]
    # For every lit home the source is 1.32 m behind the wall. The illuminated
    # recess includes a lintel, floor, coloured plaster and window dressings.
    floor=3.*j
    a=x-w*.5;b=x+w*.5
    lo=y-h*.5;hi=y+h*.5
    wall='Mortar' if i else 'Cast'
    if j in [3,6] and i>0:wall='Lime'
    def block(x0,x1,b0,b1,d=.315,m=wall):
        if x1>x0 and b1>b0:box(p,(x0+x1)*.5,(b0+b1)*.5,-d*.5,x1-x0,b1-b0,d,m,.005,name='Infill course')
    left=x-1.235 if i else -5.04
    right=x+1.235 if i<3 else 5.04
    block(left,a,floor+.132,floor+2.99)
    block(b,right,floor+.132,floor+2.99)
    block(a,b,floor+.132,lo)
    block(a,b,hi,floor+2.99)
    sash(p,x,y,-.132,w,h,kind,'Blue' if i==0 or j==3 else ('Steel' if j==6 else 'Timber'))
    if i<3:box(p,x+1.235,floor+1.561,-.958,.135,2.858,1.284,'Cast',name='Party wall')
    if i==0:
        # Half-landing and returning flight seen through the stair windows.
        for k in range(8):
            px=x+.811-.238*k
            py=floor+.22+.156*k
            box(p,px,py,-.955,.238,.095,.69,'Slab',.006,name='Landings')
            if k%2==0:box(p,px,py+.493,-.633,.021,.941,.025,'Seam',name='Baluster')
        p.frame('Handrail',(x+.894,floor+1.118,-.633),(x-.982,floor+2.354,-.633),.052,.05,'Timber',.008)
        for z in (-.727,-1.174):
            p.frame('Stair stringer',(x+.952,floor+.066,z),(x-.996,floor+1.343,z),.146,.092,'Steel',.004)
        box(p,x-1.142,floor+1.316,-.956,.339,.102,.687,'Slab',.003,name='Landing')
    else:
        # Cloth and shelves form individual silhouettes rather than a lit quad.
        for side in (-1,1):
            size=w*R.uniform(.138,.391)
            curtain(p,x+side*w*.51,lo-.136,-.434,size,h+.246,-side,j+1.47*i,('Linen','Felt','Bluecloth','Redcloth')[(j+2*i)%4])
        box(p,x,hi+.119,-.426,w+.126,.036,.037,'Steel',name='Curtain rod')
        if (i+j)%3!=1:
            box(p,x,lo+.038,-.643,w,.065,.668,'Boards',.003,name='Table')
            for b in range(4+(j+i)%4):
                xx=x-.38+.127*b
                z=-.648+R.uniform(-.07,.07)
                l=R.uniform(.089,.314)
                p.rod('Preserves',(xx,lo+.071,z),(xx,lo+.071+l,z),.051,('Blue','Lime','Shadow','Gold')[b%4],9)
                p.rod('Lid',(xx,lo+l+.071,z),(xx,lo+l+.089,z),.053,'Seam',9)
        if i==2 and j in [1,3,6]:
            for k in range(6):
                box(p,x,hi-.077-.084*k,-.332,w+.053,.056,.063,'Cut',name='Venetian')
    if kind:
        # A small source visible through upper sashes. Opaque user-facing walls
        # receive real falloff in Cycles from the corresponding practical light.
        dx=.342 if j%2 else -.398
        p.rod('Pull cord',(x+dx,floor+2.99,-1.239),(x+dx,floor+2.321,-1.239),.008,'Seam',6)
        p.rod('Opal',(x+dx,floor+2.321,-1.239),(x+dx,floor+2.276,-1.239),.127,'Steel',12,.206)
        p.rod('Opal',(x+dx,floor+2.276,-1.239),(x+dx,floor+2.225,-1.239),.114,'Filament' if kind!=3 else 'Heat',12,.081)
        # Shallow lit reveal on the far wall also shows in rasterised views.
        box(p,x,floor+1.485,-1.566,2.317,2.571,.019,['Cool','Warm','Steamglass','Steamglass'][kind],name='Lit plaster')
        box(p,x-.658,floor+1.569,-1.531,.584,.83,.021,'Boards',name='Print')
        box(p,x-.658,floor+1.569,-1.513,.482,.756,.015,'Linen',name='Print')
    else:box(p,x,floor+1.5,-1.57,2.317,2.734,.024,'Shadow',name='Return')

def balcony(p,x,y,w,j):
    box(p,x,y,.537,w,.141,1.074,'Cast',.012,name='Balcony')
    box(p,x,y+.081,.578,w-.07,.033,.964,'Boards',.003,name='Mat')
    box(p,x,y-.031,1.085,w+.048,.057,.073,'Steel',.004,name='Flashing')
    for s in (-1,1):
        t=x+s*(w*.5-.063)
        p.frame('Diagonal',(t,y-.553,.011),(t,y-.068,.824),.087,.067,'Blue',.004)
        box(p,t,y+.563,.496,.024,.937,.884,'Blue' if j%2 else 'Shutter',name='Side')
        box(p,t,y+1.055,.503,.071,.056,.96,'Steel',.006,name='Coping')
    n=int(w/.151)
    for k in range(n+1):
        t=x+(k/n-.5)*(w-.124)
        box(p,t,y+.564,.994,.047 if k%5==0 else .028,.982,.044,'Steel',name='Railing')
    for dy in (.129,.723,1.055):
        box(p,x,y+dy,.994,w-.069,.049,.062,'Blue',.005,name='Rail')
    if j in (1,4):
        for i in range(6):
            t=x+w*((i+.5)/6.-.5)
            box(p,t,y+.414,1.034,w/6-.015,.601,.026,'Blue' if i!=2 else 'RustBrick',.003,name='Windbreak')
        box(p,x-.396,y+.343,.397,.651,.492,.462,'Timber',.008,name='Chest')
        for d in (-1,1):box(p,x-.396+d*.223,y+.346,.632,.036,.49,.022,'Seam')
    elif j==2:
        for sign in (-1,1):
            t=x+sign*(w*.5-.102)
            p.rod('Clothes pole',(t,y+.881,.737),(t,y+2.19,.737),.021,'Seam',10)
        def line(u):
            return V((x+(u-.5)*(w-.204),y+2.124-.156*sin(pi*u),.737-.021*sin(pi*u)))
        p.path('Washing line',[line(i/24.) for i in range(25)],.006,'Harness',7)
        for k,(tone,span,ht) in enumerate([('Bluecloth',.231,.612),('Linen',.282,.917),('Redcloth',.197,.557)]):
            mid=(k+.5)/3.
            def fall(u,v):
                q=line(mid+(u-.5)*span)
                return q+V((.048*v*v,-ht*v,.041*sin(21*u+v*2.44)*v+.048*v*v))
            p.sheet('Washing',24,9,fall,tone,True)
            for sign in (-1,1):
                v=line(mid+sign*span*.466)
                box(p,*v,.021,.083,.021,'Timber')
    drift(p,x,y+1.09,.992,w-.079,.077,.044,True)
    drift(p,x,y+.08,1.064,w+.102,.125,.071,True)

def weatherfront(p):
    for j,modes in enumerate(FLATS,1):
        p.prefix='Floor %02d · '%(j+1)
        # Common slab and edge return form a closed box back to z=-1.60.
        box(p,0.,j*3+.061,-.8,10.7,.142,1.6,'Slab',.005,name='Floor')
        for s in (-1,1):
            box(p,s*5.195,j*3+1.561,-.8,.31,2.858,1.6,'Cast',.005,name='End reveal')
        for i,kind in enumerate(modes):
            w=(1.434,1.754,1.542,1.728)[i]
            h=2.122 if i==0 else 1.598 if i==2 or j%3 else 1.401
            y=3*j+(1.613 if i==0 else 1.662)
            unit(p,j,i,kind,w,h,y)
        if j in (1,4,7):balcony(p,2.476,3*j+.102,4.596,j)
        if j in (2,6):balcony(p,-1.205,3*j+.115,2.396,j)
        if j in (3,5,8):
            box(p,0.,3*j+.073,.117,10.61,.142,.248,'Cast',.012,name='Sun ledge')
            drift(p,0.,3*j+.159,.137,10.578,.245,.039,False)
    p.prefix=''
    box(p,0,27.11,-.8,10.7,.24,1.6,'Cast',.01,name='Roof closure')
    for x in (-4.856,-2.551,4.912):
        # Independent downpipes, expansion sockets, shoes and wall ties.
        p.path('Rainwater pipe',[(x,.124,.431),(x,.168,.374),(x,.233,.222),(x,.308,.177),
             (x,26.79,.177),(x,26.981,.266),(x,27.216,.312)],.064,'Oxide' if x<0 else 'Steel',14)
        for i in range(9):
            y=i*3+.641
            p.rod('Socket',(x,y,.177),(x,y+.085,.177),.079,'Seam',14)
            box(p,x,y+.044,.057,.061,.048,.114,'Steel',.005)
            for s in (-1,1):box(p,x+s*.087,y+.044,.058,.047,.048,.119,'Steel')
    # Single projecting entrance, waterproof fall into a turned drip edge.
    c=WINDOWS[0]
    for s in (-1,1):
        t=c+s*1.026
        p.frame('Door bracket',(t,1.993,.037),(t,2.568,1.079),.067,.089,'Steel',.006)
        box(p,t,2.28,.036,.11,.72,.061,'Seam',.003)
        p.frame('Door bracket',(t,2.657,.011),(t,2.575,1.319),.073,.091,'Steel',.006)
    box(p,c,2.691,.681,2.211,.114,1.367,'Blue',.009,name='Entrance')
    for n in range(14):
        t=c+(n-6.5)*.155
        p.frame('Standing seam',(t,2.843,.0),(t,2.749,1.374),.023,.042,'Steel',.003)
    box(p,c,2.704,1.362,2.229,.157,.053,'Steel',.004,name='Drip edge')
    drift(p,c,2.792,.696,2.192,1.331,.083,True)
    box(p,c,2.566,.726,.43,.129,.229,'Seam',.013,name='Bulkhead')
    box(p,c,2.486,.726,.37,.062,.184,'Filament',.019,name='Bulkhead')
    escutcheon(p,-2.184,1.769,.142,.411,.647,True)
    # Glazed canopy does not carry either utility. Cables return onto
    # steel insulators through the concrete end pier.
    for k in range(2):
        for x in (-5.091,-2.661,.217,2.406,5.167):
            p.rod('Porcelain tie',(x,3.251+k*.094,.001),(x,3.251+k*.094,.41),.023,'Seam',9)
            p.rod('Glaze',(x,3.251+k*.094,.349),(x,3.251+k*.094,.371),.046,'Coach',10)
        for xa,xb in zip((-5.091,-2.661,.217,2.406),(-2.661,.217,2.406,5.167)):
            p.path('Wire',[(xa+(xb-xa)*u,3.251+k*.094-.115*sin(pi*u),.384) for u in np.linspace(0,1,11)],.012,'Harness',6)

def door(p):
    # The original timber core (83 mm to the face) stays on the hinge.
    for i in range(10):
        x=(i-4.5)*.155
        box(p,x,1.168,.094,.153,2.311,.022,'Boards',.003,name='Tongue and groove')
    for s in (-1,1):
        box(p,s*.726,1.166,.124,.112,2.316,.039,'Blue',.005,name='Stile')
    for y,h in [(.128,.244),(.774,.107),(1.293,.141),(2.245,.162)]:
        box(p,0,y,.124,1.338,h,.039,'Blue',.005,name='Rail')
    box(p,0,.146,.151,1.519,.219,.011,'Steel',.004,name='Kick plate')
    box(p,.53,1.064,.133,.147,.326,.048,'Seam',.004,name='Lock')
    p.rod('Barrel',(.534,1.146,.151),(.534,1.146,.219),.029,'Gold',14)
    p.rod('Handle',(.534,1.146,.219),(.365,1.146,.219),.022,'Gold',12)
    box(p,0,1.608,.131,.292,.092,.028,'Seam',.004,name='Letter slot')
    box(p,0,1.618,.15,.26,.058,.01,'Gold',.003,name='Flap')
    for s in (-1,1):
        for y in (.109,.79,1.292,2.25):
            p.rod('Dome stud',(s*.711,y,.148),(s*.711,y,.172),.013,'Steel',9)

def build():
    sc=new_scene()
    R.seed(31719)
    for name,desc,fn,shift in [('North','North residence',weatherfront,(0,0,0)),
                              ('Promenade','North walk · glazed arcade',promenade,(0.,0.,13.97)),
                              ('NorthDoor','Night entrance',door,(-3.705,0,.017)),
                              ('NorthSash','Front lights',lambda p:sash(p,0,1.8525,-.142,1.5314,1.173,1,'Blue'),(8.,0.,0.))]:
        g=coll(desc)
        p=Parts(g)
        fn(p)
        p.finish()
        deliver(g,'Block_'+name,V(shift),[])
    W.shade_materials()
    for name in ['Pavers','Plinth']:
        m=bpy.data.materials.get(name)
        if not m:continue
        nodes=m.node_tree.nodes;wire=m.node_tree.links.new
        bs=nodes['Principled BSDF']
        coords=nodes.new('ShaderNodeTexCoord');coords.location=(-977,812)
        noise=nodes.new('ShaderNodeTexNoise');noise.location=(-696,807)
        wire(coords.outputs['Object'],noise.inputs['Vector'])
        noise.inputs['Scale'].default_value=2.9;noise.inputs['Detail'].default_value=7.
        ramp=nodes.new('ShaderNodeMapRange');ramp.location=(-417,814)
        ramp.inputs[1].default_value=.386;ramp.inputs[2].default_value=.629
        ramp.inputs[3].default_value=.086;ramp.inputs[4].default_value=.612
        wire(noise.outputs[0],ramp.inputs[0]);wire(ramp.outputs[0],bs.inputs['Roughness'])
        bs.inputs['Coat Weight'].default_value=.26
        bs.inputs['Coat Roughness'].default_value=.174
        bs.inputs['Coat IOR'].default_value=1.334
    for x in (-2.064506,2.064506):
        for z in (-4.715,4.715):
            light('Lamp',(x,4.568,13.97+z),'ffd39b',84.,.131,kind='POINT')
    for i in (0,1,3):light('Room',(WINDOWS[i]+.342,5.1,-1.13),'ffbc79',67.,.128,kind='POINT')
    camera('North · lintel',(-4.71,1.582,6.277),(.0,4.179,.0),43.11,7.86,6.3)
    camera('North · passage',(.437,1.62,21.697),(.038,3.891,10.046),58.416,12.35,7.1)
    save(LIBRARY/'North.blend')

if __name__=='__main__':build()
