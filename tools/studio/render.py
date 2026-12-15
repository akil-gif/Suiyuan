"""Render one or several cameras from saved local files, with a bounded memory budget.
blender -b -t 8 -P render.py -- 1280 24 1 2 3 4 [tag=Take] [frame=1] [tex=1024]
"""
from pathlib import Path
import sys, time
sys.path.insert(0,str(Path(__file__).parent))
from atelier import *

def check_links():
    missing=[]
    for block in [bpy.data.libraries,bpy.data.images,bpy.data.fonts]:
        for item in block:
            if not item.filepath or item.filepath.startswith('<') or getattr(item,'packed_file',None):continue
            path=bpy.path.abspath(item.filepath,library=item.library)
            if not Path(path).is_file():missing.append((item.name,path))
    if missing:raise FileNotFoundError(str(missing[:12]))
    print('Verified file links',len(bpy.data.libraries),len(bpy.data.images),len(bpy.data.fonts),flush=True)

def main():
    now=time.perf_counter()
    opt=dict(a.split('=',1) for a in ARGS if '=' in a)
    vals=[int(a) for a in ARGS if a.isnumeric()]
    width,samples=(vals+[1280,24])[:2]
    cameras=vals[2:] or [1]
    tag=opt.get('tag','Scene')
    bpy.ops.wm.open_mainfile(filepath=str(STUDIO/'Suiyuan.blend'),load_ui=False)
    check_links()
    s=bpy.context.scene
    s.render.use_persistent_data=len(cameras)>1
    s.frame_set(int(opt.get('frame','1')))
    s.render.image_settings.color_depth='16'
    if hasattr(s.cycles,'texture_limit_render'):s.cycles.texture_limit_render=opt.get('tex','1024')
    for idx in cameras:
        camera_obj=next(o for o in s.objects if o.type=='CAMERA' and o.name.startswith('%02d '%idx))
        s.camera=camera_obj
        if 'nodof' in ARGS:camera_obj.data.dof.use_dof=False
        if 'novol' in ARGS:
            for o in s.objects:
                if o.type=='MESH' and o.display_type=='WIRE' and o.library is None:o.hide_render=True
        print('RENDER',idx,camera_obj.name,s.frame_current,width,samples,flush=True)
        preview(tag+'-%02d'%idx,width,samples)
        print('RENDERED %02d in %.2fs'%(idx,time.perf_counter()-now),flush=True)
if __name__=='__main__':main()
