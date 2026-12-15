"""Native Blender rigs for Suiyuan residents.
Axis conversion is a basis change, not an offset on the armature object.
Bone roll is retained when the animation channels change coordinate systems.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from source_geometry import *
from geo import coat
from felt import winterhat,fibres
from mathutils import Quaternion
from collections import defaultdict

MOTION=ROOT/'game/motion'
TEX=ROOT/'game/textures'
info=json.loads((MOTION/'clips.json').read_text(encoding='utf8'))
joints=info['rig']
skins=['middleage_male','young_female','old_male','middleage_female','middleage_female','young_male',
       'middleage_male','young_female','young_male','old_female','middleage_male','young_female']
hair=['short04','braid01','short01','bob02','ponytail01','short02','short01','bob02','short01','short04','short04','ponytail01']
eye_x=[.0281,.0268,.0268,.0277,.0283,.0276,.0278,.0273,.0272,.0282,.0289,.0268]

def skeleton(collection):
    data=bpy.data.armatures.new('SY 24 · centimetre landmarks')
    data.display_type='OCTAHEDRAL'
    root=link('Motion master',data,collection)
    root.show_in_front=True
    bpy.context.view_layer.objects.active=root
    root.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bones=[]
    for i,j in enumerate(joints):
        e=data.edit_bones.new(j['name'])
        e.head=coord(j['at'])
        p=j['parent']
        children=[n for n,k in enumerate(joints) if k['parent']==i]
        if p>=0:e.parent=bones[p]
        if i==4:e.tail=e.head+V((0.,0.,.197))
        elif i==5:e.tail=e.head+V((0.,-.05,-.048))
        elif children:e.tail=coord(joints[children[0]]['at'])
        else:e.tail=e.head+(e.head-e.parent.head).normalized()*(.098 if i in (9,18) else .054)
        e.use_connect=p>=0 and (e.parent.tail-e.head).length<.0001
        e.use_deform=True
        bones.append(e)
    bpy.ops.object.mode_set(mode='OBJECT')
    for b in root.pose.bones:b.rotation_mode='QUATERNION'
    return root

def curves(action,frame,path,values,group):
    for i,series in enumerate(values.T):
        fc=action.fcurves.new(path,index=i,action_group=group)
        fc.keyframe_points.add(len(frame))
        fc.keyframe_points.foreach_set('co',np.c_[frame,series].astype(np.float32).ravel())
        for k in fc.keyframe_points:k.interpolation='LINEAR'
        fc.update()

def library(rig):
    actions={}
    mats=np.array([np.array(rig.data.bones[j['name']].matrix_local)[:3,:3] for j in joints])
    for key,meta in info['clips'].items():
        action=bpy.data.actions.new('SY · '+key)
        action.use_fake_user=True
        action['clip']=key
        action['source']=meta.get('source','Suiyuan')
        action['duration_seconds']=meta['length']
        raw=np.fromfile(MOTION/(key+'.pose'),'<f4').reshape(meta['frames'],-1)
        frame=np.linspace(1,1+meta['length']*30.,len(raw))
        # In the simulator the bind rotations are identity. Blender's rest
        # axes follow each actual limb, so delta := inverse(B) @ Q @ B.
        delta=((raw[:,:3]-joints[0]['at'])@Y)@mats[0]
        curves(action,frame,'pose.bones["Hips"].location',delta,'Hips')
        for i,j in enumerate(joints):
            c=raw[:,3+4*i:7+4*i]
            q=np.c_[c[:,3],c[:,:3]@Y@mats[i]]
            q/=np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1.e-9)
            signs=np.cumprod(np.where(np.sum(q[:-1]*q[1:],axis=1)<0.,-1.,1.))
            q[1:]*=signs[:,None]
            curves(action,frame,'pose.bones["'+j['name']+'"].rotation_quaternion',q,j['name'])
        actions[key]=action
    print('Armature',len(joints),'bones with',len(actions),'editable actions',flush=True)
    return actions

def tex(m,path,x=-670,y=215,uv='UVMap'):
    n=m.node_tree.nodes
    t=n.new('ShaderNodeTexImage')
    t.location=(x,y)
    t.image=bpy.data.images.load(str(path),check_existing=True)
    t.extension='EXTEND'
    u=n.new('ShaderNodeUVMap')
    u.uv_map=uv
    u.location=(x-206,y)
    m.node_tree.links.new(u.outputs['UV'],t.inputs[0])
    return t

def photo(key,image,color=(1.,1.,1.),rough=.65,alpha=False,skin=False):
    if bpy.data.materials.get(key):return bpy.data.materials[key]
    m=mat(key,'a58266',None,rough)
    p=m.node_tree.nodes.get('Principled BSDF')
    t=tex(m,TEX/'people'/image)
    mod=m.node_tree.nodes.new('ShaderNodeMixRGB')
    mod.location=(-210,125)
    mod.blend_type='MULTIPLY'
    mod.inputs[0].default_value=1.
    mod.inputs[2].default_value=(*color,1.)
    wire=m.node_tree.links.new
    wire(t.outputs[0],mod.inputs[1])
    wire(mod.outputs[0],p.inputs['Base Color'])
    if alpha:
        # Keep pigment finite where a texture has very little opacity.
        t.image.alpha_mode='CHANNEL_PACKED'
        cap=m.node_tree.nodes.new('ShaderNodeVectorMath')
        cap.operation='MINIMUM'
        cap.inputs[1].default_value=(.039,.029,.021)
        cap.location=(3,366)
        wire(mod.outputs[0],cap.inputs[0])
        wire(cap.outputs[0],p.inputs['Base Color'])
        cut=m.node_tree.nodes.new('ShaderNodeMapRange')
        cut.inputs[1].default_value=.13;cut.inputs[2].default_value=.57
        cut.location=(-271,-77)
        wire(t.outputs[1],cut.inputs[0])
        wire(cut.outputs[0],p.inputs['Alpha'])
    if skin:
        p.inputs['Subsurface Weight'].default_value=.091
        p.inputs['Subsurface Scale'].default_value=.0028
        p.inputs['Specular IOR Level'].default_value=.263
    return m

import morphs
from performance import ACTORS,FRAMES,RANGE,STRIDE,track,curves as animate
from functools import lru_cache
import math

def detail(m,scale,amount,distance):
    nodes=m.node_tree.nodes;wire=m.node_tree.links.new
    pr=nodes['Principled BSDF']
    coords=nodes.new('ShaderNodeTexCoord');coords.location=(-1100,-430)
    grain=nodes.new('ShaderNodeTexNoise');grain.location=(-782,-391)
    grain.inputs['Scale'].default_value=scale
    grain.inputs['Detail'].default_value=3.7
    grain.inputs['Roughness'].default_value=.687
    wire(coords.outputs['Object'],grain.inputs['Vector'])
    n=nodes.new('ShaderNodeBump');n.location=(-268,-482)
    n.inputs['Strength'].default_value=amount;n.inputs['Distance'].default_value=distance
    wire(grain.outputs[0],n.inputs['Height']);wire(n.outputs['Normal'],pr.inputs['Normal'])
    return m

def cornea():
    if bpy.data.materials.get('Cornea'):return bpy.data.materials['Cornea']
    m=mat('Cornea','af9581',None,.17)
    nodes=m.node_tree.nodes;wire=m.node_tree.links.new
    p=nodes.get('Principled BSDF')
    p.inputs['Coat Weight'].default_value=.29
    p.inputs['Coat Roughness'].default_value=.123
    uv=nodes.new('ShaderNodeUVMap');uv.uv_map='UVMap';uv.location=(-816,155)
    norm=nodes.new('ShaderNodeVectorMath');norm.operation='LENGTH';norm.location=(-622,155)
    wire(uv.outputs[0],norm.inputs[0])
    iris=nodes.new('ShaderNodeValToRGB');iris.location=(-412,195)
    iris.color_ramp.elements.remove(iris.color_ramp.elements[1])
    for i,(pnt,v) in enumerate([(.0,'120a0a'),(.168,'120d0b'),(.181,'523825'),(.323,'603e28'),(.46,'321c12'),(.50,'221710'),(.548,'b0a291'),(.79,'c6bbab'),(.99,'9d7469')]):
        e=iris.color_ramp.elements.new(pnt) if i else iris.color_ramp.elements[0]
        e.color=(*lin(v),1.)
    wire(norm.outputs[1],iris.inputs[0]);wire(iris.outputs[0],p.inputs['Base Color'])
    return m

def variation(role,style):
    skin=photo('Complexion · '+skins[role],skins[role]+'.jpg',(.508,.462,.429),.588,skin=True)
    if not skin.get('pores'):
        detail(skin,1173.,.303,.000143)
        n=skin.node_tree.nodes;wire=skin.node_tree.links.new
        colour=n.new('ShaderNodeVertexColor');colour.layer_name='Tint';colour.location=(-530,531)
        mix=n.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1.
        mix.location=(-35,342)
        port=n['Principled BSDF'].inputs[0]
        wire(port.links[0].from_socket,mix.inputs[1]);wire(colour.outputs[0],mix.inputs[2])
        # Use the neutral asset's coordinates for capillaries and weathering.
        # World-space noise would swim over animated cheeks and hands.
        pigment=n.new('ShaderNodeTexNoise');pigment.location=(-574,995)
        pigment.inputs['Scale'].default_value=71.
        pigment.inputs['Detail'].default_value=5.4
        pigment.inputs['Roughness'].default_value=.638
        coord_node=n.new('ShaderNodeTexCoord');coord_node.location=(-839,906)
        wire(coord_node.outputs['Generated'],pigment.inputs[0])
        tone=n.new('ShaderNodeValToRGB');tone.location=(-279,1028)
        for point,position,color in zip(tone.color_ramp.elements,(.335,.667),((.653,.508,.471,1.),(1.119,1.087,1.042,1.))):
            point.position=position;point.color=color
        wire(pigment.outputs['Fac'],tone.inputs[0])
        temper=n.new('ShaderNodeMixRGB');temper.blend_type='MULTIPLY';temper.location=(213,507)
        temper.inputs[0].default_value=.591
        wire(mix.outputs[0],temper.inputs[1]);wire(tone.outputs[0],temper.inputs[2])
        wire(temper.outputs[0],port)
        oil=n.new('ShaderNodeMapRange');oil.location=(-34,796)
        for i,w in enumerate([.341,.638,.432,.667]):oil.inputs[i+1].default_value=w
        wire(pigment.outputs['Fac'],oil.inputs[0])
        wire(oil.outputs[0],n['Principled BSDF'].inputs['Roughness'])
        skin['pores']=True
    mat_hair=photo('Hair · '+hair[role],hair[role]+'.webp',(.086,.08,.072),.585,alpha=True)
    mat_hair.node_tree.nodes['Principled BSDF'].inputs['Sheen Weight'].default_value=.076
    mat_hair.node_tree.nodes['Principled BSDF'].inputs['Specular IOR Level'].default_value=.22
    eye=cornea()
    hands=skin if style in (4,6,7) else mat('Mended gloves','513e32','brown_leather',.56)
    wool=winterhat('Beanie · worn','393738')
    return [skin,eye,photo('Lash','detail.png',(.07,.07,.07),.683,alpha=True),skin,mat_hair,
            wool,winterhat('Wool band','272c32'),winterhat('Fleece flap','393a3e'),winterhat('Felt shell','2d3034'),
            skin,hands,hands,mat('Brow · tapered','37251d',None,.596),
            mat('Enamel · incisors','ac9473',None,.436),mat('Enamel · lower','9d876a',None,.445),mat('Tongue','6f3127',None,.396)]

def bind(o,rig,a,idx,shared=False):
    o.parent=rig
    groups=[o.vertex_groups.new(name=b['name']) for b in joints]
    if not shared:
        if not len(idx):raise ValueError('empty index')
        bones=a[10][idx]
        weights=a[11][idx]
        bucket=defaultdict(list)
        for i in range(4):
            packed=bones[:,i]*256+np.rint(weights[:,i]*255).astype(int)
            for code in np.unique(packed):
                if code%256:
                    groups[int(code//256)].add(np.flatnonzero(packed==code).tolist(),float(code%256)/255,'REPLACE')
    deform=o.modifiers.new('SY24 · wet coat and face','ARMATURE')
    deform.object=rig
    deform.use_deform_preserve_volume=False
    return o

@lru_cache(None)
def shapes(role):
    v,no,uv,tags,tri=morphs.neutral(role)
    weights,delta=morphs.forms(role,v,tags,tri)
    return v,no,uv,tags,tri,delta

def head(g,person,rig,entry,near):
    role=person['role'];ident=person['id']
    pos,no,uv,tags,tri,delta=shapes(role)
    a=arrays(entry['id'])
    assert len(pos)==len(a[0]),'Re-run live scene capture after rebuilding people'
    reg=(tags[:,0]*16.).round().astype(np.int32)
    pts=pos.copy()
    if person['style'] in (6,7):
        hands=(reg==10)|(reg==11)
        pts[hands]=a[0][hands]
    tex=uv.copy();tex[:,1]=1.-tex[:,1]
    eye=reg==1
    tex[eye,0]=(pts[eye,0]-np.sign(pts[eye,0])*eye_x[role])/.0114
    tex[eye,1]=(pts[eye,1]-(1.592 if role in morphs.FEMALE else 1.61)+.00037)/.0114
    for name,amount in zip(morphs.NAMES[14:],person['identity']):
        pts+=delta[name]*amount
    if not near:
        tri=tri[~np.isin(reg[tri[:,0]],[2,12,13,14,15])]
    keep,remap=np.unique(tri.ravel(),return_inverse=True)
    base=pts[keep]@Y
    name='Face %02d · %s'%(ident,person['activity'])
    local=pos-np.array([0,1.592,.116] if role in morphs.FEMALE else [0,1.61,.122])
    x,y,z=local.T
    temple=morphs.smooth(.041,.069,np.abs(x))
    line=.062-.036*temple-.01*morphs.smooth(-.001,-.064,z)
    line+=.0032*np.sin(x*229+role)+.0012*np.cos(x*923.)
    hairline=morphs.smooth(line-.009,line+.002,y)*morphs.smooth(.036,.0,z)
    if role not in (4,5,6,7,11):hairline*=.42
    shade=np.ones((len(pos),4),np.float32)
    shade[:,:3]*=(.57+.43*tags[:,3:4])
    shade[:,:3]*=(1.-.954*hairline[:,None])
    cheek=np.exp(-((np.abs(x)-.043)/.018)**2-((y+.036)/.026)**2)*morphs.smooth(-.015,.019,z)
    shade[:,:3]*=1.+cheek[:,None]*[.082,-.243,-.205]
    # Tuck a separate brow into the plane of the socket. Do this in bind
    # space so that the skin follows the asymmetric brow and lid controls.
    u=np.abs(x);age=person['age'];skin=(reg==0)*morphs.smooth(-.018,.005,z)
    brow=.0137+.0046*np.sin(88.*(u-.015)+.15*person['identity'][2])+.0011*np.sign(x)*person['identity'][8]
    mask=np.exp(-((y-brow)/.0034)**2)*morphs.smooth(.008,.017,u)*morphs.smooth(.05,.032,u)*skin
    shadow=np.exp(-((u-eye_x[role])/.016)**2-((y+.004)/.009)**2)*skin
    smile=np.exp(-((u-.020+y*.083)/.0025)**2-((y+.049)/.021)**2)*skin
    lips=np.exp(-((y+.053-.00067*np.sin(351*x))/.0047)**2)*morphs.smooth(.023,.009,u)*skin
    shade[:,:3]*=1.-mask[:,None]*[.88,.91,.926]
    shade[:,:3]*=1.-shadow[:,None]*[.329,.39,.34]
    shade[:,:3]*=1.-(.192+.36*age)*smile[:,None]
    crease=skin*np.exp(-((u-eye_x[role])/.021)**2-((y+.012+.073*(u-.023))/.0025)**2)
    shade[:,:3]*=1.-(.146+.28*age)*crease[:,None]
    wear=skin*morphs.smooth(.019,.032,y)*morphs.smooth(.061,.04,y)*morphs.smooth(.054,.034,u)
    furrows=np.maximum(.0,np.cos(976.*y+1.67*np.sin(53*x)+.47*np.sin(159*x)))**4
    shade[:,:3]*=1.-.238*age*(wear*furrows)[:,None]
    shade[:,:3]*=1.-lips[:,None]*[.037,.39,.26]
    shade[:,:3]*=1.-.148*age
    if role not in morphs.FEMALE:
        beard=skin*morphs.smooth(-.031,-.084,y)*morphs.smooth(.019,.047,u+np.abs(y+.046))
        shade[:,:3]*=1.-beard[:,None]*[.369,.27,.201]
    else:
        hair_root=skin*morphs.smooth(.031,.064,y+.38*u-.019)*morphs.smooth(.033,.014,z)
        shade[:,:3]*=1.-.738*hair_root[:,None]
    geo=meshdata(name,base,remap.reshape(-1,3),tex[keep],shade[keep],None,reg[tri[:,0]])
    geo.polygons.foreach_set('use_smooth',np.ones(len(tri),bool))
    for m in variation(role,person['style']):geo.materials.append(m)
    node=link(name,geo,g)
    bind(node,rig,a,keep)
    for j,w in enumerate(person['identity']):node[morphs.NAMES[14+j]]=float(w)
    dining=person['activity'] in ('dine','eat','supper','savour')
    if near or dining:
        node.shape_key_add(name='Rest',from_mix=False)
        action=None
        for i,k in enumerate(morphs.NAMES[:14]):
            key=node.shape_key_add(name=k,from_mix=False)
            key.data.foreach_set('co',np.ascontiguousarray(base+delta[k][keep]@Y,dtype=np.float32).ravel())
            values=ACTORS[:,ident,111+i]
            if np.max(values)<.0001 and i<2:
                # Extras outside eye-tracking range still blink in the film.
                t=RANGE-1.-int((.36+person['phase']*.83)%3.84*30.)-i*.33
                values=np.exp(-((t-.82)/2.13)**2)
            key.value=float(values[0])
            if np.ptp(values)>.0002:
                if action is None:
                    action=bpy.data.actions.new('Performance · '+name)
                    action.id_root='KEY'
                animate(action,RANGE,'key_blocks["'+k+'"].value',values[:,None],'Expression',True)
        if dining:
            # Replay the exact hinge aperture captured with the bamboo.
            with (TEX/'people'/('pinch%02d.bin'%role)).open('rb') as file:
                off,count=struct.unpack('<II',file.read(8))
                assert off+count==len(pts)
                shift=np.zeros_like(pts)
                shift[off:]=np.fromfile(file,'<f4',count*3).reshape(-1,3)-a[0][off:]
            key=node.shape_key_add(name='PinchOpen',from_mix=False)
            key.data.foreach_set('co',np.ascontiguousarray(base+shift[keep]@Y,dtype=np.float32).ravel())
            values=np.array(plan['portions'][str(ident)],dtype=np.float32)[:,0]
            key.value=float(values[0])
            if action is None:
                action=bpy.data.actions.new('Performance · '+name)
                action.id_root='KEY'
            animate(action,RANGE,'key_blocks["PinchOpen"].value',values[:,None],'Fingers',True)
        if action and action.slots:
            animation=node.data.shape_keys.animation_data_create()
            animation.action=action
            animation.action_slot=action.slots[0]
    return node

coats={}
def dress(g,person,rig,entry):
    a=arrays(entry['id']);key=entry['id']
    name='Quilt %02d · %02d'%(person['style'],person['id'])
    copy=key in coats
    if not copy:
        pts,no,uv,back,tags,tri=[a[i].copy() for i in (0,1,4,5,3,12)]
        uv[:,1]=1.-uv[:,1];back[:,1]=1.-back[:,1]
        part=np.rint(tags[:,1]*8.).astype(int)
        scarf=part==6
        uv[scarf,:]*=[3.,1.1]
        tags[:,1]=morphs.smooth(.72,.86,pts[:,1])
        tags[:,2]=np.maximum(morphs.smooth(.28,.775,no[:,1]),morphs.smooth(.177,.06,pts[:,1]))
        geo=meshdata(name,pts@Y,tri[:,::-1],uv,tags,no@Y,scarf[tri[:,0]].astype(np.int32),back)
        geo.uv_layers[1].name='Reverse'
        geo.materials.append(wardrobe())
        geo.materials.append(winterhat('Fisher scarf','444241',True))
        coats[key]=geo
    model=link(name,coats[key],g)
    dye=np.array(person['dye'])
    model.color=(*(np.ones(3) if person['style']==4 else np.clip((.292+1.636*dye)**2.2,.139,1.831)),1.)
    bind(model,rig,a,np.arange(len(a[0])),copy)
    return model

def pose(actor,rig,mats,actions):
    index=actor['id'];job=actor['activity']
    recorded=ACTORS[:,index,:]
    x,y,z=actor['tr'][3:12:4]
    rig.matrix_world=trm(actor['tr'])
    if np.ptp(recorded[:,12:111],axis=0).max()<.00002:
        k=rig.animation_data_create().nla_tracks.new()
        strip=k.strips.new(job,1-int(actor['playhead']*30),actions[job])
        strip.repeat=math.ceil((FRAMES/30+actor['playhead'])/info['clips'][job]['length'])+1.
        return
    action=bpy.data.actions.new('Take 01 · %02d · %s'%(index,job))
    track(rig,recorded[:,:12],action)
    delta=(recorded[:,12:15]-joints[0]['at'])@Y@mats[0]
    rig.pose.bones[0].location=delta[0]
    animate(action,RANGE,'pose.bones["Hips"].location',delta,'Hips')
    for i,j in enumerate(joints):
        inp=recorded[:,15+4*i:19+4*i]
        q=np.c_[inp[:,3],inp[:,:3]@Y@mats[i]]
        q/=np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1.e-8)
        q[1:]*=np.cumprod(np.where(np.sum(q[:-1]*q[1:],axis=1)<0.,-1.,1.))[:,None]
        # Blender lists bones in depth-first order. Map constant channels by
        # name too, otherwise a thigh can supply the clavicle's rest delta.
        rig.pose.bones[j["name"]].rotation_quaternion=q[0]
        animate(action,RANGE,'pose.bones["'+j['name']+'"].rotation_quaternion',q,j['name'])
    rig.animation_data_create().action=action

def main():
    s=new_scene()
    s.frame_start=1;s.frame_end=FRAMES
    g=coll('Residents')
    sections=[coll(x,g) for x in ('Noodle stand','Outer market','Passenger service','Other districts')]
    master=skeleton(sections[0])
    library_data=master.data
    actions=library(master)
    mats=np.array([np.array(master.data.bones[j['name']].matrix_local)[:3,:3] for j in joints])
    from setdress import uniform
    wardrobe_by_actor=defaultdict(list)
    for obj in plan.get('dressing',[]):wardrobe_by_actor[obj['id']].append(obj)
    members=defaultdict(dict)
    for o in plan['objects']:members[o['scope']][o['mat']]=o
    counter=0
    for guy in plan['actors']:
        i=guy['id']
        if 'focus' in ARGS and i not in [3,4,5]:continue
        x,y,z=guy['tr'][3:12:4]
        near=(abs(x-7.)<18. and 89.<z<118. and -1.<y<6.) or (i>=177 or (x*x+z*z>151**2 and i%3==1))
        cat=0 if i in [3,4,5] else (2 if guy['activity'] in ('drive','steer') else (1 if -6.<x<20. and z>58. else 3))
        group=sections[cat]
        if counter==0:
            rig=master
            if group!=sections[0]:
                sections[0].objects.unlink(master)
                group.objects.link(master)
        else:
            rig=master.copy()
            rig.animation_data_clear()
            group.objects.link(rig)
            if not rig.pose:bpy.context.view_layer.update()
        rig.name='Resident %02d · %s'%(i,guy['activity'])
        rig['resident']=i
        rig['head_type']=guy['role']
        rig['age_blend']=guy['age']
        layer=members['resident_'+str(i)]
        coat_obj=dress(group,guy,rig,layer['market_cloth'])
        head_obj=head(group,guy,rig,layer['faces'],near)
        if not guy['visible']:
            rig.hide_render=coat_obj.hide_render=head_obj.hide_render=True
        pose(guy,rig,mats,actions)
        for item in wardrobe_by_actor[i]:
            badge=uniform(group,rig,item,joints)
            badge.hide_render=not guy['visible']
        counter+=1
        if i%12==5:print('Seated or walking',counter,flush=True)
    s.frame_set(1)
    camera('Dawn stall · faces',(10.037,1.674,113.416),(11.58,1.468,112.17),17.,2.,6.6)
    light('Lamplight',(10.98,2.338,112.937),'ffd1a5',39.,.48,(11.62,1.465,112.21))
    light('Sky rim',(12.502,2.036,111.922),'95c8ff',32.,.66,(11.73,1.478,112.28))
    light('Diffuse sky',(6.,23.,113.),'c2cde4',1.37,.21,(12.,0.,110.),'SUN')
    print('Residents',counter,'individual heads, shared coats',len(coats),'animation length',FRAMES,flush=True)
    save(LIBRARY/('CastStudy.blend' if 'focus' in ARGS else 'Residents.blend'))
    if 'render' in ARGS:preview('Actors',1280,32)



def wardrobe():
    key='Quilt · front and back'
    if bpy.data.materials.get(key):return bpy.data.materials[key]
    m=mat(key,'5b5147',None,.746)
    n=m.node_tree.nodes
    wire=m.node_tree.links.new
    p=n.get('Principled BSDF')
    p.inputs['Sheen Weight'].default_value=.074
    p.inputs['Sheen Roughness'].default_value=.783
    f=tex(m,TEX/'wardrobe.png',-1051,113)
    b=tex(m,TEX/'wardrobe.png',-1051,-222,'Reverse')
    mask=n.new('ShaderNodeVertexColor')
    mask.layer_name='Tint'
    mask.location=(-1025,552)
    sep=n.new('ShaderNodeSeparateXYZ')
    sep.location=(-789,566)
    wire(mask.outputs['Color'],sep.inputs[0])
    sides=n.new('ShaderNodeMixRGB')
    sides.location=(-596,211)
    wire(sep.outputs[0],sides.inputs[0])
    wire(b.outputs[0],sides.inputs[1])
    wire(f.outputs[0],sides.inputs[2])
    dye=n.new('ShaderNodeObjectInfo')
    dye.location=(-535,-77)
    mul=n.new('ShaderNodeMixRGB')
    mul.blend_type='MULTIPLY'
    mul.location=(-172,101)
    wire(sep.outputs[1],mul.inputs[0])
    wire(sides.outputs[0],mul.inputs[1])
    wire(dye.outputs['Color'],mul.inputs[2])
    wire(mul.outputs[0],p.inputs[0])
    return fibres(m,jacket=True)

if __name__=='__main__':main()
