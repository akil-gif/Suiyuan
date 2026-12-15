"""Small Blender 4.5 studio toolkit. All dimensions in metres.
Artist files use +Z up. Conversion to/from the simulation occurs at the edges.
Run with the official portable Blender on Windows or stock Blender 4.5 LTS.
"""
from pathlib import Path
import sys, json, math, random, struct, os
import bpy
import numpy as np
from mathutils import Vector, Matrix, Euler

ROOT = Path(__file__).resolve().parents[2]
STUDIO = ROOT/'studio'
SOURCE = STUDIO/'source'
LIBRARY = STUDIO/'library'
RUNTIME = ROOT/'game'/'models'
PREVIEW = STUDIO/'previews'
for folder in (SOURCE,LIBRARY,RUNTIME,PREVIEW):
    folder.mkdir(exist_ok=True, parents=True)
C = Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
Y = np.array(((1.,0.,0.),(0.,0.,1.),(0.,-1.,0.)),np.float32)
ARGS = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
TAU=math.tau
V=Vector
ZERO=V((0,0,0))
EAST=V((1,0,0))
UP=V((0,1,0))
SOUTH=V((0,0,1))

def new_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    s=bpy.context.scene
    s.unit_settings.system='METRIC'
    s.unit_settings.scale_length=1
    s.render.engine='CYCLES'
    s.cycles.device='CPU'
    s.cycles.samples=16
    s.cycles.use_denoising=True
    s.cycles.max_bounces=4
    s.cycles.diffuse_bounces=2
    s.cycles.glossy_bounces=2
    s.cycles.transmission_bounces=3
    s.cycles.sample_clamp_indirect=3.0
    s.cycles.use_light_tree=True
    s.render.resolution_x=1440
    s.render.resolution_y=810
    s.render.resolution_percentage=100
    s.render.fps=30
    s.render.image_settings.file_format='PNG'
    s.render.image_settings.color_mode='RGB'
    s.render.image_settings.color_depth='8'
    s.render.film_transparent=False
    s.render.use_simplify=True
    s.render.simplify_subdivision=1
    s.render.simplify_subdivision_render=2
    s.view_settings.view_transform='AgX'
    s.view_settings.look='AgX - Medium High Contrast'
    w=bpy.data.worlds.new("Winter light")
    w.use_nodes=True
    w.node_tree.nodes.get('Background').inputs[0].default_value=(.235,.34,.49,1.)
    w.node_tree.nodes.get('Background').inputs[1].default_value=.49
    s.world=w
    for a in bpy.context.screen.areas if bpy.context.screen else ():
        if a.type=='VIEW_3D':
            a.spaces.active.clip_end=1600
            a.spaces.active.clip_start=.024
            a.spaces.active.shading.color_type='MATERIAL'
            a.spaces.active.shading.show_cavity=True
    return s

def rgb(code):
    if not isinstance(code,str):return tuple(code)[:3]
    b=bytes.fromhex(code.lstrip('#'))
    return tuple(i/255. for i in b[:3])

def lin(code):return tuple(pow(float(c),2.2) for c in rgb(code))

def trm(values):
    return C @ Matrix((values[:4],values[4:8],values[8:12],(0.,0.,0.,1.))) @ C.transposed()

def coord(p):return V((p[0],-p[2],p[1]))

def coll(name,parent=None):
    k=bpy.data.collections.new(name)
    (parent or bpy.context.scene.collection).children.link(k)
    return k

def link(name,data,collection=None):
    o=bpy.data.objects.new(name,data)
    (collection or bpy.context.scene.collection).objects.link(o)
    return o

def aim(node,point):
    node.rotation_euler=(coord(point)-node.location).to_track_quat('-Z','Y').to_euler()

