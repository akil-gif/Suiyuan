"""Develop the linear radiance buffer with the same OCIO transform in each film test."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from atelier import *
s=new_scene()
for name in ARGS:
    im=bpy.data.images.load(str(PREVIEW/(name+'.exr')),check_existing=False)
    im.save_render(str(PREVIEW/(name+'.png')),scene=s)
    print(name,im.size[:],im.colorspace_settings.name,s.view_settings.view_transform,s.view_settings.look)
