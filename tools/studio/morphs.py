"""Per-character sculpt controls. Neutral-space deformations in metres. Can be
edited as Blender shape keys and republished to the Godot face meshes."""
from pathlib import Path
import numpy as np
import struct,zlib
ROOT=Path(__file__).resolve().parents[2]
HEADS=ROOT/'game'/'textures'/'people'
NAMES=['Blink_L','Blink_R','LidTighten','BrowInner','BrowOuter_L','BrowOuter_R',
       'BrowKnit','CheekLift_L','CheekLift_R','LipPress','LipRound','LipWide','LipPart','MouthDown',
       'JawWidth','ChinLength','CheekBone','EyeSpacing','NoseBridge','NoseAla','FaceLength','MouthWidth','Asymmetry']
FEMALE={1,3,4,7,9,11}

def smooth(a,b,v):
    k=np.clip((v-a)/(b-a),0.,1.)
    return k*k*(3.-2.*k)

def neutral(role):
    with open(HEADS/f'actor{role:02d}.bin','rb') as f:
        n,l=struct.unpack('<II',f.read(8))
        v,no,uv,tags=[np.fromfile(f,'<f4',n*k).reshape(n,k) for k in (3,3,2,4)]
        faces=np.fromfile(f,'<i4',l).reshape(-1,3)[:,::-1]
    return v,no,uv,tags,faces

def forms(role,pts,tags,tri=None):
    origin=(0.,1.592,.116) if role in FEMALE else (0.,1.61,.122)
    x,y,z=((pts-origin)*1000).T
    regions=(tags[:,0]*16).round().astype(int)
    # The central seam on the shared MakeHuman topology is preserved in the
    # derived heads. Reference each character's own lip and iris positions.
    seam=(float(y[550])+float(y[557]))*.5
    assert abs(seam+66)<10. and abs(x[550])<1.
    ax=np.abs(x)
    side=np.sign(x)
    lid=tags[:,1].copy()*np.isin(regions,[0,2])
    hull=np.isin(regions,[0,2,12])*smooth(-15.,5.,z)
    def area(a,b,c,d):
        return np.exp(-((ax-a)/c)**2-((y-b)/d)**2)*hull
    left=smooth(-8.,8.,x)
    iris=regions==1
    m=y-seam-.65*(ax/19)**2
    mouth=np.exp(-(ax/21.8)**4-(m/9.87)**2)*smooth(5,18,z)*(regions==0)
    # The crease turns up at the corner independently of the jaw hinge.
    lower=smooth(.57,-.29,m)
    jaw=smooth(.74,-.58,m)*smooth(7,18,z)*smooth(45.,24.,ax)
    jaw=np.maximum(jaw,smooth(-3.,-18.,m)*smooth(-19.,7.,z)*smooth(68.,37.,ax))
    jaw*=smooth(-138.,-96.,y)*(regions==0)
    # Across the lip seam the two halves of the mouth can be less than 0.1 mm
    # apart. Measure along the skin surface, never across the opening.
    if tri is not None:
        import heapq
        pick=(ax<31)&(z>4)&(abs(y-seam)<17)&(regions==0)
        graph={}
        for a,b,c in tri[np.all(pick[tri],axis=1)]:
            for i,j in [(a,b),(b,c),(c,a)]:
                graph.setdefault(i,set()).add(j)
                graph.setdefault(j,set()).add(i)
        _,ids=np.unique(pts[pick],axis=0,return_inverse=True)
        dest={}
        for i,key in zip(np.where(pick)[0],ids.ravel()):
            j=dest.setdefault(key,i)
            if i!=j:
                graph.setdefault(i,set()).add(j)
                graph.setdefault(j,set()).add(i)
        def path(seed):
            dist=np.full(len(x),999.)
            dist[seed]=0.
            todo=[(0.,seed)]
            while todo:
                d,i=heapq.heappop(todo)
                if dist[i]<d:continue
                for j in graph.get(i,[]):
                    v=d+max(.000001,float(np.linalg.norm(pts[i]-pts[j]))*1000)
                    if v<dist[j]:
                        dist[j]=v
                        heapq.heappush(todo,(v,j))
            return dist
        top=path(550)
        bot=path(557)
        blend=smooth(29.,16.,ax)*smooth(10.,3.,abs(m))*smooth(6.,17.,z)*pick*(np.minimum(top,bot)<50.)
        frac=smooth(-2.,2.,top-bot)
        lower=lower*(1-blend)+frac*blend
        jaw=jaw*(1-blend)+frac*blend
    jaw[regions==14]=1.
    jaw[regions==15]=.76
    chin=area(0,seam-14.,27.,13.)
    brows=area(21.,15.4,19.,11.)
    flank=area(38.,16.,15.,10.)
    under=area(35.,-13.,17.,11.)
    corner=area(20.,seam,11.,12.)
    cheek=area(35.,-31.,18.,18.)
    result={}
    def emit(key,dx=0.,dy=0.,dz=0.):
        data=np.array(np.broadcast_arrays(dx,dy,dz)).T*.001
        assert np.isfinite(data).all()
        data[np.abs(data)<.000002]=0
        result[key]=np.ascontiguousarray(data,dtype=np.float32)
    for suffix,weight in [('L',left),('R',1-left)]:
        close=lid*weight
        emit('Blink_'+suffix,0.,close*(-1.53-y),close*1.39-iris*weight*3.671)
        emit('BrowOuter_'+suffix,side*weight*flank*.748,weight*flank*6.23,weight*flank*.84)
        emit('CheekLift_'+suffix,side*weight*(corner*3.32+cheek*1.41),
            weight*(corner*5.14+cheek*3.326+under*1.26),weight*(cheek*2.41-corner*1.786))
    emit('LidTighten',0.,lid*(-.34*y+.591)+under*1.616,under*1.136+lid*.46)
    emit('BrowInner',0.,brows*6.18,1.26*brows)
    emit('BrowKnit',-side*brows*2.91,-3.17*brows-.65*flank,1.134*brows)
    emit('LipPress',-mouth*x*.051,mouth*np.clip(-.368*m,-2.51,2.42)+chin*1.117,mouth*1.33+chin*1.477)
    emit('LipRound',-mouth*x*.242-corner*side*2.408,mouth*.13*m,mouth*5.381+corner*.523)
    emit('LipWide',side*corner*4.754+x*mouth*.103,-mouth*.117*m,-mouth*.996)
    emit('LipPart',-.023*mouth*x,mouth*(1.58-4.19*lower),-mouth*.625)
    emit('MouthDown',corner*side*1.18,-4.18*corner+.68*chin,1.132*chin)
    # Nine independent measures. All retain the same orbital and mandibular
    # registration, including lashes, eyebrows, sideburns and both tooth rows.
    skin=np.isin(regions,[0,12])*smooth(-80.,-31.,z)
    base=skin*smooth(-158.,-116.,y)
    chin_w=np.exp(-(ax/34.)**2-((m+22.)/20.)**2)*base
    jaw_w=np.exp(-((ax-51.)/30.)**2-((m+8.)/29.)**2)*base*smooth(1.,21.,ax)
    emit('JawWidth',side*jaw_w*8.4,jaw_w*-3.87,chin_w*3.8)
    emit('ChinLength',side*chin_w*-2.22,chin_w*-7.7,chin_w*4.5)
    apple=np.exp(-((ax-50.)/21.)**2-((y+26.)/18.)**2)*skin
    hollow=np.exp(-((ax-47.)/21.)**2-((y+50.)/17.)**2)*skin
    emit('CheekBone',side*(apple*4.7-hollow*3.1),apple*2.7,apple*4.1-hollow*4.8)
    sockets=np.maximum(np.isin(regions,[1,2]),smooth(5.,18.,ax)*smooth(63.,45.,ax)*smooth(38.,17.,abs(y))*skin)
    emit('EyeSpacing',side*sockets*3.87,0.,0.)
    nasal=np.exp(-(ax/11.3)**2-((y+21.)/24.)**2)*hull
    wing=np.exp(-((ax-13.)/9.2)**2-((y+35.)/9.3)**2)*hull
    emit('NoseBridge',0.,-nasal*3.19,nasal*6.48)
    emit('NoseAla',side*wing*3.46,-wing*1.21,wing*.52)
    lowerface=np.isin(regions,[0,12,13,14,15])*smooth(-87.,-47.,z)*smooth(-158.,-129.,y)*smooth(-5.,-73.,y)
    emit('FaceLength',-x*.057*lowerface,-lowerface*6.34,0.)
    width=np.exp(-((ax-21.)/17.)**2-(m/14.)**2)*hull
    emit('MouthWidth',np.tanh(x*.08)*width*5.44,width*.53,-width*.61)
    emit('Asymmetry',nasal*1.71+chin_w*2.62,x*.046*sockets+side*width*1.56,side*apple*1.76)
    return jaw.astype(np.float32),{k:result[k] for k in NAMES}

