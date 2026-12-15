"""North Seven. Reusable metre-scale furnishings for the homes above the arcade.
Source blocking and camera solve are in studio/plates/North-Seven-Study.md.
X right, Y up, +Z faces a person standing in the room.
"""
from pathlib import Path
import sys,random,math
sys.path.insert(0,str(Path(__file__).parent))
from refectory import *
CODES.update({'OakBrown':('5d4230','rough_wood',.45,.014),'OakDark':('4e372a','rough_wood',.46,.0),'OakHoney':('805634','rough_wood',.447,.0),'Page':('c7b289','worn_cracked_plaster',.784,.0),'PitchPine':('734424','rough_wood',.431,.0),
              'Crazed':('b3a692','worn_cracked_plaster',.813,.0),
              'DadoGreen':('384c44','worn_cracked_plaster',.662,.0),
              'QuiltBlue':('46516a','poly_wool_herringbone',.787,.0),
              'QuiltBinding':('746357','denim_fabric_06',.799,.0),
              'Kilim':('632e23','wool_boucle',.876,.0),
              'KilimBorder':('a07952','wool_boucle',.8,.0),
              'KilimInk':('45312a','wool_boucle',.889,.0),
              'Shade':('2c4633','rusty_painted_metal',.212,.139),
              'Chintz':('927461','poly_wool_herringbone',.786,.0)})
SCALE.update({'QuiltBlue':1.89,'QuiltBinding':2.3,'Kilim':1.87,'KilimBorder':1.87,'KilimInk':1.87,
              'DadoGreen':.576,'Crazed':.617,'PitchPine':.884,'Chintz':2.7})

def curved(p,name,points,r,mat,n=9):
    # A clamped Catmull-Rom spline prevents the flat mitres of a polyline.
    pts=[]
    knots=list(map(V,points))
    for i in range(len(knots)-1):
        a,b,c,d=[knots[max(0,min(len(knots)-1,j))] for j in range(i-1,i+3)]
        for j in range(5):
            t=j*.2
            pts.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    p.path(name,pts+[knots[-1]],r,mat,n)

def cushion(p,center,size,cloth,seed,air=.051,turn=.0):
    x,y,z=center
    w,h,d=size
    def perimeter(u,v):
        a=2*pi*u
        f=pi*(v-.5)
        t=math.copysign(abs(cos(a))**.32,cos(a))
        b=math.copysign(abs(sin(a))**.34,sin(a))
        lift=abs(cos(f))**.596
        billow=sin(f)
        ripple=sin(a*14.23+3.*v+seed)*.009+sin(a*27.-5.*v)*.004
        ripple*=.88+.4*cos(13*v+seed)
        dx=t*lift*w*.5
        dz=b*lift*d*.5
        y1=billow*h*.5+ripple*lift+air*sin(a*2+seed)*.22*lift
        return x+cos(turn)*dx-sin(turn)*dz,y+y1,z+sin(turn)*dx+cos(turn)*dz
    p.sheet('Stuffed fabric',64,13,perimeter,cloth,True)
    p.path('Rolled piping',[perimeter(i/76,.5) for i in range(77)],.0035,'QuiltBinding',5)

