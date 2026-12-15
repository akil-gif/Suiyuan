"""Measured timber and ironwork for the hall. See Dining-Study.png for the
design. Independent casement, lining and service joinery meshes. +Z faces
the road at a bay, +Z faces the entrance for the room assemblies.
"""
from pathlib import Path
import sys, random
sys.path.insert(0,str(Path(__file__).parent))
from boroughs import *
from winter import bar, pins, hoop, cord, hewn
CODES.update({
    'GlazeGreen':('365550','rough_wood',.591,.0),
    'Blackboard':('222522','concrete_wall_004',.782,.0),
    'OldOchre':('a39c92','worn_cracked_plaster',.836,.0),
    'SnowFir':('463427','rough_wood',.492,.0),
    'TableOak':('795a3e','rough_wood',.362,.0),
    'Milled':('94704d','rough_wood',.472,.0),
    'Larch':('604633','rough_wood',.498,.0),
    'DampFir':('544033','rough_wood',.244,.0),
    'SlateBlue':('264560',None,.179,.132),
    'Pottery':('ded6ba',None,.196,.026),
    'Brushed':('bab4a4','metal_plate_02',.244,.801),
    'Oxblood':('81362c','rusty_painted_metal',.463,.281),
    'EnamelGreen':('45634f','rusty_painted_metal',.432,.295),
    'GlassBulb':('ffdfa7',None,.169,0.,24.2),
    'Shell':('aaa38b','metal_plate_02',.407,.375)})
SCALE.update({'GlazeGreen':.741,'Blackboard':.336,'OldOchre':.217,'DampFir':.83,'SnowFir':.58,'Larch':.64})

def turn(p,name,x,y,z,profile,mat,n=28):
    verts=[];faces=[]
    for j,(h,r) in enumerate(profile):
        for i in range(n):
            a=2*pi*i/n
            verts.append((x+r*cos(a),y+h,z+r*sin(a)))
            if j:
                a=(j-1)*n+i;b=(j-1)*n+(i+1)%n
                faces.append((a,a+n,b+n,b))
    p.add(name,verts,faces,mat,smooth=True)

def casement(p,idx):
    # Local coordinates match the actual opening cut through 332 mm masonry.
    color=('SnowFir','Blue','Timber')[idx]
    for s in (-1,1):
        bar(p,s*.882,1.795,-.159,.081,1.523,.405,color,.005)
        bar(p,s*.896,1.791,-.361,.121,1.584,.062,color,.004)
        bar(p,s*.865,1.789,-.083,.047,1.401,.047,'Seam',.002)
        bar(p,s*.892,1.795,.042,.138,1.578,.055,color,.006)
        bar(p,.0,1.795+s*.725,-.166,1.83,.084,.411,color,.005)
        bar(p,.0,1.795+s*.721,-.351,1.913,.097,.059,color,.007)
    for j in [-1,1]:
        bar(p,j*.291,1.797,-.104,.047,1.401,.095,color,.004)
        bar(p,j*.291,1.797,-.155,.029,1.402,.018,'Seam',.002)
        bar(p,j*.29,1.593,-.187,.033,.117,.027,'Gold',.006)
        p.rod('Turn button',(j*.291,1.622,-.205),(j*.291+.059,1.624,-.207),.011,'Steel',8)
        for y in [1.297,2.019]:
            p.rod('Hinge',(j*.824,y,-.193),(j*.824,y+.119,-.193),.014,'Seam',8)
    y=(2.164,1.941,2.214)[idx]
    bar(p,0,y,-.109,1.718,.056,.104,color,.003)
    bar(p,0,y-.021,-.161,1.718,.023,.016,'Seam',.001)
    for j in [-1,0,1]:
        for a,b in [(1.099,y-.014),(y+.012,2.487)]:
            pane(p,.577*j,(a+b)/2,-.119,.563,b-a,'MistPane' if idx==2 else 'ClearPane')
    bar(p,0,1.039,-.176,2.001,.081,.675,'Timber',.01,name='Sill')
    bar(p,0,1.056,.164,1.994,.061,.088,'Steel',.009)
    # Snow lies only on the exposed drip edge. Keep the inside sill clear.
    drift(p,0,1.088,.111,1.918,.221,.048,False,9)
    for j in range(4):
        x=R.uniform(-.938,.938)
        p.rod('Thaw',(x,1.065,.206),(x-.005,R.uniform(.927,1.023),.214),R.uniform(.009,.022),'Ice',7,.003)

