"""Read the preserved city plan. Raw arrays retain skin weights, UVs and finishes."""
from atelier import *
import mmap
if 'live' in ARGS:SOURCE=STUDIO/'live'
with open(SOURCE/'assembly.json',encoding='utf-8') as f: plan=json.load(f)
_file=open(SOURCE/'geometry.bin','rb')
_data=mmap.mmap(_file.fileno(),0,access=mmap.ACCESS_READ)
def vector(record,n,dtype=np.float32):
    return np.frombuffer(_data,dtype,record[1]//4,record[0]).reshape(-1,n)
def arrays(index,part=0):
    dimensions={0:3,1:3,3:4,4:2,5:2,10:4,11:4,12:3}
    mesh={int(k):vector(rec,dimensions[int(k)],np.int32 if int(k) in (10,12) else np.float32) for k,rec in plan['meshes'][index][part].items()}
    if 12 not in mesh:mesh[12]=np.arange(len(mesh[0]),dtype=np.int32).reshape(-1,3)
    return mesh

def planar(pos,no,scale=1.):
    # One texel density in metres, independent of the source box dimensions.
    top=np.abs(no[:,1])>.68
    left=np.abs(no[:,0])>np.abs(no[:,2])
    return np.stack((np.where(top|~left,pos[:,0],pos[:,2]),np.where(top,-pos[:,2],pos[:,1])),axis=1)*scale

SURFACE=[
    ('Enamel','b7662f','rusty_painted_metal',.52,.31),
    ('Cold rubber','1b1b1b',None,.59,.0),('Used steel','888579','metal_plate_02',.35,.76),
    ('Canvas','ab9674','poly_wool_herringbone',.71,.0),('Bed planks','996b42','rough_wood',.59,.0),
    ('Packed snow','d2dbdf','snow_03',.64,.0),('Ticket','bead89',None,.89,.0),
    ('Stop lens','fb170a',None,.32,.073),('Filament','ffe4a0',None,.16,.17),('Blinker','dd5b14',None,.27,.15),
    ('Leaf','779049',None,.47,.0),('Steel hub','9a958e','metal_plate_02',.51,.695),
    ('Jute','997e58','wool_boucle',.78,.0),('Old leather','744427','brown_leather',.61,.0),
    ('Road salt','c6c6bf','snow_03',.472,.0),('Chipped paint','b86731','rusty_painted_metal',.51,.211),
    ('Frosted glass','7699ac',None,.18,.144),('Road black','191a1b',None,.76,.0)]
def transport_material(i):
    name,tone,tex,r,m=SURFACE[i]
    material=mat('Fleet · '+name,tone,tex,r,m,light={7:1.55,8:3.66,9:.21}.get(i,0.),tint=True)
    from roadwear import age
    age(material,i)
    material['sy_surface']='Enamel'
    return material

def fleet_mesh(ident,name,group,filter_ids=None,hot=False):
    a=arrays(ident)
    tags=a[5]
    sheet=tags[:,0].round().astype(int)
    triangles=a[12][:,::-1]
    if filter_ids is not None:
        mask=np.isin(sheet[triangles[:,0]],filter_ids)
        triangles=triangles[mask]
    if not len(triangles):return None
    if name=='Tail and stop lights':
        # Replace the old opaque 5 mm lamp guards by moulded lens fluting.
        # Only modify the isolated guard islands in the archived shell.
        pos=a[0].copy()
        guard=(sheet==0)&(pos[:,2]>1.269)&(abs(pos[:,1]-.447)<.049)&(abs(abs(pos[:,0])-.34)<.072)
        assert np.count_nonzero(guard)>0
        center=np.sign(pos[guard,0])*(.283+.028*np.rint((abs(pos[guard,0])-.283)/.028))
        pos[guard,0]=center+.34*(pos[guard,0]-center)
        pos[guard,1]=.447+.844*(pos[guard,1]-.447)
        pos[guard,2]=1.270+.30*(pos[guard,2]-1.274)
        sheet[guard]=7
        tags=tags.copy();tags[guard,0]=7
        a[0]=pos
    # Some of the older two-sided sheet meshes used clockwise winding
    # on both boards. Keep the artist's exterior normals in Cycles too.
    v=a[0][triangles]
    facing=np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0])
    reverse=np.einsum('ij,ij->i',facing,a[1][triangles].mean(axis=1))<0.
    triangles=triangles.copy()
    triangles[reverse]=triangles[reverse,::-1]
    ids,remap=np.unique(triangles.ravel(),return_inverse=True)
    surfs,material_id=np.unique(sheet[triangles[:,0]],return_inverse=True)
    pos,no=a[0][ids],a[1][ids]
    rgb=a[3][ids].copy()
    rgb[:,:3]=np.maximum(rgb[:,:3],0.)**2.2
    uv=planar(pos,no,.74)
    wood=sheet[ids]==4
    uv[wood]=uv[wood,::-1]*[1.43,.93]
    uv+=tags[ids,1:2]*np.array([.218,.593])
    mesh=meshdata(name,pos@Y,remap.reshape(-1,3),uv,rgb,no@Y,material_id,tags[ids])
    for m in surfs:mesh.materials.append(transport_material(int(m)))
    obj=link(name,mesh,group)
    return obj