def bed(p):
    # Curved tube head and foot boards. All four ferrules end on the floor.
    for s in (-1,1):
        z=s*1.016
        upper=.921 if s>0 else 1.102
        curved(p,'Enamel tube',[(-.543,.009,z),(-.543,upper-.19,z),(-.534,upper-.061,z),(-.478,upper-.006,z),(-.314,upper,z),
                 (.316,upper,z),(.478,upper-.006,z),(.534,upper-.061,z),(.543,upper-.192,z),(.543,.009,z)],.024,'Seam',12)
        for x in [-.543,.543]:
            p.rod('Foot',(x,0.,z),(x,.051,z),.031,'Rubber',12)
            p.rod('Socket',(x,.294,z),(x,.385,z),.031,'Steel',12)
            p.rod('Rivet',(x,.335,z+.03*s),(x,.335,z+.043*s),.011,'Gold',8)
        for k in range(-3,4):
            p.rod('Spindle',(k*.131,.334,z),(k*.131,upper-.012,z),.0116,'Seam',9)
        bar(p,0.,.344,z,1.078,.057,.04,'Seam',.004)
        bar(p,s*.516,.335,.0,.041,.073,2.035,'Steel',.005)
    for i in range(14):bar(p,0.,.349,(i-6.5)*.141,1.021,.04,.121,'SnowFir',.002)
    p.loft('Mattress',[(0.,.361,0.,1.008,1.946,.066),(0.,.389,0.,1.069,1.986,.066),
        (0.,.49,0.,1.062,1.985,.061),(0.,.523,0.,.981,1.947,.075)],'Linen',.013)
    cushion(p,(-.048,.601,-.747),(.811,.178,.406),'Linen',.67,.023,-.104)
    # A quilt is thick and compresses in stitched channels. Both sides
    # hang independently over the mattress. Keep the metal board clear.
    def fold(u,v):
        xx=(u-.5)*1.573
        s=1 if xx>0 else -1
        extra=max(0.,abs(xx)-.489)
        l=min(1.,extra/.097)
        x=xx if not extra else s*(.489+.077*sin(l*pi*.5)+.024*(extra/.26)**2)
        dy=.072*(1.-cos(l*pi*.5))+max(.0,extra-.089)
        fall=.79+.177*cos(v*9.+s)+.169*sin(15.*v+s)
        drop=(extra/.26)**.55
        x+=drop*(.021*sin(v*27.+s*4)+.011*cos(v*49.+8*extra))
        z=-.492+1.452*v+.023*sin(7.*u+13*v)+.017*cos(16*u)*sin(13*v)
        crease=math.exp(-((v-.154+.035*sin(5*u))/.049)**2)
        s1=sin(pi*(xx+.2)*6.7)
        s2=sin(pi*z*6.46)
        tuft=.018*(abs(s1*s2)**.497)
        base=.562+.007*sin(37*u+9*v)+.011*sin(18*u-11*v)+.004*sin(71*v+32*u)
        y=base+tuft+.042*crease-dy*fall+.009*cos(21*v)
        return V((x,y,z))
    p.sheet('Down quilt',86,69,fold,'QuiltBlue',True)
    for edge in (0.,1.):
        for axis in (0,1):
            points=[fold(i/80,edge) if axis else fold(edge,i/80) for i in range(81)]
            p.path('Binding',points,.009,'QuiltBinding',8)
            p.sheet('Padded hem',80,3,lambda u,v: (fold(u,edge) if axis else fold(edge,u))-UP*.036*v,'QuiltBlue',bool(edge)==bool(axis))
    for m in range(1,9):
        p.path('Embroidery',[fold(k/48,m*.102)+UP*.0016 for k in range(49)],.0011,'QuiltBinding',4)
    curved(p,'Bedroll',[fold(u/36,.074)+UP*.046 for u in range(37)],.052,'QuiltBlue',10)


def chair(p):
    # Continuous steam bent hoop. Seat height 44 cm over the planks.
    for s in (-1,1):
        for t in (-1,1):
            curved(p,'Splayed legs',[(s*.192,.003,t*.196),(s*.162,.186,t*.151),(s*.158,.361,t*.145),(s*.151,.413,t*.144)],.019,'PitchPine',10)
    for y,radius,r in [(.171,.218,.012),(.388,.221,.018),(.416,.226,.012)]:
        p.path('Hoop',[(radius*cos(2*pi*i/38),y,radius*sin(2*pi*i/38)) for i in range(39)],r,'SnowFir',8)
    turn(p,'Dished seat',0,.0,0,[(.397,.001),(.397,.217),(.402,.226),(.426,.227),(.434,.214),(.422,.051),(.423,.001)],'TableOak',40)
    for span,y,z,bottom,r in [(.195,.896,-.276,.375,.019),(.123,.82,-.263,.416,.011)]:
        pts=[(-span*.84,bottom,-.138),(-span,.647,-.216),(-span*.908,y-.06,z+.012),(-span*.567,y-.011,z),
            (0.,y,z-.009),(span*.567,y-.011,z),(span*.908,y-.06,z+.012),(span,.647,-.216),(span*.84,bottom,-.138)]
        curved(p,'Bentwood loop',pts,r,'PitchPine',12)
    for s in (-1,1):
        curved(p,'Stay',[(s*.221,.391,-.022),(s*.226,.438,-.071),(s*.207,.491,-.134),(s*.189,.549,-.192)],.009,'Larch')
        for k in (-1,1):
            p.rod('Peg cap',(s*.158,.425,k*.142),(s*.158,.433,k*.142),.006,'Gold',9)
