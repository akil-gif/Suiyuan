"""Compare measured wrist sockets with both evaluated bamboo meshes."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from performance import *
bpy.ops.wm.open_mainfile(filepath=str(STUDIO/('Dining.blend' if 'room' in ARGS else 'Suiyuan.blend')),load_ui=False)
s=bpy.context.scene
rigs=[o for o in s.objects if o.type=='ARMATURE' and plan['actors'][o['resident']]['activity'] in ('supper','savour','eat','dine')]
tools=[o for o in s.objects if o.name.startswith('Chopstick') and o.animation_data]
wrist=Matrix.Translation(coord((.256,.908,.047)))
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'motion'))
import service
center=coord(service.LOW)
def closest(o,grip):
    return (o.matrix_world@coord((0,0,.174-service.REACH))-grip).length
def hand(rig,graph):
    skin=next(o for o in s.objects if o.name.startswith("Face ") and o.parent==rig)
    palm=skin.evaluated_get(graph)
    ind=np.unique([i for f in skin.data.polygons if f.material_index==10 for i in f.vertices])
    v=np.empty((len(palm.data.vertices),3),np.float32)
    palm.data.vertices.foreach_get('co',v.ravel())
    return palm.matrix_world,v[ind]
def mapped(mat,pts):
    m=np.array(mat)
    return pts@m[:3,:3].T+m[:3,3]
print('Diners',len(rigs),'chopsticks',len(tools))
assert len(tools)==len(rigs)*2 and rigs

for f in (range(1,FRAMES+1) if 'all' in ARGS else [47] if 'once' in ARGS else [1,15,31,47,61,79,98,121]):
    s.frame_set(f)
    graph=bpy.context.evaluated_depsgraph_get()
    for rig in rigs:
        current=rig.evaluated_get(graph);id=rig['resident']
        mat=current.matrix_world@current.pose.bones['LeftHand'].matrix@current.data.bones['LeftHand'].matrix_local.inverted()@wrist
        grip=mat@center
        raw=ACTORS[f-1,id]
        expected=[trm(raw[k:k+12]) for k in (125,137)]
        items=[min(tools,key=lambda o:(o.matrix_world.translation-r.translation).length) for r in expected]
        assert items[0]!=items[1]
        skin,verts=hand(rig,graph)
        aperture=plan['portions'][str(id)][f-1][0]
        face=next(o for o in s.objects if o.name.startswith('Face ') and o.parent==rig)
        posekey=face.data.shape_keys.key_blocks['PinchOpen'].value
        err=pose=0.
        margins=[]
        for j,(p,b) in enumerate(service.sticks(aperture)):
            marks=np.vstack([p+b[:,2]*t for t in (-88.,0.,90.,174.)])
            base=np.array([[0.,0.,t] for t in (-88.,0.,90.,174.)])@Y*.001
            held=mapped(mat,marks@Y*.001)
            pose=max(pose,float(np.linalg.norm(mapped(expected[j],base)-held,axis=1).max()*1000.))
            err=max(err,float(np.linalg.norm(mapped(items[j].matrix_world,base)-held,axis=1).max()*1000.))
            x,y,z=(mapped(items[j].matrix_world.inverted()@skin,verts)@Y.T*1000.).T
            radius=np.interp(z,[-88,-57,-29,18,65,122,160],[3.93,3.76,3.57,3.19,2.86,2.33,1.88])
            d=np.linalg.norm(np.stack([x-.078*np.sin(z*.022),y],axis=1),ord=5.7,axis=1)-radius
            margins.append(float(d.min()))
        gap=abs(aperture-posekey)
        print('Frame %d id %d wrist-mm %.4f exported-mm %.4f  finger error %.6f clearance %.3f %.3f'%(f,id,pose,err,gap,*margins),flush=True)
        if 'enforce' in ARGS:
            assert pose<.3 and err<.3 and min(margins)>-.3 and max(margins)<2.6 and gap<.0003
