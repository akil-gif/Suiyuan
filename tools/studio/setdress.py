"""Place a linked editable library instance wherever the runtime places a batch.
Sources are kept on studio turntables, so the turntable offset is removed
before the world or bone transform. All transforms are in metres.
"""
from atelier import *
from functools import lru_cache
def register():
    k={'Yard_Heating':('Refectory','Heating',(17.,0.,0.)),'Yard_Dining':('Refectory','Dining',(0,0,0))}
    for i in range(3):
        k['Yard_Casement'+str(i)]=('Refectory','Casement'+str(i),((i-1)*3.,0.,3.))
        k['Yard_Lining'+str(i)]=('Refectory','Lining'+str(i),((i-1)*4.,0.,6.))
    for i,name in enumerate(('FlaskRed','FlaskGreen','Bowls','BambooTin','Soy')):
        k['Yard_'+name]=('Refectory',name,((i-2)*.432,0.,1.))
    for stem,items in [('Lanes',['Canteen','Fish','Pump','Dorm']),('Outworks',['SouthClock','ColdHouse','Salvage','WestInn']),('UpperCity',['Seed','Clinic','Bath','CarHome'])]:
        for i,name in enumerate(items):
            for part,section in zip(['','_L','_R','_D'],['_Frame','_West','_East','_Door']):
                dx=(4.071 if name=='Pump' else -4.396) if part=='_D' and stem=='Lanes' else 0.
                k['Block_'+name+part]=(stem,name+section,((i-1.5)*22.+dx,0.,0.))
    for i in range(4):k['Block_Bay'+str(i)]=('UpperCity','Home bay %02d'%i,((i-1.5)*4.,0.,28.))
    k['Block_Cistern']=('UpperCity','Water tank',(-12,0,28))
    k['Block_Stoop']=('UpperCity','Door canopy',(12,0,28))
    k['Block_Promenade']=('North','North walk · glazed arcade',(0,0,13.97))
    k['Block_North']=('North','North residence',(0,0,0))
    k['Block_NorthSash']=('North','Front lights',(8.,0.,0.))
    k['Block_Heating']=('Heating','Operating assembly',(0,0,0))
    k['Block_HeatingDetail']=('Heating','Service lettering and fittings',(0,0,0))
    for i in range(3):k['Block_Jamb'+str(i)]=('Dwellings','Jamb'+str(i),((i-1)*2.421,1.2,0.))
    for i in range(2):k['Block_Light'+str(i)]=('Dwellings','Light'+str(i),(i*2.421,1.2,0.))
    for i in range(3):
        k['Block_Return'+str(i)]=('Return','Return'+str(i),((i-1)*13.,0.,0.))
        k['Block_Ledge'+str(i)]=('Return','Ledge'+str(i),((i-1)*13.,0.,6.))
    k['Block_Ledge3']=('Return','Ledge3',(26.,0.,6.))
        for item in ('Case','Drawer','Door'):
            k['Block_'+item+str(i)]=('Dwellings',item+str(i),((i-1)*2.421,0.,-2. if item=='Door' else 0.))
    for i in range(11):
        k[f'Block_Terrace{i:02d}']=('Market_Housing',f'Terrace {i:02d} facade',(0,0,0))
        k[f'Block_Trim{i:02d}']=('Market_Housing',f'Terrace {i:02d} finish',(0,0,0))
    for i,name in enumerate(('Cot','Chair','KitchenTable','Stool','Rug','Lamp','Pendant','Radiator','Muslin','Shelves','Line','Dado','Teapot','Boarding')):
        k['Block_'+name]=('Lodging',name,((i%4-1.5)*4.,0.,4.*(i//4-1)))
    k['Block_NorthDoor']=('North','Night entrance',(-3.705,0,.017))
    for i in range(2):k['Watch'+str(i)]=('Watch','Watch '+str(i),((i-.5)*.691,0,0))
    for i in range(6):k['Band'+str(i)]=('Watch','Local '+str(i),(1.263,0,i*.25))
    anchors=[(-.296,0,.18),(-.085,0,.168),(.109,0,.147),(.26,0,-.076),(.057,0,-.078),(.266,0,.135),(-.35,0,-.156),(-.125,0,-.112)]
    for i,name in enumerate(['InkLedger','TeaMug','Thread','Crock','Milk','Pocket','Flask','TeaTray']):
        k[name]=('Everyday','Personal · '+name,anchors[i])
    for key,ref in [('NoodleSoup','noodles'),('TinJar','tin'),('Porcelain','blue rim'),('Chopstick','bamboo')]:
        k[key]=('Tableware','Dinner · '+ref,None)
    return k
REGISTRY=register()

@lru_cache(None)
def library(asset):
    stem,name,offset=REGISTRY[asset]
    src=LIBRARY/(stem+'.blend')
    parent=next((g for g in bpy.data.collections if g.name==name and g.library and Path(bpy.path.abspath(g.library.filepath)).resolve()==src.resolve()),None)
    if not parent:
        with bpy.data.libraries.load(str(src),link=True,relative=False) as (avail,dest):
            if name not in avail.collections:raise KeyError((stem,name,avail.collections))
            dest.collections=[name]
        parent=dest.collections[0]
    shift=coord(offset) if offset is not None else next(iter(parent.all_objects)).location.copy()
    return parent,Matrix.Translation(-shift)

def stamp(group,entry):
    key=entry['asset']
    source,cancel=library(key)
    instance=link(key,None,group)
    instance.instance_type='COLLECTION'
    instance.instance_collection=source
    instance.empty_display_size=.126
    instance['batch']=key
    instance.matrix_world=trm(entry['tr'])@cancel
    return instance

def lots(group,plan):
    bins={name:coll(name,group) for name in ('Furniture and belongings','Freight and lane furniture','Public buildings','Dwelling alterations')}
    for entry in plan['architecture']:
        key=entry['asset']
        cat='Dwelling alterations' if key.startswith(('Block_Bay','Block_Stoop','Block_Cistern','Block_Jamb','Block_Light')) else 'Public buildings' if key.startswith(('Block_','Lane_')) else 'Freight and lane furniture' if key.startswith('Yard_') else 'Furniture and belongings'
        stamp(bins[cat],entry)
    print('Retained editable placements',len(plan['architecture']),flush=True)

def uniform(g,rig,item,joints):
    socket=rig.data.bones[item['bone']]
    rest=next(info['at'] for info in joints if info['name']==item['bone'])
    ob=stamp(g,item)
    local=ob.matrix_world.copy()
    ob.parent=rig
    ob.parent_type='BONE'
    ob.parent_bone=socket.name
    ob.matrix_parent_inverse=Matrix.Translation((0.,-socket.length,0.))
    ob.matrix_basis=socket.matrix_local.inverted()@Matrix.Translation(coord(rest))@local
    return ob
