"""Suiyuan · first fortress. Build the linked, fully three-dimensional film set.
Usage: blender -b -t 8 -P assemble.py -- live render [hd] [counter]
Each source is editable independently of the assembled master file.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from performance import *
from district import crockery
from geo import Parts,coat
from math import sin,cos,pi,sqrt
import time
from collections import defaultdict
start=time.perf_counter()
def report(message):
    print('STAGE %.2fs'% (time.perf_counter()-start),message,flush=True)
def use_lib(group,stem,name,offset=False):
    path=LIBRARY/(stem+'.blend')
    if not path.exists():raise FileNotFoundError(path)
    library=next((c for c in bpy.data.collections if c.name==name and c.library and Path(bpy.path.abspath(c.library.filepath)).resolve()==path.resolve()),None)
    if library is None:
        with bpy.data.libraries.load(str(path),link=True,relative=False) as (avail,imported):
            if name not in avail.collections:raise ValueError((name,avail.collections))
            imported.collections=[name]
        library=imported.collections[0]
    if not offset:
        group.children.link(library)
        return library
    obj=link(name,None,group)
    obj.empty_display_size=.291
    obj.instance_type='COLLECTION';obj.instance_collection=library
    return obj

def mechanical(g):
    for j,(stem,key) in enumerate([('T1_Delivery','T1 · South gate delivery'),('Coach_03','03 · Gate shuttle'),('Coach_03','03 · Gate shuttle')]):
        k=use_lib(g,stem,key,True)
        k['service_index']=j
        track(k,FLEET[:,j,:])
        if 'axles' in plan:
            # Keep the source meshes linked, but give every axle its own
            # pivot in the local frame of the vehicle. Suspension does not
            # displace the contact patches of the tyres.
            parts=np.asarray(plan['axles'][j],np.float32)
            source=k.instance_collection
            k.instance_type='NONE';k.instance_collection=None
            sprung=link('Suspension · %d'%j,None,g)
            sprung.parent=k
            sprung['service_part']=0
            track(sprung,parts[:,0,:])
            door=None
            if j:
                door=link('Passenger door · %d'%j,None,g)
                door.parent=sprung
                door['service_part']=5
                track(door,parts[:,5,:])
            wheels=[]
            from signage import label
            inv=(trm(FLEET[0,j])@trm(parts[0,0])).inverted()
            for entry in plan['text']:
                if entry['scope']!='fleet_%d'%j or not entry['visible']:continue
                schedule=entry['size']>.15
                paint=mat('Route glass','ffdf9f',light=1.93) if schedule else mat('Plate enamel · '+str(entry['tint']),entry['tint'])
                item=label(g,entry['value'],entry['size']*(1.23 if schedule else (1.16 if j else 1.512)),paint,
                           matrix=inv@trm(entry['tr']),face='text',depth=.00068)
                item.parent=sprung
                item['vehicle_mark']=j
            for child in source.children:
                if child.name=='Fleet signs':continue
                wheel=child.name in ('03  Axles','Wheel pair')
                for orig in child.all_objects:
                    obj=orig.copy()
                    g.objects.link(obj)
                    obj.parent=sprung
                    if child.name=='Curb door':obj.parent=door
                    if wheel:
                        obj.parent=k
                        at=orig.location
                        index=int(np.argmin([float((at-trm(v).translation).length) for v in parts[0,1:(5 if j else 4)]]))+1
                        assert index not in wheels
                        wheels.append(index)
                        track(obj,parts[:,index,:])
                        obj['service_part']=index
            for orig in source.objects:
                obj=orig.copy()
                g.objects.link(obj)
                obj.parent=sprung
            assert len(wheels)==(4 if j else 3),wheels
            if not j:
                for sign in (-1,1):
                    lamp=light('Rear lens',(.338*sign,.452,1.338),'ff562c',.161,.072,kind='POINT',group=g)
                    lamp.parent=sprung
            elif j==1:
                for sign in (-1,1):
                    lamp=light('Front lens',(sign*.777,.91,-2.923),'ffd7a4',33.,.227,(sign*.92,-.032,-7.),group=g)
                    lamp.parent=sprung
    for entry in plan.get('parking',[]):
        stem,key=(('Coach_03','03 · Gate shuttle') if entry['bus'] else ('T1_Delivery','T1 · South gate delivery'))
        k=use_lib(g,stem,key,True)
        if entry['bus'] and 'axles' in plan:
            library=k.instance_collection
            k.instance_type='NONE';k.instance_collection=None
            for part in library.all_objects:
                if part.type=='FONT':continue
                obj=part.copy();g.objects.link(obj);obj.parent=k
        k.name='Layover · '+entry['bay']
        k.matrix_world=trm(entry['tr'])
    report('Vehicles loaded')

def strands(g,n):
    data=np.array(plan['portions'][str(n)],np.float32)
    pts=data[:,2:].reshape(len(data),3,-1,3)@Y
    width=np.clip(data[:,1]/.119,0.,1.)
    width=width**2*(3.-2.*width)
    if not np.any(width>.0):return
    label='Hand-pulled noodles · %d'%n
    source=bpy.data.curves.new(label,'CURVE')
    source.dimensions='3D';source.resolution_u=3
    source.bevel_depth=.00164;source.bevel_resolution=4;source.use_fill_caps=True
    mat=bpy.data.materials.get('Broth · lifted wheat')
    if mat is None:
        mat=bpy.data.materials.new('Broth · lifted wheat')
        mat.use_nodes=True
        bs=mat.node_tree.nodes.get('Principled BSDF')
        for k,v in [('Base Color',(.79,.557,.274,1.)),('Roughness',.291),('Coat Weight',.52),('Subsurface Weight',.15),('Subsurface Scale',.0023)]:
            bs.inputs[k].default_value=v
    source.materials.append(mat)
    action=bpy.data.actions.new(label)
    action.id_root='CURVE'
    for j in range(3):
        path=source.splines.new('POLY')
        path.points.add(pts.shape[2]-1)
        for k,p in enumerate(path.points):
            key='splines[%d].points[%d]'%(j,k)
            p.co=(*pts[0,j,k],1.)
            p.radius=width[0]*(.43 if k==len(path.points)-1 else 1.)
            curves(action,RANGE,key+'.co',pts[:,j,k],'Pull')
            curves(action,RANGE,key+'.radius',width[:,None]*(.43 if k==len(path.points)-1 else 1.),'Swallow',True)
    animation=source.animation_data_create()
    animation.action=action
    animation.action_slot=action.slots[0]
    obj=bpy.data.objects.new(label,source)
    g.objects.link(obj)
    obj['resident']=n

def food(g):
    filename=LIBRARY/'Tableware.blend'
    names={'TinJar':'Dinner · tin','Porcelain':'Dinner · blue rim','NoodleSoup':'Dinner · noodles','Chopstick':'Dinner · bamboo'}
    masters={k:next((g for g in bpy.data.collections if g.name==name and g.library and Path(bpy.path.abspath(g.library.filepath)).resolve()==filename.resolve()),None) for k,name in names.items()}
    need=[key for key in names if not masters[key]]
    if need:
        with bpy.data.libraries.load(str(filename),link=True,relative=False) as (avail,imp):
            imp.collections=[names[key] for key in need]
        masters.update(dict(zip(need,imp.collections)))
    def put(asset,transform,motion=None):
        for orig in masters[asset].all_objects:
            obj=orig.copy()
            g.objects.link(obj)
            obj.name=asset+' · '+orig.name
            if motion is None:obj.matrix_world=transform
            else:track(obj,motion)
    chop=defaultdict(int)
    for entry in plan['objects']:
        if not entry['visible']:continue
        scope=entry['scope']
        if scope=='arcade' and entry['mat']=='supper':
            put(entry['asset'],trm(entry['tr']))
        elif scope.startswith('resident_'):
            n=int(scope[9:])
            if entry['mat']=='glaze':
                o=crockery(entry,g)
                person=plan['actors'][n]
                if 'utensil_bind' in person and 'noactors' not in ARGS:
                    # A prebaked world-space transform can drift when the take is
                    # edited. Keep exactly the same socket as the real-time rig.
                    rig=next(k for k in bpy.data.objects if k.type=='ARMATURE' and k.get('resident')==n)
                    bone=rig.data.bones['LeftHand']
                    o.parent=rig
                    o.parent_type='BONE'
                    o.parent_bone=bone.name
                    o.matrix_parent_inverse=Matrix.Translation((0,-bone.length,0))
                    o.matrix_basis=bone.matrix_local.inverted()@Matrix.Translation(coord(person['wrist_rest']))@trm(person['utensil_bind'])
                else:
                    track(o,ACTORS[:,n,125:137])
            elif entry['asset']=='Chopstick':
                x=125+chop[n]*12;chop[n]+=1
                if x>137:continue
                put('Chopstick',None,ACTORS[:,n,x:x+12])
                if x==125 and str(n) in plan.get('portions',{}):strands(g,n)
            elif entry['mat']=='enamel':
                o=fleet_mesh(entry['id'],'Held by %d'%n,g)
                track(o,ACTORS[:,n,125:137])
    for item in plan['instances']:
        if item['asset']!='Chopstick':continue
        for v in vector(item['data'],16):put('Chopstick',trm(v[:12]))
    report('Placed food and bone attachments')

def fixtures(g):
    for item in plan['lights']:
        if item['kind']!='OmniLight3D' or item['scope']!='arcade':continue
        x,y,z=item['tr'][3:12:4]
        if z<69 or y<0:continue
        r=item['range']
        power=item['energy']*(13.6 if r<6 else 39.1)
        if 113.33<z<113.62 and 10.4<x<11.08:power*=.233
        light('Tungsten · street',(x,y,z),item['tint'],power,.061 if r<6 else .143,kind='POINT',group=g)
    light('Plume · blue thermal glow',(1.41,58.2,12.24),'72bcff',7504.,3.61,kind='POINT',group=g)
    for p in [(-1.813,16.21,55.79),(1.57,16.03,56.84),(.07,15.97,52.33)]:
        light('Through the checkpoint',p,'ffac54',668.,.603,kind='POINT',group=g)
    light('Sodium · gallery',(.412,26.317,60.61),'ffc783',1277.,4.51,(0,18.,54.),group=g)
    light('Snow sky',(-41.,59.,78.),'cee0ff',1.77,2.,(3.,0.,105.),'SUN',g)
    light('Windows across the street',(3.438,4.756,106.48),'b7cdf9',117.,4.27,(8.,.05,111.),group=g)
    sky_fill=light('Sky between the roofs',(6.3,3.39,114.37),'d8e5ff',92.,3.71,(7.073,.78,111.9),group=g)
    sky_fill.visible_glossy=False
    light('Fresh embers',(11.12,1.144,112.),'ff7728',8.,.217,kind='POINT',group=g)
    light('Warm reflected light',(11.235,2.149,112.902),'ffcc8f',18.,.571,(11.78,1.427,112.3),group=g)
    light('Window return',(12.271,2.126,110.955),'ffdcb6',20.,.745,(11.76,1.514,112.277),group=g)
    light('Skylight · awning',(9.51,2.03,112.74),'becfff',27.,1.41,(11.73,1.323,112.3),group=g)
    light('Worklight',(1.46,2.611,106.42),'ffbc73',61.,.714,(.834,1.06,105.2),group=g)
    light('Service shop',(2.12,2.548,109.96),'ffbf8d',24.,.43,(1.5,.847,110.516),group=g)
    for index,(x,y,z) in enumerate([(10.243,2.05,112.587),(10.496,2.061,102.277),
            (10.882,1.947,93.847),(1.679,2.18,105.63),(1.957,1.978,96.485),(1.874,1.892,89.431)]):
        out=-1 if x>6 else 1
        fill=light('Shopfront light', (x,y,z),'ffb967' if index!=1 else 'ffddad',
                   [39.,48.,44.,86.,72.,52.][index],1.321,(x+out*3.4,.23,z-.683),group=g)
        fill.data.shape='RECTANGLE';fill.data.size_y=1.672
        fill.visible_transmission=False
        # Practical spill through the opening reflects softly across the street.
        fill.visible_glossy=index in (1,2,3)
    light('Lantern bounce · cook',(10.608,1.824,113.681),'ffbb73',12.,.794,(11.483,1.473,112.307),group=g)
    light('Lantern bounce · canvas',(10.417,2.076,113.481),'ffb262',9.2,.867,(10.47,2.766,113.12),group=g)
    light('Canvas edge · sky',(8.831,3.949,115.431),'bfd5fe',113.,2.31,(9.8,2.348,113.487),group=g)
    light('Sidelight · street',(-2.37,11.93,109.17),'cadfff',1450.,8.141,(8.22,.92,111.9),group=g)
    light('At the workbench',(1.2,1.34,105.1),'ff7e19',7.7,.028,kind='POINT',group=g)


def sky(s):
    nodes=s.world.node_tree.nodes
    wire=s.world.node_tree.links.new
    col=nodes.get('Background')
    col.inputs[1].default_value=.709
    v=nodes.new('ShaderNodeTexCoord');v.location=(-951,176)
    haze=nodes.new('ShaderNodeTexNoise');haze.location=(-735,301)
    haze.inputs['Scale'].default_value=7.91
    haze.inputs['Roughness'].default_value=.693
    haze.inputs['Detail'].default_value=6.87
    wire(v.outputs['Normal'],haze.inputs[0])
    ramp=nodes.new('ShaderNodeValToRGB');ramp.location=(-411,245)
    ramp.color_ramp.elements[0].position=.24
    ramp.color_ramp.elements[0].color=(.072,.126,.224,1.)
    ramp.color_ramp.elements[1].position=.732
    ramp.color_ramp.elements[1].color=(.471,.63,.889,1.)
    wire(haze.outputs[0],ramp.inputs[0])
    # The low sky band above the defences is darker than the overhead
    # snowfall. Apply in world space so that panning keeps it in place.
    z=nodes.new('ShaderNodeSeparateXYZ');z.location=(-739,-172)
    wire(v.outputs['Normal'],z.inputs[0])
    grad=nodes.new('ShaderNodeMapRange');grad.location=(-481,-152)
    grad.inputs[1].default_value=.18;grad.inputs[2].default_value=.641
    grad.inputs[3].default_value=.482;grad.inputs[4].default_value=1.134
    wire(z.outputs['Z'],grad.inputs[0])
    shade=nodes.new('ShaderNodeVectorMath');shade.operation='SCALE';shade.location=(-114,193)
    wire(ramp.outputs[0],shade.inputs[0]);wire(grad.outputs[0],shade.inputs['Scale'])
    wire(shade.outputs[0],col.inputs[0])

def volume(group,name,ctr,dim,density,plume=False):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    n=m.node_tree.nodes
    wire=m.node_tree.links.new
    n.remove(n.get('Principled BSDF'))
    v=n.new('ShaderNodeVolumeScatter')
    v.inputs['Color'].default_value=(.634,.773,1.,1.) if not plume else (.971,.911,.836,1.)
    v.inputs['Density'].default_value=density
    v.inputs['Anisotropy'].default_value=.19 if not plume else .166
    wire(v.outputs[0],n.get('Material Output').inputs['Volume'])
    if plume:
        def node(k,x,y):
            t=n.new('ShaderNode'+k);t.location=(x,y);return t
        ctrs=node('TexCoord',-1300,71)
        nc=node('TexNoise',-1034,468)
        nc.noise_dimensions='4D'
        nc.inputs['Scale'].default_value=3.2;nc.inputs['Detail'].default_value=5.48
        nc.inputs['Distortion'].default_value=.673
        nc.inputs['W'].default_value=.03;nc.inputs['W'].keyframe_insert('default_value',frame=1)
        nc.inputs['W'].default_value=1.55;nc.inputs['W'].keyframe_insert('default_value',frame=FRAMES)
        wire(ctrs.outputs['Generated'],nc.inputs[0])
        dist=node('VectorMath',-941,69);dist.operation='DISTANCE'
        wire(ctrs.outputs['Generated'],dist.inputs[0]);dist.inputs[1].default_value=(.5,.5,.45)
        ring=node('MapRange',-621,36);ring.inputs[1].default_value=.054;ring.inputs[2].default_value=.483
        ring.inputs[3].default_value=1.;ring.inputs[4].default_value=0.;wire(dist.outputs[1],ring.inputs[0])
        fade=node('MapRange',-658,581);fade.inputs[1].default_value=.374;fade.inputs[2].default_value=.658
        fade.inputs[4].default_value=density;wire(nc.outputs[0],fade.inputs[0])
        a=node('Math',-309,171);a.operation='MULTIPLY'
        wire(ring.outputs[0],a.inputs[0]);wire(fade.outputs[0],a.inputs[1]);wire(a.outputs[0],v.inputs['Density'])
    p=Parts(group)
    p.box(name,ctr,dim,'Shadow')
    o=p.finish()[0];o.data.materials[0]=m;o.display_type='WIRE'

def snow(group):
    fp=open(RUNTIME/'shelter.syd','rb')
    w,h,x,z,sx,sz=struct.unpack('<IIffff',fp.read(24))
    roof=np.fromfile(fp,'<f2').reshape(h,w)
    rng=np.random.default_rng(352985)
    material=mat('Fresh falling snow','e4edf5',None,.636,.0,.24)
    for j in range(3):
        vertices=[];sizes=[]
        for i in range([3170,13170,19347][j]):
            d=rng.uniform([1.2,8.3,22.6][j],[8.3,22.6,65.][j])
            px=8.45+rng.uniform(-1.,1.)*d
            pz=116.971-d
            py=rng.uniform(.1,1.722+d*.772)
            if x<px<x+sx and z<pz<z+sz and py<roof[int((pz-z)*h/sz),int((px-x)*w/sx)]+.27:continue
            if abs(px-7.051)<.781 and 107.05<pz<112.1 and py<2.13:continue
            if abs(px-3.4)<1.62 and 82.9<pz<89.1 and py<3.22:continue
            r=rng.triangular(.00084,.00184,.00411)*(1.+.41*j)
            vertices.append(coord((px,py,pz)))
            sizes.append(r)
        from flurry import drift
        drift(group,'Drifting snow %d'%j,vertices,sizes,material,rng)


def main():
    s=new_scene()
    s.frame_end=FRAMES
    s.frame_start=1
    s.cycles.transparent_max_bounces=6
    s.cycles.volume_bounces=1
    s.cycles.max_bounces=9
    s.cycles.diffuse_bounces=5
    s.cycles.glossy_bounces=4
    s.cycles.transmission_bounces=9
    s.cycles.transparent_max_bounces=14
    s.cycles.sample_clamp_direct=14.
    s.cycles.use_denoising=True
    s.cycles.use_adaptive_sampling=True
    s.cycles.adaptive_threshold=.035
    if hasattr(s.cycles,'texture_limit_render'):s.cycles.texture_limit_render='2048'
    sky(s)
    buildings=coll('01 · Outer market and viaduct')
    for f,n in [('District','Municipal fabric'),('Market_Housing','Market · housing'),('Viaduct','01 · Rampart and viaduct'),
        ('Market_Canvas','Market · wet canvas and utility runs'),('Snowbanks','South market · snowbanks')]:
        if f=='Market_Housing' and any(e['asset'].startswith('Block_Terrace') for e in plan['architecture']):continue
        use_lib(buildings,f,n)
        report('Linked '+n)
    if plan.get('architecture'):
        from setdress import lots
        lots(coll('05 · Inner and outer wards'),plan)
    cast=coll('02 · Residents and traffic')
    if 'noactors' not in ARGS:use_lib(cast,'Residents','Residents')
    mechanical(cast)
    counter=coll('03 · Counter')
    food(counter)
    use_lib(counter,'Foundry','Hot soup · hand built')
    stage=coll('04 · Weather and practicals')
    fixtures(stage)
    if 'nofog' not in ARGS:volume(stage,'Winter veil',(0.,31.,64.),(191.,81.,151.),.00491)
    volume(stage,'Steam · pot',(11.049,1.722,112.),(.643,1.053,.608),6.93,True)
    for j in range(2):
        volume(stage,'Steam · noodles',(10.91,1.222,111.16-.814*j),(.341,.381,.236),1.68,True)
    volume(stage,'Steam · night shift',(10.897,1.227,113.226),(.308,.361,.283),1.878,True)
    volume(stage,'Thermal plume',(1.46,57.,12.),(12.,47.,14.82),.335,True)
    snow(stage)
    if plan.get('parcels'):
        import cityshoot
        cityshoot.rig(stage,plan,volume)
    startcam=plan['camera']
    x,y,z=startcam['start'];theta=startcam['yaw'];pitch=startcam['pitch']
    master=camera('01 · South gate',(x,y+1.61,z),(x-64.*sin(theta),y+1.61+64.*math.tan(pitch),z-64.*cos(theta)),startcam['fov'],5.86,5.6)
    stall=camera('02 · Last order',(9.29,1.621,114.05),(11.503,1.569,112.29),43.,2.79,4.85)
    ground=camera('03 · Thaw',(8.347,.694,115.01),(6.731,.395,110.879),38.,4.43,5.1)
    cook=camera('04 · Steam',(10.055,1.51,113.28),(11.621,1.4,112.318),27.,1.891,4.8)
    camera('05 · Cookware',(10.141,1.639,112.993),(11.067,1.195,112.074),30.1,1.277,6.39)
    camera('06 · Ladle',(10.158,1.494,112.895),(11.591,1.32,112.093),32.2,1.466,4.38)
    camera('07 · Dinner rush',(10.042,1.603,113.156),(11.266,1.377,112.06),36.6,1.492,3.45)
    camera('08 · Outer wall',(8.761,1.579,116.321),(1.267,10.941,57.81),57.85,7.36,8.84)
    s.camera=stall if 'counter' in ARGS else master
    s.frame_set(1)
    s.render.filepath='//previews/SouthGate.png'
    s.render.resolution_x=1920;s.render.resolution_y=1080;s.cycles.samples=48
    s.render.image_settings.color_depth='16'
    s['source']='Suiyuan · original architectural scene, metre scale'
    s['sequence']='30 fps · frame 1 to 121'
    report('Linking complete')
    save(STUDIO/'Suiyuan.blend')
    if 'render' in ARGS:
        # Reopen to resolve the newly relative paths against the new project,
        # including linked libraries with relative image paths of their own.
        bpy.ops.wm.open_mainfile(filepath=str(STUDIO/'Suiyuan.blend'),load_ui=False)
        s=bpy.context.scene
        if hasattr(s.cycles,'texture_limit_render'):s.cycles.texture_limit_render='1024'
        preview('Street-study',896,5)
    report('Done')
if __name__=='__main__':main()
