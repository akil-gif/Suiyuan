"""Reproject surveyed landmarks into the reference frame. Pixel distances are
measured in the 1672 x 941 reference plate, never fed to a material or shader.
"""
from pathlib import Path
import json
import numpy as np
from scipy.optimize import least_squares
from math import cos,sin,tan,atan2,pi
ROOT=Path(__file__).resolve().parents[2]
DIM=np.array([1672.,941.])
POINTS={
    # x, elevation and z from the front entrance, normalized only at projection.
    'chalk centre':((-2.887,1.875,-8.312),(104,381),.76),
    'cupboard right':((-.921,.971,-7.289),(387,540),.64),
    'flask':((-2.052,1.36,-7.826),(235,441),.56),
    'back 1':((-1.447,1.795,-8.684),(321,377),1.),
    'back 2':((1.447,1.795,-8.684),(619,388),1.),
    'back 3':((4.342,1.795,-8.684),(815,391),1.),
    'side 1':((6.071,1.795,-7.06),(993,398),1.),
    'side 2':((6.071,1.795,-4.4),(1167,388),1.),
    'side 3':((6.071,1.795,-1.74),(1512,382),1.),
    'lintel':((-1.447,2.507,-8.684),(321,268),.67),
    'sill':((-1.447,1.083,-8.684),(321,471),.72),
    'lintel right':((6.071,2.507,-1.74),(1512,312),.61),
    'far lamp':((-.562,2.344,-4.88),(690,294),.88),
    'table lamp':((-.562,2.344,-1.647),(1421,237),.86),
    'rafter':((2.961,2.344,-4.88),(985,337),.63),
    'right shade':((2.961,2.344,-1.647),(1152,293),.58),
    'table left':((-1.77,.777,-5.301),(398,590),.68),
    'table base':((-1.77,.777,-2.064),(1068,791),.89),
    'tin':((-.700,1.039,-1.756),(1441,572),.79),
    'enamel':((-1.494,.819,-1.491),(1364,722),.91),
    'coat':((1.23,1.587,-4.311),(918,431),.81),
    'guest':((-1.187,1.221,-2.312),(1138,544),1.1),
    'guest right':((-1.139,1.222,-1.031),(1554,523),.91),
    'noodles':((-1.177,.872,-1.938),(1197,661),1.04),
    'second bowl':((-1.139,.871,-1.371),(1484,672),1.04),
    'other table':((3.15,1.19,-5.47),(1304,497),.55)}
def axes(eye,target,fov):
    d=np.array(target)-np.array(eye);d=d/np.linalg.norm(d)
    yaw=atan2(-d[0],-d[2])
    pitch=np.arcsin(d[1])
    return np.r_[eye,yaw,pitch,fov]
def project(v,points):
    x,y,z,yaw,pitch,fov=v
    ray=points-[x,y,z]
    xaxis=np.array([cos(yaw),0,-sin(yaw)])
    upaxis=np.array([sin(yaw)*sin(pitch),cos(pitch),cos(yaw)*sin(pitch)])
    axis=np.array([-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch)])
    uv=np.column_stack((ray@xaxis,-ray@upaxis))/(ray@axis)[:,None]
    return DIM*.5+uv*DIM[1]/(2*tan(np.deg2rad(.5*fov)))
def pose(v,d):
    x,y,z,h,p,f=v
    eye=np.array([x,y,z])
    goal=eye+d*np.array([-sin(h)*cos(p),sin(p),-cos(h)*cos(p)])
    return [eye.round(5).tolist(),goal.round(5).tolist(),round(float(f),5)]
def solve(points,orig,bounds,d=5.3):
    measured=np.array([v[0] for v in points.values()])
    goal=np.array([v[1] for v in points.values()])
    wt=np.array([v[2] for v in points.values()]).reshape(-1,1)
    def error(v):return ((project(v,measured)-goal)*wt).ravel()
    res=least_squares(error,orig,bounds=bounds,loss='soft_l1',f_scale=57.)
    fit=pose(res.x,d)
    metrics={'origin':pose(orig,d),'calibrated':fit,'landmarks':{}}
    a,b=project(orig,measured),project(res.x,measured)
    for j,name in enumerate(points):
        all_=np.stack((goal[j],a[j],b[j]))
        print(name,all_.round().astype(int).ravel().tolist())
        metrics['landmarks'][name]=all_.round(3).tolist()
    for k,r in [('old',a),('fit',b)]:
        e=np.linalg.norm(r-goal,axis=1)
        metrics[k]={'median':round(float(np.median(e)),2),'mean':round(float(np.mean(e)),2)}
    print(metrics['old'],metrics['fit'],fit)
    return metrics
if __name__=='__main__':
    m=solve(POINTS,axes((-4.573,1.581,-.831),(-.618,1.304,-4.609),48.6),
        ([-5.652,1.134,-2.18,-1.27,-.19,38.],[-2.704,1.843,-.594,-.51,.15,62.]))
    (ROOT/'tests/dining-fit.json').write_text(json.dumps(m,indent=2),encoding='utf8')
