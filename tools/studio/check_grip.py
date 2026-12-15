"""Measure the evaluated rig and real utensil in the reopened Blender master.
Units reported below are millimetres. No assumptions about viewport shading.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from atelier import *
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"motion"))
from service import START, END
bpy.ops.wm.open_mainfile(filepath=str(STUDIO/'Suiyuan.blend'),load_ui=False)
s=bpy.context.scene
rig=next(o for o in s.objects if o.type=='ARMATURE' and o.name.endswith('stir'))
skin=next(o for o in s.objects if o.name.startswith("Face ") and o.parent==rig)
tool=next(o for o in s.objects if o.name.startswith("Wire skimmer"))
def arr(o):
    pts=np.empty((len(o.data.vertices),3),np.float32)
    o.data.vertices.foreach_get('co',pts.ravel())
    return pts
def mapped(mat,pts):
    m=np.array(mat)
    return pts@m[:3,:3].T+m[:3,3]
def rel(o,ref):
    return mapped(ref.inverted()@o.matrix_world,arr(o))
hand=np.unique([i for poly in skin.data.polygons if poly.material_index==10 for i in poly.vertices])
faces=np.array([poly.vertices[:] for poly in skin.data.polygons if poly.material_index==10],dtype=int)
faces=np.searchsorted(hand,faces)
print('Left hand',len(hand),'vertices',len(faces),'triangles',flush=True)
for f in ([1,22,45,61,87,105,121] if 'quick' in ARGS else range(1,s.frame_end+1)):
    s.frame_set(f)
    graph=bpy.context.evaluated_depsgraph_get()
    current=rig.evaluated_get(graph)
    wrist=current.matrix_world@current.pose.bones['LeftHand'].matrix@current.data.bones['LeftHand'].matrix_local.inverted()@Matrix.Translation(coord((.256,.908,.047)))
    palm=rel(skin.evaluated_get(graph),wrist)[hand]@Y.T*1000.
    stick=tool.evaluated_get(graph).matrix_world
    ends=mapped(wrist.inverted()@stick,np.array([START,END])@Y)@Y.T*1000
    direction=ends[1]-ends[0]
    length=np.linalg.norm(direction)
    delta=palm-ends[0]
    height=delta@(direction/length)
    distance=np.linalg.norm(delta-np.clip(height/length,0,1)[:,None]*direction,axis=1)-15.
    axis=direction/length
    u=np.cross([0,1,0],axis)
    u/=np.linalg.norm(u)
    projected=delta@np.array([u,np.cross(axis,u)]).T
    a=projected[faces]
    b=np.roll(a,1,axis=1)
    ab=b-a
    scale=np.clip(-np.sum(a*ab,axis=-1)/np.maximum(np.sum(ab*ab,axis=-1),1.e-9),0.,1.)
    perimeter=np.linalg.norm(a+scale[:,:,None]*ab,axis=-1).min()-15.
    cross=a[:,:,0]*b[:,:,1]-a[:,:,1]*b[:,:,0]
    if (np.all(cross>0.,axis=1)|np.all(cross<0.,axis=1)).any():perimeter=-15.
    print('Grip',f,'within 1mm',np.sum(np.abs(distance)<1.),'penetration',np.sum(distance<0),'min',round(float(distance.min()),3),'edge margin',round(float(perimeter),3),flush=True)
    if f==45:
        np.savez(ROOT/'tests'/'hand_pose.npz',hand=palm,ends=ends)
    if 'enforce' in ARGS and (perimeter<0. or np.sum(np.abs(distance)<1.)<48):
        raise AssertionError('Open hand or intersecting handle')
