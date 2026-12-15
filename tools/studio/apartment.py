"""Local Cycles scene of the room at North Seven, from the live data.
The same optical and lighting rig is also used in the city assembly.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from atelier import *

def interior(g):
    def bounce(name,p,to,c,w,s):
        a=light(name,p,c,w,s,to,group=g)
        a.visible_camera=False
        a.visible_glossy=False
        a.visible_transmission=False
        return a
    # Actual bulb positions from the lamp and pendant. The lamp shade
    # blocks light from above. Separate bounce is spread over nearby walls.
    light('Gooseneck',(-3.771,31.241,-43.096),'ffbc67',29.84,.051,kind='POINT',group=g)
    light('Kitchen',(.428,32.072,-38.859),'ffdba5',58.4,.079,kind='POINT',group=g)
    bounce('Wall return',(-3.787,31.059,-43.017),(-4.079,32.279,-43.384),'ffac57',9.51,.51)
    bounce('Pendant spill',(.428,32.089,-38.859),(.187,30.713,-39.261),'ffd59a',25.4,.331)
    bounce('Kitchen reflection',(.273,31.141,-38.965),(1.05,32.721,-41.19),'ffbb73',6.7,1.477)
    bounce('Ceiling spill',(-.788,32.544,-38.513),(-.829,30.913,-42.849),'fff2e3',35.13,3.141)
    bounce('Floor return',(-1.129,30.329,-38.676),(-.984,32.831,-41.774),'dbb587',24.27,2.846)
    bounce('Reading light on varnish',(-3.792,31.23,-41.965),(-3.43,30.574,-43.021),'ffae57',12.44,1.037)
    bounce('Cold reflected sky',(3.552,32.001,-41.927),(3.378,30.678,-40.519),'a7c7fa',35.17,1.477)
    bounce('Kitchen edge',(-1.86,31.767,-36.683),(.309,30.722,-39.373),'ffe1b5',20.14,2.647)
    bounce('Vertical return',(-.192,31.839,-41.787),(-.92,30.871,-43.902),'cadded',20.36,1.596)
    for x in (-3.705,-1.235,1.235,3.705):
        a=bounce('Cold courtyard',(x,31.924,-44.632),(x-.193,31.009,-41.735),'8eb6f2',127.,1.51)
        a.data.shape='RECTANGLE';a.data.size_y=1.17
    for s in (-1,1):
        for z in (-42.314,-39.6,-36.886):
            a=bounce('Snow return',(5.701*s,32.163,z),(s*3.632,31.126,z+.174),'96c3ff',74.,1.4)
            a.data.shape='RECTANGLE';a.data.size_y=1.05
    camera('37 · Number seven',(-3.2246,31.7049,-36.0113),(-.5022,31.5043,-41.3544),52.77103,5.077,6.8)
    camera('38 · Thread count',(1.526,31.177,-38.714),(3.312,30.763,-40.894),43.83,2.727,5.4)
    camera('39 · Teatime',(-.194,31.363,-37.505),(.216,30.928,-39.071),39.44,1.708,5.5)
    camera('40 · Reading lamp',(-3.124,31.358,-41.47),(-3.338,31.179,-43.017),41.07,1.58,6.8)
    camera('41 · At the door',(3.41,31.61,-42.103),(-1.96,31.267,-37.226),58.,5.631,6.7)
    camera('42 · Sash',(-1.269,31.61,-33.514),(-1.204,31.718,-35.244),58.,1.746,7.1)

def cut():
    from assemble import sky,plan
    from setdress import lots
    from district import fixtures,structure
    from geo import Parts
    center=(0.,30.,-39.6)
    def local(row,d=13):
        x,y,z=row['tr'][3:12:4]
        return abs(x)<d and abs(z+39.6)<d and y>18.
    s=new_scene()
    sky(s)
    nodes=s.world.node_tree.nodes
    nodes['Background'].inputs[1].default_value=.897
    curve=next(n.color_ramp for n in nodes if n.type=='VALTORGB')
    curve.elements[0].color=(.044,.151,.378,1.)
    curve.elements[1].color=(.358,.598,1.011,1.)
    s.cycles.transparent_max_bounces=16
    s.cycles.max_bounces=10
    s.cycles.transmission_bounces=9
    s.cycles.diffuse_bounces=6
    s.cycles.glossy_bounces=5
    s.cycles.sample_clamp_indirect=5.
    s.cycles.use_adaptive_sampling=True
    s.cycles.adaptive_threshold=.019
    s.cycles.samples=96
    s.view_settings.exposure=.625
    s.frame_start=1;s.frame_end=180
    s.render.resolution_x=1672;s.render.resolution_y=941
    s.render.image_settings.color_depth='16'
    plan['architecture']=[e for e in plan['architecture'] if local(e,6.17) or e['asset'].startswith(('Block_Return','Block_Ledge')) or (local(e,26.) and e['asset'] in ['Block_North','Block_Promenade','Block_Stoop'])]
    plan['objects']=[e for e in plan['objects'] if e['mat']=='highlands' or (e['scope']=='citadel' and local(e,21.1))]
    plan['text']=[e for e in plan['text'] if local(e,8.)]
    structure_group=coll('01 · Core, joists and courtyard')
    fixtures(structure_group,center,21.73)
    structure(structure_group)
    desks=coll('02 · Furnished rooms')
    lots(desks,plan)
    rig=coll('03 · Fixtures')
    light('Winter terrace',(-33.6,52.6,-26.71),'97bdf7',1.49,1.,(.0,22.,-62.3),'SUN',rig)
    interior(rig)
    s.camera=next(o for o in s.objects if o.type=='CAMERA' and o.name.startswith('37 '))
    s.render.filepath='//previews/North-Seven.png'
    return s

if __name__=='__main__':
    import source_geometry, time
    from render import check_links
    t0=time.perf_counter()
    opt=dict(a.split('=',1) for a in ARGS if '=' in a)
    nums=[int(a) for a in ARGS if a.isnumeric()]
    path=STUDIO/'North-Seven.blend'
    if 'open' not in ARGS:
        s=cut()
        if 'save' in ARGS:save(path)
    source_geometry._data.close()
    source_geometry._file.close()
    if 'save' in ARGS or 'open' in ARGS:
        bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False)
        s=bpy.context.scene
    check_links()
    if nums:
        s.render.use_persistent_data=True
        s.cycles.texture_limit_render=opt.get('tex','2048')
        for idx in nums[2:] or [37]:
            s.camera=next(o for o in s.objects if o.type=='CAMERA' and o.name.startswith('%02d '%idx))
            preview(opt.get('tag','North-Seven')+'-%02d'%idx,nums[0],nums[1])
            print('RENDERED',idx,'elapsed',round(time.perf_counter()-t0,2),flush=True)
