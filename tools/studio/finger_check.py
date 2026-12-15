"""Triangle-level self intersection check for skinned meal hands in wrist space."""
from pathlib import Path
from mathutils.bvhtree import BVHTree
import numpy as np
import sys
from collections import Counter
test=Path(__file__).resolve().parents[2]/'tests'
fail=0
def check(v,f,tags):
    bvh=BVHTree.FromPolygons(v,f,all_triangles=True,epsilon=0.000001)
    bad=[(a,b) for a,b in bvh.overlap(bvh) if a<b and set(f[a]).isdisjoint(f[b])]
    if bad:
        groups=Counter(tuple(sorted([tags[f[a,0]],tags[f[b,0]]])) for a,b in bad)
        print('crosses',len(bad),str(groups).replace('np.int64',''))
        for i,j in groups:
            mask=[np.r_[f[a],f[b]] for a,b in bad if sorted([tags[f[a,0]],tags[f[b,0]]])==[i,j]]
            pts=v[np.unique(mask)]
            print(i,j,'at',np.round(pts.mean(0),1),'span',np.round(np.ptp(pts,0)))
    return len(bad)

if __name__=='__main__':
    for name in sorted(test.glob('test_fingers*.npz')):
        data=np.load(name)
        v,f,lab=data['v'],data['f'],data['lab'].astype(int)
        if 'open' in data:
            for frac in np.linspace(0.,1.,9):
                n=check(v*(1.-frac)+data['open']*frac,f,lab)
                if n:print(name.stem,frac,n)
                fail+=n
        else:
            print(name.stem);fail+=check(v,f,lab)
    print('hand self intersections',fail)
    if 'enforce' in sys.argv:assert fail==0
