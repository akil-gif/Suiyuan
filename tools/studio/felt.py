"""Thread, nap and tracked dirt. All coordinates are in the undeformed garment."""
from atelier import *

def fibres(m,knit=False,scarf=False,jacket=False):
    if m.get('fibre_finish'):return m
    m['fibre_finish']=True
    n=m.node_tree.nodes;wire=m.node_tree.links.new
    p=n['Principled BSDF'];p.location=(826,0);n['Material Output'].location=(1164,0)
    def node(typ,x,y,label):
        obj=n.new('ShaderNode'+typ);obj.location=(x,y);obj.label=label
        return obj
    coord=node('TexCoord',-1665,-542,'Bind space')
    scale=node('VectorMath',-1421,-425,'Metres');scale.operation='MULTIPLY'
    scale.inputs[1].default_value=(.64,.49,1.52) if jacket else (.209,.24,.15)
    wire(coord.outputs['Generated'],scale.inputs[0])
    def noise(f,depth,y,label):
        a=node('TexNoise',-1151,y,label)
        a.inputs['Scale'].default_value=f;a.inputs['Detail'].default_value=depth
        a.inputs['Roughness'].default_value=.681
        wire(scale.outputs[0],a.inputs[0]);return a.outputs[0]
    crumple=noise(23.6 if jacket else 68.,6.5,-652,'Compressed folds')
    fleck=noise(133.,3.9,-1046,'Clotted nap')
    grain=noise(627. if jacket else 463.,2.8,-1426,'Thread')
    def mapped(a,start,end,lo,hi,x,y,name):
        o=node('MapRange',x,y,name)
        for i,v in enumerate((start,end,lo,hi)):o.inputs[i+1].default_value=v
        wire(a,o.inputs[0]);return o.outputs[0]
    def product(a,b,x,y,lb):
        obj=node('Math',x,y,lb);obj.operation='MULTIPLY'
        wire(a,obj.inputs[0]);wire(b,obj.inputs[1]);return obj.outputs[0]
    worn=mapped(crumple,.312,.646,.426,1.34,-872,-621,'Damp wool')
    spots=mapped(fleck,.345,.729,.651,1.247,-873,-991,'Rough patches')
    shade=product(worn,spots,-577,-746,'Mottling')
    bump=node('Bump',431,-496,'Bent fibre')
    bump.inputs['Strength'].default_value=.504
    bump.inputs['Distance'].default_value=.0017 if not jacket else .00115
    grain_height=grain
    if not jacket:
        wave=node('TexWave',-851,-1591,'Ribbing')
        wave.wave_type='BANDS';wave.bands_direction='X'
        wave.inputs['Scale'].default_value=24.1 if not scarf else 12.31
        wave.inputs['Distortion'].default_value=1.22
        wave.inputs['Detail Scale'].default_value=6.28
        wire(coord.outputs['UV'],wave.inputs[0])
        rib=mapped(wave.outputs[0],.08,.841,.378,1.,-522,-1601,'Loop shadow')
        grain_height=product(grain,rib,-197,-1405,'Knit')
        shade=product(shade,rib,-244,-806,'Ribs')
    wire(grain_height,bump.inputs['Height'])
    crease=node('Bump',89,-668,'Cloth relief')
    crease.inputs['Strength'].default_value=.481
    crease.inputs['Distance'].default_value=.0063 if jacket else .0023
    wire(crumple,crease.inputs['Height'])
    wire(crease.outputs['Normal'],bump.inputs['Normal'])
    wire(bump.outputs['Normal'],p.inputs['Normal'])
    rough=mapped(fleck,.31,.711,.558,.932,163,-1140,'Patchy finish')
    wire(rough,p.inputs['Roughness'])
    p.inputs['Sheen Weight'].default_value=.111 if jacket else .169
    p.inputs['Sheen Roughness'].default_value=.914
    p.inputs['Specular IOR Level'].default_value=.246
    mix=node('MixRGB',158,325,'Variegated cloth')
    mix.blend_type='MULTIPLY';mix.inputs[0].default_value=.988
    if p.inputs[0].is_linked:wire(p.inputs[0].links[0].from_socket,mix.inputs[1])
    else:mix.inputs[1].default_value=p.inputs[0].default_value[:]
    wire(shade,mix.inputs[2])
    finish=node('MixRGB',471,126,'Salt and seams')
    if jacket:
        mask=node('VertexColor',-63,841,'Frost');mask.layer_name='Tint'
        sel=node('SeparateXYZ',165,827,'Upper faces')
        wire(mask.outputs['Color'],sel.inputs[0])
        speck=mapped(fleck,.557,.728,.0,.651,-373,815,'Frozen grit')
        wear=product(sel.outputs[2],speck,205,596,'Dust settled in nap')
    else:wear=mapped(fleck,.638,.81,.0,.22,136,683,'Salt traces')
    wire(wear,finish.inputs[0]);wire(mix.outputs[0],finish.inputs[1])
    finish.inputs[2].default_value=(*lin('928878' if jacket else 'c4c2bd'),1.)
    wire(finish.outputs[0],p.inputs[0])
    return m

def winterhat(name,tone,scarf=False):
    return fibres(mat(name,tone,None,.851),True,scarf)
