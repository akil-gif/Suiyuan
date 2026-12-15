"""A seeded distribution of lightweight flake clusters with distinct fall speeds.
Coordinates of each sample are those at the chosen reference frame.
"""
from atelier import *

def drift(group,name,points,sizes,material,rng,frame=29,groups=11):
    if not points:return
    verts=np.asarray(points,np.float32)
    scales=np.asarray(sizes,np.float32)
    # Rounded, asymmetric aggregates, with a spread in wind drag rather than
    # camera-facing planes. Build in batches so there is no per-particle rig.
    phi=(1.+math.sqrt(5.))/2.
    shape=np.array([(-1,phi,0),(1,phi,0),(-1,-phi,0),(1,-phi,0),
        (0,-1,phi),(0,1,phi),(0,-1,-phi),(0,1,-phi),(phi,0,-1),
        (phi,0,1),(-phi,0,-1),(-phi,0,1)],np.float32)/1.903
    tris=np.array([(0,11,5),(0,5,1),(0,1,7),(0,7,10),(0,10,11),(1,5,9),
        (5,11,4),(11,10,2),(10,7,6),(7,1,8),(3,9,4),(3,4,2),(3,2,6),
        (3,6,8),(3,8,9),(4,9,5),(2,4,11),(6,2,10),(8,6,7),(9,8,1)])
    order=np.argsort(scales)
    for j,idx in enumerate(np.array_split(order,groups)):
        n=len(idx)
        if n==0:continue
        radius=scales[idx,None,None]
        stretch=rng.uniform((.84,.57,.91),(1.18,1.04,2.14),(n,1,3))
        vector=shape[None,:,:]*stretch*rng.uniform(.78,1.21,(n,12,1))
        vector[:,:,0]+=vector[:,:,2]*rng.uniform(-.21,.57,(n,1))
        pos=verts[idx,None,:]+radius*vector
        tri=tris[None,:,:]+np.arange(n)[:,None,None]*12
        normal=vector/np.linalg.norm(vector,axis=2,keepdims=True)
        data=meshdata(name,pos.reshape(-1,3),tri.reshape(-1,3),normals=normal.reshape(-1,3))
        data.materials.append(material)
        o=link(name+' · %02d'%j,data,group)
        o.visible_shadow=o.visible_diffuse=o.visible_glossy=False
        phase=rng.uniform(0.,math.tau)
        speed=.433+.497*(j+.4)/groups+rng.uniform(-.065,.076)
        hz=rng.uniform(1.61,3.89)
        amp=rng.uniform(.022,.089)
        for f in sorted(set([*range(1,122,8),frame])):
            t=(f-frame)/30.
            o.location=(-.212*t+amp*(math.sin(t*hz+phase)-math.sin(phase)),
                        .051*t+amp*(math.cos(t*hz+phase)-math.cos(phase)),
                        -speed*t+.017*(math.sin(phase+t*3)-math.sin(phase)))
            o.keyframe_insert(data_path='location',frame=f)
        for fc in o.animation_data.action.fcurves:
            for k in fc.keyframe_points:k.interpolation='LINEAR'