def calcimine(p,x0,x1,y0,y1,seed):
    # Broken margins are an actual second skin over the brick, with
    # exposed mortar and local thickness at the boundary of each chip.
    rng=random.Random(seed)
    w=max(3,round((x1-x0)/.051));h=max(3,round((y1-y0)/.051))
    pts=[];faces=[]
    for j in range(h+1):
        for i in range(w+1):
            x=x0+i/w*(x1-x0)+(rng.uniform(-.015,.015) if i not in (0,w) else 0)
            y=y0+j/h*(y1-y0)+(rng.uniform(-.015,.015) if j not in (0,h) else 0)
            tide=sin(6.41*x+seed+.722*y)+.623*cos(y*5.717+3.29*x+seed)+.45*sin(x*12.15-7.41*y+seed*.11)
            sz=tide*.667+.196*sin(29.*x+seed)*sin(19.*y)+rng.uniform(-.19,.21)
            d=max(-.015,min(.014,.055*(sz+.856)))+rng.uniform(-.0011,.0015)
            pts.append((x,y,-.345-d))
            if i and j:
                k=j*(w+1)+i
                faces.extend([(k-w-2,k,k-w-1),(k-w-2,k-1,k)])
    p.add('Lime plaster',pts,faces,'OldOchre',smooth=True)

def lining(p,i):
    rng=random.Random(9735+i)
    x0=-1.445-(.441 if i==1 else .0)
    x1=1.445+(.441 if i==2 else .0)
    calcimine(p,x0,-.8959,1.073,2.544,535+i)
    calcimine(p,.8959,x1,1.073,2.544,738+i)
    calcimine(p,x0,x1,2.544,2.984,29+i)
    count=round((x1-x0)/.149)
    step=(x1-x0)/count
    for j in range(count):
        x=x0+(j+.5)*step
        hewn(p,(x,.024,-.364),(x,1.073+rng.uniform(-.011,.014),-.364),step-.0034,.035,'GlazeGreen',5,.0019,'Dado')
        if j%2:
            for y in (.147,.947):
                p.rod('Panel nail',(x,y,-.383),(x,y,-.387),.006,'Seam',6)
        if rng.random()>.37:
            cy=rng.choice([.159,.894,.933]) + rng.uniform(-.073,.072)
            for k in range(rng.randint(2,6)):
                cx=x+step*(rng.uniform(.21,.45) if j%2 else rng.uniform(-.414,-.321))
                yy=cy+rng.uniform(-.066,.066)
                p.rod('Scuffs',(cx,yy,-.385),(cx+.003,yy+rng.uniform(.006,.047),-.385),rng.uniform(.002,.008),'Milled',4,.001)
    for y,thick,d,tint in [(.091,.108,.066,'SnowFir'),(.139,.021,.081,'GlazeGreen'),(1.048,.087,.067,'GlazeGreen'),(1.092,.019,.091,'Larch')]:
        bar(p,(x0+x1)*.5,y,-.381,x1-x0,thick,d,tint,.004)
    cord(p,(x0,2.758,-.41),(x1,2.758,-.41),.084+.077*i,.013,'Rubber')
    for x in (x0+.242,x1-.251):bar(p,x,2.732,-.388,.037,.149,.088,'Steel',.006)

