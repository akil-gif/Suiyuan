"""Street-level lenses, snow and warm practicals for the outer wards."""
from atelier import *
# Camera labels, local eye, aim, vertical field in degrees, focus in metres.
FRONT={
    'SouthClock':(9,'Last coach',(-7.81,1.555,13.626),(-.18,3.79,1.235),45.11,14.3),
    'ColdHouse':(10,'Ice works',(-7.543,1.585,13.276),(-.633,3.331,.793),36.44,13.14),
    'Salvage':(11,'Breaking yard',(6.525,1.357,12.132),(-.095,3.621,.233),39.23,12.82),
    'WestInn':(12,'Roadside inn',(5.126,1.513,14.502),(.235,4.547,.817),48.01,13.61),
    'Seed':(13,'Seed bank',(5.973,1.463,8.273),(.206,2.658,.461),37.41,8.344),
    'Clinic':(14,'Night shift',(-4.968,1.633,7.816),(-.181,2.821,.241),39.12,8.86),
    'Bath':(15,'Bathhouse',(-6.266,1.515,12.627),(-.147,3.23,.0),37.27,12.21),
    'CarHome':(16,'Carriage homes',(-7.929,1.449,13.643),(-.611,3.259,.516),34.12,14.74),
    'Canteen':(18,'Last meal',(-4.87,1.457,10.592),(-.121,2.317,.223),34.19,10.531),
    'Fish':(19,'Winter catch',(-5.35,1.548,10.696),(.138,2.676,.11),38.716,11.03),
    'Pump':(20,'Boiler district',(-6.609,1.378,11.593),(.412,3.312,.667),42.67,12.933),
    'Dorm':(21,'Mill quarters',(-8.168,1.523,11.77),(.26,3.446,.367),41.22,12.821)}
def transform(row,xyz):
    return V(tuple(np.array(row['tr'],float).reshape(3,4)@np.r_[xyz,1.]))
def district_snow(g,row,amount):
    rng=np.random.default_rng(20938+sum(map(ord,row['name'])))
    flakes=mat('Snow over the yards','dbe6f6',None,.703,.0,.411)
    loc=[];sizes=[]
    # Skip complete flake trajectories at the lenses. A grain near a
    # camera's focal plane used to obscure a person for an entire shot.
    eyes=[FRONT[row['name']][2]]
    if row['name']=='WestInn':eyes.extend([(4.757,1.183,4.199),(-2.681,1.399,6.322),(3.927,1.026,3.061)])
    if row['name']=='Canteen':eyes.append((1.49,1.358,4.18))
    if row['name']=='SouthClock':eyes.append((-1.53,1.546,6.443))
    for i in range(amount):
        p=rng.uniform((-11.,.04,.421),(11.,10.61,14.781))
        if p[2]<6.07 and p[1]<8.21 and row['name']=='SouthClock':continue
        if p[2]<3.312 and p[1]<9.7:continue
        if any((p[0]-e[0])**2+(p[2]-e[2])**2<3.84 and abs(p[1]-e[1])<3.35 for e in eyes):continue
        v=coord(transform(row,p))
        loc.append(v)
        sizes.append(rng.triangular(.00091,.00187,.0043))
    from flurry import drift
    drift(g,'Snow · '+row['name'],loc,sizes,flakes,rng,groups=6)

