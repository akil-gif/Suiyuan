"""Subset of the same live scene for low-memory look development.
Only a bounded part of the city and its sightlines are linked. All geometry,
props, animation curves, optics and lights are shared with the city master.
"""
from pathlib import Path
import sys, math, time, re
sys.path.insert(0,str(Path(__file__).parent))
from assemble import *
from setdress import lots
import cityshoot
import district
from render import check_links
from geo import Parts
def subset():
    hall=next(o for o in plan['parcels'] if o['name']=='Canteen')
    cx,cy,cz=hall['tr'][3::4]
    def local(o,radius=17.):
        x,y,z=o['tr'][3::4]
        return abs(x-cx)<radius and abs(z-cz)<radius
    plan['parcels']=[hall]
    plan['architecture']=[a for a in plan['architecture'] if local(a,13.)]
    plan['lights']=[a for a in plan['lights'] if local(a,18.)]
    plan['text']=[a for a in plan['text'] if local(a,12.21)]
    actors={p['id'] for p in plan['actors'] if local(p,9.7)}
    keep={'resident_'+str(n) for n in actors}
    plan['objects']=[a for a in plan['objects'] if a['scope'] in keep or a['mat']=='highlands']
    return hall,actors
def cast(g,ids):
    path=LIBRARY/'Residents.blend'
    def include(name):
        mt=re.match(r'^(?:Face |Resident |Quilt \d+ · )(\d+)',name)
        return bool(mt and int(mt.group(1)) in ids)
    with bpy.data.libraries.load(str(path),link=True,relative=False) as (avail,dest):
        dest.objects=[name for name in avail.objects if include(name)]
    for o in dest.objects:g.objects.link(o)
    print('Cast',len(ids),'parts',len(dest.objects),flush=True)
    assert len(dest.objects)>=3*len(ids)
def cut():
    s=new_scene()
    s.frame_start=1;s.frame_end=FRAMES
    s.cycles.transparent_max_bounces=14
    s.cycles.volume_bounces=1
    s.cycles.max_bounces=9
    s.cycles.diffuse_bounces=5
    s.cycles.glossy_bounces=5
    s.cycles.transmission_bounces=9
    s.cycles.sample_clamp_direct=14.
    s.cycles.use_adaptive_sampling=True;s.cycles.adaptive_threshold=.029
    hall,ids=subset()
    sky(s)
    center=hall['tr'][3::4]
    roads=coll('01 · Yard and walls')
    district.fixtures(roads,center,31.)
    district.structure(roads)
    # Only the visible local ground is needed. Evaluate the same metric
    # street shader and displacements as the world surface.
    from pavement import ground,asphalt
    x,z=np.meshgrid(np.linspace(-26,45,493),np.linspace(159,229,481))
    i=np.arange(x.size).reshape(x.shape)[:-1,:-1].ravel()
    d=x.shape[1]
    tri=np.vstack([np.column_stack([i,i+d,i+1]),np.column_stack([i+d,i+d+1,i+1])])
    q=np.stack((x.ravel(),np.zeros(x.size),z.ravel()),axis=1).astype(np.float32)
    loc,mask=ground(q)
    n=np.zeros_like(q);n[:,1]=1.
    district.geo('Street',loc,district.displaced_normals(loc,tri),tri,roads,[asphalt()],uv=district.planar(q,n,1.),rgb=mask)
    lots(coll('02 · Refectory and personal effects'),plan)
    cast(coll('03 · Neighbours'),ids)
    food(coll('04 · Utensils'))
    lamps=coll('05 · Worklights')
    light('Snow sky',(-41.,59.,78.),'cee0ff',1.77,2.,(3.,0.,105.),'SUN',lamps)
    cityshoot.rig(lamps,plan,volume)
    s.camera=next(o for o in s.objects if o.type=='CAMERA' and o.name.startswith('24 '))
    s.frame_set(47)
    s.cycles.samples=72
    s.render.resolution_x=1672;s.render.resolution_y=941
    s.render.image_settings.color_depth='16'
    s.render.filepath='//previews/Refectory.png'
    return s
def main():
    start=time.perf_counter()
    opt=dict(a.split('=',1) for a in ARGS if '=' in a)
    nums=[int(a) for a in ARGS if a.isnumeric()]
    w,n=(nums+[840,6])[:2]
    ids=nums[2:] or [24]
    tag=opt.get('tag','Local')
    if 'open' in ARGS:
        bpy.ops.wm.open_mainfile(filepath=str(STUDIO/'Dining.blend'),load_ui=False)
        s=bpy.context.scene
    else:
        s=cut()
        # The scene owns copies of the vertex buffers. Release the read map
        # before starting Cycles so a second Windows survey can be published.
        import source_geometry as source
        source._data.close()
        source._file.close()
    s.frame_set(int(opt.get('frame','47')))
    if hasattr(s.cycles,'texture_limit_render'):s.cycles.texture_limit_render=opt.get('tex','1024')
    if 'save' in ARGS:
        save(STUDIO/'Dining.blend')
        bpy.ops.wm.open_mainfile(filepath=str(STUDIO/'Dining.blend'),load_ui=False)
        s=bpy.context.scene
    check_links()
    if not nums:return
    s.render.use_persistent_data=len(ids)>1
    for idx in ids:
        s.camera=next(o for o in s.objects if o.type=='CAMERA' and o.name.startswith('%02d '%idx))
        print('RENDER',idx,w,n,flush=True)
        preview(tag+'-%02d'%idx,w,n)
        print('RENDERED',idx,'elapsed',round(time.perf_counter()-start,2),flush=True)
if __name__=='__main__':main()
