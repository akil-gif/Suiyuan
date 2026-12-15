"""Inspect the evaluated triangles actually sent to the viewport. Y up."""
from pathlib import Path
import struct
import numpy as np
ROOT=Path(__file__).resolve().parents[2]
def read(name):
    with (ROOT/'game'/'models'/(name+'.syb')).open('rb') as f:
        tag,no=struct.unpack('<II',f.read(8))
        assert tag==0x53594231
        for _ in range(no):
            s,n,m=struct.unpack('<III',f.read(12))
            mat=f.read(s).decode()
            pos=np.frombuffer(f.read(n*12),'<f4').reshape(-1,3)
            f.seek(n*28,1)
            col=np.frombuffer(f.read(n*16),'<f4').reshape(-1,4)
            ids=np.frombuffer(f.read(m*4),'<i4').reshape(-1,3)
            yield mat,pos[ids],col[ids[:,0]]
def trace(batches,source,target,max_t=5.):
    hits=[]
    eye=np.array(source)
    dir=np.asarray(target)-eye
    for token,tri,c in batches:
        edge1=tri[:,1]-tri[:,0]
        edge2=tri[:,2]-tri[:,0]
        p=np.cross(dir,edge2)
        dots=lambda a,b:np.sum(a*b,axis=-1)
        det=dots(edge1,p)
        good=abs(det)>1e-10
        det[~good]=1.
        tvec=eye-tri[:,0]
        u=dots(tvec,p)/det
        q=np.cross(tvec,edge1)
        v=dots(dir,q)/det
        t=dots(edge2,q)/det
        for j in np.nonzero(good&(u>=0.)&(v>=0.)&(u+v<=1.)&(t>0.)&(t<max_t))[0]:
            hits.append((t[j],token,eye+dir*t[j],c[j]))
    return sorted(hits,key=lambda r:r[0])
if __name__=='__main__':
    north=list(read('Block_North'))
    for x in (-3.438,-1.411,1.114,3.408):
        print(x,[(v[1],round(float(v[2][2]),2)) for v in trace(north,[.437,1.62,21.697],[x,4.576,0.],1.1)])
    for name in ('Warm','Steamglass','ClearPane'):
        print(name,next(row[2][0] for row in north if row[0]==name))