def table(p,stool=False):
    w,d,h=(.452,.318,.424) if stool else (1.361,1.046,.755)
    width,depth=w*.5-.093,d*.5-.086
    if stool:width+=.031;depth+=.03
    size=.046 if stool else .077
    for s in (-1,1):
        for t in (-1,1):
            x=s*width;z=t*depth
            p.loft('Leg',[(x*1.069,.0,z*1.076,size*.812,size*.812,.006),
                (x*1.066,.036,z*1.071,size*.84,size*.84,.006),
                (x,.596*h,z,size*.996,size*.996,.005),(x,h-.046,z,size,size,.006)],'PitchPine',.002)
            for y in (h-.096,h-.067):
                p.rod('Peg',(x,y,z),(x+s*size*.55,y,z),.006,'Milled',8)
        hewn(p,(-width,h-.098,s*depth),(width,h-.098,s*depth),.105,.036,'SnowFir',9,.00087,'Apron')
        bar(p,width*s,h-.099,0.,.035,.102,depth*2.,'PitchPine',.004)
        bar(p,width*s*1.037,.155,0.,.033,.036,depth*2.068,'Larch',.002)
    bar(p,0.,.157,0.,width*2.084,.052,.032,'PitchPine',.002)
    count=3 if stool else 7
    for i in range(count):
        z=d/count*(i+.5-count*.5)
        hewn(p,(-w*.5+R.uniform(-.003,.003),h-.024,z),(w*.5+R.uniform(-.003,.003),h-.024,z),.048,d/count-.002,'TableOak',17,.00086,'Worn planks')
        for s in (-1,1):
            x=s*(width+R.uniform(-.004,.004))
            p.rod('Countersink',(x,h-.002,z),(x,h+.00076,z),.0046,'Seam',9)
            p.rod('Slot',(x-.0028,h+.0008,z),(x+.0028,h+.0008,z),.00079,'Milled',5)
    if not stool:
        for i in range(3):
            x,z=R.uniform(-.511,.54),R.uniform(-.315,.334)
            a=R.uniform(2.81,5.31)
            p.path('Tea stain',[(x+.037*cos(a*k/19.),h+.00064,z+.037*sin(a*k/19.)) for k in range(20)],.00087,'DampFir',5)
def rug(p):
    w=3.347;d=2.417
    def coords(x,z):
        return V((x+.011*sin(3*z+.81*x),.009+.004*sin(x*13+2*z)*sin(z*11.46-3.24*x)+.012*(2*x/w)**24*cos(11*z)**6,z+.017*sin(x*4.21-z)))
    p.sheet('Woven carpet',64,47,lambda u,v:coords((u-.5)*w,(v-.5)*d),'Kilim',True)
    def tape(a,b,size,mat,y=.0017):
        A,B=V((a[0],0.,a[1])),V((b[0],0.,b[1]))
        tangent=(B-A).normalized().cross(UP)
        def strip(u,v):
            point=A.lerp(B,u)+tangent*(size*(v-.5))
            return coords(point.x,point.z)+UP*y
        p.sheet('Woven edge',int((B-A).length*19)+1,1,strip,mat,True)
    for k,ss,m in [(.037,.052,'KilimInk'),(.084,.018,'KilimBorder'),(.118,.04,'KilimInk'),(.227,.012,'KilimBorder'),(.267,.061,'KilimInk'),(.309,.012,'KilimBorder')]:
        x=w*.5-k;z=d*.5-k
        for s in (-1,1):
            tape((-x,z*s),(x,z*s),ss,m,k*.004+.0021)
            tape((s*x,-z),(s*x,z),ss,m,k*.004+.002)
    def medallion(x,z,r,m,y):
        for s in [-1,1]:
            for t in [-1,1]:tape((x-r*s,z),(x,z+t*r),.035*r+.007,m,y)
    for side in [-1,1]:
        for i in range(-8,9):medallion(i*.178,side*1.037,.042,'KilimBorder' if i%2 else 'KilimInk',.003)
        for i in range(-5,6):medallion(side*1.494,i*.174,.042,'KilimInk' if i%2 else 'KilimBorder',.003)
        for j in range(116):
            z=(j-57.5)*.0206
            origin=coords(w*.5*side,z)
            p.rod('Tassel',origin,(origin.x+side*R.uniform(.046,.089),.003,origin.z+R.uniform(-.011,.011)),.004,'Chintz',5,.002)
    for i in (-1.,0.,1.):
        for r,m in [(.439,'KilimInk'),(.391,'KilimBorder'),(.342,'KilimInk'),(.231,'KilimInk'),(.164,'KilimBorder')]:
            medallion(i*.846,0.,r,m,.0032)
        for v in [-.55,.55]:medallion(i*.846,v,.121,'KilimInk',.0033)