def camera(name,eye,focus,fov=54.,distance=None,aperture=4.5):
    s=bpy.context.scene
    c=bpy.data.cameras.new(name)
    c.sensor_fit='HORIZONTAL'
    c.lens=18./(math.tan(.5*math.radians(fov))*s.render.resolution_x/s.render.resolution_y)
    c.clip_start=.026
    c.clip_end=1200.
    cam=link(name,c)
    cam.location=coord(eye)
    aim(cam,focus)
    c.dof.use_dof=distance is not None
    if distance is not None:
        c.dof.focus_distance=distance
        c.dof.aperture_fstop=aperture
        c.dof.aperture_blades=8
    s.camera=cam
    return cam

def light(name,position,tint,energy,width=.27,target=None,kind='AREA',group=None):
    src=bpy.data.lights.new(name,kind)
    src.energy=energy
    src.color=lin(tint)
    if kind=='AREA':src.shape='DISK';src.size=width
    if kind=='SUN':src.angle=.136
    if kind in ('POINT','SPOT'):src.shadow_soft_size=width
    o=link(name,src,group)
    o.location=coord(position)
    if target is not None:aim(o,target)
    return o

def save(path):
    s=bpy.context.scene
    for screen in bpy.data.screens:
        for a in screen.areas:
            if a.type=='VIEW_3D':
                space=a.spaces.active
                space.clip_end=1500.
                space.shading.type='SOLID'
                space.shading.color_type='MATERIAL'
                space.overlay.show_overlays=False
                if s.camera:
                    space.region_3d.view_perspective='CAMERA'
                    space.region_3d.view_camera_zoom=14
    bpy.context.view_layer.update()
    for im in bpy.data.images:
        if im.source=='FILE' and im.filepath and not im.library:
            im.filepath='//'+os.path.relpath(bpy.path.abspath(im.filepath),start=path.parent).replace(os.sep,'/')
    for font in bpy.data.fonts:
        if not font.library and font.filepath and not font.filepath.startswith('<'):
            font.filepath='//'+os.path.relpath(bpy.path.abspath(font.filepath),start=path.parent).replace(os.sep,'/')
    for lib in bpy.data.libraries:
        if not lib.parent:
            lib.filepath='//'+os.path.relpath(bpy.path.abspath(lib.filepath),start=path.parent).replace(os.sep,'/')
    bpy.ops.wm.save_as_mainfile(filepath=str(path),compress=True,relative_remap=False)
    print("SAVED",path,flush=True)

def preview(name,width=1000,samples=6):
    s=bpy.context.scene
    s.cycles.samples=samples
    s.render.resolution_x=width
    # Match the exact 1672 by 941 reference raster at half-pixel ties.
    s.render.resolution_y=(width*9+8)//16
    s.render.filepath=str(PREVIEW/(name+'.png'))
    bpy.ops.render.render(write_still=True)

def texpath(asset,channel):
    filename=f"{asset}_{channel}.jpg"
    src=ROOT/'game'/'textures'/filename
    hd=ROOT/'tools'/'hd'/filename
    return hd if not src.exists() or 'hd' in ARGS and hd.exists() else src