def thermos(p,idx):
    color=('Oxblood','EnamelGreen')[idx]
    turn(p,'Insulated flask',0,0,0,[(.009,.075),(.016,.084),(.033,.091),(.294,.091),(.319,.088),(.333,.069),(.339,.054)],color,32)
    turn(p,'Nickel lid',0,0,0,[(.33,.061),(.338,.061),(.342,.051),(.351,.047),(.354,.048),(.382,.048),(.385,.044),(.387,.001)],'Brushed',32)
    for y,r in [(.018,.089),(.037,.091),(.296,.092),(.312,.091),(.34,.057),(.355,.051),(.376,.05)]:
        hoop(p,0,y,0,r,.003,'Steel',n=26)
    p.rod('Rubber bumper',(0,0,0),(0,.014,0),.087,'Rubber',22)
    for sign in (-1,1):
        p.rod('Bracket',(sign*.082,.263,0),(sign*.098,.263,0),.014,'Steel',10)
    p.path('Bail',[(.101*cos(k*pi/22),.265+.029*sin(k*pi/22),.103*sin(k*pi/22)) for k in range(23)],.0045,'Steel',7)
    p.path('Hand grip',[(-.079,.269,0),(-.108,.269,0),(-.123,.252,0),(-.133,.123,0),(-.12,.108,0),(-.084,.108,0)],.012,color,8)
    p.rod('Grip',(-.123,.247,0),(-.132,.126,0),.016,'SnowFir',10)
    for j in range(77):
        a=R.random()*pi*2
        r=.09123;x=r*cos(a);z=r*sin(a)
        y=R.uniform(.043,.293)
        p.rod('Bare spots',(x,y,z),(x,y+R.uniform(.0007,.0067),z),R.uniform(.0006,.0028),'Brushed',5,.0005)

def stack(p):
    for j in range(6):
        y=.0234*j;x=.002*sin(5.557*j);z=.003*cos(2.83*j)
        turn(p,'Vitrified porcelain',x,y,z,[(0,.036),(.004,.038),(.009,.038),(.013,.045),(.025,.067),
            (.043,.082),(.061,.09),(.069,.091),(.072,.09),(.072,.087),(.068,.086),(.054,.082),(.033,.068),(.022,.051),(.018,.038),(.018,.0)],'Pottery',32)
        for h,r,thick in [(.054,.0875,.0016),(.061,.0905,.001),(.069,.0902,.0019)]:
            hoop(p,x,y+h,z,r,thick,'SlateBlue',n=32)

def tin(p):
    turn(p,'Rolled tin',0,0,0,[(0,.0),(0,.062),(.008,.062),(.137,.064),(.136,.061),(.01,.059),(.01,.0)],'Brushed')
    for y in [.008,.127,.133]:hoop(p,0,y,0,.063,.002,'Seam',n=26)
    for j in range(28):
        a=2*pi*j*.381966
        t=math.sqrt((j+.5)/28)
        x=t*cos(a);z=t*sin(a)
        bot=(x*.022,.011,z*.022)
        top=(x*.085,R.uniform(.225,.292),z*.085)
        p.rod('Bamboo',bot,top,.0029,('Milled','Cut','Milled')[j%3],7,.0047)
        if not j%3:p.rod('Band',V(bot).lerp(V(top),.909),V(bot).lerp(V(top),.924),.0049,'Oxblood',6)
def cruet(p):
    turn(p,'Soy',0,0,0,[(.0,.0),(.0,.04),(.009,.046),(.104,.046),(.117,.039),(.125,.02),(.136,.02),(.14,.023),(.144,.023)],'Harness')
    turn(p,'Cap',0,0,0,[(.136,.024),(.157,.024),(.164,.011),(.164,.0)],'Brushed',24)
    p.rod('Lip',(.015,.127,0),(.054,.146,0),.012,'Brushed',10,.006)
    for h in (.022,.071):hoop(p,0,h,0,.046,.0017,'Gold',n=21)

def cupboard(p,x=-2.14,z=-7.715):
    # The case and live drawer now come from Dwellings.blend. Keep this
    # wall-mounted menu in the refectory and the 971 mm support datum.
    # Chalkboard between the two central casements.
    bar(p,-2.887,1.875,-8.347,.889,.871,.051,'Blackboard',.007)
    for s in (-1,1):
        bar(p,-2.887+s*.449,1.875,-8.323,.042,.944,.065,'Larch',.006)
        bar(p,-2.887,1.875+s*.45,-8.32,.89,.046,.066,'Larch',.005)
    bar(p,-2.887,2.027,-8.319,.715,.005,.004,'Pottery')
    bar(p,-2.887,1.419,-8.285,.925,.031,.12,'Larch',.003)
    for j in range(3):
        a=-2.549-j*.12
        p.rod('Chalk',(a,1.44,-8.265),(a-.077,1.44,-8.271),.006,'Pottery',8)
    pins(p,-2.887,1.908,-8.294,.901,.731,.009,'Gold')