def lamps(p,desk=False):
    if desk:
        turn(p,'Heavy base',0,0,0,[(.0,.001),(.0,.112),(.01,.115),(.021,.114),(.03,.09),(.043,.087),(.059,.042),(.067,.035),(.068,.001)],'Shade',32)
        turn(p,'Switch',.052,.069,.056,[(.0,.001),(.0,.014),(.016,.013),(.016,.0)],'Gold',14)
        p.path('Cable',[(.0,.013,-.106),(-.147,.008,-.153),(-.163,.011,-.296),(-.189,.004,-.4),(-.172,-.066,-.456),(-.158,-.647,-.452)],.004,'Rubber',6)
        curved(p,'Gooseneck',[(0.,.05,0.),(-.017,.197,-.008),(-.116,.378,-.056),(-.106,.512,-.049),(-.036,.566,.0),(.049,.563,.006),(.118,.502,.025)],.011,'Gold',12)
        x,z,h=.118,.026,.345
        turn(p,'Emerald shade',x,h,z,[(.003,.159),(.016,.157),(.069,.139),(.114,.106),(.136,.054),(.14,.039),(.162,.032),(.163,.0)],'Shade',38)
        turn(p,'Rolled brass lip',x,h,z,[(.012,.156),(.008,.162),(.002,.163),(-.002,.16),(-.001,.153)],'Gold',40)
        turn(p,'Reflector',x,h,z,[(0.,.153),(.036,.136),(.091,.106),(.119,.024),(.12,.0)],'Pottery',38)
        turn(p,'Pearl bulb',x,h,z,[(-.014,.001),(-.009,.023),(.008,.037),(.042,.037),(.075,.017),(.098,.017)],'GlassBulb',24)
    else:
        # Socket at the ceiling; diffuser is open below, matching a real downlight.
        turn(p,'Ceiling rose',0.,2.831,0.,[(-.056,.012),(-.052,.048),(-.019,.073),(.011,.085),(.023,.076),(.024,.001)],'Seam',30)
        p.rod('Wire',(0.,2.781,0.),(0.,2.396,0.),.006,'Rubber',10)
        turn(p,'Socket',0.,2.169,0.,[(.122,.049),(.146,.056),(.18,.041),(.204,.031),(.235,.027),(.247,.014)],'Seam',24)
        turn(p,'Reflector enamel',0.,2.159,0.,[(0.,.226),(.037,.214),(.09,.17),(.108,.143),(.119,.1),(.131,.063),(.173,.056),(.187,.043),(.19,.002)],'Shell',48)
        turn(p,'Off-white liner',0.,2.159,0.,[(.002,.22),(.033,.204),(.087,.161),(.111,.106),(.12,.051),(.121,.006)],'Pottery',48)
        turn(p,'Rim',0.,2.159,0.,[(-.004,.223),(-.001,.23),(.005,.231),(.009,.224)],'Seam',40)
        turn(p,'Pearl',.0,2.171,0.,[(-.061,.001),(-.059,.022),(-.049,.036),(-.021,.052),(.012,.053),(.057,.032),(.089,.021),(.117,.016)],'GlassBulb',31)

def pipes(p):
    for i in range(-5,6):
        x=i*.09
        for j in (-1,1):
            z=j*.048
            p.loft('Enameled fin',[(x,.117,z,.06,.072,.02),(x,.154,z,.067,.077,.024),(x,.213,z,.046,.059,.021),(x,.713,z,.046,.059,.021),
                (x,.781,z,.069,.089,.026),(x,.821,z,.052,.072,.021)],'Brushed',.006)
        for y in (.143,.789):
            p.rod('Caps',(x,y,-.051),(x,y,.052),.038,'Brushed',13)
            p.rod('Nipple',(x-.05,y,0.),(x+.05,y,0.),.026,'Steel',10)
    for s in (-1,1):
        x=s*.364
        p.rod('Foot',(x,.143,0.),(x,.0,0.),.024,'Brushed',10,.041)
        p.rod('Bolt',(s*.5,.795,.0),(s*.527,.795,.0),.031,'Steel',6)
    for y,final in [(.789,.387),(.147,.044)]:
        curved(p,'Supply',[(-.499,y,0.),(-.647,y,0.),(-.737,y,-.009),(-.758,y-.073,-.007),(-.758,final,-.093),(-.768,final,-.156),(-.797,final,-.294)],.017,'Oxide',11)
        for x in (-.659,-.526):
            p.rod('Nut',(x-.02,y,0.),(x+.02,y,0.),.029,'Gold',6)
            p.rod('Thread',(x-.011,y,0.),(x+.047,y,0.),.021,'Brushed',14)
    p.rod('Valve stem',(-.592,.789,.0),(-.592,.872,.056),.015,'Gold',10)
    p.path('Painted valve',[(-.592+.065*sin(k*pi/12),.872+.021*cos(k*pi/12),.056-.058*cos(k*pi/12)) for k in range(25)],.008,'Oxblood',8)
    for j in range(3):
        a=j*2*pi/3
        p.rod('Valve arm',(-.592,.872,.056),(-.592+.063*sin(a),.872+.019*cos(a),.056-.054*cos(a)),.005,'Oxblood',6)

