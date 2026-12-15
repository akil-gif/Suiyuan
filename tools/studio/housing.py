"""Southern workers' court. Independent buildings, true reveals, sheet roofs,
service balconies and a different structural section on each side of the street.
The plot survey comes from the same metres used by the collision/navigation map.
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from geo import *

survey=json.loads((SOURCE/'plots.json').read_text(encoding='utf-8'))
survey.sort(key=lambda e:(-e[0],e[2]))
assert len(survey)==11
# The west row was a 1.68 m stage flat. Its new back wall leaves a service
# alley beside the viaduct footings. Keep No. 7 under the hammerhead.
for row in survey:
    if row[0]<0:
        row[4]=4.12
        row[5]=min(3,row[5])
def hood(p,name,x,y,z,w,d,thick,material,angle,rng,snow=True):
    # The pitch is measured in the plane normal to the street.
    p.box(name,(x,y,z),(w,thick,d),material,.004,(-angle,0,0))
    if not snow:return
    top=y+thick*.48+.02
    seed=rng.random()*24.
    def snowbank(u,v):
        off=(v-.5)*d
        L=(u-.5)*(w+.042)
        j=math.sin(13.*L+seed)*.008+math.sin(5.93*L+.63*seed)*.013+math.cos(3.783*off)*.004
        crest=.037+.012*math.cos(3.34*L+off)+.023*math.sin(math.pi*v)+.025*math.exp(-v*8.)
        edge=(max(abs(2*u-1),abs(2*v-1)))**13
        return (x+L,top+off*math.sin(angle)+max(.003,crest+j*1.38)-.061*edge,z+off*math.cos(angle)-.018*edge)
    p.sheet('Wind-packed cap',max(9,round(w*6)),max(4,round(d*4)),snowbank,'Snow',True)
    if d>1.:
        for i in range(round(2.84*w)):
            u=.013+rng.random()*.974
            a,b,c=snowbank(u,0.)
            length=rng.uniform(.069,.292)*(1.+.418*math.sin(a*8.32))
            p.rod('Rime',(a,b+.008,c),(a-.009,b-length,c-.016),rng.uniform(.009,.028),'Ice',6,.0014)

def shutter(near,x,y,w,h,track):
    near.box('Counterweight shutter',(x,y,.138),(w-.035,h-.039,.049),'Shutter',.007)
    for s in (-1,1):
        near.box('Rolled channel',(x+s*(w*.5-.031),y,.047),(.067,h,.077),'Seam',.005)
    for j in range(7):
        near.box('Interlocking strip',(x,y-h*.443+j*.147*h,.095),(w-.075,.026,.057),'Steel',.004)
    near.box('Toe',(x,y-h*.5+.169,.038),(w,.14,.044),'Paint',.005)
    near.box('Steel pull',(x,y-h*.5+.311,.02),(.286,.033,.066),'Silver',.005)

def entry(p,f,x,w,h,floor,rnd,design):
    s=w*.5
    p.box('Door backing',(x,floor+h*.5,.34),(w,h,.09),'Shadow')
    tint=['Blue','Paint','Boards','Timber'][design%4]
    for side in (-1,1):
        f.box('Jamb post',(x+side*(s-.044),floor+h*.5,.12),(.089,h,.173),'Timber',.007)
        f.box('Weather bar',(x+side*(s-.094),floor+h*.5,.152),(.024,h,.032),'Seam')
    f.box('Lintel post',(x,floor+h-.041,.119),(w,.083,.176),'Timber',.006)
    p.box('Door leaf',(x,floor+h*.5,.218),(w-.13,h-.086,.077),tint,.008)
    for i in range(4):
        f.box('Tongue-and-groove',(x+(i-1.5)*(w-.21)/4,floor+.705,.167),((w-.21)*.247,1.19,.041),tint,.005)
    f.box('Kick plate',(x,floor+.155,.135),(w-.2,.222,.037),'Steel',.006)
    f.box('Lock case',(x+s-.189,floor+.94,.123),(.091,.276,.061),'Seam',.006)
    f.rod('Handle',(x+s-.19,floor+.985,.069),(x+s-.34,floor+.984,.043),.016,'Gold',10)
    for j in range(2):
        f.box('Door strap',(x-s+.192,floor+.402+j*1.376,.116),(.252,.078,.054),'Steel',.007)
    pane_w=w-.353
    f.box('Overlight',(x,floor+h-.48,.147),(pane_w,.532,.035),'Warm' if design%3 else 'Cool')
    for i in [-1,0,1]:
        f.box('Weather rail',(x+pane_w*.5*i,floor+h-.48,.114),(.029,.579,.041),'Seam',.003)
    for i in [-1,1]:
        f.box('Weather rail',(x,floor+h-.48+i*.286,.114),(pane_w+.072,.048,.045),'Seam',.003)
    if floor<1:
        f.box('Stone threshold',(x,.037,-.179),(w+.087,.074,.433),'Cast',.014)
        f.box('Door number',(x-s-.114,1.628,-.026),(.167,.241,.046),'Blue',.006)
        for k in range(3):f.box('Plaque enamel',(x-s-.114,1.69-k*.052,-.053),(.124-.023*k,.011,.01),'Silver')

def sash(p,f,x,w,sill,h,rng,channel,style):
    # The void from the outer wall face to the frame is real geometry.
    y=sill+h*.5
    z=.146+rng.uniform(-.041,.048)
    s=w*.5
    trim=['Seam','Timber','Blue','Steel'][style%4]
    p.box('Dark reveal',(x,y,.677),(w+.047,h+.07,.105),'Shadow')
    p.box('Room beyond',(x,y,.49),(w-.041,h-.045,.044),channel)
    f.box('Sill block',(x,sill-.023,.021),(w+.206,.096,.441),'Cast',.012)
    f.box('Sill flashing',(x,sill+.026,-.058),(w+.204,.014,.316),'Steel',.002)
    f.box('Sill snow',(x,sill+.052,-.119),(w+.144,.049,.204),'Snow',.012)
    for s1 in [-1.,1.]:
        f.box('Sash jamb',(x+s1*(s-.036),y,z),(.078,h,.094),trim,.005)
        f.box('Sash rail',(x,y+s1*(h*.5-.034),z),(w,.075,.096),trim,.005)
        f.box('Inner jamb',(x+s1*(s-.089),y,z+.018),(.021,h-.11,.058),'Steel')
    # A mullion, upper vent and a small lip that casts a line across each pane.
    div=max(2,round(w/.568))
    for j in range(1,div):
        f.box('Sash mullion',(x-s+w*j/div,y,z-.012),(.053,h-.113,.087),trim,.005)
    if style%3!=1:
        f.box('Transom',(x,y+h*.221,z-.016),(w-.072,.047,.097),trim,.003)
    if channel in ('Warm','Steamglass'):
        for k in (-1,1):
            wid=rng.uniform(.096,.254)
            x1=x+k*(s-.043-.5*wid)
            f.sheet('Drawn curtain',5,4,lambda u,v:(x1+wid*(u-.5)+k*.06*math.sin(3.14*v),
                sill+h*.04+h*.93*v,z+.14+.025*math.sin(14.1*u+v)),'Linen')
        # Practical light and an irregular row of stored objects in silhouette.
        if style%2:
            f.rod('Drop wire',(x+.095,sill+h-.04,z+.18),(x+.095,sill+h-.268,z+.18),.006,'Seam')
            f.rod('Pendant shade',(x+.095,sill+h-.311,z+.18),(x+.095,sill+h-.215,z+.18),.122,'Timber',10,.036)
            f.rod('Pendant',(x+.095,sill+h-.337,z+.18),(x+.095,sill+h-.301,z+.18),.035,'Filament')
        for k in range(rng.randrange(1,5)):
            height=rng.uniform(.109,.251)
            f.rod('Sill crock',(x-.324+k*.136,sill+.052,z+.105),(x-.324+k*.136,sill+height,z+.105),.047,'Felt',7,.055)
    elif style%3==1:
        for j in range(6):
            pos=x-s+.1+(w-.2)*j/5
            f.rod('Guard bars',(pos,sill,-.039),(pos,sill+h,-.039),.012,'Steel',6)
        for offset in (.322,.769):
            f.box('Guard rails',(x,sill+h*offset,-.039),(w+.036,.032,.039),'Steel')
    if style%5==1:
        for side in [-1,1]:
            f.box('Hold-open shutter',(x+side*(s+.138),y,-.104),(.277,h+.061,.063),'Boards',.0,(0,side*.37,0))
            for dz in [-.29,.29]:
                f.box('Shutter hinge',(x+side*(s+.138),y+dz*h,-.147),(.266,.05,.024),'Steel',.0,(0,side*.37,0))

def balcony(p,f,x,y,w,rng,cloth):
    p.box('Precast balcony',(x,y-.084,-.441),(w,.164,.977),'Cast',.023)
    p.box('Front angle',(x,y-.056,-.954),(w+.076,.148,.055),'Oxide',.006)
    for side in [-1,1]:
        x1=x+side*(w*.5-.096)
        f.frame('Balcony haunch',(x1,y-.132,-.778),(x1,y-.826,-.019),.093,.082,'Steel',.007)
        f.box('Plate',(x1,y-.684,-.032),(.163,.443,.078),'Steel',.006)
        for h in [y+.142,y+.922]:
            f.rod('Return rail',(x1,h,-.915),(x1,h,-.027),.024,'Blue')
    for j in range(12):
        x1=x-w*.5+.083+(w-.166)*j/11
        f.rod('Balustrade',(x1,y,-.919),(x1,y+.95,-.919),.029 if j in [0,5,11] else .013,'Steel',7)
    for h in [.146,.767,.948]:
        f.rod('Hand rail',(x-w*.5,y+h,-.919),(x+w*.5,y+h,-.919),.023,'Blue',8)
    f.rod('Rail cap',(x-w*.5,y+.966,-.914),(x+w*.5,y+.966,-.914),.021,'Snow',7)
    if cloth:
        f.sheet('Balcony quilt',28,8,lambda u,v:(x+(u-.5)*w*.65,y+.361+.63*v+.052*math.sin(u*9.41),
           -.939-.038*math.sin(27.5*u+1.53*v)-.047*(1.-v)),rng.choice(['Felt','Bluecloth','Redcloth']))
    else:
        for k in range(2):
            f.box('Stored coal',(x-.311+.245*k,y+.151+.267*k,-.395),(.712,.28,.417),'Timber',.006)

def drain(p,f,x,y,d,rng):
    # Short angled offsets join the gutter to the wall; shoes discharge
    # away from the render and do not float above the pavement.
    p.path('Downpipe',[(x,y+.042,-.303),(x,y-.183,-.312),(x,y-.401,-.113),
                      (x,.376,-.113),(x,.217,-.204),(x,.111,-.352)],.067,'Oxide',12)
    for j in range(max(2,round(y/1.26))):
        level=.491+j*1.26
        f.rod('Pipe clamp',(x,level-.032,-.112),(x,level+.032,-.112),.084,'Steel',10)
        f.box('Clamp back',(x,level,-.037),(.202,.063,.086),'Steel')
    f.box('Splash block',(x,.023,-.366),(.315,.045,.321),'Plinth',.007)

def roof(p,f,w,d,h,kind,rng):
    pitch=[.129,.071,.165,.04,.113,.161,.206,.109,.123,.039,.151][kind]
    span=(d+.722)*.5
    over=.349
    y=h+.185+span*math.sin(pitch)
    hood(p,'Lean-to roof',.0,y,(d+.722)*.5-over,w+.493,2*span,.118,'Roof',pitch,rng)
    f.box('Eaves beam',(0,h+.101,-.272),(w+.434,.217,.151),'Boards',.007)
    f.box('Gutter',(0,h+.115,-.393),(w+.447,.086,.129),'Seam',.01)
    f.rod('Gutter lip',(-w*.5-.246,h+.165,-.451),(w*.5+.238,h+.165,-.451),.018,'Steel',8)
    for s in [-1,1]:
        x=s*(w*.5-.036)
        pts=[(x,h-.085,0),(x,h+.203,0),(x,h+.203+d*math.tan(pitch),d),(x,h-.085,d)]
        p.add('Sloping gable',pts,[(0,1,2,3) if s>0 else (3,2,1,0)],'Roof')
        f.frame('Gable flashing',(s*(w*.5+.198),h+.223,-over),(s*(w*.5+.198),h+.21+2*span*math.sin(pitch),d+.302),.106,.084,'Seam')
    p.box('High edge',(0,h+.044+.5*d*math.tan(pitch),d-.069),
          (w-.073,.171+d*math.tan(pitch),.152),'Roof')
    for j in range(9):
        x=(j/8.-.5)*(w-.18)
        f.box('Rafter end',(x,h+.04,-.14),(.079,.148,.518),'Timber',.004,(-pitch,0.,0.))
    # A chimney rooted in the roof, with a skirt and a rain cap.
    for i in range(1+int(kind in (1,4,7))):
        x=rng.uniform(-.325,.325)*w
        z=rng.uniform(.29,.77)*d
        y1=h+.232+z*math.tan(pitch)
        length=rng.uniform(.658,1.926)
        p.box('Flue flashing',(x,y1+.067,z),(.461,.143,.481),'Seam',.006,(-pitch,0.,0.))
        p.rod('Stove flue',(x,y1-.119,z),(x,y1+length,z),.106,'Oxide',12)
        for b in [.12,length-.122]:
            f.rod('Collar',(x,y1+b,z),(x,y1+b+.048,z),.133,'Steel',12)
        f.rod('Rain hood',(x,y1+length+.034,z),(x,y1+length+.159,z),.199,'Seam',12,.071)
        f.rod('Rain hood frost',(x,y1+length+.071,z),(x,y1+length+.168,z),.173,'Snow',12,.068)
    if kind%3==0:
        q=w*.273
        a=h+.239+d*.77*math.tan(pitch)
        f.rod('Mast',(q,a-.25,d*.77),(q,a+2.041,d*.77),.022,'Steel')
        f.rod('Aerial spine',(q-.77,a+1.943,d*.77),(q+.68,a+1.943,d*.77),.017,'Steel')
        for j in range(7):
            half=.471-.04*j
            f.rod('Aerial',(q-.603+.2*j,a+1.958,d*.77-half),(q-.603+.2*j,a+1.958,d*.77+half),.011,'Steel',6)
    drain(p,f,w*.452,h+.131,d,rng)

def house(lod0,lod1,index,item):
    side,x,z,width,depth,levels,_=item
    rng=random.Random(92037+index*1321)
    w=round(width,3)
    d=round(depth,3)
    # Pitched low sheds on the viaduct side. Above the taller eastern row
    # a stepped pair of older dormitories breaks the roof line.
    height=3.12*levels+.55
    shell=['Brick','Lime','Mortar','Brick','Roof','Lime','Mortar','Roof','Brick','Mortar','Roof'][index]
    label=f'Terrace {index:02d}'
    k0=coll(label+' facade',lod0)
    k1=coll(label+' finish',lod1)
    pose=((x,0.,z),(0.,0.,1.),(0.,1.,0.),(side,0.,0.))
    p=Parts(k0,*pose)
    f=Parts(k1,*pose)
    p.box('Rear wall',(0,(height+2.99)*.5,d-.16),(w,height-2.99,.309),shell)
    if levels>1:p.box('Interior stop',(0,(height+3.12)*.5,.92),(w-.34,height-3.12,.36),'Shadow')
    for s in (-1,1):
        p.box('Party wall',(s*(w*.5-.129),(height+2.99)*.5,d*.5+.164),(.258,height-2.99,d-.328),shell)
        p.box('Quoin',(s*(w*.5-.094),(height+2.99)*.5,.096),(.187,height-2.99,.286),'Cast',.009)
        # Exposed gable ends have masonry movement joints and a real high vent.
        for j in range(levels):
            z1=d*rng.uniform(.31,.67)
            x1=s*(w*.5+.013)
            h=3.12*j+2.217
            p.box('Vent hole',(x1,h,z1),(.033,.55,.817),'Shadow')
            for n in range(7):
                f.box('Vent slat',(x1+s*.047,h-.226+.076*n,z1),(.103,.027,.811),'Oxide',0.,(0.,0.,s*.29))
            if d>4.:
                f.box('Raking sill',(x1+s*.022,h-.313,z1),(.196,.081,.906),'Cast',.006)
                for k in range(2):
                    f.box('Tie plate',(x1+s*.006,j*3.12+.77,d*(.15+.67*k)),(.04,.226,.221),'Steel',.005)
    for level in range(levels):
        p.prefix=f'{level+1}F '
        f.prefix=f'{level+1}F '
        base=3.12*level
        lintel=base+2.514
        is_shop=level==0
        if is_shop:
            # The assembled shot and game place the independent first
            # floor walls, working doors and glazing from the same survey.
            p.box('Slab nose',(0,3.031,.083),(w+.119,.133,.322),'Cast',.007)
            p.box('Occupied floor',(0,3.051,d*.5),(w,.149,d),'Cast')
            continue
        if w<5.4:
            bays=[(-1.11,1.08),(.743,1.69)]
        elif (index+level)%4==2:
            bays=[(-1.937,1.53),(.108,1.531),(2.123,1.185)]
        elif level>0 and index%2:
            bays=[(-1.563,2.24),(1.54,2.186)]
        else:
            bays=[(-2.024,1.346),(0.,1.469),(2.024,1.346)]
        porch=level==1 and index in (0,2,4,6)
        entrance=(len(bays)-1 if index in (1,3,7,9) else 0)
        left=-w*.5+.18
        # The four strips around each opening end at the actual reveal.
        for j,(u,bw) in enumerate(bays):
            door=(is_shop and j==entrance) or (porch and j==0)
            sill=base+(.058 if door else rng.uniform(.882,1.092))
            pier=u-bw*.5-left
            if pier>.019:
                p.box('Masonry pier',(left+pier*.5,base+1.257,.18),(pier,2.514,.36),shell)
            if sill>base+.06:
                p.box('Spandrel',(u,(base+sill)*.5,.18),(bw,sill-base,.36),shell)
            beam=lintel+.097
            f.box('Precast header',(u,beam,.075),(bw+.323,.168,.238),'Cast',.008)
            if shell=='Brick':
                for k in range(8):
                    f.box('Soldier course',(u+bw*((k+.5)/8-.5),beam+.135,-.017),(bw*.125-.006,.103,.071),'Brick',.002)
            if door:
                entry(p,f,u,bw,lintel-sill,sill,rng,index+j)
                if porch:balcony(p,f,u+.42,base+.075,min(2.427,w*.54),rng,index in [0,4])
            elif is_shop and index in (2,5,8,10) and j==1:
                shutter(f,u,(sill+lintel)*.5,bw,lintel-sill,'steel')
            else:
                channel=rng.choices(['Warm','Steamglass','Cool','BlackGlass'],[.412,.138,.28,.17])[0]
                sash(p,f,u,bw,sill,lintel-sill,rng,channel,index+j+level)
                if level>0 and not porch and (index+j)%3==0:
                    hood(f,'Window hood',u,lintel+.084,-.24,bw+.24,.584,.049,'Roof',.167,rng)
                    for s in [-1,1]:
                        x1=u+s*bw*.445
                        f.rod('Bracket',(x1,lintel-.259,.013),(x1,lintel-.015,-.487),.017,'Steel',6)
            left=u+bw*.5
        end=w*.5-.18
        if end>left:
            p.box('Masonry pier',(.5*(left+end),base+1.257,.18),(end-left,2.514,.36),shell)
        p.box('Band wall',(0,base+2.817,.18),(w,.606,.36),shell)
        p.box('Slab nose',(0,base+3.031,.083),(w+.119,.133,.322),'Cast',.007)
        p.box('Occupied floor',(0,base+3.051,d*.5),(w,.149,d),'Cast')
        if is_shop:
            for x1 in (-2.706,2.676):
                if abs(x1)>w*.45:continue
                for offset in range(3):
                    f.rod('Gas line',(x1+.061*offset,.0,-.076),(x1+.061*offset,2.976,-.076),.014,'Oxide' if offset==0 else 'Seam')
        if (index+level)%2==0:
            f.path('Facade conduit',[(-w*.5,base+2.843,-.103),(-.711,base+2.821,-.11),(w*.424,base+2.84,-.093)],.022,'Seam')
            for j in range(5):f.box('Saddle',((j-2)*.164*w,base+2.829,-.097),(.042,.083,.086),'Steel')
    p.prefix=f.prefix=''
    p.box('Attic infill',(0,height-.269,.183),(w,.555,.366),shell)
    roof(p,f,w,d,height,index,rng)
    # An aftermarket condenser with a louvred casing, fan rotor and feed.
    if levels>1 and index in [1,3,4,6]:
        x1=-w*.442
        h=4.632
        p.box('Heat pump',(x1,h,-.226),(.629,.526,.427),'Shutter',.021)
        f.rod('Fan',(x1,h,-.424),(x1,h,-.474),.218,'Shadow',23)
        f.rod('Hub',(x1,h,-.469),(x1,h,-.497),.042,'Silver',11)
        for k in range(9):
            a=TAU*k/9.
            f.rod('Fan mesh',(x1,h,-.491),(x1+.217*math.cos(a),h+.217*math.sin(a),-.489),.006,'Steel')
        f.path('Refrigerant',[(x1+.29,h,-.257),(x1+.401,h-.181,-.253),(x1+.395,h-.582,-.146),(x1+.311,h-.712,.035)],.021,'Oxide')
        f.box('Fan cap',(x1,h+.299,-.219),(.654,.065,.441),'Snow',.016)
    p.finish()
    f.finish()
    publish(k0,f'Block_Terrace{index:02d}')
    publish(k1,f'Block_Trim{index:02d}')

def main():
    new_scene()
    group=coll('Market · housing')
    for side,letter in [(1,'E'),(-1,'W')]:
        far=coll('Building '+letter,group)
        close=coll('Fixtures '+letter,group)
        for i,item in enumerate(survey):
            if item[0]==side:house(far,close,i,item)
        publish(far,'Market_'+letter)
        publish(close,'Market_'+letter+'_Detail')
    (RUNTIME.parent/'terraces.json').write_text(json.dumps([v[:6] for v in survey],indent=1),encoding='utf-8')
    camera('Facade · worn red brick',(3.17,1.762,113.32),(14.,4.174,105.),52.2,12.,6.4)
    light('Winter sun',(-4.,23.,65.),'c7e4ff',1.52,1.,(15.,0.,103.),'SUN')
    for j in range(6):
        light('Store spill',(11.492,2.082,86.53+6.84*j),'ffac62',72,1.96,(14.,1.65,86.53+6.84*j))
    save(LIBRARY/'Market_Housing.blend')
    if 'glb' in ARGS:export_glb(group,'Market_Housing')
    if 'render' in ARGS:preview('Facades',1152,8)
if __name__=='__main__':main()
