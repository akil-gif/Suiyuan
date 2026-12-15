"""Fit the eye-level default view to authored foreground and background locations.
Coordinates pick metres in the actual world. Image measurements are normalized.
"""
from pathlib import Path
import numpy as np
from math import sin,cos,tan
from scipy.optimize import least_squares
import json
ROOT=Path(__file__).resolve().parents[2]
POINTS={
 'noodle_sign':((10.86,2.143,112.52),(.865,.453),(.8,.31)),
 'cook':((11.47,1.51,112.26),(.943,.536),(.98,.68)),
 'kettle':((11.12,1.313,112.),(.889,.739),(.86,.69)),
 'diner':((10.57,1.185,111.16),(.792,.699),(.86,.97)),
 'rear_axle':((6.731,.488,112.158),(.391,.854),(1.16,1.16)),
 'delivery_hat':((6.731,1.944,110.56),(.421,.607),(.63,.36)),
 'repair':((1.54,2.142,105.52),(.047,.532),(.57,.46)),
 'bridge':((-8.,13.,95.),(.251,.151),(.38,.34)),
 'portal':((0.,21.78,56.43),(.542,.38),(.94,1.0)),
 'stack':((.0,83.,.0),(.552,.084),(.67,.31)),
 'bus':((3.46,1.49,86.77),(.571,.622),(.48,.53))}
def project(v,points):
    x,z,yaw,pitch,fov=v
    ray=points-[x,1.61,z]
    h=ray@np.array([cos(yaw),0,-sin(yaw)])
    up=ray@np.array([sin(yaw)*sin(pitch),cos(pitch),cos(yaw)*sin(pitch)])
    depth=ray@np.array([-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch)])
    return np.column_stack([h*9/16,-up])/(depth[:,None]*2*tan(np.deg2rad(.5*fov)))+.5
if __name__=='__main__':
    orig=np.array([8.658,116.971,.038,.153,58.])
    pts=np.array([v[0] for v in POINTS.values()])
    goal=np.array([v[1] for v in POINTS.values()])
    wt=np.array([v[2] for v in POINTS.values()])
    def diff(v):
        uv=project(v,pts)
        return np.r_[((uv-goal)*wt).ravel(),(v[4]-57.)*.0023,(v[2]-.12)*.123]
    res=least_squares(diff,orig,bounds=([7.71,115.171,-.15,.024,48.],[9.19,118.116,.53,.224,64.]))
    values=np.c_[goal,project(orig,pts),project(res.x,pts)]
    print('original',orig,round(np.linalg.norm(diff(orig)),3),'fit',res.x.round(4),round(np.linalg.norm(res.fun),3))
    print('subject     goal, original and suggested camera')
    for k,v in zip(POINTS,values):print(k,v.round(3))
    (ROOT/'tests'/'framing.json').write_text(json.dumps({'camera':res.x.tolist(),'positions_goal_original_fit':dict(zip(POINTS,values.tolist()))},indent=2))
