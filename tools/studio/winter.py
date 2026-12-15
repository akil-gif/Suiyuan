"""Close-up carpentry, masonry and snow, in metres. Both game and Cycles
use these surfaces. Displacement is sampled into editable vertices."""
from geo import *
from math import pi,sin,cos,sqrt
from functools import lru_cache
R=random.Random(118564)
@lru_cache(8)
def elevation(asset):
    src=ROOT/'tools'/'hd'/(asset+'_Displacement.jpg')
    if not src.exists():src=texpath(asset,'Displacement')
    im=bpy.data.images.load(str(src),check_existing=True)
    im.colorspace_settings.name='Non-Color'
    w,h=im.size
    data=np.empty(w*h*4,dtype=np.float32)
    im.pixels.foreach_get(data)
    values=data.reshape(h,w,4)[::2,::2,0].copy()
    lo,hi=np.percentile(values,[2.,98.])
    return np.clip((values-lo)/max(.001,hi-lo),0.,1.)-.5
def relief(asset,u,v):
    a=elevation(asset)
    h,w=a.shape
    return float(a[int(v*h)%h,int(u*w)%w])
def bar(p,x,y,z,w,h,d,m='Steel',b=.0,rot=None,name='Patching'):
    p.box(name,(x,y,z),(w,h,d),m,b,rot)
def hewn(p,a,b,width,depth,mat='Timber',steps=9,wear=.004,name='Hand planed'):
    a,b=V(a),V(b)
    axis=(b-a).normalized()
    guide=SOUTH if abs(axis.z)<.838 else EAST
    t=guide.cross(axis).normalized()
    v=axis.cross(t).normalized()
    seed=R.random()*8.
    w,h=width*.5,depth*.5
    e=min(w*.28,h*.28,.0087)
    ring=[(-w+e,-h),(w-e,-h),(w,-h+e),(w,h-e),(w-e,h),(.3*w,h),(-.37*w,h),(-w+e,h),(-w,h-e),(-w,-h+e)]
    n=len(ring);pts=[];faces=[]
    for i in range(steps+1):
        u=i/steps
        bow=sin(pi*u)*wear*(.527+cos(seed)*1.321)
        c=a.lerp(b,u)+v*bow+t*wear*sin(u*4.781+seed)*.697
        for j,(xx,zz) in enumerate(ring):
            erosion=relief('rough_wood',seed+.121*j,u*.547+seed*.456)
            dx=(xx/w)*wear*(.525*erosion+R.uniform(-.363,.318))
            dz=(zz/h)*wear*(1.411*erosion+R.uniform(-.321,.299))
            if i in (1,steps-1) and j%3==0:dz-=.45*wear
            pts.append(c+t*(xx+dx)+v*(zz+dz))
            if i>0:
                l=(i-1)*n
                q=l+(j+1)%n
                faces.append((l+j,q,q+n,l+n+j))
    faces.extend([tuple(reversed(range(n))),tuple(range(len(pts)-n,len(pts)))])
    surface='Timber' if name=='Slats' and mat=='Boards' else mat
    key=(p.prefix+name,surface,0.)
    meters=[]
    for point in pts:
        d=point-a
        meters.append((.79*d.dot(t)+seed*.719,.82*d.dot(v)+seed*.419,.336*d.dot(axis)+seed*1.173))
    p.stock[key].append((len(p.buckets[key][0]),meters))
    p.add(name,pts,faces,surface)
    if width>.088 and (b-a).length>.59:
        for j in range(R.randrange(1,4)):
            begin=a if j%2 else b
            end=b if j%2 else a
            length=min(.411,R.uniform(.061,.249)*(b-a).length)
            shift=R.uniform(-.78,.78)*w
            c=begin+t*shift+v*(h+.36*wear)
            points=[c+(end-begin).normalized()*length*k/5+t*R.uniform(-.003,.003) for k in range(6)]
            p.path('Grain checks',points,.0026,'Harness',4,.00048)
def pins(p,x,y,z,w,h,r=.011,mat='Seam'):
    for i in (-1,1):
        for j in (-1,1):
            v=V((x+i*w*.5,y+j*h*.5,z))
            p.rod('Square nails',v,v+SOUTH*.012,r,mat,7,r*.93)
def hoop(p,x,y,z,r,t,mat,vertical=False,n=23):
    points=[(x+r*cos(i*TAU/n),y+(r*sin(i*TAU/n) if vertical else .0),z+(.0 if vertical else r*sin(i*TAU/n))) for i in range(n+1)]
    p.path('Banded edge',points,t,mat,7)