def curtain_pair(p):
    p.rod('Rail',(-.931,1.269,-.437),(.938,1.269,-.437),.011,'Seam',10)
    for x in [-.907,.907]:
        p.rod('Rod return',(x,1.269,-.322),(x,1.269,-.448),.012,'Brushed',8)
        p.rod('Finial',(x,1.269,-.438),(x*1.049,1.269,-.438),.017,'Gold',8,.023)
    for i in range(6):
        x=.87-i*.058
        p.path('Ring',[(x,1.263+.025*cos(k*pi*.2),-.435+.021*sin(k*pi*.2)) for k in range(11)],.003,'Gold',5)
    def panel(u,v):
        gather=.94-.47*math.exp(-((v-.354)/.211)**2)
        x=.903-.332*gather*u+.017*sin(v*11.+u*3.)
        y=.041+1.202*v+.013*cos(u*28.27+.55)*(1.-v)
        z=-.444+gather*.033*sin(u*28.27+v*.63)+.009*cos(u*59.6+v*4.)-.016*cos(v*12.2)
        return V((x,y,z))
    p.sheet('Curtain',34,32,panel,'Chintz')
    p.sheet('Lined back',34,21,lambda u,v:panel(u,v)+V((0.,0.,.004)),'Chintz',True)
    p.sheet('Tie back',21,6,lambda u,v:panel(u,.342+v*.031)-V((0.,0.,.008)),'QuiltBinding')
    p.path('Hem',[panel(k/47,.011) for k in range(48)],.003,'QuiltBinding',5)


def rack(p,var=0):
    for x in (-1.069,1.069):
        for z in (-.276,.276):
            hewn(p,(x,.0,z),(x,2.147,z),.068,.067,'SnowFir',12,.0017,'Upright')
            for k in range(5):
                y=.111+k*.489
                p.rod('Nail',(x,y,z+.033),(x,y,z+.042),.007,'Brushed',9)
    for k in range(5):
        y=.112+k*.488
        for j in (0,1,2):
            z=-.201+.201*j
            hewn(p,(-1.118,y,z),(1.118,y,z),.045,.198,'TableOak',11,.0022,'Shelf')
        bar(p,0.,y-.033,.272,2.164,.055,.037,'SnowFir',.004)
    bar(p,.08,.674,-.023,.041,1.164,.538,'SnowFir',.004)
    for side in (-1,1):
        bar(p,side*.518,1.087,-.293,1.011,.067,.03,'PitchPine',.003)
        bar(p,side*.52,1.602,-.295,1.042,.037,.03,'PitchPine',.003)
    def jar(x,y,z,size,m):
        turn(p,'Lidded jar',x,y,z,[(v*size,u*size) for v,u in [(0.,.004),(.0,.078),(.019,.09),(.171,.116),(.205,.098),(.223,.07),(.251,.073),(.266,.084),(.272,.083),(.277,.068),(.29,.065),(.294,.042),(.304,.042),(.309,.0)]],m,19)
        turn(p,'Jar rim',x,y,z,[(.266*size,.085*size),(.274*size,.085*size)],'SlateBlue',19)
    for j in range(3):
        cushion(p,(-.487,.205+.137*j,.032),(.863,.156,.499),('Felt','Linen','Redcloth')[j],.376*j,.014,-.062*j)
    for j in range(2):
        cushion(p,(-.495,.724+.176*j,.022),(.93,.184,.477),('Felt','QuiltBlue')[j],.757*j,.011,.027*j)
    for j in range(3):jar(.226+.287*j,.137,R.uniform(-.09,.111),1.13,('GlazeGreen','Pottery','SnowFir')[j])
    for j in range(8):
        pos=j*.103+.181
        bar(p,pos,.688,.051,.089,.11,.342,('Milled','GlazeGreen','PitchPine')[j%3],.008)
    x=-.974
    while x<-.126:
        w=R.uniform(.023,.061);h=R.uniform(.201,.331);z=R.uniform(-.061,.086)
        book=R.choice(['Oxblood','Linen','GlazeGreen','Felt','SnowFir'])
        bar(p,x+w*.5,1.116+h*.5,z,w,h,.237,book,.002,name='Binding')
        bar(p,x+w*.5,1.117+h*.5,z-.003,w-.008,h-.002,.209,'Linen',.002,name='Paper')
        for v in [.061,h-.044]:
            bar(p,x+w*.5,1.117+v,z+.118,w*.879,.007,.004,'Milled',name='Foil')
        x+=w+R.uniform(.001,.006)
    for j in range(3):
        for i in range(3 if j!=2 else 5):
            x=.206+j*.295
            z=.092+j*.009
            y=1.119+.026*i
            turn(p,'Bowl',x,y,z,[(.0,.042),(.01,.042),(.025,.072),(.067,.104),(.086,.108),(.087,.103),(.067,.099),(.026,.064),(.009,.001)],'Pottery',20)
            turn(p,'Blue rim',x,y,z,[(.074,.106),(.083,.109)],'SlateBlue',20)
    for j in range(6):
        if j==2:continue
        jar((j-2.5)*.329,1.598,.046,R.uniform(.681,1.25),('Pottery','SnowFir','Milled','Pottery','SlateBlue','Oxblood')[j])
    if var:jar(-.77,2.09,-.026,1.07,'Pottery')
    else:
        for j in range(2):
            cushion(p,(.499,2.136+.101*j,.0),(.877,.122,.444),('Linen','Felt')[j],.161*j,.012,-.079*j)