def plant(p):
    # Heating return passes both rear walls. The underside of each span
    # clears the yard, supported by columns that have matching walk volumes.
    R.seed(372)
    spans=[(V((-5.774,2.432,-12.177)),V((7.84,2.432,-12.177))),
           (V((7.84,2.432,-12.177)),V((7.84,2.432,-.368)))]
    for idx,(a,b) in enumerate(spans):
        axis=(b-a).normalized()
        across=UP.cross(axis)
        for n in range(2):
            r=.196 if n==0 else .097
            offset=across*n*.397-UP*.141*n
            first=a+offset;last=b+offset
            count=13 if idx==0 else 11
            for j in range(count):
                start=first.lerp(last,j/count)
                end=first.lerp(last,(j+1)/count)
                hue=R.choice(['Steel','Steel','Seam','Steel','Shell','Steel'])
                k=r+R.uniform(-.007,.004)
                p.rod('Insulated main',start,end,k,hue,18,k+.003)
                for h in [.031,.943]:
                    pos=start.lerp(end,h)
                    p.rod('Roll band',pos,pos+axis*.036,k+.008,'Seam',16)
                if not n:
                    def powder(u,v):
                        angle=(v-.5)*1.934
                        h=.033+.012*sin(11.73*u+6.182*v+j)+.009*cos(17.324*v+41.76*u)
                        return start.lerp(end,u)+UP*(k+h)*cos(angle)+across*(k+h)*sin(angle)
                    p.sheet('Snow ridge',9,6,powder,'Snow')
                if j%4==1:
                    mid=start.lerp(end,.47)
                    for sign in (-1,1):
                        c=mid+axis*sign*.005
                        p.rod('Flange',c,c+axis*sign*.032,k+.049,'Blue',22)
                    for f in range(10):
                        t=f*pi*.2
                        v=mid+(UP*sin(t)+across*cos(t))*(k+.027)
                        p.rod('Fastener',v-axis*.058,v+axis*.058,.011,'Gold',6)
        for j in range(4 if idx==0 else 3):
            loc=a.lerp(b,j/3 if idx==0 else (j+1)/3)
            x,z=loc.x,loc.z
            bar(p,x,.257,z,.587,.516,.596,'Cast',.019)
            bar(p,x,1.236,z,.219,1.983,.222,'Blue',.009)
            bar(p,x,2.161,z,1.229 if idx else .296,.087,.296 if idx else 1.229,'Oxide',.004)
            for s in (-1,1):
                v=V((x,1.68,z))
                p.frame('Bracket',v,v+UP*.472+across*s*.501,.074,.087,'Steel',.003)
                bar(p,x,.46,z,.377,.057,.388,'Steel',.003)
    for x,z,high in [(-5.774,-12.177,4.616),(7.84,-.368,5.274)]:
        p.rod('Flue',(x,.034,z),(x,high,z),.236,'Steel',19,.228)
        for y in (.253,1.043,2.58,3.061,high-.113):
            turn(p,'Fitting',x,y,z,[(0,.233),(.009,.26),(.058,.26),(.069,.232)],'Blue',20)
        turn(p,'Vent hat',x,high,z,[(.0,.282),(.066,.282),(.124,.094),(.124,.0)],'Seam',23)
    for x,z in [(7.84,-8.241),(-1.235,-12.177)]:
        p.rod('Bleed line',(x,2.519,z),(x,4.711,z),.067,'Oxide',11)
        p.rod('Lamp bracket',(x,3.966,z),(x-.059,3.963,z+.471),.039,'Steel',8)
        pendant(p,x-.059,3.755,z+.471,3.96)
        cord(p,(x,4.322,z),(x-.067,3.963,z+.471),.09,.009,'Rubber')
    cord(p,(-5.774,3.948,-12.177),(-1.235,4.36,-12.177),.281,.011,'Rubber')
    cord(p,(-1.235,4.36,-12.177),(7.84,4.317,-8.241),.563,.014,'Rubber')
    cord(p,(7.84,4.317,-8.241),(7.84,4.61,-.368),.652,.014,'Rubber')