def bucket(p,x,y,z,r=.174,tall=.329,mat='Silver',tilt=.0):
    p.rod('Pail',(x,y,z),(x,y+tall,z),r*.782,mat,22,r)
    for f in [.041,.763,.975]:hoop(p,x,y+tall*f,z,r*(.782+.219*f),.009,'Steel')
    p.rod('Dark water',(x,y+tall,z),(x,y+tall+.0018,z),r-.009,'Shadow',22)
    p.path('Bale',[(x+r*cos(i*pi/14),y+tall*.892+sin(i*pi/14)*r*.98*cos(tilt),z+sin(i*pi/14)*r*.98*sin(tilt)) for i in range(15)],.0064,'Seam',6)
    for i in (-1,1):bar(p,x+i*r,y+tall*.853,z,.018,.063,.029,'Steel')
def table(p,x,y,z,w=1.264,d=.612,h=.782,mat='Timber',back=False):
    n=max(2,round(d/.146))
    for j in range(n):
        zz=z+d*((j+.5)/n-.5)
        length=w*.5+R.uniform(-.008,.01)
        hewn(p,(x-length,y+h-.024,zz),(x+length,y+h-.024,zz),.046,d/n-.006,mat,9,.0023,'Slats')
        for i in (-1,1):
            v=V((x+i*w*.403,y+h-.005,zz))
            p.rod('Pins',v,v+UP*.007,.0085,'Seam',7)
    for i in (-1,1):
        hewn(p,(x-w*.414,y+h-.098,z+i*d*.369),(x+w*.414,y+h-.098,z+i*d*.369),.092,.038,'Boards',5,.0027)
        for j in (-1,1):
            foot=(x+i*w*.443,y,z+j*d*.421)
            head=(x+i*w*.401,y+h-.049,z+j*d*.346)
            hewn(p,foot,head,.061,.065,'Timber',4,.0021)
        hewn(p,(x+i*w*.427,y+h*.335,z-.396*d),(x+i*w*.427,y+h*.335,z+.396*d),.049,.04,'Boards',4,.0011)
    hewn(p,(x-w*.427,y+h*.334,z),(x+w*.427,y+h*.334,z),.053,.036,'Timber',5,.0021)
    if back:
        for i in (-1,1):
            hewn(p,(x+i*w*.391,y+.04,z-.401*d),(x+i*w*.391,y+h+.543,z-.571*d),.047,.073,'Timber',7)
        for j in range(4):
            h0=y+h+.163+j*.108
            z0=z-d*(.367+.041*j)
            hewn(p,(x-w*.491,h0,z0),(x+w*.492,h0+.007,z0),.093,.047,'Boards',12,.0037)
            pins(p,x,h0,z0+.023,w*.781,.024,.008)
def jug(p,x,y,z,r=.066,h=.189,mat='Lime'):
    v=V((x,y,z))
    for start,end,w0,w1 in [(0,.133,.64,.91),(.133,.688,.91,.98),(.688,.858,.98,.46),(.858,1.,.46,.463)]:
        p.rod('Stoneware',v+UP*h*start,v+UP*h*end,w0*r,mat,13,w1*r)
    p.rod('Lid',v+UP*h,v+UP*(h+.009),r*.561,'Blue',13)
def lantern(p,x,y,z,high,w=.131):
    if high>y+.212:p.rod('Flex',(x,high,z),(x,y+.213,z),.011,'Rubber',6)
    for hh,r,t,mat in [(.198,.036,.053,'Gold'),(.163,w*.57,.033,'Seam'),(-.136,w*.746,.029,'Steel')]:
        p.rod('Lantern cap',(x,y+hh,z),(x,y+hh+t,z),r,mat,16)
    p.rod('Lantern shade',(x,y+.146,z),(x,y+.186,z),w*1.23,'Steel',18,w*.496)
    p.rod('Burner',(x,y-.108,z),(x,y+.143,z),w*.658,'Filament',18,w*.77)
    for i in range(5):
        a=i*TAU/5.
        p.rod('Guard',(x+cos(a)*w*.739,y-.111,z+sin(a)*w*.739),(x+cos(a)*w*.964,y+.151,z+sin(a)*w*.964),.007,'Seam',6)
    for d in [-.097,.043,.134]:hoop(p,x,y+d,z,w*(.862+.89*d),.0065,'Seam',False,17)
def cord(p,a,b,dip,r=.013,mat='Rubber',wind=.0):
    a,b=V(a),V(b)
    p.path('Catenary',[a.lerp(b,k/24)+V((0,-sin(k*pi/24.)*dip,wind*sin(k*pi/24))) for k in range(25)],r,mat,6)