def rig(group,plan,volume):
    lamps=coll('Shop lamps',group)
    weather=coll('Atmosphere beyond the gate',group)
    if any(e['asset']=='Block_Cot' and abs(e['tr'][3])<5.4 and abs(e['tr'][11]+39.6)<4.5 for e in plan['architecture']):
        from apartment import interior
        interior(lamps)
    substation=next((row for row in plan['architecture'] if row['asset']=='Block_Heating'),None)
    if substation:
        import heating as H
        t=lambda p:transform(substation,p)
        H.fixture_lights(lamps,t)
        camera('34 · Heat exchange',t((-1.76,1.239,3.876)),t((.024,1.182,.005)),37.8,4.29,6.8)
        camera('35 · Maker',t((.491,1.317,1.776)),t((-.063,1.156,.092)),30.7,1.774,7.1)
        camera('36 · Detail',t((-.891,1.883,1.405)),t((-.48,1.683,.391)),20.94,1.118,7.2)
    for lamp in plan['lights']:
        if lamp['scope']!='citadel' or lamp['kind']!='OmniLight3D' or lamp['energy']<.01:continue
        pos=lamp['tr'][3:12:4]
        if abs(pos[0])<5.4 and abs(pos[2]+39.6)<4.51 and 30.<pos[1]<32.87:continue
        power=lamp['energy']*(32.7 if lamp['range']<5.5 else 43.8)
        # Windows in the refectory get their light from the actual sky and
        # the courtyard. Interior sources are the pendants only.
        if 9.852<pos[0]<18.548 and 191.121<pos[2]<203.538:continue
        light('Court light',pos,lamp['tint'],power,.142 if lamp['range']<5 else .208,kind='POINT',group=lamps)
    for row in plan['parcels']:
        key=row['name']
        if key not in FRONT:continue
        index,name,eye,target,fov,d=FRONT[key]
        camera('%02d · %s'%(index,name),transform(row,eye),transform(row,target),fov,d,4.33)
        if key not in ('Seed','Clinic'):district_snow(weather,row,4350)
        if key in ['Bath','WestInn','ColdHouse','SouthClock','Canteen','Pump','Dorm','Fish','Salvage','CarHome']:
            at=transform(row,(-1.,5.473,1.836))
            volume(weather,'Outdoor haze · '+key,at,(47.,24.,47.),.00345)
        # Pool lights sit just below the enamel rim so the shade cannot
        # swallow the filament. Courtyard spill is cooler than the lamps.
        glass_lamps={
            'Canteen':[(-1.719,2.18,2.23),(3.911,2.18,2.23),(-.562,2.213,-1.504),(-.562,2.271,-5.067),
                       (2.961,2.217,-4.991),(2.961,2.428,-3.604),(2.961,2.279,-1.433)],
            'Fish':[(-4.397,2.352,1.151),(-.562,2.352,1.151),(4.841,2.352,1.151)],
            'Pump':[(4.073,2.582,.577)],'Dorm':[(-4.397,2.429,1.077)]}
        if key in glass_lamps:
            for x,y,z in glass_lamps[key]:
                light('Oil shade · '+key,transform(row,(x,y-.222,z+.053)),'ffd296' if key!='Fish' else 'ffdda1',20.2 if z<0 else 52.3,.087,kind='POINT',group=lamps)
                light('Counter bounce',transform(row,(x,y-.173,z+.047)), 'ffb268',16.5 if z<0 else 22.3,.241,transform(row,(x+.116,.513,z+.804)),group=lamps)
            for z in (() if key=='Canteen' else (-2.644,-6.29)):light('Hall pendant',transform(row,(0,2.012,z)),'ffe2b4',46.7,.105,kind='POINT',group=lamps)
        if key not in ('WestInn','Clinic','Seed'):
            light('Softbox · evening sky',transform(row,(-5.72,8.78,9.48)),'b6ccee',1290.,7.63,transform(row,(-.09,2.707,.372)),group=lamps)
            light('Bounce from snow',transform(row,(4.62,2.938,6.48)),'c3d6ff',163.,4.536,transform(row,(2.211,1.531,1.611)),group=lamps)
        if key=='Pump':
            volume(weather,'Spill at joint',transform(row,(1.69,1.93,2.49)),(.63,1.48,.79),1.83,True)
            volume(weather,'Riser',transform(row,(3.476,15.824,-3.487)),(2.67,5.21,3.82),1.73,True)
        if key=='Dorm':
            volume(weather,'Stove',transform(row,(-1.461,10.32,-4.369)),(1.36,3.74,1.54),1.82,True)
        if key=='Bath':
            for s in [-1,1]:volume(weather,'Bath flue',transform(row,(s*4.91,9.916,-4.363)),(2.16,4.976,2.37),1.241,True)
        if key=='ColdHouse':volume(weather,'Condensate',transform(row,(1.827,1.61,1.072)),(1.423,2.836,1.37),.757,True)
        if key=='WestInn':
            # Light escapes through the underside of the metal pendants.
            for x,y,z in [(0,2.294,1.327),(3.68,2.317,1.357),(-3.712,2.372,1.373)]:
                light('Opal diffuser',transform(row,(x,y-.218,z+.044)),'ffcd8e',74.1,.095,kind='POINT',group=lamps)
                light('Porch pool',transform(row,(x,y-.17,z)), 'ffbe81',31.,.228,transform(row,(x+.041,.265,2.832)),group=lamps)
            light('Morning through snow',transform(row,(-3.54,8.682,11.381)),'bdceea',1610.,8.18,transform(row,(.6,3.612,.533)),group=lamps)
            light('Cloud return',transform(row,(5.766,2.957,6.123)),'bed6ff',152.,3.88,transform(row,(3.418,.681,1.612)),group=lamps)
            light('Landing',transform(row,(-4.633,7.496,1.341)),'e3a269',12.,1.312,transform(row,(-4.873,7.432,.0)),group=lamps)
            camera('25 · Courtyard tea',transform(row,(4.757,1.183,4.199)),transform(row,(3.616,1.12,1.574)),37.81,2.614,6.34)
            camera('26 · Coal and timber',transform(row,(-2.681,1.399,6.322)),transform(row,(-4.31,1.421,2.622)),42.34,3.889,6.23)
            camera('27 · Enamel and oak',transform(row,(3.927,1.026,3.061)),transform(row,(3.39,.769,1.96)),27.74,1.232,5.3)
            volume(weather,'Stovepipe',transform(row,(-3.36,12.517,-6.226)),(1.411,3.63,1.346),.94,True)
        if key=='SouthClock':
            camera('22 · Ticket office',transform(row,(-1.53,1.546,6.443)),transform(row,(.177,2.275,.156)),38.79,6.397,4.1)
        if key=='Canteen':
            # Broad reflected light from the room, measured from the lintel
            # and the hearth. Do not put emitters *in* the glazing.
            light('Bounce · rafters',transform(row,(-2.227,2.573,-2.927)),'98b3d8',96.,3.152,transform(row,(-.925,1.057,-3.192)),group=lamps)
            light('Bounce · stove',transform(row,(-3.79,2.225,-.46)),'ebd7c5',71.,2.754,transform(row,(-1.136,1.131,-2.349)),group=lamps)
            light('Bounce · counter',transform(row,(-3.367,2.487,-5.992)),'c7cfec',38.,1.931,transform(row,(-2.291,1.159,-7.847)),group=lamps)
            light('Bounce · north wall',transform(row,(2.68,2.67,-6.47)),'a2c0ea',118.,3.041,transform(row,(1.326,1.069,-1.956)),group=lamps)
            volume(weather,'Broth steam',transform(row,(3.164,1.831,1.939)),(.681,1.292,.743),5.08,True)
            volume(weather,'Bamboo steam',transform(row,(4.57,1.946,1.982)),(.567,.802,.476),2.89,True)
            volume(weather,'Cookstove',transform(row,(-5.381,6.889,-3.133)),(1.85,3.96,2.34),1.58,True)
            light('Window over the counter',transform(row,(2.493,1.871,.347)),'ffcf8a',41.8,1.61,transform(row,(3.041,1.34,2.276)),group=lamps)
            camera('23 · Steamer',transform(row,(1.49,1.358,4.18)),transform(row,(3.511,1.3,1.181)),31.4,3.36,4.13)
            camera('24 · Dining hall',transform(row,(-4.01573,1.62945,-1.10826)),transform(row,(.02295,1.27515,-4.52199)),56.31811,4.06,6.14)
            camera('28 · Meal',transform(row,(-3.076,1.425,-1.486)),transform(row,(-1.117,1.073,-1.733)),36.7,2.033,5.7)
            camera('30 · Chopsticks',transform(row,(-2.029,1.389,-1.544)),transform(row,(-1.087,1.119,-2.109)),28.9,1.119,6.4)
            camera('31 · Across the bowl',transform(row,(-.233,1.431,-1.421)),transform(row,(-1.139,1.036,-2.047)),27.4,1.166,6.9)
            camera('29 · Chalk and enamel',transform(row,(-1.786,1.58,-5.941)),transform(row,(-2.291,1.454,-7.919)),41.64,2.09,6.4)
            for x,z in [(-1.177,-1.938),(-1.139,-1.371),(2.305,-1.941)]:
                volume(weather,'Noodle steam',transform(row,(x,1.016,z)),(.256,.427,.261),2.463,True)
            for x in [-4.335,-1.445,1.445,4.335]:
                north=light('North sky',transform(row,(x,2.147,-8.22)),'80b5f2',101.,1.74,transform(row,(x-.422,1.036,-5.617)),group=lamps)
                north.visible_glossy=False
            for z in [-1.74,-4.4,-7.06]:
                west=light('Return from snow',transform(row,(5.733,2.09,z)),'94bef3',86.,1.92,transform(row,(2.727,.93,z+.297)),group=lamps)
                west.visible_glossy=False
    # Cold skylight over the central light well and the two open ends. The
    # strip sources follow the physical width and length of the skylight.
    for z in [-17.52,-21.13,-24.74]:
        rim=light('North clerestory',(-.67,38.322,z),'a7caff',821.,5.233,(1.238,30.,z-.491),group=lamps)
        rim.data.shape='RECTANGLE';rim.data.size_y=3.448
    light('Cold court',(-4.777,42.683,-29.21),'a8c9fa',4312.,7.842,(1.165,32.845,-35.11),group=lamps)
    light('Light from snow',(1.67,34.947,-29.28),'b5d8ff',597.,6.7,(.129,31.17,-21.367),group=lamps)
    light('Slope light',(-1.764,34.117,-12.718),'a0c2e8',552.,4.21,(.681,31.284,-17.877),group=lamps)
    for x,z,t in [(-5.,-23.191,'ffd098'),(-5.,-18.484,'ffc287'),(5.79,-20.09,'c8d9e4')]:
        light('Window over the arcade',(x,32.366,z),t,85.,1.32,(x*.51,30.732,z-.613),group=lamps)
    volume(weather,'North court snowfall',(.0,36.473,-29.166),(24.,14.96,9.783),.0072)
    # These sources model secondary light. Their geometry must not
    # appear in the reflection of a window or behind a refractive pane.
    for lamp in lamps.objects:
        if lamp.type!='LIGHT' or lamp.data.type!='AREA': continue
        lamp.visible_transmission=False
        lamp.visible_camera=False
        if lamp.name.startswith(('Bounce','Softbox','Morning through','Window over')):
            lamp.visible_glossy=False
    camera('17 · North passage',(.437,31.62,-13.403),(.038,33.891,-25.054),57.914,12.92,6.3)
    camera('32 · Upstairs',(-3.044,31.594,-27.83),(.428,34.288,-35.207),45.92,8.245,5.8)
    camera('33 · Winter glass',(-2.513,31.718,-24.496),(.044,34.573,-19.022),51.14,6.18,6.1)
