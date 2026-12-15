"""Repairable ground-floor windows and household furniture. +Z faces the street.
Glass, woodwork and loose provisions publish independently. Dimensions in m.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from refectory import *

def jamb(p,i):
    # Datum is the masonry opening, nominal 1.60 x 1.20. All variations
    # respect the same 1.46 x .968 clear space for the character.
    coat=('GlazeGreen','SnowFir','Blue')[i]
    for s in (-1,1):
        bar(p,s*.765,.599,-.148,.070,1.198,.193,coat,.004,name='Rebated jamb')
        bar(p,s*.796,.613,-.325,.106,1.302,.058,coat,.004,name='Architrave')
        bar(p,s*.795,.623,.013,.119,1.281,.067,coat,.006,name='Weather strip')
        bar(p,s*.743,.558,-.148,.021,.964,.027,'Seam',.0017,name='Interior gasket')
        bar(p,s*.744,.558,-.105,.026,.964,.026,coat,.002,name='Putty bead')
        for y in (.178,.826):
            p.rod('Barrel hinge',(s*.763,y,-.049),(s*.763,y+.095,-.049),.012,'Brushed',10)
            for u in (y+.011,y+.083):
                p.rod('Pin',(s*.788,u,-.024),(s*.788,u,-.018),.005,'Brushed',8)
        bar(p,s*.758,.531,-.255,.036,.158,.019,'Brushed',.004,name='Keeper')
        p.rod('Latch',(s*.756,.552,-.263),(s*.756,.552,-.287),.009,'Brushed',10)
        p.rod('Thumbturn',(s*.756,.552,-.289),(s*.756,.478,-.29),.011,'Brushed',10)
    bar(p,0,.037,-.151,1.46,.074,.196,coat,.005,name='Bottom rail')
    bar(p,0,1.122,-.15,1.46,.156,.192,coat,.005,name='Ventilator')
    bar(p,0,1.195,.015,1.717,.132,.064,coat,.005,name='Lintel')
    bar(p,0,1.191,-.332,1.60,.137,.053,coat,.005,name='Header')
    for s in (-1,1):
        bar(p,s*.342,1.112,-.049,.608,.092,.014,'Seam',.003,name='Vent slot')
        for k in range(3):
            bar(p,s*.342,1.086+.026*k,-.023,.586,.009,.059,coat,.0014,(.23,0.,0.),'Louvre')
        for x in (-.624,-.062,.062,.624):
            p.rod('Bolt',(x,1.153+s*.063,.045),(x,1.153+s*.063,.054),.007,'Brushed',8)
    bar(p,0,-.023,-.146,1.798,.072,.657,'DampFir',.009,name='Sill board')
    bar(p,0,-.061,.15,1.831,.045,.096,'Brushed',.005,name='Drip')
    bar(p,0,-.061,-.36,1.794,.084,.076,coat,.004,name='Apron')
    for y in (.061,1.054):
        bar(p,0,y,-.147,1.46,.022,.034,'Seam',.001,name='Bed')
        bar(p,0,y,-.104,1.46,.022,.027,coat,.002,name='Stop')
    # Rounded, supported snow only on the outside. No blanket over the hole.
    phase=i*5.133
    def snow(u,v):
        return ((u-.5)*1.71,.009+.067*(.648+.122*cos(17*u+phase)+.087*sin(44*u))*sin(pi*v)**.67*sin(pi*u)**.27,.017+.174*v+.012*cos(17*u+phase))
    p.sheet('Slumped edge',27,7,snow,'Snow',True)
    for k in range(5):
        x=R.uniform(-.79,.79)
        p.rod('Thaw',(x,.012,.179),(x-.006,R.uniform(-.17,-.086),.19),R.uniform(.006,.014),'Ice',8,.002)

def escutcheon(p,x,y,z):
    for s in (-1,1):
        nx=x+s*.083
        p.rod('Backplate',(nx,y,z),(nx,y,z+.005),.022,'Gold',14)
        p.rod('Return',(nx,y,z+.006),(nx,y,z+.037),.009,'Gold',12)
    p.path('Bail',[(x-.083,y,z+.027),(x-.083,y-.009,z+.045),
        (x-.071,y-.021,z+.052),(x+.071,y-.021,z+.052),(x+.083,y-.009,z+.045),(x+.083,y,z+.027)],.009,'Gold',9)

def press(p,variant):
    # The centre pocket is an actual through cavity. Top and weathered
    # drawer slide are independent of the two fixed side compartments.
    paint=['GlazeGreen','SnowFir','Larch'][variant]
    for j in range(6):
        z=(j-2.5)*.141
        hewn(p,(-1.124,.919,z),(1.124,.919,z),.054,.139,'TableOak',18,.00081,'Joinery')
    for s in (-1,1):
        for z in (-.327,.328):
            bar(p,s*1.027,.472,z,.092,.832,.092,paint,.006,name='Corner stile')
        for x in (.463,1.054):
            bar(p,x*s,.523,-.023,.052,.735,.71,paint,.004,name='Divider')
        bar(p,.752*s,.519,.325,.488,.619,.04,paint,.004,name='Door core')
        for t in (-1,1):
            bar(p,.752*s+.219*t,.52,.361,.059,.644,.038,paint,.003,name='Stile')
            bar(p,.752*s,.52+t*.293,.402-.041,.389,.057,.038,paint,.003,name='Rail')
            v=.529+t*.17
            p.rod('Hinge',(s*.971,v,.379),(s*.971,v+.063,.379),.011,'Gold',10)
        for j in range(3):
            bar(p,s*.752+(j-1)*.126,.52,.35,.123,.519,.016,paint,.002,name='Raised panel')
        p.rod('Pull',(s*.576,.564,.351),(s*.576,.564,.418),.014,'Gold',12,.023)
        bar(p,.422*s,.527,-.005,.019,.032,.638,'TableOak',.001,name='Runner')
    for y in (.174,.496,.868):
        bar(p,0,y,-.015,2.104,.041,.701,'Larch',.003,name='Rail')
    bar(p,0.,.516,-.365,2.098,.736,.035,'SnowFir',.003,name='Back')
    bar(p,0.,.504,.361,.873,.051,.058,paint,.003,name='Dust rail')
    bar(p,0.,.504,.393,.847,.022,.009,'Larch',.003,name='Chamfer')
    for sign in (-1.,1.):
        bar(p,sign*.469,.516,.358,.062,.641,.059,paint,.003,name='Bead')
        for y in (.231,.799):
            p.rod('Plug',(sign*.469,y,.386),(sign*.469,y,.389),.007,'Larch',8)
        for n in range(4):
            yy=.207+n*.054
            x=sign*(.717+.057*cos(n*4.28))
            p.rod('Worn finish',(x-.049,yy,.359),(x+.024,yy+.005,.359),.0009,'Milled',5,.00021)
    bar(p,0.,.343,.358,.864,.264,.053,paint,.006,name='Lower front')
    escutcheon(p,0.,.361,.385)
    for s in (-1,1):
        bar(p,0.,.52+.342*s,.36,2.124,.043,.061,paint,.005,name='Frame')
    for i in range(13):
        x=R.uniform(-1.,1.)
        z=R.uniform(-.36,.36)
        p.rod('Scuff',(x,.9463,z),(x+R.uniform(.012,.036),.9463,z+.009),.00075,'Larch',4,.0002)

def drawer(p,variant):
    paint=['GlazeGreen','SnowFir','Larch'][variant]
    bar(p,0.,.546,.036,.814,.018,.601,'Milled',.003,name='Base')
    for s in (-1,1):
        bar(p,s*.402,.66,.036,.018,.225,.604,'Larch',.002,name='Side')
        for i in range(5):
            bar(p,s*.414,.564+i*.044,.302,.012,.019,.026,'Milled',.001,name='Dovetail')
    bar(p,0.,.652,-.253,.8,.215,.019,'Milled',.002,name='Back')
    bar(p,0.,.687,.358,.864,.305,.054,paint,.005,name='Drawer front')
    bar(p,0.,.689,.386,.775,.207,.015,paint,.006,name='Inset')
    escutcheon(p,0.,.703,.395)
    for x in (-.312,.312):
        for y in (.616,.752):
            p.rod('Countersunk screw',(x,y,.392),(x,y,.397),.005,'Gold',7)

def door(p,variant):
    wood=('GlazeGreen','SnowFir','Blue')[variant]
    for j in range(10):
        x=(j-4.5)*.1566
        hewn(p,(x,.034,0.),(x,2.321,0.),.155,.078,wood,11,.0011,'Door planks')
    for s in (-1,1):
        for x in (-.716,.716):
            bar(p,x,1.174,.058*s,.123,2.282,.042,wood,.004,name='Stile')
        for y in (.113,.968,1.861,2.241):
            bar(p,0.,y,.058*s,1.312,.127,.042,wood,.004,name='Rail')
        bar(p,.604,1.132,.071*s,.112,.232,.029,'Brushed',.004,name='Lock')
        p.rod('Barrel',(.607,1.167,.084*s),(.607,1.167,.142*s),.017,'Gold',12)
        p.rod('Handle',(.607,1.167,.14*s),(.436,1.167,.14*s),.018,'Gold',12,.022)
        for y in (.227,1.213,2.064):
            bar(p,-.664,y,.092*s,.203,.068,.024,'Seam',.003,name='Strap')
            for x in (-.721,-.611):
                p.rod('Stud',(x,y,.104*s),(x,y,.116*s),.012,'Brushed',8)
        bar(p,0.,.166,.083*s,1.353,.19,.013,'Brushed',.0015,name='Kick plate')
    for y in (.179,1.171,2.022):
        p.rod('Pintle',(-.775,y,-.08),(-.775,y+.106,-.08),.019,'Brushed',11)

def make():
    new_scene()
    R.seed(1198);W.R.seed(392)
    main=coll('Dwellings')
    def build(name,fn,xyz):
        p=Parts(coll(name,main))
        fn(p)
        p.finish()
        deliver(p.group,'Block_'+name,V(xyz),[])
    for i in range(3):
        build('Jamb'+str(i),lambda p:jamb(p,i),((i-1)*2.421,1.2,0.))
    for i in range(2):
        build('Light'+str(i),lambda p:pane(p,0.,.559,-.127,1.46,.97,'MistPane' if i else 'ClearPane'),(i*2.421,1.2,0.))
    for i in range(3):
        build('Case'+str(i),lambda p:press(p,i),((i-1)*2.421,0.,0.))
        build('Drawer'+str(i),lambda p:drawer(p,i),((i-1)*2.421,0.,0.))
        build('Door'+str(i),lambda p:door(p,i),((i-1)*2.421,0.,-2.))
    weather()
    camera('Windows',(-1.33,1.291,4.275),(.0,1.694,-.09),41.22)
    save(LIBRARY/'Dwellings.blend')
if __name__=='__main__':make()