def cob(p,x,y,z,w,h,d,mat='Snow',lean=0.,seed=None,n=8):
    phase=R.random()*TAU if seed is None else seed
    v=[];polys=[]
    for j,(mult,rise) in enumerate([(.949,-.061),(1.,.31),(.779,.726),(.437,.918),(.077,.969)]):
        for i in range(n):
            a=TAU*i/n+.173*j
            v.append((x+w*(mult*cos(a)*(.87+.236*sin(5.73*a+phase))+rise*lean),
                y+h*(rise+.161*sin(3*a+phase)*(1. if j<4 else .29)),
                z+d*mult*sin(a)*(.893+.193*cos(2.7*a+phase))))
            if j:
                b=(j-1)*n
                q=b+(i+1)%n
                polys.append((b+i,b+i+n,q+n,q))
    polys.extend([tuple(range(n)),tuple(reversed(range(4*n,5*n)))])
    p.add('Broken snow',v,polys,mat,smooth=True)
def accumulation(p,x,z,length,depth,height,seed,base=.0,mat='Snow',wind=.0,res=1.):
    rng=random.Random(seed)
    phase=rng.random()*19.
    def form(u,v):
        a=(u-.5)*length
        b=(v-.5)*depth
        t=a+phase
        nx=x+a+.048*sin(t*9.2+b*6.24)+.062*b*cos(t*4.6+1.16)
        nz=z+b+depth*(.109*sin(t*2.56)+.093*cos(t*4.37+b*.81))+.023*sin(a*17.9+phase)+a*wind
        d1=max(0.,1.-abs(2*u-1)**3)**.72
        d2=max(0.,1.-abs(2*v-1)**1.68)**.67
        crest=.86+.283*sin(t*3.447+1.4*b)+.137*cos(9.77*t-b*4.3)
        ice=relief('snow_03',nx*.76,nz*.81)
        frost=relief('snow_03',nz*2.369,nx*2.672)
        surface=height*d1*d2*(crest+.251*ice)
        return nx,base+surface+(.046*ice+.026*frost)*sin(pi*u)*sin(pi*v)-.024,nz
    p.sheet('Windrows',max(13,int(length*17*res)),max(8,int(depth*21*res)),form,mat,True)
    for j in range(int(length*(19 if base<.2 else 4)*res)):
        u=rng.uniform(.023,.978)
        x0,y0,z0=form(u,rng.choice([rng.uniform(.082,.32),rng.uniform(.647,.928)]))
        size=rng.uniform(.023,.103)
        if y0<base-.01 and base>.2:continue
        cob(p,x0,y0-.022,z0,size*1.271,size*.77,size,mat,.19,j+phase,6)
def firewood(p,x,y,z,w=1.636,h=1.224):
    for i in (-1,1):
        hewn(p,(x+i*w*.5,y,z+.25),(x+i*w*.5,y+h,z+.25),.076,.084,'Boards',6)
        hewn(p,(x+i*w*.5,y,z-.25),(x+i*w*.5,y+h,z-.25),.076,.084,'Boards',6)
        hewn(p,(x-w*.53,y+.117,z+i*.26),(x+w*.53,y+.117,z+i*.26),.114,.067,'Boards',11)
        hewn(p,(x-w*.53,y+h,z+i*.26),(x+w*.53,y+h,z+i*.26),.093,.071,'Boards',11)
    for j in range(int((h-.183)/.141)):
        shift=-w*.5+.055
        while shift<w*.5-.155:
            rad=R.uniform(.052,.087)
            a=V((x+shift+rad,y+.218+j*.139,z+.279+R.uniform(-.055,.049)))
            b=a+V((R.uniform(-.063,.051),R.uniform(-.041,.044),R.uniform(-.548,-.457)))
            count=R.randrange(6,10)
            p.rod('Bark',b,a,rad,'Harness',count,rad*.937)
            p.rod('Heartwood',a,a+SOUTH*.006,rad*.837,'Timber' if R.random()<.454 else 'Cut',count)
            if R.random()<.64:p.rod('Knot',a+SOUTH*.006,a+SOUTH*.008,rad*.35,'Boards',7)
            shift+=.003+rad*2.
    for j in range(3):
        hewn(p,(x-w*.561,y+h+.067,z+(j-1)*.199),(x+w*.56,y+h+.067,z+(j-1)*.199),.038,.196,'Boards',9)
