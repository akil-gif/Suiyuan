"""North district return-air stacks, inspection gallery and heating vents."""
from pathlib import Path
import sys,random,math
sys.path.insert(0,str(Path(__file__).parent))
from refectory import *
def collar(p,x,y,z,radius,tube,mat,sides=44):
    p.path('Band',[(x+radius*cos(i*2*pi/sides),y,z+radius*sin(i*2*pi/sides)) for i in range(sides+1)],tube,mat,7)
def plant(p,typ):
    top=[40.77,35.33,37.49][typ]
    # The 15.3 m base is already modelled as a district heating accumulator.
    turn(p,'Return stack',0.,0.,0.,[(15.15,1.511),(16.08,1.497),(22.,1.267),(top-1.,1.167),(top,1.213),(top,.994),(top-2.,.994)],'Plinth',48)
    turn(p,'Soot',0.,0.,0.,[(top-2.1,.01),(top-2.,1.026)],'Seam',32)
    for j in range(11):
        y=15.416+(top-15.736)*j/10
        radius=1.212+.3*max(.0,(23.-y)/7.)
        collar(p,.0,y,.0,radius,.064,'Seam' if j%2 else 'Oxide')
        if j>7:
            turn(p,'Safety paint',0.,0.,0.,[(y-.608,1.231),(y+.188,1.229)],'Paint' if j%2==0 else 'Lime',40)
    collar(p,0,top,.0,1.206,.102,'Steel')
    for k,level in enumerate((20.54,31.73-.36*typ,top-2.26)):
        r=2.443 if k==1 else 2.071
        turn(p,'Service ring',0,0,0,[(level-.148,1.232),(level-.16,r),(level,r),(level,1.228)],'Steel',40)
        turn(p,'Rime',0,0,0,[(level+.049,1.372),(level+.069,r+.021),(level+.002,r)],'Snow',40)
        for j in range(16):
            a=j*2*pi/16
            x,z=cos(a),sin(a)
            p.rod('Rail post',(r*x,level,r*z),(r*x,level+1.096,r*z),.037,'Oxide',7)
            if j%2==0:p.rod('Gusset',(1.159*x,level-.851,1.159*z),(r*x,level-.119,r*z),.067,'Steel',6)
            if j%5==0:
                p.rod('Service lamp',(r*x,level+.974,r*z),(r*x,level+1.208,r*z),.089,'Amber',8)
        for dy in (.559,1.067):collar(p,0.,level+dy,0.,r,.031,'Oxide')
    for s in (-1,1):p.rod('Ladder',(-1.614,15.116,.267*s),(-1.614,top+.686,.267*s),.043,'Steel',7)
    for j in range(int((top-15.172)/.315)):p.rod('Tread',(-1.614,15.433+j*.315,-.267),(-1.614,15.433+j*.315,.267),.027,'Oxide',6)
    for j in range(24):
        h=15.6+(top-16.13)*j/24
        p.path('Safety hoop',[(-1.61-.689*sin(pi*i/9),h,.279*cos(pi*i/9)) for i in range(10)],.02,'Steel',5)
    for x in (-.6,.0,.6):
        z=1.663+abs(x)*.114
        p.rod('Riser',(x,15.,z),(x,31.57,z),.116,'Roof',12)
        for j in range(11):
            p.rod('Belt',(x,15.2+1.53*j,z),(x,15.27+1.53*j,z),.15,'Steel',12)
    # Catwalk level transfer house centred just above the retaining parapet.
    if typ!=2:
        for s in (-1,1):
            for z in (-1.419,1.419):
                bar(p,s*2.311,21.26,z,.147,15.5,.147,'Steel',.009)
                for j in range(4):
                    p.rod('Truss',(s*2.338,14.93+3.326*j,z),(s*2.338,18.256+3.326*j,-z),.071,'Oxide',6)
        bar(p,0.,29.871,0.,6.03,3.17,4.52,'Roof',.039)
        for j in range(9):
            x=(j-4)*.609
            bar(p,x,30.587,2.272,.51,.799,.069,'Warm' if (j+typ)%3 else 'Cool',.014)
            bar(p,x,30.629,2.327,.56,.041,.056,'Steel',.003)
            bar(p,x,30.569,2.342,.031,.847,.059,'Oxide',.004)
        bar(p,.0,31.497,.0,6.414,.151,4.677,'Steel',.018)
        drift(p,.0,31.598,.0,6.396,4.66,.151,True,31)