def boards(p):
    rng=random.Random(342)
    # The rough layer is continuous below each plank so the gaps are dark,
    # with individual nail heads, split ends, a few hand-fitted repairs.
    bar(p,0,.009,-4.411,12.063,.021,8.52,'Shadow',name='Subfloor')
    n=47
    step=8.396/n
    for j in range(n):
        z=-8.603+(j+.5)*step
        x=-5.977
        while x<5.96:
            l=rng.uniform(2.011,3.831) if x>-5.9 else rng.uniform(.587,3.1)
            end=min(5.977,x+l)
            if end>5.128:end=5.977
            mat=rng.choice(['DampFir','Larch','SnowFir','Larch','Larch'])
            hewn(p,(x+.002,.026+rng.uniform(-.0009,.0009),z),(end-.002,.026,z),.0198,step-.0039,mat,7,.00082,'Floorboard')
            for edge in (x+.044,end-.044):
                for d in [-.047,.047]:
                    a=(edge+rng.uniform(-.005,.005),.035,z+d)
                    p.rod('Floor brad',a,V(a)+UP*.00141,.005,'Seam',6)
            if rng.random()<.21:
                a=x+.007
                t=z+rng.uniform(-.064,.064)
                p.path('Split checks',[(a+k*.038,.0362,t+.0031*sin(k*2.7)) for k in range(6)],.0013,'Shadow',4,.00015)
            x=end

def pendant(p,x,y,z,top):
    # Open enamel paraboloid. The inside is light, the lacquered outer shell
    # and rolled rim catch the window reflections.
    p.rod('Cord',(x,top,z),(x,y+.144,z),.008,'Rubber',7)
    turn(p,'Holder',x,y,z,[(.067,.043),(.147,.044),(.152,.034),(.182,.026),(.192,.012),(.192,.001)],'Seam',22)
    turn(p,'Shade',x,y,z,[(.011,.212),(.027,.208),(.064,.177),(.086,.146),(.111,.067),(.121,.031)],'Shell',32)
    turn(p,'Reflector',x,y,z,[(.112,.033),(.107,.067),(.082,.143),(.061,.173),(.025,.205),(.011,.208)],'Pottery',32)
    hoop(p,x,y+.011,z,.211,.0047,'Steel',n=32)
    turn(p,'Lamp glass',x,y,z,[(-.055,.0),(-.053,.015),(-.046,.027),(-.025,.034),(.012,.034),(.027,.026),(.039,.019),(.059,.016),(.061,.001)],'GlassBulb',24)
    for j in range(3):hoop(p,x,y+.058+.006*j,z,.018,.003,'Gold',n=17)
    p.rod('Socket',(x,y+.065,z),(x,y+.119,z),.029,'Steel',12)
def hall(p):
    boards(p)
    cupboard(p)
    for x,y,z in [(-.562,2.213,-1.504),(-.562,2.271,-5.067),(2.961,2.217,-4.991),(2.961,2.428,-3.604),(2.961,2.279,-1.433)]:
        pendant(p,x,y,z,3.417)
        # Fix to a joist, with a black entry collar under the catenary.
        bar(p,x,3.412,z,1.689,.079,.117,'SnowFir',.004)
        p.rod('Escutcheon',(x,3.333,z),(x,3.397,z),.059,'Seam',12)
    for x in [-.562,2.961]:
        cord(p,(x,3.388,-.024),(x,3.388,-8.398),.163,.008,'Rubber')
    # A scarred distribution box feeds the four lights, with ceramic cleats.
    bar(p,5.414,1.815,-8.328,.271,.379,.129,'Steel',.014)
    bar(p,5.414,1.819,-8.256,.236,.347,.022,'Blue',.009)
    pins(p,5.414,1.818,-8.22,.208,.309,.009)
    for j in [-1,1]:
        x=5.414+.047*j
        p.rod('Conduit',(x,1.989,-8.327),(x,3.184,-8.327),.018,'Steel',8)
        for k in range(3):bar(p,x,2.141+.42*k,-8.33,.061,.033,.127,'Brushed',.003)
    for k in range(4):
        x=-3.981+2.73*k
        p.rod('Wire run',(x,2.673,-8.302),(x+.051,2.673,-8.302),.038,'Pottery',7)
    cord(p,(-5.683,2.682,-8.311),(5.713,2.677,-8.301),.111,.013,'Rubber')

