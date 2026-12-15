"""Costume layers for the original Suiyuan wardens and first-person wool gloves.
Wardens carry an inseparable, fabric-covered costume silhouette on the back.
No separate pickup, mechanism, skeleton, animation or gameplay code for it.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from geo import *
from math import sin,cos,pi
import random
rng=random.Random(874)
def fabric(p,name,levels,surface,steps=36,wobble=.002):
    verts=[];faces=[]
    for j,row in enumerate(levels):
        h,w,d,z,x=row
        for i in range(steps):
            a=TAU*i/steps
            wrinkle=wobble*(sin(8*a+11*h)+.32*cos(17*a-25*h)+.23*sin(26*a+h))
            verts.append((x+(w+wrinkle)*sin(a),h+.31*wrinkle,z+(d+.73*wrinkle)*cos(a)))
            if j:
                b=(j-1)*steps
                c=b+i;k=b+(i+1)%steps
                faces.append((c,k,k+steps,c+steps))
    faces.append(tuple(reversed(range(steps))))
    faces.append(tuple(range(len(verts)-steps,len(verts))))
    p.add(name,verts,faces,surface,0.,True)
def overcoat(g,variant):
    p=Parts(g)
    dye='Bluecloth' if not variant else 'Felt'
    # Chest space, centred at the thorax. Back and shoulder straps bend over the parka.
    fabric(p,'Mantle',[(-.185,.179,.146,.002,0),(-.172,.186,.157,.001,0),(-.116,.189,.157,.001,0),
        (-.01,.203,.163,.002,0),(.044,.212,.162,.001,0),(.109,.211,.151,-.002,0),(.132,.203,.145,-.004,0),
        (.156,.172,.129,-.002,0),(.177,.136,.104,-.006,0),(.183,.107,.091,-.008,0)],dye,46,.0039)
    for y in [-.143,.092]:
        for i in range(3):
            a=y+i*.007
            r=.215 if y>0 else .193
            path=[(r*sin(z*.04*pi),a,.163*cos(z*.04*pi)) for z in range(51)]
            p.path('Woven piping',path,.0044,'Linen' if i==1 else 'Gold',6)
    for side in (-1,1):
        p.path('Leather webbing',[(side*.133,-.208,-.125),(side*.122,-.025,-.143),(side*.131,.108,-.131),
            (side*.135,.149,-.101),(side*.132,.167,-.051),(side*.13,.17,.048),(side*.131,.157,.083),
            (side*.126,.129,.123),(side*.125,.047,.143),(side*.128,-.078,.133),(side*.127,-.224,.112)],.0176,'Harness',12)
        p.box('Epaulet',(side*.161,.16,-.012),(.055,.025,.123),dye,.0063)
        for j in range(2+variant):
            p.box('Braid',(side*(.148+j*.011),.173,-.011),(.006,.004,.083),'Gold',.0014)
        for j in range(3):
            y=-.101+j*.069
            p.rod('Snap',(side*.125,y,.126),(side*.125,y,.155),.0084,'Silver',12)
        p.box('Pocket',(side*.065,-.063,.161),(.093,.117,.031),dye,.009,(0,side*.22,0))
        p.box('Flap',(side*.067,-.024,.179),(.098,.037,.018),'Leather',.005,(0,side*.22,0))
        p.rod('Snap',(side*.068,-.028,.178),(side*.068,-.028,.191),.0079,'Gold',14)
    p.box('Zip',(.001,-.033,.164),(.013,.239,.009),'Rubber',.0032)
    for j in range(23):
        p.box('Zip teeth',(.001,-.139+.009*j,.17),(.009,.004,.003),'Steel',.0012)
    p.box('Number strip',(-.059,.048,.163),(.099,.038,.012),'Shadow',.004,(0,-.23,0))
    for k in range(13):
        x=-.096+k*.006
        p.box('Embroidery',(x,.048,.17+.23*(x+.059)),(.003,.014+.006*(k%2),.002),'Linen',.0007)
    p.rod('Shield rim',(.065,.049,.142),(.069,.049,.171),.033,'Gold',7)
    p.rod('Enamel',(.069,.049,.171),(.069,.049,.174),.027,'Blue',7)
    for a in [0,.333*pi,.667*pi]:
        d=V((sin(a),cos(a),0))*.022
        h=V((.069,.049,.175))
        p.rod('Snowflake',h-d,h+d,.0026,'Linen',6)
    # A single closed, imaginary rifle silhouette carried in a dark winter cover.
    cloth=[(-.419,.05,.025),(-.405,.054,.03),(-.267,.043,.028),(-.221,.027,.023),(-.196,.031,.024),(-.162,.052,.034),(-.121,.059,.035),(-.058,.062,.035),(.071,.047,.033),(.156,.042,.027),(.216,.034,.024),(.24,.019,.017),(.428,.016,.016),(.447,.019,.018),(.458,.017,.017)]
    def at(h):return V((.471*h-.014,h,-.216+.051*h))
    fabric(p,'Slung costume · sewn silhouette',[(h,w,d,at(h).z,at(h).x) for h,w,d in cloth],'Rubber',22,.0012)
    p.path('Fold',[(at(h).x,h,at(h).z-d) for h,w,d in cloth],.0022,'Harness',7)
    p.path('Canvas sling',[(-.125,.114,-.107),(-.144,.16,-.134),(-.13,.143,-.175),(-.082,.082,-.228),(.046,.024,-.245),(.146,-.112,-.144),(.129,-.19,-.108)],.012,'Felt',9)
    for h in [-.29,-.088,.151]:
        p.path('Canvas tie',[(at(h).x+.054*sin(a),h-.021*sin(a),at(h).z+.04*cos(a)) for a in [j*TAU/19 for j in range(20)]],.008,'Harness',8)
    return p.finish()
def glove(g):
    p=Parts(g)
    # A curved, sewn winter glove. Fingers close around the palm.
    fabric(p,'Quilted sleeve',[(-.48,.082,.077,0,.005),(-.404,.085,.079,.014,.011),(-.353,.091,.083,.023,.019),
        (-.308,.078,.072,.018,.02),(-.285,.086,.076,.011,.014),(-.246,.078,.074,.008,.008),
        (-.222,.066,.067,.005,.004),(-.199,.071,.069,.002,.004),(-.181,.061,.061,0,.003),
        (-.144,.067,.064,0,0),(-.13,.071,.062,0,0),(-.12,.062,.058,0,0),(-.11,.051,.047,0,0)],'Bluecloth',34,.0035)
    for j in range(13):
        a=-.121+j*.0048
        p.path('Knitted cuff',[(.047*cos(i*TAU/30),a,.045*sin(i*TAU/30)) for i in range(31)],.0049,'Felt',7)
    fabric(p,'Palm',[(-.088,.04,.034,0,.003),(-.067,.045,.04,0,.003),(-.036,.05,.041,-.004,0),(.018,.051,.036,-.006,0),(.024,.041,.033,-.004,0),(.026,.022,.02,.004,0)],'Leather',32,.0012)
    for j in range(4):
        x=(j-1.5)*.0241
        y=.038-.004*abs(j-1.)-.002*j
        trail=[(x,-.033,-.02),(x,.008,-.021),(x,y-.008,-.017),(x,y,-.007),(x,y+.001,.018),(x,y-.007,.032),(x,y-.018,.035),(x,y-.036,.033),(x,y-.049,.023),(x,y-.052,.018)]
        p.path('Leather finger',trail,.0144-.00057*j,'Harness',15,.0112)
        p.path('Welt',[(a-.005,b+.011,c) for a,b,c in trail[2:6]],.0014,'Leather',6)
    p.path('Thumb',[(-.013,-.062,.012),(-.042,-.038,.023),(-.055,-.02,.034),(-.056,-.006,.046),(-.047,.004,.052),(-.024,.009,.054),(-.008,.004,.053),(-.005,.001,.05)],.024,'Leather',18,.0131)
    for k in [-1,0,1]:
        p.path('Stitched dart',[(k*.023,-.07,-.032),(k*.022,-.04,-.044),(k*.022,.008,-.039)],.00183,'Harness',7)
    p.finish()
def guild(g,index):
    p=Parts(g)
    dye=['Redcloth','Blue','Paint','Bluecloth','Linen','Felt'][index]
    for j in range(4):
        a=-.027+j*.014
        p.path('Wool band',[(.071*cos(i*pi/18),a,.077*sin(i*pi/18)) for i in range(37)],.0085,dye,8)
    for y in [-.035,.023]:
        p.path('Hem',[(.078*cos(i*pi/18),y,.082*sin(i*pi/18)) for i in range(37)],.0027,'Harness',7)
    p.rod('Pin',(.057,-.004,.013),(.086,-.004,.014),.018,'Gold',9)
    for j in range(index%3+1):
        p.box('Bar',(.087,.004-j*.007,.014),(.003,.004,.017),'Linen',.001)
    p.finish()
def create():
    sc=new_scene()
    for i in range(2):
        g=coll('Watch '+str(i))
        parts=overcoat(g,i)
        publish(g,'Watch'+str(i))
        for m in parts:
            if i:m.rotation_euler.z=pi
            m.location+=coord(((i-.5)*.691,0,0))
    g=coll('Glove')
    glove(g);publish(g,'Glove')
    for m in g.all_objects:m.location+=coord((1.036,0,0))
    for j in range(6):
        g=coll('Local '+str(j))
        guild(g,j);publish(g,'Band'+str(j))
        for m in g.all_objects:m.location+=coord((1.263,0,j*.25))
    camera('Tailoring',(.417,.245,1.871),(0,0,0),32.,1.931,8.)
    light('Worklight',(-.581,.61,.511),'ffdaa6',18.,.39,(0,0,0))
    light('Winter',(.54,.51,-.842),'a8d5ff',26.,.81,(0,0,0))
    save(LIBRARY/'Watch.blend')
if __name__=='__main__':create()