def bicycle(p,x,y,z,mirrored=1):
    def pt(a,b,d=0.):return V((x+a*mirrored,y+b,z+d-b*.143))
    def tube(a,b,r=.014,m='Blue'):
        p.rod('Bicycle',pt(*a),pt(*b),r,m,9)
    for k in [-1.,1.]:
        cx=.547*k
        for rad,t,mat in [(.332,.024,'Rubber'),(.302,.012,'Silver'),(.371,.012,'Steel')]:
            indices=range(39) if rad<.35 else range(2 if k>0 else -3,20 if k>0 else 23)
            p.path('Mudguards' if rad>.35 else 'Wheel',[pt(cx+cos(i*TAU/38)*rad,.356+sin(i*TAU/38)*rad) for i in indices],t,mat,8)
        tube((cx,.356,-.067),(cx,.356,.067),.029,'Steel')
        for i in range(26):
            a=i*TAU/26.
            tube((cx+cos(a)*.024,.356+sin(a)*.024,.049*(i%2*2-1)),(cx+cos(a+.166)*.301,.356+sin(a+.166)*.301,.0),.002,'Silver')
    for a,b in [((-.548,.356),(-.105,.298)),((-.548,.356),(-.192,.818)),((-.105,.298),(-.211,.899)),((-.105,.298),(.376,.697)),((-.192,.818),(.334,.82)),((.335,.818),(.394,.674))]:tube(a,b,.018,'Blue')
    for j in [-1,1]:
        tube((.39,.684,.042*j),(.547,.356,.05*j),.013,'Steel')
        tube((-.547,.356,.059*j),(-.664,.771,.08*j),.0092,'Steel')
        tube((-.862,.768,.084*j),(-.282,.768,.084*j),.009,'Steel')
        tube((-.107,.291,.102*j),(-.08,.293+.164*j,.098*j),.012,'Silver')
        tube((-.08,.293+.164*j,.098*j),(-.08,.293+.164*j,.179*j),.022,'Rubber')
        tube((.324,1.04,.0),(.239,1.121,.272*j),.013,'Silver')
        tube((.239,1.121,.272*j),(.127,1.118,.291*j),.0197,'Rubber')
        tube((-.547,.354+.047*j,.08),(-.105,.298+.088*j,.08),.007,'Seam')
    tube((.331,.805),(.314,1.051),.014,'Silver')
    for i in range(6):tube((-.823+.09*i,.769,-.09),(-.823+.09*i,.769,.09),.007,'Steel')
    p.rod('Saddle',pt(-.283,.927),pt(-.072,.921),.082,'Harness',10,.04)
    p.rod('Headlamp',pt(.372,.883),pt(.479,.883),.047,'Steel',12,.069)
    p.rod('Glass',pt(.48,.883),pt(.512,.883),.062,'Ice',12,.028)
    p.path('Brake cable',[pt(*c) for c in [(.154,1.109,.233),(.418,.974,.187),(.498,.761,.115),(.397,.572,.038)]],.0034,'Rubber',5)
    hoop(p,x-.105*mirrored,y+.298,z+.043,.088,.012,'Steel',True,22)
def pole(p,x,z,height,ends):
    hewn(p,(x,.006,z),(x-.144,height,z-.081),.203,.211,'Timber',23,.008)
    for i in range(3):
        y=height-.173-.307*i
        bar(p,x-.131,y,z-.078,1.333,.092,.118,'Boards',.006)
        for s in (-1,1):
            q=V((x-.135+s*.496,y,z-.081))
            p.rod('Insulators',q,q+UP*.213,.041,'Lime',9)
            for h in [.132,.175]:p.rod('Insulators',q+UP*h,q+UP*(h+.017),.081,'Coach',11)
            if i>=len(ends) or (i==2 and s>0):continue
            cord(p,q+UP*.148,V(ends[i])+UP*(.151*s),.619+i*.178+s*.074,.012 if i else .018,wind=.183*s)
    for y in [.364,.832,3.819,4.231,height-.957]:
        bar(p,x-.118*y/height,y,z-.073*y/height,.24,.047,.243,'Seam',.005)
    q=V((x-.121,height-1.197,z-.084))
    arm=q+V((-.073,.049,1.042))
    p.rod('Sconce',q,arm,.034,'Steel',9)
    p.rod('Stay',q-UP*.552,arm-SOUTH*.147,.021,'Steel',8)
    p.rod('Shade',arm,arm-UP*.114,.069,'Steel',14,.227)
    p.rod('Spill',arm-UP*.114,arm-UP*.176,.211,'Filament',16,.107)
