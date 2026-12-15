"""Southern customs viaduct, heat exchangers and the high-level winter gallery."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from geo import *
from math import sin,cos,pi,sqrt
deck=[(-8.,0.,141.8),(-8.,11.6,114.),(-8.,13.,95.),(-8.,13.5,85.),(-6.3,14.,75.),(-2.2,15.9,65.),(0.,18.5,55.),(0.,19.,54.),(0.,30.,32.)]
rng=random.Random(437821)
def bridge_pier(g,x,y,z,width=1.):
    p=Parts(g,(x,0,z))
    h=y-1.682
    p.loft('Raised footing',[(0,-.139,0,2.284,2.949,.239),(0,.643,0,2.284,2.949,.239),
        (0,.886,0,2.026,2.733,.204),(0,1.027,0,2.026,2.733,.204)],'Plinth',.022)
    p.loft('Tapered column',[(0,.876,0,1.84,2.479,.174),(0,1.437,0,1.728,2.281,.126),
        (0,h-2.614,0,1.679,2.19,.114),(0,h-2.134,0,2.148,2.241,.137),
        (0,h-1.476,0,3.664,2.304,.164),(0,h-.845,0,6.972,2.403,.205),
        (0,h-.743,0,7.687,2.439,.144)],'Slab',.046)
    p.loft('Hammerhead',[(0,h-.899,0,7.354,2.497,.128),(0,h-.639,0,8.225,2.671,.193),
        (0,h-.158,0,8.225,2.671,.193),(0,h-.081,0,8.106,2.521,.141)],'Cast',.024)
    for k in range(1,int((h-2.56)/1.31)):
        level=1.18+k*1.285
        p.loft('Cold joint',[(0,level-.022,0,1.733,2.292,.171),(0,level+.003,0,1.732,2.295,.146)],'Plinth')
    for s in (-1,1):
        for i in [1.01,2.676]:
            for dy,w,th,material in [(-.041,1.03,.099,'Steel'),(.061,.82,.133,'Rubber'),(.159,.904,.078,'Steel'),(.241,1.069,.106,'Cast')]:
                p.box('Bearing plates',(s*i,h+dy,0),(w,th,1.096),material,.014)
        p.box('Frost on bearing ledge',(s*3.786,h-.045,0),(.386,.081,2.304),'Snow',.028)
        p.box('Form tie',(s*.441,h-3.57,1.097),(.127,.429,.083),'Steel',.006)
        for k in range(int(h/1.53)):
            level=1.77+1.29*k
            for u in [-.559,.559]:
                p.rod('Tie recess',(u,level,s*1.062),(u,level,s*1.161),.039,'Plinth',7)
        p.path('Drain head',[(s*3.73,h+.384,.845),(s*3.736,h-.473,1.378),(s*3.709,h-.947,1.47),
             (s*.67,h-2.566,1.289),(s*.672,1.217,1.278),(s*.687,.517,1.618),(s*.686,.241,1.692)],.074,'Oxide',12)
        for k in range(int((h-2.461)/1.379)):
            level=1.306+1.379*k
            p.rod('Clamp',(s*.67,level,1.278),(s*.67,level+.085,1.278),.088,'Silver',10)
            p.box('Clamp back',(s*.67,level+.04,1.164),(.079,.067,.196),'Steel')
        p.box('Seat plate',(s*.862,1.667,0.),(.038,.761,.778),'Oxide',.006)
        for i in range(3):p.box('Barricade paint',(s*.898,1.43+.195*i,0.),(.012,.065,.713),'Gold',0.,(.217,0,0))
    p.finish()

def deck_span(g,k,start,end):
    a=V(start);b=V(end)
    p=Parts(g)
    p.prefix=f'Span {k+1:02} · '
    n=max(1,round((b-a).length/2.673))
    for sign in (-1,1):
        def span(u,x,y):return a.lerp(b,u)+V((sign*x,y,0.))
        def section(name,profile,surface,u=.0,v=1.,bevel=0.):
            pts=[span(f,x,y) for f in (u,v) for x,y in profile]
            count=len(profile)
            faces=[tuple(range(count)),tuple(range(count*2-1,count-1,-1))]
            for i in range(count):
                j=(i+1)%count
                faces.append((i,i+count,j+count,j))
            if sign>0:faces=[face[::-1] for face in faces]
            p.add(name,pts,faces,surface,bevel)
        section('Box girder',[(0,-.032),(3.862,-.032),(4.122,-.262),(4.126,-.671),(3.782,-.804),
            (3.377,-1.082),(3.038,-1.378),(.0,-1.378)],'Cast',bevel=.021)
        section('Skirt',[(3.759,.183),(4.171,.183),(4.226,-.168),(4.162,-.938),(3.774,-.957)],'Slab',bevel=.019)
        section('Parapet shoe',[(3.75,.013),(3.77,.164),(3.893,.382),(4.138,.382),(4.173,.067)],'Plinth',bevel=.012)
        section('Snow lip',[(3.887,.384),(3.895,.454),(4.138,.459),(4.156,.375)],'Snow',bevel=.016)
        section('Drain flange',[(3.933,-.873),(4.243,-.875),(4.243,-1.037),(3.885,-1.014)],'Seam',bevel=.009)
        for x in [.779,2.836]:
            section('Longitudinal I beam',[(x-.183,-1.284),(x+.183,-1.284),(x+.182,-1.359),(x+.057,-1.373),
                   (x+.057,-1.43),(x+.183,-1.444),(x+.183,-1.518),(x-.183,-1.518),
                   (x-.183,-1.444),(x-.057,-1.426),(x-.057,-1.368),(x-.183,-1.35)],'Plinth')
        for x,dy,r in [(3.49,-1.059,.109),(3.77,-1.16,.057)]:
            p.rod('Cable trough',span(.0,x,dy),span(1.,x,dy),r,'Oxide' if r>.1 else 'Steel',10)
        for y,r,t in [(.713,.036,'Steel'),(1.165,.051,'Steel'),(1.208,.028,'Snow')]:
            p.rod('Tube rail',span(0,4.,y),span(1.,4.,y),r,t,11)
        for j in range(n):
            t=j/n
            p.box('Scupper band',span(t,4.186,-.384),(.156,1.223,.137),'Steel',.007)
            p.box('Rail shoe',span(t,4.,.417),(.243,.109,.219),'Oxide',.009)
            p.rod('Rail post',span(t,4.,.341),span(t,4.,1.183),.045,'Steel')
            for h in [-.786,-.168]:
                p.rod('Tie',span(t,4.24,h),span(t,4.292,h),.031,'Silver',6)
            p.rod('Mid baluster',span(t+.5/n,4.,.383),span(t+.5/n,4.,.731),.021,'Steel')
            p.box('Service bracket',span(t,3.593,-1.214),(.669,.071,.11),'Steel')
            p.rod('Brace',span(t,3.221,-.968),span(t,3.952,-1.234),.039,'Steel')
            if j%3==0:
                u,v=max(.0,t+.21/n),min(1.,t+.667/n)
                section('Lantern casing',[(4.112,-.396),(4.316,-.431),(4.338,-.701),(4.147,-.768)],'Seam',u,v,.014)
                section('Sodium tube',[(4.311,-.49),(4.359,-.516),(4.348,-.63),(4.211,-.682)],'Filament',u+.015/n,v-.015/n)
                p.box('Amber marker',span(t,4.,1.258),(.114,.096,.109),'Amber',.009)
            if j%2==1:
                for m in range(6):
                    u1=t+rng.uniform(-.031,.057)
                    length=rng.uniform(.077,.492)
                    p.rod('Underhung ice',span(u1,4.167,-.983),span(u1,4.159,-1.014-length),rng.uniform(.013,.034),'Ice',6,.003)
        for t in (0.,.5):
            p.box('Web stiffener',span(t,1.684,-1.387),(3.295,.196,.152),'Plinth',.009)
    p.finish()

def face(g,theta,sector):
    s,c=sin(theta),cos(theta)
    p=Parts(g,(s*54.,0.,c*54.),(c,0.,-s),(0,1,0),(s,0,c))
    p.prefix=f'Course {sector:02d} · '
    width=6.544
    p.loft('Battered face',[(0,.0,1.233,width-.166,1.877,.086),(0,4.,1.095,width-.23,1.313,.094),
          (0,24.937,.652,width-.276,.99,.069),(0,27.791,.551,width-.227,.924,.083)],'Slab',.023)
    u=3.098
    p.loft('Thrust spine',[(u,0,1.826,1.936,3.279,.22),(u,2.84,1.795,1.793,3.042,.194),
        (u,5.87,1.413,1.291,2.525,.167),(u,24.762,1.061,.958,1.861,.119),
        (u,27.51,.926,1.359,1.694,.169),(u,29.571,.87,1.391,1.615,.179)],'Cast',.039)
    p.loft('Flared plinth',[(u,-.061,2.022,2.211,3.288,.237),(u,1.11,2.022,2.211,3.288,.237),
                             (u,1.416,1.941,1.994,3.188,.211)],'Plinth',.02)
    for j in range(6):
        h=3.47+3.492*j
        p.box('Pour joint',(0,h,1.92-h*.028),(5.268,.038,.113),'Plinth')
        p.box('Tie', (u,h,3.179-h*.045),(.654,.217,.151),'Seam',.019)
        for x in [-2.341,-1.15,.0,1.15,2.341]:
            z=1.995-h*.034
            p.rod('Tie plugs',(x,h+.337,z-.29),(x,h+.337,z+.016),.064,'Plinth',7)
    if sector%3==0:
        p.rod('Heating riser',(-2.087,.26,2.753),(-2.087,26.,2.032),.173,'Oxide',10)
        for j in range(9):
            h=2.461+j*2.761
            p.box('Anchor',(-2.087,h,2.497-h*.028),(.624,.188,1.052),'Steel',.017)
        for k in range(2):
            h=8.723+11.63*k
            p.box('Intake frame',(.0,h,1.791),(3.366,2.471,.438),'Steel',.033)
            p.box('Vent shadow',(.0,h,2.028),(3.164,2.279,.075),'Shadow')
            for j in range(9):p.box('Vent slat',(.0,h+(j-4)*.231,2.136),(3.003,.075,.297),'Seam',.012,(.326,0.,0.))
    p.box('Gallery',(.0,27.818,1.151),(width+.122,.411,1.432),'Plinth',.014)
    p.box('Snow on gallery',(.0,28.033,1.177),(width+.122,.105,1.344),'Snow',.014)
    for i in range(7):
        dx=(i-3)*.827
        p.box('Gallery window',(dx,28.814,1.092),(.714,.577,.104),'Warm' if rng.random()>.151 else 'Cool')
        p.box('Gallery mullion',(dx,28.824,1.169),(.063,.691,.068),'Oxide')
    p.box('Copings',(.0,29.678,.81),(width+.24,.487,1.17),'Cast',.02)
    p.box('Cap snow',(.0,29.951,.811),(width+.288,.124,1.216),'Snow',.026)
    p.finish()

def gallery(g,sign):
    # The upper pipes and heat recovery galleries are cantilevered off
    # the outer frame. They clear the paths between the farm beds below.
    theta=sign*.347
    s,c=sin(theta),cos(theta)
    p=Parts(g,(50.34*s,.0,50.34*c),(c,0.,-s),(0,1,0),(s,0,c))
    p.prefix='East · ' if sign>0 else 'West · '
    y=35.36
    r=2.327
    length=16.78
    n=13
    def vertex(x,a,radius):return (x,y+radius*sin(a)*1.413,radius*cos(a))
    for j in range(n):
        lo=-length*.5+length*j/n;hi=lo+length/n
        for k in range(10):
            a=pi*k/10
            b=pi*(k+1)/10
            sheet='Steamglass' if k>=3 or (j+k)%7==0 else ('Warm' if k==1 else 'Amber')
            p.add('Arch lights',[vertex(lo,a,r),vertex(hi,a,r),vertex(hi,b,r),vertex(lo,b,r)],[(0,1,2,3)],sheet)
        p.box('Glazed stools',(.5*(lo+hi),y-.588,r-.041),(hi-lo-.054,1.202,.074),
              'Warm' if rng.random()<.712 else 'Steamglass')
        p.box('Clerestory sill',(.5*(lo+hi),y-1.29,r-.081),(hi-lo,.149,.397),'Steel')
    for j in range(n+1):
        x=-length*.5+length*j/n
        p.path('Curved glazing bar',[vertex(x,i*pi/28,r+.024) for i in range(29)],.063 if j%4 else .099,'Seam',8)
        for side in (-1,1):
            p.box('Stanchion',(x,y-.71,r*side),(.12,1.514,.125),'Steel')
        if j%3==0:
            # Supports fall on the parapet side of the farm instead of in the beds.
            p.box('Truss column',(x,31.812,1.776),(.257,3.8,.313),'Steel',.01)
            p.box('Base',(x,30.177,1.776),(.511,.354,.616),'Cast',.012)
            p.frame('Knee brace',(x,31.217,1.791),(x,33.607,.247),.159,.168,'Oxide')
            p.frame('Cantilever',(x,33.601,-2.36),(x,33.601,2.38),.191,.316,'Seam')
            if j<n-2:
                p.frame('Truss brace',(x,30.48,1.781),(x+length/n*3.,33.668,1.781),.119,.153,'Steel')
    for k in range(11):
        a=k*pi/10
        p.rod('Purlin',vertex(-length*.5,a,r+.043),vertex(length*.5,a,r+.043),.047,'Steel',8)
        if k in [3,4,5]:p.rod('Drift',vertex(-length*.5,a,r+.089),vertex(length*.5,a,r+.089),.046,'Snow',8)
    for end in (-1,1):
        x=length*.5*end
        for j in range(12):
            p.add('Fanlight',[(x,y,0.),vertex(x,j*pi/12,r),vertex(x,(j+1)*pi/12,r)],[(0,1,2)],'Warm' if j%3 else 'Steamglass')
            p.rod('End web',(x,y,0),vertex(x,j*pi/12,r+.066),.048,'Oxide')
        p.box('Base panel',(x,y-.677,.0),(.139,1.38,4.632),'Shutter')
    p.box('Truss deck',(0.,y-1.431,0.),(length+.487,.319,r*2+.32),'Cast',.043)
    p.box('Maintenance strip',(0.,y-1.276,2.497),(length+.483,.121,.46),'Snow')
    for h in [32.02,32.561]:p.rod('Heat return',(-length*.5,h,2.041),(length*.5,h,2.041),.216,'Oxide',14)
    p.finish()

def portal(g):
    p=Parts(g)
    for s in (-1,1):
        x=s*8.116
        p.loft('Gate jamb',[(x,.0,55.556,3.806,5.226,.459),(x,3.6,55.581,3.611,5.203,.401),
            (x,8.2,55.152,3.308,4.88,.372),(x,24.38,54.86,3.021,3.897,.289),
            (x,29.88,54.677,3.032,3.731,.274)],'Slab',.041)
        p.box('Riser core',(s*8.118,13.139,57.03),(.961,24.271,.248),'Seam',.031)
        for i in range(3):
            p.rod('Return mains',(s*(7.728+.322*i),.0,57.326),(s*(7.728+.322*i),27.624,57.326),.127,'Oxide',13)
        for i in range(8):
            p.box('Coupler',(x,1.23+i*3.47,57.35),(1.282,.249,.662),'Steel',.052)
        # Recessed entrance portals and a sequence of warm suspended luminaires.
        for j in range(4):
            u=s*(4.741+.161*j)
            z=56.90+j*.404
            p.frame('Shoulder',(u,24.756,z),(s*3.362,25.489,z),.382,.304,'Steel',.032)
            p.box('Guide rib',(u,21.586,z),(.253,6.45,.284),'Oxide',.026)
            p.box('Guide foot',(u,18.64,z),(.471,1.433,.452),'Cast',.046)
        for i in range(4):
            z=56.403-i*2.761
            p.box('Ceiling coffer',(s*2.214,24.974,z),(3.513,.342,.978),'Seam',.043)
            p.box('Drop light',(s*2.214,24.776,z),(1.669,.08,.52),'Filament',.018)
        p.box('Clearance signal',(s*4.867,23.447,58.343),(.467,1.431,.391),'Shadow',.042)
        for i in range(3):
            p.rod('Beacon',(s*4.867,23.03+i*.427,58.526),(s*4.867,23.03+i*.427,58.61),.148,'Amber' if i==1 else 'Seam',14)
        # A dogleg links the elevated winter garden to the buried circulation line.
        curve=[(s*5.61,29.75,52.4),(s*5.61,31.96,52.4),(s*5.73,32.46,52.4),(s*6.002,32.964,52.4),
           (s*6.331,33.28,52.4),(s*6.872,33.44,52.4),(s*9.169,33.45,51.187),(s*10.813,33.45,50.697)]
        p.path('District heat crossover',curve,.493,'Steel',20)
        for j in [0,2,4,5,6]:
            v=V(curve[j]);u=(V(curve[j+1])-v).normalized()
            p.rod('Sealing band',v-u*.064,v+u*.064,.569,'Oxide',17)
        p.box('Signal shelter',(s*6.294,30.809,54.152),(2.15,1.802,2.796),'Roof',.021)
        p.box('Signal window',(s*6.294,31.032,55.581),(1.726,.701,.136),'Warm')
        p.box('Shelter gutter',(s*6.294,31.794,54.152),(2.627,.174,3.464),'Seam',.017)
        p.box('Shelter drift',(s*6.294,31.921,54.152),(2.68,.17,3.439),'Snow',.047)
    p.box('Cornice',(.0,25.667,57.134),(9.996,.636,1.461),'Slab',.068)
    p.box('Heated guide',(.0,25.296,57.61),(6.366,.089,.37),'Amber')
    p.box('Overhead gallery',(.0,29.713,56.674),(13.07,.359,1.15),'Cast',.027)
    p.box('Cornice snow',(.0,29.916,56.675),(13.087,.139,1.145),'Snow',.033)
    p.finish()

def main():
    new_scene()
    root=coll('01 · Rampart and viaduct')
    bridge=coll('Thermal expansion spans',root)
    for i in range(7):
        deck_span(bridge,i,deck[i],deck[i+1])
    for i in range(1,6):bridge_pier(bridge,*deck[i])
    bridge_pier(bridge,*V(deck[1]).lerp(V(deck[2]),.51))
    publish(bridge,'Viaduct')
    wall=coll('Battered east and west gallery walls',root)
    for i in [*range(-10,-1),*range(2,11)]:face(wall,i*TAU/52.,i)
    portal(wall)
    publish(wall,'Rampart')
    glass=coll('Winter heat reclamation galleries',root)
    for side in [-1,1]:gallery(glass,side)
    publish(glass,'Winterhouse')
    camera('Arch · street level',(7.134,1.675,101.31),(-1.722,14.814,57.),61.,43.,6.)
    light('Winter sun',(17.,32.,107.),'dce8f8',1.73,1.,(0.,14.,55.),'SUN')
    light('Tungsten',(.0,22.,57.),'ffa955',1381.,1.714,kind='POINT')
    save(LIBRARY/'Viaduct.blend')
    if 'render' in ARGS:preview('Viaduct',1152,8)
if __name__=='__main__':main()
