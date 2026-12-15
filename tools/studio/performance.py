"""Read one clock for face poses, vehicle and body tracks."""
from source_geometry import *
FRAMES=plan['frames']
STRIDE=plan['stride']
PLAY=np.fromfile(SOURCE/'motion.bin','<f4').reshape(FRAMES,-1)
ACTORS=PLAY[:,:len(plan['actors'])*STRIDE].reshape(FRAMES,-1,STRIDE)
FLEET=PLAY[:,len(plan['actors'])*STRIDE:].reshape(FRAMES,-1,12)
RANGE=np.arange(1,FRAMES+1,dtype=np.float32)
def curves(action,frame,path,values,group,scalar=False):
    for i,series in enumerate(values.T):
        if len(series)<2 or np.ptp(series)<.000001:continue
        fc=action.fcurves.new(path,index=0 if scalar else i,action_group=group)
        fc.keyframe_points.add(len(frame))
        fc.keyframe_points.foreach_set('co',np.column_stack((frame,series)).astype(np.float32).ravel())
        for k in fc.keyframe_points:k.interpolation='LINEAR'
        fc.update()

def track(obj,transforms,action=None):
    obj.rotation_mode='QUATERNION'
    obj.matrix_basis=trm(transforms[0])
    if np.max(np.abs(transforms-transforms[0]))<.000001:return action
    t=[trm(x).decompose() for x in transforms]
    pos=np.array([p[0][:] for p in t],np.float32)
    q=np.array([p[1][:] for p in t],np.float32)
    signs=np.cumprod(np.where(np.sum(q[:-1]*q[1:],axis=1)<0.,-1.,1.))
    q[1:]*=signs[:,None]
    if action is None:action=bpy.data.actions.new('Track · '+obj.name)
    curves(action,RANGE,'location',pos,'Trajectory')
    curves(action,RANGE,'rotation_quaternion',q,'Trajectory')
    # The action slot is created by the first curve. Assignment before that
    # leaves animated props at their initial transform when reopened.
    if len(action.fcurves):
        anim=obj.animation_data_create()
        anim.action=action
        if hasattr(anim,'action_slot') and anim.action_slot is None:
            anim.action_slot=action.slots[0]
    return action
