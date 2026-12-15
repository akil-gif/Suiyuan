"""Split fixed, opaque objects across the lamp culling grid. Pure reindexing.

The source can keep its UV seams, materials, bevels and colour attributes.
Shadow receivers need the same positions, winding and triangles. Keep the
source normals as well since they can affect the normal bias.
"""
import hashlib
import io
from pathlib import Path
import struct
import numpy as np

ROOT=Path(__file__).resolve().parents[2]
MODELS=ROOT/'game'/'models'
STOCK=['Market_Canopy','Viaduct','Rampart','Market_W_Detail','Market_E_Detail','Market_E','Market_W']
def build(name):
    raw=(MODELS/(name+'.syb')).read_bytes()
    stream=io.BytesIO(raw)
    tag,count=struct.unpack('<II',stream.read(8))
    assert tag==0x53594231
    parts=[]
    for _ in range(count):
        sz,n,m=struct.unpack('<III',stream.read(12))
        kind=stream.read(sz).decode()
        if kind in ('ClearRoof','ClearPane','MistPane','Enamel','Snowbank') or kind.startswith('Stove_'):
            print('Retained original shadow shaders',name,kind)
            return
        verts=np.frombuffer(stream.read(24*n),'<f4').reshape(2,n,3)
        stream.seek(n*32,1)
        idx=np.frombuffer(stream.read(m*4),'<i4')
        assert idx.min()>=0 and idx.max()<n and m%3==0
        parts.append(np.concatenate([verts[0][idx],verts[1][idx]],axis=1))
    assert stream.tell()==len(raw)
    geometry=np.concatenate(parts,axis=0).reshape(-1,3,6)
    length={'Viaduct':12.,'Rampart':16.}.get(name,6.)
    mid=geometry[:,:,:3].mean(axis=1)
    grid=np.floor((mid-[6.12,0.,81.])/np.array([length*1.5,32.,length])).astype(int)
    cells,group=np.unique(grid,axis=0,return_inverse=True)
    group=group.reshape(-1)
    path=MODELS/(name+'.shadows.bin')
    output=io.BytesIO()
    output.write(struct.pack('<II',0x53484331,len(cells)))
    output.write(hashlib.sha256(raw).digest())
    checked=0
    for k in range(len(cells)):
        vertices=geometry[group==k].reshape(-1,6)
        unique,index=np.unique(vertices,axis=0,return_inverse=True)
        # Verify both index order and floating-point precision after regrouping.
        idx=index.ravel().astype('<i4')
        assert np.array_equal(unique[idx],vertices)
        output.write(struct.pack('<II',len(unique),len(idx)))
        output.write(unique[:,:3].astype('<f4').tobytes())
        output.write(unique[:,3:].astype('<f4').tobytes())
        output.write(idx.tobytes())
        checked+=len(idx)//3
    assert checked==len(geometry)
    print(name,len(cells),'cells',checked,'verified triangles',flush=True)
    path.write_bytes(output.getvalue())
if __name__=='__main__':
    for name in STOCK:build(name)