def mat(name,tone='999999',asset=None,rough=.72,metal=.0,light=.0,tint=False,bump=.56):
    if name in bpy.data.materials:return bpy.data.materials[name]
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    m.diffuse_color=(*lin(tone),1.)
    n=m.node_tree.nodes
    wire=m.node_tree.links.new
    p=n.get('Principled BSDF')
    p.location=(160,0)
    n.get('Material Output').location=(490,0)
    p.inputs['Roughness'].default_value=rough
    p.inputs['Metallic'].default_value=metal
    p.inputs['Base Color'].default_value=(*lin(tone),1.)
    tl=None
    if tint:
        attrib=n.new('ShaderNodeVertexColor')
        attrib.layer_name="Tint"
        attrib.location=(-746,468)
        tl=attrib.outputs['Color']
        wire(tl,p.inputs['Base Color'])
    if light:
        p.inputs['Emission Color'].default_value=(*lin(tone),1.)
        p.inputs['Emission Strength'].default_value=light
    if asset:
        for index,channel in enumerate(('Diffuse','nor_gl','Rough')):
            path=texpath(asset,channel)
            if not path.exists():continue
            t=n.new('ShaderNodeTexImage')
            t.image=bpy.data.images.load(str(path),check_existing=True)
            t.label=asset+" · "+channel
            if index>0:t.image.colorspace_settings.name='Non-Color'
            t.location=(-765,144-315*index)
            if index==0:
                mul=n.new('ShaderNodeMixRGB')
                mul.location=(-298,266)
                mul.blend_type='MULTIPLY'
                mul.inputs[0].default_value=.83
                mul.inputs[2].default_value=(*rgb(tone),1.)
                wire(t.outputs[0],mul.inputs[1])
                if tl:
                    amp=n.new('ShaderNodeVectorMath')
                    amp.operation='SCALE'
                    amp.inputs['Scale'].default_value=3.15
                    amp.location=(-459,474)
                    wire(tl,amp.inputs[0])
                    wire(amp.outputs[0],mul.inputs[2])
                wire(mul.outputs[0],p.inputs['Base Color'])
            elif index==1:
                norm=n.new('ShaderNodeNormalMap')
                norm.inputs[0].default_value=bump
                norm.location=(-252,-258)
                wire(t.outputs[0],norm.inputs[1])
                wire(norm.outputs[0],p.inputs['Normal'])
            elif index==2:
                rm=n.new('ShaderNodeMapRange')
                rm.location=(-261,-528)
                rm.inputs[3].default_value=max(.065,rough-.32)
                rm.inputs[4].default_value=min(.968,rough+.19)
                wire(t.outputs[0],rm.inputs[0])
                wire(rm.outputs[0],p.inputs['Roughness'])
    return m

def meshdata(name,pts,tri,uv=None,colours=None,normals=None,matids=None,tags=None):
    mesh=bpy.data.meshes.new(name)
    points=np.ascontiguousarray(pts,dtype=np.float32)
    faces=np.ascontiguousarray(tri,dtype=np.int32).reshape(-1,3)
    loops=faces.ravel()
    mesh.vertices.add(len(points))
    mesh.vertices.foreach_set('co',points.ravel())
    mesh.loops.add(loops.size)
    mesh.loops.foreach_set('vertex_index',loops)
    mesh.polygons.add(len(faces))
    mesh.polygons.foreach_set('loop_start',np.arange(0,len(faces)*3,3,dtype=np.int32))
    mesh.polygons.foreach_set('use_smooth',np.full(len(faces),normals is not None,dtype=bool))
    if matids is not None:mesh.polygons.foreach_set('material_index',np.ascontiguousarray(matids,dtype=np.int32))
    mesh.update()
    for data,tag in [(uv,"UVMap"),(tags,"Workshop")]:
        if data is None:continue
        layer=mesh.uv_layers.new(name=tag,do_init=False)
        layer.data.foreach_set('uv',np.ascontiguousarray(data[loops],np.float32).ravel())
    if colours is not None:
        layer=mesh.color_attributes.new(name="Tint",type="FLOAT_COLOR",domain="POINT")
        layer.data.foreach_set('color',np.ascontiguousarray(colours,np.float32).ravel())
    if normals is not None:mesh.normals_split_custom_set_from_vertices(normals.tolist())
    return mesh

def get(data,field,size,width,dtype=np.float32):
    count=len(data) if size is None else size
    result=np.empty(count*width,dtype=dtype)
    data.foreach_get(field,result)
    return result.reshape(-1,width)