def washing(p):
    def line(u):return (0.,2.462-.163*4*u*(1.-u),3.091*(u-.5))
    p.path('Hemp line',[line(i/32) for i in range(33)],.005,'QuiltBinding',7)
    for edge in (0.,1.):
        p.rod('Tie',line(edge),(.931,2.589,(edge-.5)*3.247),.007,'QuiltBinding',6)
        p.rod('Hook',(.927,2.577,(edge-.5)*3.247),(1.173,2.602,(edge-.5)*3.247),.014,'Gold',8)
    for k,(at,length,w,surface) in enumerate([(.248,.469,.413,'Linen'),(.496,.753,.546,'Bluecloth'),(.761,.638,.479,'Felt')]):
        def drape(u,v):
            a=at+(u-.5)*w/3.091
            x,y,z=line(a)
            back=1 if v>.5 else -1
            t=abs(2*v-1)
            x+=back*(.012+.024*t)+.049*sin(15.*u+t*.737+k)*(.23+.786*t)+.027*sin(u*32.-t*.742)*t
            y-=length*t+.019*sin(u*17.31+k)*t
            z+=.017*t*cos(t*6.+u*3.)
            return V((x,y,z))
        p.sheet('Turned laundry',34,30,drape,surface)
        p.path('Felled seam',[drape(i/41,.015) for i in range(42)],.0029,'QuiltBinding',5)
        for u in [.077,.911]:
            x,y,z=drape(u,.5)
            for s in (-1.,1.):
                bar(p,x+.015*s,y-.016,z,.009,.082,.019,'Milled',.0015,(0.,.12,-s*.146),'Clothes peg')
            p.rod('Spring',(x,y,z-.012),(x,y,z+.012),.007,'Steel',8)
def roomfinish(p):
    # Model a real broken paint edge over the underlying rough lime.
    for phase in [0.,1.]:
        def coatline(u,v):
            x=(u-.5)*2.47
            a=sin(47*u+phase*3.21)+.4*sin(119*u)+.26*cos(227*u)
            return x,.061+v*(1.064+.018*a),-.368-.004*sin(u*31+v*4)-.002*cos(v*41+u*131)
        if not phase:p.sheet('Flaked dado',106,9,coatline,'DadoGreen',True)
    hewn(p,(-1.235,.119,-.384),(1.235,.119,-.384),.12,.027,'SnowFir',13,.002,'Skirting')
    for i in range(113):
        u=R.uniform(.0,1.)
        v=R.uniform(.61,1.) if i%3 else R.uniform(.05,1.)
        x,y,z=coatline(u,v)
        radius=R.uniform(.003,.021) if i%4 else R.uniform(.019,.046)
        vts=[]
        for j in range(7):
            r=radius*R.uniform(.398,1.)
            a=2*pi*j/7.
            vts.append((x+cos(a)*r,y+sin(a)*r*.726,z-.006))
        p.add('Chipped lime',vts,[(0,1,2,3,4,5,6)][::-1],'Crazed')