def spall(p,x0,x1,y0,y1,z,seed,coverage=.53,mat='Mortar',pitch=.118):
    rng=random.Random(seed)
    step=max(1,int((x1-x0)/pitch));rows=max(1,int((y1-y0)/pitch))
    v=[];f=[]
    for j in range(rows+1):
        for i in range(step+1):
            x=x0+(x1-x0)*i/step
            y=y0+(y1-y0)*j/rows
            patch=sin(x*2.91+y*.973+seed*.101)+.576*sin(y*4.78+x*.38+seed)+.37*sin(y*9.53-x*7.233)
            value=patch*.297+.693*(coverage-.5)+rng.uniform(-.103,.1)
            v.append((x+rng.uniform(-.031,.032),y+rng.uniform(-.033,.031),z+min(.037,.082*value)+rng.uniform(-.011,.011)))
            if i and j:
                k=j*(step+1)+i
                f.extend([(k-step-2,k-step-1,k),(k-step-2,k,k-1)])
    p.add('Spalled render',v,f,mat,smooth=True)
def ragged_roof(p,x,y,z,w,d,peak=.265):
    def band(u,v):
        a=(u-.5)*w;b=(v-.5)*d
        snow=relief('snow_03',a*.309,b*.39)
        return x+a+.024*sin(a*8.43+b),y+peak*(.756+.224*cos(a*3.03+b*2.43)+.456*snow)-.039*(abs(2*u-1)**5+abs(2*v-1)**7),z+b+.059*sin(4.74*a+.72*b)
    n=int(w*7.6)
    p.sheet('Drifted eave',n,max(6,int(d*6)),band,'Snow',True)
    for side in [0,1]:
        p.sheet('Thaw line',n,3,lambda u,v:(band(u,side)[0],band(u,side)[1]*(1.-v)+v*(y-.024+.061*sin(31*u)),band(u,side)[2]+.041*sin(pi*v)),'Snow',side==1)
    for i in range(int(w*4.167)):
        t=R.random()
        a,b,c=band(t,1.)
        v=V((a,y+.019,c+.023))
        if R.random()<.37:continue
        p.rod('Half melted',v,v+V((.021,-R.uniform(.071,.436),.007)),R.uniform(.008,.033),'Ice',6,.002)
def pile(p,x,y,z,w=1.053,num=3):
    for i in range(num):
        xx=x+R.uniform(-.126,.13);zz=z+R.uniform(-.062,.084)
        h=R.uniform(.276,.371)
        phase=R.random()*TAU
        def sack(a,b):
            u=TAU*a;shape=max(.0,sin(pi*b))**.282
            return (xx+w*.571*math.copysign(abs(cos(u))**.676,cos(u))*shape+.047*sin(b*6.934+phase),
                    y+h*b+.0124*sin(5*u+b*6.71+phase)*shape,
                    zz+.359*math.copysign(abs(sin(u))**.751,sin(u))*shape+.021*sin(11*u+sin(phase)-2.44*b)*shape)
        dye='Felt' if R.random()<.37 else 'Linen'
        p.sheet('Bagging',33,12,sack,dye,True)
        p.path('Sewn edge',[sack(k/33,.574) for k in range(34)],.009,'Harness',5)
        for j in range(2):p.path('Patches',[sack((.22+j*.034),k/7) for k in range(1,7)],.014,'Redcloth',5)
        y+=h-.016
    cob(p,xx,y-.023,zz,w*.56,.102,.326,'Snow',.093,n=14)
def steps(p,x,z,half,count,delta=.198,tread=.291,invert=False):
    direction=1 if invert else -1
    for i in range(count):
        a=x+direction*i*tread
        h=.102+i*delta
        for k in [-1,1]:
            hewn(p,(a-.163,h,z+k*half*.507),(a+.163,h,z+k*half*.507),.089,half-.012,'Boards',4,.003)
            for j in [-1,1]:
                v=V((a+j*.089,h+.042,z+k*(half-.093)))
                p.rod('Spikes',v,v+UP*.011,.012,'Steel',7)
        if i%2==0:hewn(p,(a,h,z+half-.084),(a,h+1.051,z+half-.084),.083,.088,'Timber',7)
        if i%4!=2:cob(p,a,h+.037,z+half*.694,.195,.031,.198,'Snow',.107,n=9)
    for k in [-1,1]:
        side=z+(half-.094)*k
        tip=x+direction*((count-1)*tread+.192)
        hewn(p,(x-direction*.118,.023,side),(tip,count*delta-.047,side),.176,.144,'Timber',21,.0058)
        hewn(p,(x-direction*.118,1.098,side),(tip,count*delta+1.085,side),.112,.098,'Boards',22,.0051)
