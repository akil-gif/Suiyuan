"""Personal belongings and provisions, modelled in physical units.
Objects shared by the interiors and by the inventory in the player's hands.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from geo import *
from tableware import lathe, tags, SPECS
from math import pi, sin, cos
import random
rng=random.Random(18711)
def turn(group,title,profile,n=26):
    ob=lathe(group,title,profile,n)
    return ob
tin='Tin'
rim='Tin band'
dark='Tin inside'
clay='Ivory glaze'
blue='Cobalt line'
brown='Worn foot'
red='Black tea lacquer'
wood='Bamboo'
brass='Brass stamp'
def mug(g,parts):
    turn(g,'Tea mug · dented lip',[(4,2,brown),(39,2,tin),(41,0,dark),(44,0,tin),(46,2,clay),(47,6,clay),
        (47,12,blue),(47,13.4,clay),(47,17,blue),(47,19,clay),(47,86,clay),(47,91,blue),(48.3,91,blue),
        (49,92,blue),(49,94,blue),(48,95,blue),(45,95,blue),(44.5,94,clay),(44.5,89,clay),
        (44.5,16,clay),(43,8,clay),(39,5.2,clay),(3,5.2,clay)])
    # C-shaped rolled handle, compressed just below the upper weld.
    parts.path('Loop · enamel',[(.045,.078,0),(.055,.08,0),(.065,.08,0),(.072,.077,0),(.076,.071,0),(.078,.061,0),(.076,.051,0),(.072,.042,0),(.064,.033,0),(.052,.026,0),(.044,.027,0)],.0046,'Coach',14)
    for y in (.026,.078):
        parts.rod('Weld',(.045,y,0),(.049,y,0),.007,'Steel',14)
    for j in range(7):
        a=rng.uniform(0,6.28)
        p=V((.0474*cos(a),.0926,.0474*sin(a)))
        parts.rod('Wear',p,p+V((.0015*cos(a),.0007,.0015*sin(a))),.0009,'Oxide',6)
def vacuum(g,parts):
    turn(g,'Vacuum flask · red liner',[(8,3,dark),(50,3,dark),(52,0,tin),(56,0,rim),(56,4,tin),
        (56,14,rim),(55,16,red),(54,17,red),(54,195,red),(54,209,tin),(55,211,rim),(55,219,tin),
        (54,220,tin),(47,227,tin),(39,228,dark),(38,231,dark),(38,236,tin),(46,237,tin),
        (48,238,rim),(48,243,clay),(47,294,clay),(45,300,rim),(42,300,rim),(40,298,clay),(3,298,clay)])
    for y in (.053,.182):
        parts.path('Strap ribs',[(.0545*cos(i*pi/22),y,.0545*sin(i*pi/22)) for i in range(45)],.0023,'Gold')
        parts.box('Hinge',(.055,y,0),(.014,.018,.032),'Steel',.0015)
    parts.path('Handle · bakelite',[(.057,.052,0),(.072,.051,0),(.087,.054,0),(.091,.064,0),(.091,.167,0),(.086,.179,0),(.075,.184,0),(.057,.183,0)],.0087,'Rubber',16)
    for i in range(19):
        a=i*2*pi/19
        parts.rod('Finger grooves',(.0476*cos(a),.248,.0476*sin(a)),(.0476*cos(a),.284,.0476*sin(a)),.0012,'Coach')
def ration(g,parts):
    profile=[(3,2,dark),(37,2,dark),(38,0,rim),(42,0,rim),(42,3,tin),(40,4,tin),(40,7,tin)]
    for j in range(4):
        y=10+j*3
        profile.extend([(40,y,tin),(41,y+1,rim),(40,y+2,tin)])
    profile.extend([(40,23,red),(40,25,clay),(40,30,blue),(40,32,clay),(40,54,red),(40,59,tin)])
    for j in range(5):
        y=63+j*3
        profile.extend([(40,y,tin),(41,y+1,rim),(40,y+2,tin)])
    profile.extend([(40,79,tin),(42,80,rim),(42,83,rim),(38,83,tin),(37,81,tin),(33,81,tin),(30,82,rim),(29,82,rim),(28,81,tin),(1,81,tin)])
    turn(g,'Press-rolled tin · condensed milk',profile)
    parts.path('Ring tab',[(.008*cos(i*pi/12),.083+.0007*sin(i*pi/12),.011+.012*sin(i*pi/12)) for i in range(25)],.00168,'Silver')
    parts.rod('Rivet',(0,.0815,-.002),(0,.085,-.002),.003,'Seam',12)
def thread(g,parts):
    turn(g,'Softwood bobbin',[(3,0,wood),(31,0,wood),(33,2,wood),(33,6,wood),(17,6,wood),
        (16,9,wood),(16,78,wood),(32,79,wood),(33,81,wood),(33,86,wood),(31,87,wood),
        (7,87,brown),(6,86,brown),(6,7,brown),(1,7,brown)],24)
    # A continuous spiral plus four off-axis windings and a loose tail.
    parts.rod('Thread backing',(0,.007,0),(0,.079,0),.0266,'Redcloth',28)
    pts=[]
    for j in range(32*26+1):
        a=j*TAU/26
        r=.0269+.0003*sin(3.14*j/47)
        pts.append((cos(a)*r,.008+j*.069/(32*26),sin(a)*r))
    parts.path('Windings',pts,.00123,'Redcloth',6)
    for j in range(4):
        parts.path('Knot',[(.0283*cos(a),.032+.011*sin(a+j)+j*.003,.0283*sin(a)) for a in [i*TAU/33 for i in range(34)]],.00083,'Redcloth',5)
    parts.path('End',[(.026,.031,.009),(.031,.02,.014),(.029,.009,.023),(.023,.003,.029)],.00097,'Redcloth',7)
def pickle(g,parts):
    turn(g,'Salt crock · thumb pressed rim',[(3,4,brown),(41,4,brown),(43,0,brown),(47,0,brown),(49,6,red),
        (51,19,red),(61,48,red),(66,83,red),(65,105,red),(60,119,red),(45,128,brown),(43,136,red),(44,139,red),
        (57,139,red),(58,143,red),(57,148,brown),(34,148,brown),(30,142,brown),(15,141,brown),(1,143,brown)])
    for j in range(3):
        parts.path('Twine',[(.047*cos(i*pi/21),.134+.0017*j+.0007*sin(i*.37),.047*sin(i*pi/21)) for i in range(43)],.00162,'Linen',7)
    turn(g,'Glazed cover',[(4,144,red),(27,144,red),(30,146,red),(47,148,red),(49,151,red),(47,155,red),(13,159,red),(10,161,red),(12,168,red),(9,171,red),(2,171,red)])
def logbook(g,parts):
    parts.box('Damp ledger · block',(0,.014,0),(.138,.021,.207),'Linen',.0017)
    for y in [.002,.026]:
        parts.box('Cover',(-.001,y,0),(.145,.0039,.214),'Leather',.0014)
    parts.rod('Spine',(-.067,.014,-.106),(-.067,.014,.106),.0133,'Leather',19)
    for i in range(21):
        y=.0045+.00096*i
        parts.box('Notes',(.001,y,rng.uniform(-.0005,.0005)),(.137+rng.uniform(-.001,.001),.00068,.2075),'Linen',.00019)
    for j in [-1,1]:
        for k in range(27):
            a=-.086+k*.00653
            parts.rod('Stitch',(.067*j,.028,a),(.067*j,.028,a+.0038),.0005,'Linen',6)
    parts.box('Title paper',(-.003,.0284,-.048),(.087,.00046,.043),'Linen',.00019)
    for i in range(3):
        parts.box('Rule',(-.004,.0289,-.059+i*.012),(.067,.00012,.00069),'Felt')
    parts.box('Elastic',(.043,.014,.0),(.009,.0294,.217),'Redcloth',.001)
def gauge(g,parts):
    turn(g,'Pocket watch · inner case',[(2,0,brass),(27,0,brass),(30,2,tin),(31,4,tin),(31,11,brass),
        (30,12,brass),(28,13,rim),(26,13,rim),(25,11,clay),(1,11,clay)],34)
    for j in range(60):
        a=j*pi/30
        r=.019 if j%5==0 else .022
        parts.rod('Marks',(cos(a)*r,.0114,sin(a)*r),(cos(a)*.024,.0114,sin(a)*.024),.00056 if j%5==0 else .00022,'Seam',5)
    for p in [(.008,.012,-.013),(-.019,.0125,-.009)]:
        parts.rod('Needle',(0,.012,0),p,.00064,'Seam',8)
    parts.rod('Bridge',(0,.006,-.029),(0,.006,-.034),.0024,'Gold',16)
    parts.path('Bow',[(.0073*cos(i*pi/13),.007,-.040+.0073*sin(i*pi/13)) for i in range(27)],.00131,'Gold')
def tray(g,parts):
    for s in (-1,1):
        parts.box('End',(0,.038,s*.099),(.257,.076,.01),'Boards',.0017)
        for j in range(2):
            parts.box('Lath',(s*.126,.026+j*.037,0),(.008,.031,.19),'Boards',.0017)
            for d in (-1,1):
                x=s*.131
                parts.rod('Nail',(x-s*.005,.026+j*.037,d*.089),(x,.026+j*.037,d*.089),.0017,'Steel',10)
    for j in range(5):
        parts.box('Floor',((j-2)*.048,.006,0),(.047,.01,.203),'Timber',.001)
def build():
    sc=new_scene()
    manifest=[('InkLedger',logbook),('TeaMug',mug),('Thread',thread),('Crock',pickle),('Milk',ration),('Pocket',gauge),('Flask',vacuum),('TeaTray',tray)]
    anchors=[(-.296,0,.18),(-.085,0,.168),(.109,0,.147),(.26,0,-.076),(.057,0,-.078),(.266,0,.135),(-.35,0,-.156),(-.125,0,-.112)]
    for i,(key,fn) in enumerate(manifest):
        box=coll('Personal · '+key)
        detail=Parts(box)
        fn(box,detail)
        tags(box)
        for obj in detail.finish():
            for mod in obj.modifiers:
                if mod.type=='BEVEL':mod.segments=3
        publish(box,key)
        for o in box.all_objects:
            o.location+=coord(anchors[i])
    shelf=Parts(coll('Counter'))
    shelf.box('Oak',(0,-.034,0),(1.58,.068,1.11),'Boards',.004)
    shelf.finish()
    light('Window',(-.67,.59,-.619),'b7d8ff',24.,.505,(0,.09,0))
    light('Stove',(.54,.64,.139),'ffbf83',15.,.315,(0,.082,0))
    light('Bounce',(.068,.39,.91),'ffe1a8',4.82,.686,(0,.06,0))
    camera('Inventory',( .428,.55,1.121),(-.038,.087,-.012),39.,1.29,7.1)
    sc.world.node_tree.nodes.get('Background').inputs[1].default_value=.191
    save(LIBRARY/'Everyday.blend')
    if 'render' in ARGS:
        sc.render.image_settings.file_format='PNG'
        sc.render.image_settings.color_depth='8'
        sc.render.filepath=str(PREVIEW/'Everyday.png')
        sc.cycles.samples=26
        sc.render.resolution_x=1600
        sc.render.resolution_y=980
        bpy.ops.render.render(write_still=True)
if __name__=='__main__':build()
