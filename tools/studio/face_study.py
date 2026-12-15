"""Isolate individual material families under the actual production camera."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from atelier import *
bpy.ops.wm.open_mainfile(filepath=str(LIBRARY/'Residents.blend'))
s=bpy.context.scene
s.render.resolution_x=912
s.render.resolution_y=514
s.cycles.samples=6
s.frame_set(1)
s.render.use_border=True
s.render.use_crop_to_border=True
s.render.border_min_x=.48;s.render.border_max_x=.74
s.render.border_min_y=.5;s.render.border_max_y=.894
for name in ['plain','matte','skin','nohair','dull']:
    for o in bpy.data.objects:
        if not o.name.startswith('Face 03'):continue
        if name=='matte':
            bs=o.data.materials[4].node_tree.nodes['Principled BSDF']
            bs.inputs['Specular IOR Level'].default_value=0.
            bs.inputs['Sheen Weight'].default_value=0.
        if name=='skin':
            bs=o.data.materials[0].node_tree.nodes['Principled BSDF']
            bs.inputs['Subsurface Weight'].default_value=0.
            bs.inputs['Specular IOR Level'].default_value=0.
        if name=='nohair':o.data.materials[4]=mat('FlatHair','231608',None,.844)
        if name=='dull':
            for a in [0,1,2,3,5,6,7,8,10,11,12,13,14,15]:
                o.data.materials[a]=mat('FaceProxy','817364',None,.871)
    s.render.filepath=str(PREVIEW/('Roots-'+name+'.png'))
    bpy.ops.render.render(write_still=True)