def shade_materials():
    for key,data in list(CODES.items()):
        m=bpy.data.materials.get(key)
        if not m or m.get('weather_layers'):continue
        m['weather_layers']=1
        nodes=m.node_tree.nodes;connect=m.node_tree.links.new
        bs=nodes.get('Principled BSDF')
        if not bs:continue
        def node(kind,x,y,title):
            t=nodes.new('ShaderNode'+kind);t.location=x,y;t.label=title
            return t
        def mul(port,factor,weight,x,y):
            v=node('MixRGB',x,y,'Weathering')
            v.blend_type='MULTIPLY'
            if isinstance(weight,(float,int)):v.inputs[0].default_value=weight
            else:connect(weight,v.inputs[0])
            if port.is_linked:connect(port.links[0].from_socket,v.inputs[1])
            elif port.type=='RGBA':v.inputs[1].default_value=port.default_value
            else:v.inputs[1].default_value=(port.default_value,)*3+(1.,)
            if isinstance(factor,tuple):v.inputs[2].default_value=factor
            else:connect(factor,v.inputs[2])
            connect(v.outputs[0],port)
        def scan(channel,y):
            file=ROOT/'tools'/'hd'/(data[1]+'_'+channel+'.jpg')
            if not file.is_file():return None
            im=node('TexImage',-1013,y,channel+' · '+data[1])
            im.image=bpy.data.images.load(str(file),check_existing=True)
            im.image.colorspace_settings.name='Non-Color'
            return im.outputs[0]
        def noises(scale,detail,y):
            n=node('TexNoise',-682,y,'Pore and dirt breakup')
            n.inputs['Scale'].default_value=scale
            n.inputs['Detail'].default_value=detail
            n.inputs['Roughness'].default_value=.714
            connect(tc.outputs['Object'],n.inputs['Vector'])
            return n.outputs[0]
        tc=node('TexCoord',-1453,613,'Metric fields')
        if key in ('ClearPane','MistPane','ClearRoof'):
            bs.inputs['Transmission Weight'].default_value=.955
            bs.inputs['Metallic'].default_value=.0
            bs.inputs['Base Color'].default_value=(.878,.931,.917,1.)
            bs.inputs['IOR'].default_value=1.514
            form=noises(2.23,7.,847);drops=noises(328.,3.,-713)
            frost=node('MapRange',-416,722,'Breath on glass')
            frost.inputs[1].default_value=.396;frost.inputs[2].default_value=.654
            frost.inputs[3].default_value=.016 if key=='ClearPane' else .03
            frost.inputs[4].default_value={'MistPane':.361,'ClearPane':.047,'ClearRoof':.075}[key]
            connect(form,frost.inputs[0]);connect(frost.outputs[0],bs.inputs['Roughness'])
            # Condensation and frost are mostly around the putty and sill.
            def mathop(op,a,b,x,y):
                o=node('Math',x,y,op);o.operation=op
                for i,v in enumerate((a,b)):
                    if isinstance(v,(float,int)):o.inputs[i].default_value=v
                    else:connect(v,o.inputs[i])
                return o.outputs[0]
            xy=node('SeparateXYZ',-978,1262,'Casement bounds')
            connect(tc.outputs['UV'],xy.inputs[0])
            u,v=xy.outputs[0],xy.outputs[1]
            side=mathop('MINIMUM',u,mathop('SUBTRACT',1.,u,-727,1651),-557,1451)
            top=mathop('MINIMUM',v,mathop('SUBTRACT',1.,v,-734,1311),-522,1266)
            border=mathop('MINIMUM',side,top,-278,1211)
            rough_edge=mathop('SUBTRACT',mathop('MULTIPLY',noises(25.,5.,1006),.292,-376,937),border,-73,1112)
            rim=node('MapRange',92,1302,'Frost around the putty')
            connect(rough_edge,rim.inputs[0]);rim.inputs[1].default_value=.031;rim.inputs[2].default_value=.19
            rim.inputs[3].default_value=0.;rim.inputs[4].default_value=.574
            connect(mathop('ADD',frost.outputs[0],rim.outputs[0],323,938),bs.inputs['Roughness'])
            bs.inputs['Base Color'].default_value=(.943,.969,.976,1.)
            bump=next((n for n in nodes if n.type=='BUMP'),None)
            if bump:
                connect(drops,bump.inputs['Height'])
                bump.inputs['Distance'].default_value=.000043
                bump.inputs['Strength'].default_value=.128
            amt=next((n for n in nodes if n.type=='MATH'),None)
            if amt:
                amt.inputs[1].default_value=.139
                amt.inputs[2].default_value=.721 if key!='MistPane' else .918
                lp=node('LightPath',-164,-703,'Thin window shadow')
                mix=next((v for v in nodes if v.type=='MIX_SHADER'),None)
                if mix:
                    direct=mathop('SUBTRACT',1.,lp.outputs['Is Shadow Ray'],142,-763)
                    connect(mathop('MULTIPLY',direct,amt.outputs[0],321,-432),mix.inputs[0])
            continue
        if key in ('Warm','Steamglass'):
            fac=noises(1.563,6.,149)
            ramp=node('ValToRGB',-343,185,'Obstructed tungsten spill')
            r=ramp.color_ramp
            r.elements[0].position=.233;r.elements[0].color=(*lin('261714'),1.)
            r.elements[1].position=.738;r.elements[1].color=(*lin('edb068'),1.)
            r.elements.new(.518).color=(*lin('91603f'),1.)
            connect(fac,ramp.inputs[0]);connect(ramp.outputs[0],bs.inputs['Emission Color'])
            bs.inputs['Emission Strength'].default_value=.926
            bs.inputs['Base Color'].default_value=lin('715744')+(1.,)
            continue
        if key=='Filament':bs.inputs['Emission Strength'].default_value=13.31
        if not data[1]:continue
        timber=key in ('Timber','Boards','Cut')
        cloth=key in ('Bluecloth','Linen','Redcloth','Felt')
        snow=key=='Snow'
        ao=scan('AO',-841);height=scan('Displacement',-1172)
        if ao is not None:mul(bs.inputs['Base Color'],ao,.683,-134,668)
        if height is not None:
            bump=node('Bump',-.0,-714,'Grain relief')
            bump.inputs['Strength'].default_value=.396 if timber else .252
            bump.inputs['Distance'].default_value=.0068 if timber else (.0182 if key in ['Brick','Mortar','Lime'] else .0021)
            connect(height,bump.inputs['Height'])
            if bs.inputs['Normal'].is_linked:connect(bs.inputs['Normal'].links[0].from_socket,bump.inputs['Normal'])
            connect(bump.outputs[0],bs.inputs['Normal'])
        if key in ('Redcloth','Bluecloth','Linen','Felt'):
            dye=node('RGB',-653,472,'Wool dye')
            dye.outputs[0].default_value=(*lin({'Redcloth':'943d32','Bluecloth':'354769','Linen':'b1a991','Felt':'62534e'}[key]),1.)
            fiber=node('MixRGB',-209,453,'Restore dyed cloth value')
            fiber.blend_type='MIX'
            fiber.inputs[0].default_value=.687
            if bs.inputs['Base Color'].is_linked:connect(bs.inputs['Base Color'].links[0].from_socket,fiber.inputs[1])
            connect(dye.outputs[0],fiber.inputs[2]);connect(fiber.outputs[0],bs.inputs['Base Color'])
        if cloth:
            bs.inputs['Sheen Weight'].default_value=.217
            bs.inputs['Sheen Roughness'].default_value=.661
        if snow:
            bs.inputs['Subsurface Weight'].default_value=.081
            bs.inputs['Subsurface Scale'].default_value=.0167
            bs.inputs['Subsurface Radius'].default_value=(.52,.74,.89)
            bs.inputs['Specular IOR Level'].default_value=.374
            continue
        if key not in ('Timber','Boards','Cut','Steel','Seam','Brick','Lime','Mortar','Redcloth','Paint','Blue','RustBrick','Cast','Roof','Oxide'):continue
        patina=noises(.926,6.78,1078)
        water=node('SeparateXYZ',-1032,1333,'Capillary rise')
        connect(tc.outputs['Object'],water.inputs[0])
        diff=node('Math',-459,1282,'Base darkening');diff.operation='SUBTRACT'
        connect(water.outputs[2],diff.inputs[0]);connect(patina,diff.inputs[1])
        damp=node('MapRange',-128,1125,'Wet base')
        damp.inputs[1].default_value=-.284;damp.inputs[2].default_value=.521
        damp.inputs[3].default_value=.836;damp.inputs[4].default_value=.036
        connect(diff.outputs[0],damp.inputs[0])
        mul(bs.inputs['Base Color'],(.162,.171,.193,1.),damp.outputs[0],114,832)
        mul(bs.inputs['Roughness'],(.413,.415,.419,1.),damp.outputs[0],147,-883)
        stain=node('ValToRGB',-366,579,'Old lacquer')
        tones=stain.color_ramp
        tones.elements[0].position=.291
        tones.elements[0].color=(.167,.169,.164,1.)
        tones.elements[1].position=.681
        tones.elements[1].color=(1.23,1.254,1.261,1.)
        connect(patina,stain.inputs[0])
        mul(bs.inputs['Base Color'],stain.outputs[0],.72,367,589)
        bs.location=(666,206);nodes.get('Material Output').location=(1023,224)