def teapot(p):
    turn(p,'Pot',0.,.0,.0,[(.0,.0),(.0,.045),(.007,.048),(.014,.064),(.043,.079),(.072,.081),(.092,.069),(.104,.049),(.112,.041),(.115,.04),(.115,.0)],'Pottery',40)
    turn(p,'Lid',0.,.0,.0,[(.116,.0),(.116,.046),(.122,.046),(.13,.025),(.132,.008),(.139,.009),(.143,.014),(.149,.014),(.154,.0)],'Pottery',32)
    turn(p,'Stripe',0.,.0,.0,[(.108,.045),(.112,.042),(.114,.043)],'SlateBlue',40)
    turn(p,'Stripe',0.,.0,.0,[(.119,.0465),(.122,.0466)],'SlateBlue',40)
    curved(p,'Loop',[(.067,.079,0.),(.096,.111,.0),(.129,.099,.0),(.124,.053,.0),(.098,.035,.0),(.068,.039,.0)],.0087,'Pottery',12)
    lip=[(-.047,.041,0.),(-.085,.056,.0),(-.108,.076,.0),(-.119,.113,.0),(-.15,.127,.0)]
    p.path('Spout',lip,.031,'Pottery',24,.0101)
    p.rod('Bore',(-.149,.126,.0),(-.151,.128,.0),.007,'Shadow',18)
    for j in range(8):
        a=j*pi*.25
        E=V((sin(a),0.,cos(a)))
        Q=V((cos(a),0.,-sin(a)))
        for i in range(4):
            def petal(u,v):
                t=i*pi*.5+v*.38
                h=.057+.021*u*sin(t)
                r=.08143-.006*((h-.061)/.027)**2
                return E*r+Q*(.0148*u*cos(t))+UP*h
            p.sheet('Underglaze flower',5,3,petal,'SlateBlue')

def boarding(p):
    # Measured interior of North Seven. Each plank has end grain, fasteners
    # at joists and half-lapped stagger. Floor top +.056, outside at .000.
    rng=random.Random(21846)
    for is_top in (False,True):
        n=31 if is_top else 55
        step=8.34/n
        y=2.84 if is_top else .0418
        for i in range(n):
            left=-5.016
            z=-4.17+(i+.5)*step
            while left<5.01:
                right=min(5.016,left+(.588+(i*3)%5*.414 if left< -5.0 else rng.uniform(1.83,3.27)))
                if 5.016-right<.47:right=5.016
                a=left+.0019
                b=right-.0019
                mat=rng.choice(['OakDark','OakBrown','OakBrown','OakHoney','OakBrown','OakDark']) if not is_top else 'OakBrown'
                hewn(p,(a,y,z),(b,y,z),.028,step-.0028,mat,6,.00054,'Ceiling' if is_top else 'Floor')
                if not is_top:
                    for x in (a+.041,b-.052):
                        for t in (-1.,1.):
                            if rng.random()>.08:p.rod('Floor nail',(x,y+.012,z+t*.043),(x,y+.0144,z+t*.043),.003,'Steel',6)
                    for k in range(rng.randrange(3)):
                        x=rng.uniform(a+.013,b-.083)
                        w=rng.uniform(.016,.077)
                        q=rng.uniform(z-.048,z+.048)
                        p.add('Scratches',[(x,y+.0146,q+.001),(x+w,y+.0147,q+.005),(x+.01,y+.0146,q-.0004)],[(2,1,0)],'Milled')
                left=right
    for x in (-4.973,4.973):
        for z in (-4.119,4.119):
            bar(p,x,1.429,z,.08,2.762,.082,'PitchPine',.004)
    for z in (-2.79,0.,2.79):
        for s in (-1,1):
            bar(p,4.834*s,2.702,z,.405,.079,.23,'SnowFir',.008)
            bar(p,4.806*s,2.561,z,.426,.073,.11,'PitchPine',.004,(0.,0.,-.653*s))
    # Dated calendar: paper curves out at the bottom and on the loose leaf.
    def paper(u,v):
        return (-2.474+.312*(u-.5),1.342+v*.433+.008*sin(u*6)*max(0.,.26-v),-4.136+.037*(1.-v)**4+.005*cos(7*u+3*v))
    p.sheet('Tear-off calendar',33,48,paper,'Page')
    bar(p,-2.474,1.791,-4.13,.323,.038,.028,'Oxblood',.002)
    # Bend every glyph to follow the same sheet; a plane in front
    # of this paper visibly clips the dates on the curled lower half.
    from heating import label
    def printed(v):
        return V(paper(v.x/.312+.5,v.y/.433))+V((0.,0.,.00054+v.z))
    def row(text,x,y,size,red=False):
        label(p,'Calendar print',text,(x,y,0.),size,'Oxblood' if red else 'KilimInk',
              depth=.0,condense=.921,surface=printed)
    row('十二月',-.069,.375,.045,True)
    row('12',.082,.373,.093,True)
    row('北 七 供 暖 站',-.068,.327,.0185)
    for y in (.293,.25,.022):
        p.path('Rule',[printed(V((.137*i/16,y,.0))) for i in range(-16,17)],.00071,'Oxblood',5)
    for i,c in enumerate('一二三四五六日'):
        row(c,(i-3)*.039,.273,.021,i>=5)
    for day in range(1,32):
        j,i=divmod(day,7)
        row(str(day),(i-3)*.039,.225-.044*j,.0283,i>=5)
    p.path('Pencil',[printed(V((-.039+.017*cos(t*pi/18),.093+.017*sin(t*pi/18),.00039))) for t in range(38)],.00083,'Oxblood',5)
    p.rod('Nail',(-2.474,1.797,-4.139),(-2.474,1.797,-4.108),.008,'Brushed',10)
    for j in range(4):
        # Chamfered threshold and sprung strip above the four bays.
        x=(j-1.5)*2.47
        bar(p,x,2.658,-4.139,2.473,.032,.046,'SnowFir',.002)
    for j in range(10):
        x=(j-4.5)*.982
        bar(p,x,2.668,-4.122,.054,.078,.063,'Steel',.004)
    for j in range(3):
        p.rod('Conduit',(-5.,2.616+j*.038,-4.118),(5.,2.616+j*.038,-4.118),.012,'Oxide' if j==0 else 'Seam',9)