def snow_floor(z=0.):
    k=coll('Preview · paving')
    mesh=meshdata('Cobble',np.array([[-8,-8,z],[8,-8,z],[8,8,z],[-8,8,z]]),np.array([[0,1,2],[0,2,3]]),
        np.array([[0.,0.],[8.,0.],[8.,8.],[0.,8.]]))
    mesh.materials.append(mat('Damp paving','6a7780','asphalt_snow',.31))
    o=link('Presentation floor',mesh,k)
    o['guide']=True

def wheelfile(kind):
    s=[v for v in plan['objects'] if v['scope']=='fleet_0' and v['name'].startswith('@')]
    return s[-1]['id'] if kind=='front' else s[0]['id']

def truck():
    new_scene()
    vehicle=coll("T1 · South gate delivery")
    bed=coll('01  Cargo assembly',vehicle)
    fleet=[v for v in plan['objects'] if v['scope']=='fleet_0']
    ident=next(v['id'] for v in fleet if 'Cargo bed' in v['name'])
    # Each part has its own editable material slot and UV islands. Only the
    # published version is combined for the real-time renderer.
    for title,ids in [('Chassis',[0,2,11]),('Fenders and rails',[15]),('Rubber and controls',[1,13]),('Boarding',[4]),
        ('Burlap',[3]),('Ties',[12]),('Produce',[10]),('Salt and snow',[5,14]),('Lenses',[7,8,9,16,6,17])]:
        fleet_mesh(ident,title,bed,ids)
    lamps=coll('02  Tail optics',vehicle)
    fleet_mesh(next(v['id'] for v in fleet if v['name']=='Painted shell'),'Tail and stop lights',lamps)
    wheels=coll('03  Axles',vehicle)
    rear=fleet_mesh(wheelfile('rear'),'Wheel · rear left',wheels)
    rear.location=coord((-.526,.294,.62))
    copy=link('Wheel · rear right',rear.data,wheels)
    copy.location=coord((.526,.294,.62))
    front=fleet_mesh(wheelfile('front'),'Wheel · steer',wheels)
    front.location=coord((0,.294,-1.021))
    # Add a support cushion, aged reflectors and stamped side guards in the
    # authoring file, so silhouettes can be tuned without runtime code.
    from geo import Parts
    f=Parts(bed)
    from roadwear import snow_lips
    snow_lips(f)
    for sign in (-1,1):
        for j in range(3):
            f.box('Rail eye',(.602*sign,.629,-.108+.458*j),(.052,.073,.088),'Paint',.005)
        f.box('Rear side reflector',(.62*sign,.678,1.087),(.009,.051,.092),'Amber',.003)
        f.path('Stay',[(sign*.594,.605,.155),(sign*.57,.49,.133),(sign*.293,.448,.04)],.023,'Steel',8)
        f.box('Wing pin',(sign*.617,1.005,-.169),(.046,.068,.071),'Steel',.006)
    f.box('Seat seam',(0,1.168,-.225),(.397,.022,.092),'Harness',.008)
    f.finish()
    camera('Lens · delivery',(2.17,1.292,3.019),(.0,.728,.184),32.7,3.18,5.6)
    light('Winter sky',(-1,3.4,-3),'bedaff',404,3.88,(0,.6,0))
    light('Soup kitchen',(2.4,2.51,1.8),'ffbc79',158,1.58,(0,.73,.68))
    light('Cold rim',(-2.,1.4,1.124),'afc9df',67,1.588,(0,.66,.64))
    snow_floor(.0)
    light('Tail bounce',(-.25,1.51,2.1),'ffe5bd',34,1.55,(.0,.73,1.19))
    light('Side fill',(3.17,1.636,-1.27),'d0dfef',145,1.72,(.15,.84,.0))
    # Each wheel has its own local pivot in the runtime as well.
    for key,part in [('T1_Rear',rear),('T1_Front',front)]:
        slot=coll('Temporary wheel')
        slot.objects.link(part)
        x,y,z=part.location
        publish(slot,key,(x,z,-y))
        bpy.data.collections.remove(slot)
    save(LIBRARY/'T1_Delivery.blend')
    publish(bed,'T1_Bed')
    publish(lamps,'T1_Lights')
    if 'glb' in ARGS:export_glb(vehicle,'T1_Delivery')
    if 'render' in ARGS:preview('T1_Delivery',1440,16)
