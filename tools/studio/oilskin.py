"""Exterior tarp finish. Thick creased backing, water tracks and oxidized wax."""
from atelier import *
def coat_canvas():
    for name,ink,faded in [('Redcloth','7f2115','be5740'),('Bluecloth','1f3946','52727c'),('Felt','4b3931','866957')]:
        m=bpy.data.materials.get(name)
        if not m or m.get('oiled'):continue
        m['oiled']=True
        n=m.node_tree.nodes;wire=m.node_tree.links.new
        p=n['Principled BSDF']
        p.location=(1071,-32);n['Material Output'].location=(1407,-32)
        def node(kind,x,y,tag):
            o=n.new('ShaderNode'+kind);o.location=(x,y);o.label=tag;return o
        coords=node('TexCoord',-1478,1156,'Metres')
        run=node('VectorMath',-1224,1514,'Rain streaks')
        run.operation='MULTIPLY';run.inputs[1].default_value=(4.62,4.62,.621)
        wire(coords.outputs['Object'],run.inputs[0])
        def noise(port,scale,depth,y,title):
            u=node('TexNoise',-934,y,title);u.inputs['Scale'].default_value=scale
            u.inputs['Roughness'].default_value=.736;u.inputs['Detail'].default_value=depth
            u.inputs['Distortion'].default_value=.274
            wire(port,u.inputs[0]);return u.outputs['Fac']
        streak=noise(run.outputs[0],3.68,5.,1600,'Snowmelt')
        scuffs=noise(coords.outputs['Object'],15.81,6.3,1133,'Worn wax')
        fibers=noise(coords.outputs['Object'],342.6,2.6,718,'Cotton duck')
        def ramp(src,tone,x,y):
            o=node('ValToRGB',x,y,'Mildew and abraded dye')
            r=o.color_ramp
            r.elements[0].position=tone[0][0];r.elements[1].position=tone[-1][0]
            for i,(t,col) in enumerate(tone):
                c=r.elements[0] if i==0 else r.elements[-1] if i==len(tone)-1 else r.elements.new(t)
                c.color=(*lin(col),1.)
            wire(src,o.inputs[0]);return o.outputs[0]
        colour=ramp(scuffs,[(.191,'251f1d'),(.433,ink),(.572,faded),(.669,'be9b71'),(.791,'574535')],-514,1191)
        wash=ramp(streak,[(.272,'463f3a'),(.531,'c9bdb4'),(.681,'fff7ee')],-496,1604)
        dye=node('MixRGB',-91,1319,'Rain tracks');dye.blend_type='MULTIPLY'
        dye.inputs[0].default_value=.546
        wire(colour,dye.inputs[1]);wire(wash,dye.inputs[2])
        yarn=node('MixRGB',219,1261,'Weathered nap');yarn.blend_type='MULTIPLY'
        yarn.inputs[0].default_value=.45
        wire(dye.outputs[0],yarn.inputs[1]);wire(fibers,yarn.inputs[2])
        wire(yarn.outputs[0],p.inputs['Base Color'])
        amount=node('MapRange',314,748,'Loss of wax')
        for i,v in enumerate([.31,.73,.23,.843]):amount.inputs[i+1].default_value=v
        wire(scuffs,amount.inputs[0]);wire(amount.outputs[0],p.inputs['Roughness'])
        for src,power,distance,x,y in [(scuffs,.432,.0043,448,-733),(fibers,.394,.00069,709,-713)]:
            b=node('Bump',x,y,'Strain and nap')
            b.inputs['Strength'].default_value=power;b.inputs['Distance'].default_value=distance
            wire(src,b.inputs['Height'])
            if p.inputs['Normal'].is_linked:wire(p.inputs['Normal'].links[0].from_socket,b.inputs['Normal'])
            wire(b.outputs[0],p.inputs['Normal'])
        p.inputs['Sheen Weight'].default_value=.092
        p.inputs['Sheen Roughness'].default_value=.834
        p.inputs['Specular IOR Level'].default_value=.372
        p.inputs['Coat Weight'].default_value=.122
        p.inputs['Coat Roughness'].default_value=.348
        # Soft transmission in the folds, lit by the pendants below.
        translucent=node('BsdfTranslucent',1159,376,'Backlit canvas')
        wire(yarn.outputs[0],translucent.inputs['Color'])
        mix=node('MixShader',1439,271,'Waxed outer face')
        mix.inputs[0].default_value=.128
        wire(p.outputs[0],mix.inputs[1]);wire(translucent.outputs[0],mix.inputs[2])
        wire(mix.outputs[0],n['Material Output'].inputs['Surface'])
        n['Material Output'].location=(1650,125)