def fibre_detail():
    for name,base in [('OakBrown',.72),('OakDark',.76),('OakHoney',.719),('Kilim',.827),('KilimBorder',.847),('KilimInk',.847),
                       ('DadoGreen',.806),('QuiltBlue',.778),('Chintz',.552),('Page',.836),('PitchPine',.634),('Shade',.831)]:
        m=bpy.data.materials.get(name)
        if not m:continue
        n=m.node_tree.nodes;link=m.node_tree.links.new
        bs=n.get('Principled BSDF')
        port=bs.inputs['Base Color']
        mix=n.new('ShaderNodeMixRGB');mix.location=(60,770);mix.label='Dye concentration'
        mix.inputs[0].default_value=base
        if port.is_linked:link(port.links[0].from_socket,mix.inputs[1])
        mix.inputs[2].default_value=(*lin(CODES[name][0]),1.)
        # Keep natural fibres and the plank grain visible in diffuse light.
        grain=n.new('ShaderNodeTexNoise');grain.location=(-437,1180)
        grain.inputs['Scale'].default_value=96.5 if name.startswith('Kilim') else 8.63
        grain.inputs['Roughness'].default_value=.8;grain.inputs['Detail'].default_value=5.3
        tex=n.new('ShaderNodeTexCoord');tex.location=(-954,1257)
        link(tex.outputs['Object'],grain.inputs[0])
        amp=n.new('ShaderNodeMath');amp.operation='MULTIPLY_ADD';amp.location=(-87,1058)
        amp.inputs[1].default_value=1.27;amp.inputs[2].default_value=.25
        link(grain.outputs[0],amp.inputs[0])
        pigment=n.new('ShaderNodeVectorMath');pigment.operation='SCALE';pigment.location=(389,715)
        link(mix.outputs[0],pigment.inputs[0]);link(amp.outputs[0],pigment.inputs['Scale']);link(pigment.outputs[0],port)
        if name.startswith('Kilim'):bs.inputs['Sheen Weight'].default_value=.051

def make():
    new_scene()
    R.seed(650);W.R.seed(127)
    main=coll('Lodging')
    jobs=[('Cot',bed),('Chair',chair),('KitchenTable',table),('Stool',lambda p:table(p,True)),('Rug',rug),
          ('Lamp',lambda p:lamps(p,True)),('Pendant',lamps),('Radiator',pipes),('Muslin',curtain_pair),
          ('Shelves',rack),('Line',washing),('Dado',roomfinish),('Teapot',teapot),('Boarding',boarding)]
    for i,(name,run) in enumerate(jobs):
        group=coll(name,main)
        p=Parts(group)
        run(p)
        p.finish()
        deliver(group,'Block_'+name,V(((i%4-1.5)*4.,0.,4.*(i//4-1))),[])
    weather()
    for key in ('Kilim','KilimBorder','KilimInk','QuiltBlue','QuiltBinding','Chintz'):
        m=bpy.data.materials.get(key)
        if not m:continue
        bs=m.node_tree.nodes.get('Principled BSDF')
        if bs:bs.inputs['Sheen Weight'].default_value=.174
    fibre_detail()
    camera('Pieces',(5.33,11.721,14.778),(.0,.5,1.71),61.1)
    save(LIBRARY/'Lodging.blend')
if __name__=='__main__':make()