def solid_glass(objects):
    for obj in objects:
        if obj.type!='MESH' or not obj.data.materials:continue
        surface=obj.data.materials[0].name
        if surface not in ['ClearPane','ClearRoof','MistPane']:continue
        # Smooth shading on a solidified quad makes four rounded corners
        # bend the transmitted view as if each window were a convex lens.
        for f in obj.data.polygons:f.use_smooth=False
        t=obj.modifiers.new('Pane · 4 mm','SOLIDIFY')
        t.thickness=.004;t.offset=-1.
def inn_yard(p,l,r):
    for s,q in [(-1,l),(1,r)]:
        spall(q,s*5.801,s*4.562,.44,2.938,.0,9) if s<0 else spall(q,4.562,5.801,.44,2.938,.0,831,.712,'Lime')
        spall(q,min(.988*s,1.442*s),max(.988*s,1.442*s),.3,2.81,.0,41+s,.621,'Lime')
        for j in [1,2]:
            spall(p,min(2.741*s,3.631*s),max(2.741*s,3.631*s),3.*j+.121,3.*j+2.78,-.006,28*j+s,.655,'Lime')
    steps(p,-1.446,2.537,.612,15,.199,.293)
    firewood(p,-4.914,.02,2.756,1.688,1.481)
    for x,z,w,n in [(-6.927,2.392,1.046,4),(-6.21,2.616,.777,5),(-6.346,3.241,.911,3),(-7.224,3.084,.746,2)]:
        pile(p,x,.031,z,w,n)
    bucket(p,-3.762,.014,3.198,.193,.343,'Silver',1.23)
    bucket(p,-3.244,.027,3.038,.207,.413,'Steel',.21)
    table(p,3.841,.009,.911,2.392,.631,.468,'Timber',True)
    table(p,3.363,.01,1.97,1.337,.648,.614,'Boards',False)
    bicycle(p,5.338,.031,2.153,-1)
    for x in (1.822,2.09):
        p.loft('Boots',[(x,.01,1.126,.155,.341,.041),(x,.103,1.131,.147,.336,.046),
            (x,.15,1.053,.128,.195,.04),(x,.359,1.051,.15,.178,.049)],'Harness',.008)
        bar(p,x,.038,1.136,.162,.052,.351,'Rubber',.015)
    for x,y,z in [(.0,2.294,1.327),(3.68,2.317,1.357),(-3.712,2.372,1.373)]:lantern(p,x,y,z,2.846)
    pole(p,7.671,4.31,6.75,[(5.97,6.14,1.68),(5.97,5.47,1.683),(5.97,4.84,1.687)])
    for (x,z,w,d,h,s,wind) in [(-6.425,3.849,4.274,1.24,.358,52,.019),(-6.621,.972,2.011,2.189,.41,13,-.023),
            (5.453,2.423,3.657,.772,.108,127,.152),(6.452,1.461,1.748,2.628,.243,138,.031),
            (4.863,5.48,4.224,.938,.193,144,-.06),(-6.051,6.211,5.76,1.42,.253,167,.083),
            (-8.841,8.27,4.162,1.234,.25,171,-.08)]:
        accumulation(p,x,z,w,d,h,s,wind=wind)
    for h in [3.037,5.998,9.017]:ragged_roof(p,0,h,1.903,13.332,.349,.137 if h<8 else .255)
    table(p,3.84,.027,-3.426,2.213,.879,.753)
    for dd in [-.841,.84]:table(p,3.84,.022,-3.426+dd,2.127,.399,.441)
    for k in range(3):jug(p,3.398+k*.194,.782,-3.47,.048,.16+.034*k)
    table(p,-4.308,.023,-4.11,2.651,.762,.869)
    for i in range(5):jug(p,-4.983+i*.291,.896,-4.139,.085,.308,'Blue' if i%2 else 'Lime')
    firewood(p,4.741,.042,-7.776,1.624,1.17)
