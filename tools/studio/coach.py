"""Short wheelbase 03 municipal bus. Local forward -Z. All dimensions in m."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from source_geometry import *
from geo import Parts, coat
from math import pi,cos,sin
AXLES=(-1.748,1.648)
GLAZE=(-2.594,-1.152,-.138,.787,1.693,2.578)

def hull(p):
    p.box('Underframe',(0,.618,0),(1.389,.438,5.226),'Seam',.068)
    p.box('Saloon floor',(-.171,.814,0),(1.666,.107,5.308),'Rubber',.036)
    p.box('Threshold',( .815,.811,1.247),(.331,.151,2.841),'Rubber',.021)
    p.box('Cab deck',(.811,.797,-1.848),(.376,.162,1.361),'Rubber',.017)
    for k in range(3):
        x=.971-.127*k
        p.box('Entry riser',(x,.424+.166*k,-.649),(.14,.156,.873),'Seam',.012)
        p.box('Tread',(x,.505+.166*k,-.649),(.158,.033,.892),'Rubber',.007)
        p.box('Anti-slip',(x+.072,.521+.166*k,-.649),(.018,.012,.888),'Gold')
    for s in (-1,1):
        p.box('Chassis',(.619*s,.434,0),(.126,.237,5.298),'Seam',.027)
        p.rod('Heat exchanger',(.552*s,.378,-1.25),(.552*s,.378,1.267),.067,'Steel',10)
        for z in AXLES:
            p.box('Wheel housing',(.863*s,.943,z),(.425,.123,1.012),'Seam',.042)
            p.box('Splash guard',(.703*s,.647,z),(.05,.539,1.096),'Rubber',.018)
            p.box('Mud flap',(.912*s,.342,z+.552),(.362,.429,.038),'Rubber',.012,(-.071,0,0))
            p.box('Clamp',(.902*s,.458,z+.56),(.363,.036,.058),'Steel',.005)
            ts=[pi*j/30 for j in range(31)]
            p.sheet('Arch pressing',1,30,lambda u,v:(s*1.058,(.44+.517*sin(pi*v))*(1-u)+1.008*u,z+.517*cos(pi*v)),'CoachBlue',s>0,False)
            p.path('Wheel moulding',[(s*1.067,.44+.514*sin(t),z+.517*cos(t)) for t in ts],.031,'Rubber')
            p.path('Rolled lip',[(s*1.078,.44+.548*sin(t),z+.552*cos(t)) for t in ts],.012,'Silver')
            p.sheet('Arch liner',1,20,lambda u,v:(s*(.711+u*.349),.438+.501*sin(pi*v),z+.508*cos(pi*v)),'Shadow',s>0)
    for z in AXLES:p.rod('Axle',(-.989,.437,z),(.989,.437,z),.097,'Seam',12)
    p.path('Silencer',[(.421,.423,1.647),(.432,.287,2.149),(.713,.281,2.432),(.713,.233,2.728)],.053,'Steel',12)
    for s in (-1,1):
        bottom=[(-2.639,-2.262),(-1.235,1.132),(2.163,2.637)]
        if s>0:bottom[1:2]=[(-1.235,-1.107),(-.194,1.132)]
        for a,b in bottom:
            z=(a+b)*.5
            p.box('Lower skirt',(1.022*s,.723,z),(.075,.571,b-a),'CoachBlue',.015)
            p.box('Rock guard',(1.061*s,.472,z),(.018,.068,b-a),'Seam',.002)
            if b-a>.93:
                count=round((b-a)/.793)
                for j in range(count):
                    zz=a+(j+.5)*(b-a)/count
                    p.box('Side panel',(1.061*s,.748,zz),(.012,.403,(b-a)/count-.019),'Seam',.005)
                    p.box('Side panel',(1.069*s,.746,zz),(.012,.385,(b-a)/count-.033),'CoachBlue',.005)
                    p.box('Latch',(1.081*s,.896,zz),(.015,.044,.107),'Steel',.005)
        for a,b in ([(-2.631,-1.106),(-.194,2.631)] if s>0 else [(-2.631,2.631)]):
            z=(a+b)/2
            for y,d,x,w,m in [(1.025,.082,1.02,.08,'CoachBlue'),(1.089,.069,1.015,.102,'Coach'),
                               (1.304,.383,1.007,.102,'Coach'),(1.399,.047,1.06,.02,'CoachBlue'),
                               (1.478,.062,1.046,.072,'Seam'),(1.483,.014,1.082,.009,'Silver'),
                               (1.506,.024,1.041,.068,'Snow'),(1.048,.022,1.065,.017,'Gold')]:
                p.box('Waist moulding',(s*x,y,z),(w,d,b-a),m,.004)
            for i in range(round((b-a)/.203)):
                zz=a+.088+.203*i
                p.rod('Coach bolts',(s*1.056,1.141,zz),(s*1.068,1.141,zz),.009,'Steel',6)
        for z in (-2.44,2.41):
            p.box('Reflex',(1.068*s,.787,z),(.026,.082,.147),'Seam',.011)
            p.box('Side marker',(1.085*s,.787,z),(.014,.053,.113),'Amber',.006)
        for j in range(6):
            p.box('Air slots',(1.069*s,.584+.053*j,2.319),(.032,.023,.174),'Seam',.003,(0,0,-.183*s))
        for i,z in enumerate(GLAZE):
            width=.106 if i==1 or i==2 else .081
            p.box('Glass post',(s*1.016,2.073,z),(.097,1.163,width),'Coach',.013)
            p.box('Post cap',(s*1.069,2.081,z),(.015,1.11,width*.64),'Coach',.004)
            if i>=len(GLAZE)-1 or s>0 and i==1:continue
            a=z+.049;b=GLAZE[i+1]-.049
            c=(a+b)*.5
            for h in (1.537,2.598):
                p.box('Glazing rubber',(s*1.038,h,c),(.066,.052,b-a+.02),'Rubber',.01)
            for zz in (a+.009,b-.009):
                p.box('Glazing rubber',(s*1.042,2.069,zz),(.041,1.069,.037),'Rubber',.009)
            p.box('Sliding light',(s*1.046,2.328,c),(.05,.032,b-a),'Seam',.005)
            p.box('Window latch',(s*1.074,2.338,c),(.026,.053,.107),'Silver',.003)
            p.box('Vent post',(s*1.058,2.473,c),(.027,.271,.022),'Silver',.004)
            p.rod('Interior rail',(s*.975,1.649,a),(s*.975,1.649,b),.016,'Steel')
        for d in (-1,1):
            p.box('Corner panel',(s*.963,.971,d*2.628),(.192,1.075,.196),'CoachBlue',.043)
            p.box('Wrap',(s*.967,1.263,d*2.631),(.198,.461,.186),'Coach',.034)
            p.box('Pillar',(s*.963,2.048,d*2.637),(.185,1.206,.174),'Coach',.043)
    p.loft('Header',[(0,2.597,0,2.111,5.456,.121),(0,2.701,0,2.188,5.53,.129)],'Coach',.018)
    p.loft('Drip moulding',[(0,2.682,0,2.215,5.588,.144),(0,2.742,0,2.202,5.566,.148)],'CoachBlue',.012)
    p.loft('Crown',[(0,2.738,0,2.186,5.568,.133),(0,2.814,0,2.103,5.467,.181),
        (0,2.877,0,1.896,5.292,.238),(0,2.916,0,1.565,5.073,.216)],'Coach',.034)
    p.loft('Snow cap',[(0,2.815,.037,2.032,5.381,.187),(0,2.924,.054,1.987,5.22,.251),
        (-.013,2.963,.069,1.688,4.918,.25)],'Snow',.028)
    p.loft('Heater plenum',[(0,2.941,.616,1.429,1.662,.074),(0,3.113,.616,1.44,1.624,.078),
        (0,3.153,.616,1.362,1.521,.072)],'Steel',.022)
    p.box('Frost',(0,3.161,.618),(1.384,.078,1.59),'Snow',.031)
    for s in (-1,1):
        for i in range(16):
            p.box('Heater louvers',(.719*s,3.035,.053+.072*i),(.017,.108,.036),'Seam',.003,(-.18,0,0))
        for z in (-2.428,-.682,1.461,2.371):
            p.box('Roof gutter',(.976*s,2.847,z),(.131,.119,.074),'Steel',.01)
        p.rod('Snow rail',(s*.979,2.928,-2.484),(s*.979,2.928,2.407),.02,'Silver',10)
        for z in (-2.427,-1.56,1.638,2.386):
            p.box('Height marker',(s*1.091,2.729,z),(.046,.071,.133),'Amber',.012)
    for i in range(10):p.box('Raised bead',(0,2.959,-2.321+i*.208),(1.631,.044,.051),'Snow',.019)

def ends(p):
    for d in (-1,1):
        p.box('Bulkhead',(0,.954,d*2.636),(1.856,1.04,.177),'CoachBlue',.033)
        p.box('Apron',(0,1.26,d*2.664),(1.909,.452,.143),'Coach',.026)
        p.box('Screen seal',(0,1.522,d*2.694),(1.877,.086,.093),'Rubber',.014)
        p.box('Mullion',(0,2.053,d*2.699),(.043,1.069,.059),'Rubber',.009)
        p.box('Mullion strip',(0,2.058,d*2.732),(.013,1.069,.016),'Silver',.003)
        p.box('Drained header',(0,2.577,d*2.697),(1.819,.079,.075),'Rubber',.012)
        p.box('Windscreen frost',(0,1.544,d*2.724),(1.759,.044,.069),'Snow',.012)
        p.box('Destination box',(0,2.588,d*2.748),(1.393,.302,.109),'Coach',.033)
        p.box('Print backing',(0,2.588,d*2.813),(1.335,.248,.027),'Shadow',.018)
        p.box('Bumper liner',(0,.616,2.707*d),(2.052,.209,.183),'Rubber',.035)
        p.box('Bumper',(0,.633,2.743*d),(2.129,.134,.176),'Steel',.032)
        p.box('Rub strip',(0,.646,2.834*d),(2.061,.059,.017),'Rubber',.007)
        p.box('Plate',(0,.632,2.844*d),(.494,.178,.033),'BlackGlass',.009)
        p.box('Recess',(0,.983,2.737*d),(1.161,.421,.044),'Shadow',.026)
        for j in range(7):
            p.box('Louver',(0,.813+.058*j,2.77*d),(1.09,.019,.052),'Silver' if j==6 else 'Steel',.006,(d*.188,0,0))
        for s in (-1,1):
            p.box('Headlight recess',(.774*s,.924,2.738*d),(.372,.235,.09),'Seam',.044)
            p.box('Deceleration pad',(.687*s,.61,2.82*d),(.126,.229,.101),'Rubber',.023)
            p.rod('Draw pin',(.674*s,.42,2.747*d),(.674*s,.417,2.796*d),.066,'Seam')
            p.box('Screen gasket',(.882*s,2.063,d*2.697),(.071,1.014,.055),'Rubber',.012)
            p.box('Marker',(.771*s,2.689,d*2.759),(.093,.047,.043),'Amber',.012)
            p.rod('Hex bolt',(s*.213,.68,2.861*d),(s*.213,.68,2.872*d),.009,'Steel',6)
    for s in (-1,1):
        p.path('Mirror boom',[(s*1.013,2.569,-2.523),(s*1.172,2.566,-2.734),
            (s*1.219,2.506,-2.833),(s*1.227,2.239,-2.824)],.021,'Seam')
        p.box('Wing mirror',(s*1.227,2.234,-2.819),(.173,.337,.083),'Rubber',.03,(0,-.331*s,0))
        p.box('Rear view',(s*1.218,2.233,-2.775),(.146,.301,.014),'Silver',.006,(0,-.331*s,0))
        p.box('Visor',(.92*s,1.252,-2.716),(.182,.1,.087),'Seam',.016)
        p.box('Window defrost',(.718*s,1.382,-2.739),(.391,.027,.039),'Silver',.004)
        p.box('Side badge',(.491*s,2.754,-2.767),(.124,.056,.091),'Amber',.017)
        p.box('Tail reflector',(.921*s,1.238,2.734),(.129,.092,.049),'Paint',.017)
    p.rod('Emblem',(0,1.345,-2.73),(0,1.345,-2.764),.079,'Gold',24)
    p.rod('Emblem inset',(0,1.345,-2.765),(0,1.345,-2.769),.058,'Seam',24)
    for i in (-1,0,1):p.box('Emblem bar',(0,1.345+.023*i,-2.771),(.084-.021*abs(i),.01,.012),'Silver')

def cabin(p):
    for sign in (-1,1):
        p.box('Luggage rack',(sign*.831,2.369,.988),(.305,.033,2.941),'Steel',.01)
        for z in (.022,1.228,2.377):
            p.rod('Rack brace',(sign*.684,2.351,z),(sign*.684,2.636,z),.016,'Steel')
        p.rod('Grip rail',(sign*.396,2.358,-1.558),(sign*.396,2.358,2.351),.022,'Gold')
        for z in (-1.491,-.093,1.388,2.311):
            p.rod('Stanchion',(sign*.391,.865,z),(sign*.391,2.616,z),.017,'Gold')
        for j in range(7):
            x=.396*sign
            z=-1.273+.529*j
            p.rod('Strap',(x,2.361,z),(x,2.237,z),.016,'Harness')
            p.path('Loop',[(x,2.249,z),(x,2.143,z-.063),(x,2.115,z-.049),(x,2.115,z+.056),(x,2.139,z+.064),(x,2.249,z)],.011,'Coach',7)
        p.box('Cabin lamp',(.57*sign,2.592,0),(.07,.049,4.676),'Filament',.013)
    for x,z in [(-.404,-1.906),(-.694,-.741),(-.694,.18),(-.648,1.028),(-.694,1.976),(.702,.18),(.702,1.028),(.702,1.976)]:
        dy=(.868 if x<0 else .887)+(.4325 if z<-1. else .4175)-1.1795
        p.box('Seat cushion',(x,1.109+dy,z-.109),(.531,.141,.472),'Leather',.048)
        p.box('Seat back',(x,1.458+dy,z+.273),(.533,.728,.119),'Leather',.05,(.089,0,0))
        p.box('Head cushion',(x,1.769+dy,z+.241),(.462,.177,.084),'Harness',.026,(.089,0,0))
        p.box('Stitched bolster',(x,1.483+dy,z+.206),(.419,.3,.052),'Harness',.019,(.089,0,0))
        p.box('Pedestal',(x,.971+dy*.5,z),(.218,.212+dy,.274),'Seam',.013)
        p.path('Grab rail',[(x-.203,1.738+dy,z+.101+.169),(x-.203,1.849+dy,z+.101+.191),(x-.166,1.883+dy,z+.101+.198),
            (x+.166,1.883+dy,z+.101+.198),(x+.203,1.849+dy,z+.101+.191),(x+.203,1.737+dy,z+.101+.169)],.014,'Silver')
    p.box('Dashboard',(-.284,1.414,-2.567),(1.282,.183,.153),'Seam',.028)
    p.box('Instrument shade',(-.403,1.523,-2.612),(.466,.132,.093),'Shadow',.03)
    for x in (-.532,-.403,-.277):
        p.rod('Speedo',(x,1.53,-2.583),(x,1.533,-2.559),.053,'Silver',16)
        p.rod('Gauge',(x,1.533,-2.559),(x,1.533,-2.554),.046,'Shadow',16)
    hub=V((-.404,1.806,-2.352))
    p.rod('Column',(-.404,1.121,-2.495),hub,.034,'Seam',12)
    rim=[hub+.211*(EAST*cos(2*pi*j/36)+V((0,.812,.584))*sin(2*pi*j/36)) for j in range(37)]
    p.path('Wheel',rim,.016,'Rubber',12)
    for j in [0,18,27]:p.rod('Spokes',hub,rim[j],.014,'Seam')
    p.rod('Horn',hub,hub+V((0,-.033,.046)),.052,'Rubber',16)
    p.rod('Lever',(-.084,.867,-2.327),(-.094,1.394,-2.163),.018,'Silver')
    p.rod('Gear knob',(-.094,1.394,-2.163),(-.094,1.443,-2.153),.034,'Harness')
    for z in (-1.105,-.188):
        p.path('Step rail',[(.962,1.033,z),(.814,1.233,z),(.814,2.307,z),(.942,2.473,z)],.022,'Gold',10)
    p.box('Fare box',(.611,1.384,-1.283),(.264,.368,.199),'Steel',.016)
    p.box('Reader',(.611,1.433,-1.18),(.204,.094,.015),'BlackGlass',.005)
    p.box('Ticket lamp',(.611,1.511,-1.178),(.121,.014,.021),'Heat',.004)

def access(p):
    for z in (-1.053,-.247):
        p.box('Door frame',(1.073,1.536,z),(.059,2.111,.087),'CoachBlue',.015)
        p.box('Brush strip',(1.076,1.531,z+(-.047 if z<-1 else .047)),(.044,2.116,.016),'Rubber',.006)
    p.box('Lower plate',(1.069,.773,-.65),(.069,.599,.753),'CoachBlue',.01)
    p.box('Door band',(1.071,1.154,-.65),(.07,.201,.764),'Coach',.014)
    p.box('Door cap',(1.071,2.541,-.65),(.07,.132,.756),'CoachBlue',.007)
    for h in (1.241,2.487):
        p.box('Seal',(1.089,h,-.65),(.039,.042,.767),'Rubber',.006)
    p.box('Separator',(1.089,1.871,-.65),(.044,1.254,.039),'Rubber',.007)
    p.box('Grip',(1.126,1.084,-.869),(.05,.037,.199),'Silver',.008)
    p.box('Scuff strip',(1.109,.533,-.65),(.029,.073,.812),'Seam',.006)
    for k in range(7):
        p.box('Threshold blade',(1.105,.671+k*.037,-.65),(.021,.017,.452),'Seam',.005,(0,0,-.153))

def build():
    new_scene()
    bus=coll('03 · Gate shuttle')
    shell=coll('Body and interior',bus)
    for title,fn in [('Chassis and sides',hull),('Cab ends',ends),('Passenger compartment',cabin)]:
        p=Parts(coll(title,shell))
        fn(p)
        p.finish()
    door=coll('Curb door',bus)
    p=Parts(door)
    access(p)
    p.finish()
    wheels=coll('Wheel pair',bus)
    ident=next(o['id'] for o in plan['objects'] if o['scope']=='fleet_1' and o['mat']=='enamel')
    wheel=fleet_mesh(ident,'Drive wheel',wheels)
    publish(wheels,'Coach_Wheel')
    for s in (-1,1):
        for z in AXLES:
            copy=wheel if (s,z)==(-1,AXLES[0]) else link('Wheel',wheel.data,wheels)
            copy.location=coord((s*.959,.437,z))
    publish(door,'Coach_Door')
    publish(shell,'Coach_Body')
    glass=Parts(coll('Window panes and lenses',bus))
    for s in (-1,1):
        for i,(a,b) in enumerate(zip(GLAZE,GLAZE[1:])):
            if s>0 and i==1: continue
            glass.box('Glazing',(s*1.039,2.069,(a+b)/2),(.012,1.043,b-a-.104),'Cool')
        for d in (-1,1):
            glass.box('Glazing',(s*.447,2.052,d*2.692),(.851,.997,.012),'Cool')
        glass.box('Headlight',(.777*s,.919,-2.794),(.229,.132,.046),'Filament',.021)
        glass.box('Tail lamp',(.772*s,.924,2.8),(.267,.131,.037),'Amber',.013)
    pane=Parts(door)
    pane.box('Sliding pane',(1.087,1.866,-.65),(.018,1.246,.774),'Cool')
    for obj in glass.finish()+pane.finish():
        if obj.name.startswith(('Glazing','Sliding pane')):
            m=mat('Cab glazing','b3d6db',None,.104)
            pr=m.node_tree.nodes.get('Principled BSDF')
            pr.inputs['Transmission Weight'].default_value=1
            pr.inputs['IOR'].default_value=1.46
            obj.data.materials[0]=m
    from signage import label,enamel
    enamel()
    signs=coll("Fleet signs",bus)
    for s in (-1,1):
        yaw=pi if s<0 else 0
        label(signs,'南 门   03',.192,mat('Schedule','ffdd9a',light=2.2), (0,2.585,2.833*s),yaw)
        label(signs,'燧 A·0306',.081,mat('Letter enamel','ddd9ce'), (0,.63,2.87*s),yaw)
        label(signs,'燧原客运',.12,coat('Seam'), (1.068*s,1.25,.48),pi*.5*s)
    light('Sky',(4.91,6.711,-4.69),'c6e0ff',1912,5.93,(0,1.6,0))
    light('Shopfront',(-4,3.25,-4.14),'ffb771',1121,3.172,(0,1.39,-1.93))
    light('Roof',(-1,6.35,4.1),'b7ddff',1574,4.,(0,1.2,1.))
    for z in (-1.61,.71):
        light('Interior',(0,2.414,z),'ffbc78',13,.47,None,'POINT',bus)
    snow_floor()
    camera('Municipal bus',(5.533,2.661,-6.752),(.0,1.446,-.383),29.3)
    save(LIBRARY/'Coach_03.blend')
    if 'render' in ARGS:preview('Coach_03',1280,12)
if __name__=='__main__':build()