def weather():
    W.shade_materials()
    for key in ('SnowFir','GlazeGreen','TableOak','Larch','DampFir','Milled','OldOchre',
                'Blackboard','Oxblood','EnamelGreen','Brushed','Shell'):
        m=bpy.data.materials.get(key)
        if not m:continue
        nodes=m.node_tree.nodes;wire=m.node_tree.links.new
        bs=nodes.get('Principled BSDF')
        def make(typ,x,y,title):
            node=nodes.new('ShaderNode'+typ);node.location=(x,y);node.label=title;return node
        timber=key in ['Larch','DampFir','SnowFir','TableOak','Milled']
        paint=key in ['GlazeGreen','Oxblood','EnamelGreen','Shell']
        scale=1.31 if timber else 5.288
        local=make('TexCoord',-1254,853,'Metric coordinates')
        noise=make('TexNoise',-983,943,'Worn finish')
        noise.inputs['Scale'].default_value=scale
        noise.inputs['Detail'].default_value=7.44
        noise.inputs['Roughness'].default_value=.723
        wire(local.outputs['Object'],noise.inputs['Vector'])
        base=bs.inputs['Base Color']
        mix=make('MixRGB',-157,720,'Shellac or limewash')
        mix.inputs[0].default_value=.46 if paint else (.28 if timber else (.514 if key=='OldOchre' else .175))
        if base.is_linked:wire(base.links[0].from_socket,mix.inputs[1])
        mix.inputs[2].default_value=(*lin(CODES[key][0]),1.)
        ramp=make('MapRange',-591,918,'Peeled enamel' if paint else 'Meltwater in grain')
        lo,hi=(.553,.704) if paint else ((.269,.639) if key=='DampFir' else (.306,.681))
        ramp.inputs[1].default_value=lo;ramp.inputs[2].default_value=hi
        wire(noise.outputs['Fac'],ramp.inputs[0])
        chip=make('MixRGB',138,764,'Exposed surface')
        wire(mix.outputs[0],chip.inputs[1]);wire(ramp.outputs[0],chip.inputs[0])
        if paint:
            chip.inputs[2].default_value=(*lin('94795a' if key=='GlazeGreen' else '725f45'),1.)
        else:
            chip.blend_type='MULTIPLY'
            chip.inputs[2].default_value=(.306,.287,.278,1.) if timber else (.488,.454,.43,1.)
        wire(chip.outputs[0],base)
        gloss=make('MapRange',-277,-515,'Polished surface variation')
        gloss.inputs[1].default_value=.0;gloss.inputs[2].default_value=1.
        gloss.inputs[3].default_value=((.415 if key=='DampFir' else .563) if timber else CODES[key][2])
        gloss.inputs[4].default_value=((.136 if key=='DampFir' else (.318 if key=='TableOak' else .241)) if timber else min(.928,CODES[key][2]*1.32))
        wire(ramp.outputs[0],gloss.inputs[0]);wire(gloss.outputs[0],bs.inputs['Roughness'])
        if timber:
            bs.inputs['Coat Weight'].default_value=(.146 if key=='DampFir' else .048)
            bs.inputs['Coat Roughness'].default_value=.282
        bs.location=(461,259)
        nodes.get('Material Output').location=(837,259)

def make():
    sc=new_scene()
    R.seed(9183);W.R.seed(632)
    main=coll('Refectory')
    def build(name,fn,xyz):
        p=Parts(coll(name,main))
        fn(p)
        p.finish()
        deliver(p.group,'Yard_'+name,V(xyz),[])
    for i in range(3):
        build('Casement'+str(i),lambda p:casement(p,i),((i-1)*3.,0.,3.))
        build('Lining'+str(i),lambda p:lining(p,i),((i-1)*4.,0.,6.))
    build('Dining',hall,(0,0,0))
    build('Heating',plant,(17.,0.,0.))
    for i,(label,func) in enumerate([('FlaskRed',lambda p:thermos(p,0)),('FlaskGreen',lambda p:thermos(p,1)),
            ('Bowls',stack),('BambooTin',tin),('Soy',cruet)]):
        build(label,func,((i-2)*.432,0.,1.))
    weather()
    camera('Service',(-3.8,1.512,-1.27),(-.933,1.216,-5.263),49.23)
    save(LIBRARY/'Refectory.blend')

if __name__=='__main__':make()
