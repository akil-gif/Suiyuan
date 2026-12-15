"""Centimetre and millimetre modelling for the hot noodle stand.
Editable subdivision cages, axial UVs and a shared render calibration scene.
Blender axes only at the conversion boundary, +Z is the eating end in game.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from geo import *
from math import pi,cos,sin,exp,sqrt
import numpy as np
rng=random.Random(926164)
SPECS={
    'Ivory glaze':('d7cdb1',.215,0.0),'Cobalt line':('153451',.241,0.0),
    'Worn foot':('8d7156',.65,.0),'Bamboo':('ce9853',.445,0.0),
    'Black tea lacquer':('562421',.266,0.0),'Brass stamp':('ac834c',.34,.6),
    'Wet bamboo':('a26938',.247,0.),'Stock':('7a3b10',.107,.0),
    'Wheat':('e3b670',.275,.0),'Scallion':('758e38',.325,.0),
    'Oil':('ba650e',.147,.0),'Chilli':('902515',.296,.0),
    'Tin':('999582',.315,.814),'Tin inside':('544d43',.383,.675),
    'Tin band':('a69d88',.207,.84),'Soot':('342c27',.647,.272),
    'Bone white':('e3dbb8',.301,.0)}
for key,(tone,r,m) in SPECS.items():CODES[key]=(tone,None,r,m)

def finish(k):
    if bpy.data.materials.get(k) and bpy.data.materials[k].get('tableware'):return bpy.data.materials[k]
    m=coat(k)
    m['tableware']=True
    m['sy_surface']='Bamboo' if k in ('Bamboo','Black tea lacquer','Brass stamp','Wet bamboo') else 'Supper'
    p=m.node_tree.nodes.get('Principled BSDF')
    n=m.node_tree.nodes
    wire=m.node_tree.links.new
    if k in ('Stock','Oil'):p.inputs['IOR'].default_value=1.339
    if k in ('Ivory glaze','Cobalt line','Black tea lacquer','Stock','Wet bamboo'):
        p.inputs['Coat Weight'].default_value=.32
        p.inputs['Coat Roughness'].default_value=.166
    if k in ('Wheat','Scallion'):
        p.inputs['Subsurface Weight'].default_value=.083
        p.inputs['Subsurface Scale'].default_value=.00064
    coords=n.new('ShaderNodeTexCoord');coords.location=(-1250,316)
    mapping=n.new('ShaderNodeVectorMath');mapping.operation='MULTIPLY';mapping.location=(-1037,301)
    tone,r,metal=SPECS[k]
    is_stick=m.get('sy_surface')=='Bamboo'
    is_tin=k.startswith('Tin')
    mapping.inputs[1].default_value=(3820.,26.,3570.) if is_stick else ((192.,192.,1608.) if is_tin else (238.,238.,238.))
    wire(coords.outputs['Object'],mapping.inputs[0])
    tex=n.new('ShaderNodeTexNoise');tex.location=(-805,318)
    tex.inputs['Scale'].default_value=1.
    tex.inputs['Detail'].default_value=4.7
    tex.inputs['Roughness'].default_value=.718
    wire(mapping.outputs[0],tex.inputs['Vector'])
    ramp=n.new('ShaderNodeValToRGB');ramp.location=(-491,342)
    for e,x,c in zip(ramp.color_ramp.elements,[.155,.819],[.416 if is_stick or is_tin else .79,1.355 if is_stick else 1.103]):
        e.position=x;e.color=(*(v*c for v in lin(tone)),1.)
    wire(tex.outputs['Fac'],ramp.inputs[0]);wire(ramp.outputs[0],p.inputs[0])
    rough=n.new('ShaderNodeMapRange');rough.location=(-482,-9)
    rough.inputs[3].default_value=max(.029,r-.153)
    rough.inputs[4].default_value=r+.172
    wire(tex.outputs[0],rough.inputs[0]);wire(rough.outputs[0],p.inputs['Roughness'])
    bump=n.new('ShaderNodeBump');bump.location=(-182,-323)
    bump.inputs['Distance'].default_value=.000121 if is_stick or is_tin else .000073
    bump.inputs['Strength'].default_value=.29
    wire(tex.outputs['Fac'],bump.inputs['Height']);wire(bump.outputs[0],p.inputs['Normal'])
    return m

def lathe(group,name,profile,sides=32,stick=False,subdiv=1):
    # Profile coordinates are in mm. Slots align with actual rings, even after subdivision.
    mats=list(dict.fromkeys(p[2] for p in profile))
    vertices=[];faces=[];uv=[];keys=[]
    for j,row in enumerate(profile):
        r,h,kind=row[:3]
        for i in range(sides):
            a=i*TAU/sides
            if stick:
                square=row[3]
                rr=r*(1.+square*((abs(cos(a))**5.7+abs(sin(a))**5.7)**(-1/5.7)-1.))
                p=(rr*cos(a)+.078*sin(h*.022),rr*sin(a),h)
            else:
                # Finger pressure and tiny irregularities left in the turned clay.
                warp=1.+.0028*sin(a*3.+h*.014)+.0017*cos(a*7.+h*.018)
                if kind.startswith('Tin'):warp=1.+.0021*cos(a*5.)-.026*exp(-((a-1.37)/.18)**2-((h-114)/36)**2)
                p=(warp*r*cos(a),h+.29*(h>20)*sin(2.*a+h*.003),warp*r*sin(a))
            vertices.append(coord(V(p)*.001))
            if j:
                b=(j-1)*sides;u=b+i;v=b+(i+1)%sides
                quad=[u,u+sides,v+sides,v]
                coords=[(i/sides,(profile[j-1][1]+88)*.003817),(i/sides,(h+88)*.003817),((i+1)/sides,(h+88)*.003817),((i+1)/sides,(profile[j-1][1]+88)*.003817)]
                faces.append(quad[::-1] if stick else quad)
                uv.extend(coords[::-1] if stick else coords)
                keys.append(mats.index(profile[j-1][2]))
    n=len(vertices)
    for face,i in [(list(range(sides)),0),(list(range(n-1,n-1-sides,-1)),len(mats)-1)]:
        faces.append(face[::-1] if stick else face)
        uv.extend([(.5,.5)]*sides)
        keys.append(i)
    data=bpy.data.meshes.new(name+' · control cage')
    data.from_pydata(vertices,[],faces,shade_flat=False)
    for key in mats:data.materials.append(finish(key))
    data.polygons.foreach_set('material_index',np.asarray(keys,dtype=np.int32))
    data.uv_layers.new(name='UVMap').data.foreach_set('uv',np.array(uv,np.float32).ravel())
    data.update()
    o=link(name,data,group)
    modifier=o.modifiers.new('Catmull-Clark · softened tool marks','SUBSURF')
    modifier.levels=subdiv;modifier.render_levels=subdiv+1
    modifier.subdivision_type='CATMULL_CLARK'
    modifier.uv_smooth='PRESERVE_BOUNDARIES'
    return o

def bowl(g):
    ivory='Ivory glaze';blue='Cobalt line';foot='Worn foot'
    control=[(4,9,ivory),(42,9,ivory),(49,8,foot),(50,.6,foot),(52,0,foot),(57,0,foot),
        (58,2,ivory),(58,9,ivory),(59,12,blue),(60,14,ivory),(61,17,ivory),(83,30,ivory),
        (96,49,ivory),(108,76,ivory),(112.5,94,blue),(112.8,96,ivory),
        (114,102,ivory),(114.9,106,blue),(115,109,blue),(114.8,111,blue),(113.7,112.5,ivory),
        (111.3,112.6,ivory),(109.8,111,ivory),(109.2,108,ivory),(108,102,blue),(107.6,100,ivory),
        (106,93,ivory),(101,76,ivory),(92,56,ivory),(80,37,ivory),(65,25,ivory),(45,21,ivory),(4,21,ivory)]
    return lathe(g,'Blue-line porcelain · thrown foot',control,36)

def chopstick(g):
    wood='Bamboo';lac='Black tea lacquer';gold='Brass stamp';wet='Wet bamboo'
    profile=[(.9,-88,lac,.63),(3.4,-88,lac,1.),(3.85,-87.47,lac,1.),(3.93,-86.4,lac,1.),
        (3.93,-82.7,gold,1.),(3.94,-81.84,lac,1.),(3.94,-80.88,gold,1.),(3.91,-80.22,lac,1.),
        (3.81,-63,lac,1.),(3.77,-61,wood,1.),(3.76,-57,wood,.97),(3.57,-29,wood,.81),
        (3.19,18,wood,.55),(2.86,65,wood,.21),(2.46,108,wood,.06),(2.18,134,wet,0.),
        (1.88,160,wet,0.),(1.82,170,wet,0.),(1.79,172.9,wet,0.),(1.48,173.78,wet,0.),(.53,174,wet,0.)]
    return lathe(g,'Bamboo · square lacquer grip to sanded tip',profile,12,True,1)

def tin(g):
    metal='Tin';shine='Tin band';dark='Tin inside'
    profile=[(7,1,metal),(48,1,metal),(55,0,shine),(57,.7,shine),(57.6,3.7,metal),(57,8,metal),
        (56.8,11,shine),(57.8,12,shine),(58.1,13,metal),(57.4,15,metal),(57.4,132,metal),
        (58.1,134,shine),(58.2,136,metal),(57.6,137,metal),(57.6,148,shine),
        (58.6,149,shine),(60,150,shine),(60.2,152,shine),(59.3,154,shine),(57.8,154,shine),
        (56.1,153,dark),(55.8,151,dark),(55.6,146,dark),(55.4,17,dark),(52,5,dark),(5,5,dark)]
    return lathe(g,'Tinned steel · rolled rim',profile,32)

def serving(g):
    # Continuous curved wheat strands sit partly submerged in the stock.
    p=Parts(g)
    broth=lathe(g,'Dark stock · raised meniscus',[(3,84,'Stock'),(101,84,'Stock'),(102,91,'Stock'),(101.7,93,'Stock'),(99,91.3,'Stock'),(88,91,'Stock'),(4,91,'Stock')],36)
    for i in range(35):
        a=rng.uniform(0.,TAU)
        r=rng.uniform(.008,.082)
        t0=rng.random()*TAU
        curve=[]
        for k in range(45):
            w=k/44.
            t=t0+4.71*w
            radial=r+.009*cos(5.*w+a)+.004*sin(16.*w+t0)
            curve.append(V((radial*cos(t),.0888+.0043*cos(w*8.2+a)+.0026*sin(t*5.+a),radial*sin(t))))
        p.path('Hand-pulled wheat',curve,.00189,'Wheat',6)
    for i in range(119):
        a=rng.random()*TAU
        r=sqrt(rng.random())*.095
        c=V((cos(a)*r,.09139,sin(a)*r))
        tip=V((rng.uniform(-.002,.002),rng.uniform(.00031,.0013),rng.uniform(-.002,.002)))
        if i<47:
            d=rng.uniform(.00134,.0042)
            k=rng.uniform(-.6,.6)
            curve=[c+V((d*cos(j*TAU/9.),d*sin(j*TAU/9.)*k,d*sin(j*TAU/9.))) for j in range(10)]
            p.path('Chopped tops',curve,rng.uniform(.00067,.00112),'Scallion' if i%5 else 'Bone white',5)
        elif i<86:
            p.rod('Chilli skin',c,c+tip*2.1,.00149,'Chilli',6,.00093)
        else:
            p.rod('Oil drop',c,c+UP*.00017,rng.uniform(.0008,.00313),'Oil',8,.00052)
    objects=p.finish()
    for o in objects:
        if 'wheat' in o.name.lower() or 'tops' in o.name.lower():
            for poly in o.data.polygons:poly.use_smooth=True
            m=o.modifiers.new('Round noodle cross section','SUBSURF')
            m.levels=0;m.render_levels=1
    for key in ('Wheat','Scallion','Oil','Chilli','Bone white'):finish(key)

def tags(group):
    for o in group.all_objects:
        if o.type!='MESH':continue
        m=o.data
        attrs=m.uv_layers.new(name='Workshop',do_init=False)
        values=np.zeros((len(m.loops),2),np.float32)
        for f in m.polygons:
            material=m.materials[f.material_index]
            key=material.name
            values[f.loop_start:f.loop_start+f.loop_total]=SPECS[key][1:]
        attrs.data.foreach_set('uv',values.ravel())

def copy_mesh(o,g,pt,axis=None,twist=0.):
    k=o.copy()
    g.objects.link(k)
    k.location=coord(pt)
    if axis is not None:
        k.rotation_mode='QUATERNION'
        k.rotation_quaternion=V((0.,-1.,0.)).rotation_difference(coord(axis))@Matrix.Rotation(twist,3,'Y').to_quaternion()
    return k

def build():
    s=new_scene()
    dish=coll('Dinner · blue rim');main=bowl(dish)
    meal=coll('Dinner · noodles');serving(meal)
    holder=coll('Dinner · tin');can=tin(holder)
    cutlery=coll('Dinner · bamboo');stick=chopstick(cutlery)
    for g,file in [(dish,'Porcelain'),(meal,'NoodleSoup'),(holder,'TinJar'),(cutlery,'Chopstick')]:
        tags(g)
        publish(g,file)
    display=coll('Still life · portions')
    can.location=coord((-.185,.0,-.196))
    stick.location=coord((.0,.11547,.013))
    stick.rotation_mode='QUATERNION'
    axis=V((-.833,-.006,-.553)).normalized()
    stick.rotation_quaternion=V((0.,-1.,0.)).rotation_difference(coord(axis))
    stick.location+=coord(-.043*axis)
    copy_mesh(stick,display,V((-.008,.11547,.027))-.043*axis,axis,.6)
    for j in range(23):
        a=j*2.39996;u=sqrt((j+.57)/23.)
        v=V((cos(a)*u,0.,sin(a)*u))
        tip=V((-.185,.005,-.196))+v*.029
        axis=(v*-.127-UP).normalized()
        copy_mesh(stick,display,tip-axis*.174,axis,rng.random()*TAU)
    prop=Parts(display)
    for j in range(9):
        prop.box('Oiled counter · cross cut',(0,-.022,(j-4)*.173), (1.8,.044,.172),'Boards',.0016)
    prop.finish()
    camera('Taste · 65 mm',(.349,.331,.616),(-.022,.112,-.021),22.1,.731,8.0)
    light('Stall · silk',(.27,.555,-.182),'ffd5a2',13.,.26,(0,.03,0))
    light('Door · winter',(-.58,.366,.13),'a2caff',8.8,.57,(0,.05,0))
    light('Counter · bounce',(.476,.42,.83),'ffd598',4.6,.374,(0,.02,0))
    s.world.node_tree.nodes.get('Background').inputs[1].default_value=.239
    if 'experiment' in ARGS:
        from exchange import export
        export(s,'table')
    save(LIBRARY/'Tableware.blend')
    if 'render' in ARGS:
        s.cycles.use_adaptive_sampling=False
        s.render.image_settings.file_format='OPEN_EXR'
        s.render.image_settings.color_depth='16'
        s.render.filepath=str(PREVIEW/'Tableware.exr')
        s.cycles.samples=32
        s.render.resolution_x=1280;s.render.resolution_y=720
        bpy.ops.render.render(write_still=True)
        s.render.image_settings.file_format='PNG'
        s.render.image_settings.color_depth='8'
        bpy.data.images['Render Result'].save_render(str(PREVIEW/'Tableware.png'),scene=s)
if __name__=='__main__':build()
