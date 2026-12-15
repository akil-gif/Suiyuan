"""Check the saved master after opening it from disk, including linked files."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from atelier import *
bpy.ops.wm.open_mainfile(filepath=str(STUDIO/'Suiyuan.blend'))
state=bpy.context
s=state.scene
unavailable=[]
for k,refs in [('libraries',bpy.data.libraries),('fonts',bpy.data.fonts),('images',bpy.data.images)]:
    for data in refs:
        if not data.filepath or data.filepath.startswith('<') or getattr(data,'packed_file',False):continue
        path=Path(bpy.path.abspath(data.filepath,library=data.library))
        if not path.is_file():unavailable.append([k,data.name,str(path)])
        if data.is_missing:unavailable.append([k,data.name,'unresolved'])
    print(k,len(refs),'missing',len(unavailable),flush=True)
for rec in unavailable[:7]:print(rec,flush=True)
print('Linked',[(x.name,x.filepath) for x in bpy.data.libraries],flush=True)
nears=[o for o in s.objects if o.name.startswith('Face ')]
print('heads',len(nears),'rigs',sum(o.type=='ARMATURE' for o in s.objects))
if 'inspect' in ARGS:
    s.frame_set(1)
    deps=state.evaluated_depsgraph_get()
    cam=s.camera
    corners=cam.data.view_frame(scene=s)
    xw,yh=abs(corners[0].x),abs(corners[0].y)
    def hit(x,y):
        v=cam.matrix_world.to_3x3()@V(((x/896.*2.-1.)*xw,(1.-y/504.*2.)*yh,corners[0].z))
        pos=cam.matrix_world.translation
        for idx in range(5):
            ok,point,normal,index,obj,matrix=s.ray_cast(deps,pos,v.normalized(),distance=500.)
            if not ok:return
            if 'Winter veil' not in obj.name and 'Steam ·' not in obj.name:
                at=obj.evaluated_get(deps)
                if index>=len(at.data.polygons) or index<0:print(x,y,point,obj.name);return
                poly=at.data.polygons[index]
                print(int(x),int(y),point,obj.name,poly.material_index,at.data.materials[poly.material_index].name,flush=True)
                return
            pos=point+v.normalized()*.001
    for u,v in [(720,239),(631,252),(655,296),(754,208),(783,349),(391,236),(718,151),(316,353),(431,434),(427,41),(368,194),(520,222),(380,73)]:hit(u,v)
if 'live' in ARGS:
    from performance import plan, FLEET, FRAMES, trm
    cars={o['service_index']:o for o in s.objects if 'service_index' in o}
    parts=[o for o in s.objects if 'service_part' in o]
    words=[o for o in s.objects if 'vehicle_mark' in o]
    assert len(cars)==3 and len(parts)==16,(len(cars),len(parts))
    assert len(words)==sum(t['visible'] for t in plan['text'] if t['scope'].startswith('fleet_'))
    for mark in words:assert mark.parent.parent==cars[mark['vehicle_mark']]
    for o in [*cars.values(),*parts]:
        if o.animation_data and o.animation_data.action:assert o.animation_data.action_slot,o.name
    worst=0.
    for f in (range(1,FRAMES+1) if 'all' in ARGS else [1,29,57,92,FRAMES]):
        s.frame_set(f)
        for j,car in cars.items():
            entry=plan['axles'][j][f-1]
            for obj in [car]+[o for o in parts if o.parent==car or o.parent.parent==car]:
                desired=trm(FLEET[f-1,j])
                if obj!=car:
                    i=obj['service_part']
                    if i==5:desired=desired@trm(entry[0])
                    desired=desired@trm(entry[i])
                worst=max(worst,float(np.max(np.abs(np.asarray(obj.matrix_world)-np.asarray(desired)))))
    print('Vehicle and axle error',worst,'markings',len(words),flush=True)
    assert worst<.00025
if unavailable:raise RuntimeError('Unresolved linked files')
