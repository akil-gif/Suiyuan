"""Project evaluated roofs and decks into a vertical-intercept grid, in metres.
Run with system Python after publishing .syb files. No texture readback or
runtime raycasts. Height grid stores the highest snow-catching surface."""
import struct
from pathlib import Path
import numpy as np
from numba import njit
from scipy.ndimage import maximum_filter
import math
ROOT=Path(__file__).resolve().parents[2]
MODELS=ROOT/'game/models'
X,Z,R=-32.,48.,16
W,H=64*R,96*R

def mesh(name):
    with open(MODELS/(name+'.syb'),'rb') as f:
        magic,count=struct.unpack('<II',f.read(8))
        assert magic==0x53594231
        for _ in range(count):
            n,v,i=struct.unpack('<III',f.read(12))
            mat=f.read(n).decode()
            pos=np.fromfile(f,np.float32,v*3).reshape(-1,3)
            f.seek(44*v,1)
            idx=np.fromfile(f,np.int32,i).reshape(-1,3)
            yield mat,pos,idx

@njit(cache=True)
def draw(buf,pos,faces):
    for face in faces:
        a,b,c=pos[face[0]],pos[face[1]],pos[face[2]]
        x0,x1,x2=(a[0]-X)*R-.5,(b[0]-X)*R-.5,(c[0]-X)*R-.5
        z0,z1,z2=(a[2]-Z)*R-.5,(b[2]-Z)*R-.5,(c[2]-Z)*R-.5
        if max(a[1],b[1],c[1])<.12:continue
        d=(z1-z2)*(x0-x2)+(x2-x1)*(z0-z2)
        if abs(d)<1.e-8:continue
        for j in range(max(0,math.ceil(min(z0,z1,z2))),min(H,math.floor(max(z0,z1,z2))+1)):
            for i in range(max(0,math.ceil(min(x0,x1,x2))),min(W,math.floor(max(x0,x1,x2))+1)):
                u=((z1-z2)*(i-x2)+(x2-x1)*(j-z2))/d
                v=((z2-z0)*(i-x2)+(x0-x2)*(j-z2))/d
                if min(u,v,1.-u-v)<-1.e-5:continue
                buf[j,i]=max(buf[j,i],u*a[1]+v*b[1]+(1.-u-v)*c[1])

def bake():
    h=np.zeros((H,W),np.float32)
    for name in ('Viaduct','Market_E','Market_W','Market_Canopy','Snowbanks','Winterhouse','Rampart'):
        for mat,pos,idx in mesh(name):
            if name=='Market_Canopy' and mat not in ('Snow','Bluecloth','Felt','Redcloth','Linen'):continue
            if name=='Viaduct' and mat not in ('Slab','Cast','Pavers','Snow','Plinth'):continue
            draw(h,pos,idx)
    h=maximum_filter(h,size=3)
    for x,z in [(10.33,112.),(1.69,105.),(1.11,105.),(-8.,97.),(6.4,113.),(4.4,92.)]:
        y=h[int((z-Z)*R),int((x-X)*R)]
        print('intercept',x,z,y)
        if x in (10.33,1.69):assert 2.4<y<4.
        elif x==1.11:assert 4.1<y<4.4
        elif x==-8.:assert y>3.
        else:assert y<.02
    assert np.isfinite(h).all()
    with open(MODELS/'shelter.syd','wb') as f:
        f.write(struct.pack('<IIffff',W,H,X,Z,W/R,H/R))
        f.write(h.astype('<f2').tobytes())
if __name__=='__main__':bake()