def normals(v,t):
    p=v[t]
    n=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
    a=np.zeros_like(v)
    for j in range(3):np.add.at(a,t[:,j],n)
    return a/np.maximum(np.linalg.norm(a,axis=1,keepdims=True),1.e-7)

def publish(role,sculpt=None):
    pts,no,uv,tags,tri=neutral(role)
    jaw,defaults=forms(role,pts,tags,tri)
    orig=normals(pts,tri)
    sign=np.where(np.sum(no*orig,axis=1)>0.,1.,-1.)[:,None]
    data=[jaw.astype('<f4').tobytes()]
    for name in NAMES:
        delta=sculpt[name] if sculpt is not None else defaults[name]
        assert delta.shape==pts.shape and np.isfinite(delta).all()
        norm=(normals(pts+delta,tri)-orig)*sign
        norm=np.clip(norm,-.59,.59)
        norm[np.abs(norm)<.0003]=0.
        # Godot packs morph normals as octahedral unit vectors. Sending zero
        # normal deltas corrupts all resting surfaces. Store absolute targets.
        absolute=no+norm
        absolute/=np.maximum(np.linalg.norm(absolute,axis=1,keepdims=True),1.e-9)
        # Store only changed vertices. The renderer gets the same full targets.
        idx=np.nonzero(np.any(delta!=0.,axis=1)|np.any(norm!=0.,axis=1))[0]
        data.append(struct.pack('<I',len(idx)))
        data.append(idx.astype('<i4').tobytes())
        data.extend(v[idx].astype('<f4').tobytes() for v in (pts+delta,absolute))
    body=b''.join(data)
    with open(HEADS/f'face{role:02d}.bin','wb') as out:
        out.write(struct.pack('<IIII',0x53594633,len(pts),len(NAMES),len(body)))
        out.write(zlib.compress(body,6))
    print('Face',role,'mesh',len(pts),'keys',len(NAMES),'moved vertices',sum(np.any(v,axis=1).sum() for v in defaults.values()))

if __name__=='__main__':
    for i in range(12):publish(i)