def publish(group,filename,origin=(0,0,0)):
    """Bake evaluated meshes, including modifiers and edited split normals.
    One batch per surface class. Preserve UV seams and vertex tint explicitly.
    The secondary UV stores a material tag rather than a lightmap coordinate.
    """
    bpy.context.view_layer.update()
    graph=bpy.context.evaluated_depsgraph_get()
    batches={}
    origin=np.asarray(origin,np.float32)
    for o in group.all_objects:
        if o.type!='MESH' or o.hide_render or o.get('guide'):continue
        q=o.evaluated_get(graph)
        mesh=q.to_mesh(preserve_all_data_layers=True,depsgraph=graph)
        mesh.calc_loop_triangles()
        if len(mesh.loop_triangles)==0:q.to_mesh_clear();continue
        ts=np.array(q.matrix_world,np.float32)
        rotation=ts[:3,:3]
        pos=(get(mesh.vertices,'co',None,3)@rotation.T+ts[:3,3])@Y.T-origin
        no=(get(mesh.corner_normals,'vector',None,3)@np.linalg.inv(rotation))@Y.T
        no/=np.maximum(1e-7,np.linalg.norm(no,axis=1,keepdims=True))
        loops=get(mesh.loops,'vertex_index',None,1,np.int32).ravel()
        faces=get(mesh.loop_triangles,'loops',None,3,np.int32)
        indices=get(mesh.loop_triangles,'material_index',None,1,np.int32).ravel()
        if np.linalg.det(rotation)>0:faces=faces[:,::-1]
        stream=np.zeros((len(loops),14),np.float32)
        stream[:,:3]=pos[loops]
        stream[:,3:6]=no
        stream[:,10:]=1.
        if len(mesh.uv_layers):
            stream[:,6:8]=get(mesh.uv_layers[0].data,'uv',None,2)
            stream[:,7]=1.-stream[:,7]
        if mesh.uv_layers.get('Workshop'):
            stream[:,8:10]=get(mesh.uv_layers['Workshop'].data,'uv',None,2)
        tint=mesh.color_attributes.get('Tint')
        if tint:
            color=get(tint.data,'color',None,4)
            if tint.domain=='POINT':color=color[loops]
            color[:,:3]=np.maximum(color[:,:3],0.)**(1/2.2)
            stream[:,10:14]=color
        for slot in np.unique(indices):
            m=mesh.materials[slot] if len(mesh.materials)>slot else None
            name=m.get("sy_surface",m.name) if m else "Cast"
            made=stream[faces[indices==slot].ravel()].copy()
            if not tint and m:made[:,10:13]=np.array(m.diffuse_color[:3])**(1/2.2)
            if not np.isfinite(made).all():raise ValueError(o.name+' has invalid mesh data')
            batches.setdefault(name,[]).append(made)
        q.to_mesh_clear()
    triangles=0
    with open(RUNTIME/(filename+'.syb'),'wb') as out:
        out.write(struct.pack('<II',0x53594231,len(batches)))
        for key,pieces in sorted(batches.items()):
            buf=np.concatenate(pieces,axis=0)
            buf[:,:10]=np.round(buf[:,:10],5)
            data,inv=np.unique(buf.view('V56').ravel(),return_inverse=True)
            records=data.view(np.float32).reshape(-1,14)
            name=key.encode('utf8')
            out.write(struct.pack('<III',len(name),len(records),len(buf)))
            out.write(name)
            for cols in (slice(0,3),slice(3,6),slice(6,8),slice(8,10),slice(10,14)):
                out.write(np.ascontiguousarray(records[:,cols],np.float32).tobytes())
            out.write(np.ascontiguousarray(inv,np.int32).tobytes())
            triangles+=len(buf)//3
    print('PUBLISHED',filename,len(batches),'surfaces',triangles,'triangles',flush=True)
    return triangles

def export_glb(group,filename):
    bpy.ops.object.select_all(action='DESELECT')
    for o in group.all_objects:
        if o.type=='MESH' and not o.hide_render:o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(LIBRARY/(filename+'.glb')),export_format='GLB',use_selection=True,
        export_image_format='NONE',export_apply=True,export_yup=True,export_animations=False,export_extras=True)