def ledge(p,typ):
    # The parapet is .72 m wide. The manifold and walkway sit on framed
    # outriggers, leaving the inner edge and full walkable width untouched.
    for j in range(-3,4):
        x=j*.957
        bar(p,x,.016,-.52,.107,.129,1.766,'Steel',.006)
        bar(p,x,.09,-.573,.15,.031,1.821,'Seam',.002)
        p.rod('Raker',(x,-.617,-.214),(x,-.028,-1.276),.046,'Steel',7)
    for j in range(9):
        bar(p,.0,.142,-1.313+j*.187,6.429,.079,.183,'Roof',.004)
    drift(p,.0,.192,-.554,6.437,1.698,.092,False,32)
    for j in range(2 if typ<3 else 0):
        x=(-1.357+j*3.108)+.282*(typ-1)
        w=1.972 if (j+typ)%2==0 else 2.774
        h=.817+.389*((j+typ)%3)
        bar(p,x,.22+h*.5,-.628,w,h,1.014,'Roof' if typ!=1 else 'Steel',.021)
        for s in (-1,1):
            bar(p,x+w*.464*s,.23+h*.5,-.094,.09,h+.02,.109,'Oxide',.009)
        bar(p,x,.226+h*.5,-.093,w*.821,h*.637,.056,'Seam',.006)
        for t in range(int(h*7.2)):
            bar(p,x,.401+h*.031+t*.09,-.041,w*.834,.038,.171,'Steel',.002,(.277,0.,0.))
        if j+typ in (2,0):
            bar(p,x,.299+h,-.041,.657,.079,.099,'Warm',.003)
        bar(p,x,h+.244,-.583,w+.288,.074,1.28,'Steel',.007)
        drift(p,x,h+.293,-.576,w+.266,1.312,.138,False,18)
        if typ+j==2:
            for xx in (x-.739,x+.5):
                p.rod('Flue',(xx,h+.259,-.616),(xx,h+1.07,-.616),.154,'Steel',18)
                p.rod('Cowl',(xx,h+.991,-.616),(xx,h+1.22,-.616),.151,'Oxide',14,.249)
                p.rod('Hood',(xx,h+1.321,-.616),(xx,h+1.437,-.616),.282,'Snow',16,.034)
                for dx in (-.119,.119):p.rod('Tie',(xx+dx,h+1.08,-.615),(xx+dx,h+1.344,-.615),.014,'Seam')
    if typ==3:
        for k in (-1,1):
            x=2.632*k
            bar(p,x,.325,-.613,.872,.292,1.221,'Oxide',.012)
            bar(p,x,.478,-.613,.927,.047,1.25,'Roof',.006)
            drift(p,x,.506,-.613,.923,1.243,.078,False,13)
            for s in (-1,1):
                p.rod('Latch',(x+s*.168,.303,-.008),(x+s*.168,.468,.043),.016,'Steel')
        for x in (-2.16,-1.572,1.572,2.16):
            p.rod('Cleat',(x,.076,-.683),(x,.333,-.683),.024,'Steel')
        p.rod('Trunking',(-2.351,.316,-.681),(2.351,.316,-.681),.073,'Oxide',12)
        p.rod('Snow ridge',(-2.287,.374,-.681),(2.287,.374,-.681),.046,'Snow',9)
    for j in range(2):
        dy=.325+.157*j
        p.rod('Flow',(-3.257,dy,.213),(3.257,dy,.213),.064,'Steel',11)
        for k in range(-2,3):
            p.rod('Join',(k*1.401-.032,dy,.213),(k*1.401+.032,dy,.213),.082,'Oxide',10)
    for j in range(-2,3):
        x=j*1.408
        bar(p,x,.493,.281,.06,.747,.075,'Seam',.004)
    bar(p,0.,.866,.281,6.523,.045,.059,'Steel',.004)
    bar(p,0.,.892,.281,6.528,.026,.064,'Snow',.003)
def make():
    s=new_scene()
    R.seed(7428);W.R.seed(122)
    g=coll('North works')
    for i in range(4):
        for name,fn,y in [('Return',plant,0.),('Ledge',ledge,0.)]:
            if name=='Return' and i==3:continue
            a=coll(name+str(i),g)
            p=Parts(a)
            fn(p,i)
            p.finish()
            deliver(a,'Block_'+name+str(i),V(((i-1)*13.,y,0. if name=='Return' else 6.)),[])
    W.shade_materials()
    camera('North utility roof',(20.,16.,52.),(.0,24.,.0),54.)
    save(LIBRARY/'Return.blend')
if __name__=='__main__':make()
