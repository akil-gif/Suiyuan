"""Send a physically sized, evaluated scene to Mitsuba 3 for a second opinion.
Writes a camera and light manifest and binary PLY with hard edges and UV seams.
"""
from atelier import *
from collections import defaultdict
import re
def disk_mesh(s,target):
    out=defaultdict(list)
    for o in s.objects:
        if o.type!='MESH' or o.hide_render:continue
        for mod in o.modifiers:
            if mod.type=='SUBSURF':mod.levels=mod.render_levels
    bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get()
    for o in s.objects:
        if o.type!='MESH' or o.hide_render:continue
        q=o.evaluated_get(dg)
        m=q.to_mesh(preserve_all_data_layers=True,depsgraph=dg)
        m.calc_loop_triangles()
        t=np.asarray(q.matrix_world,dtype=np.float32)
        pos=get(m.vertices,'co',None,3)@t[:3,:3].T+t[:3,3]
        normal=get(m.corner_normals,'vector',None,3)@np.linalg.inv(t[:3,:3])
        normal/=np.maximum(1.e-8,np.linalg.norm(normal,axis=1,keepdims=True))
        loops=get(m.loops,'vertex_index',None,1,np.int32).ravel()
        faces=get(m.loop_triangles,'loops',None,3,np.int32)
        mid=get(m.loop_triangles,'material_index',None,1,np.int32).ravel()
        uv=np.zeros((len(loops),2),dtype=np.float32)
        if len(m.uv_layers):uv=get(m.uv_layers[0].data,'uv',None,2)
        data=np.c_[pos[loops],normal,uv]
        for j in np.unique(mid):
            part=data[faces[mid==j].ravel()].copy()
            out[m.materials[j].name].append(part)
        q.to_mesh_clear()
    for name,streams in out.items():
        m=bpy.data.materials[name]
        p=m.node_tree.nodes.get('Principled BSDF')
        data=np.ascontiguousarray(np.concatenate(streams).round(7),dtype='<f4')
        uniq,idx=np.unique(data.view('V32').ravel(),return_inverse=True)
        pts=uniq.view('<f4').reshape(-1,8)
        tri=idx.reshape(-1,3).astype('<i4')
        f=np.empty(len(tri),dtype=[('n','u1'),('faces','<i4',(3,))])
        f['n']=3;f['faces']=tri
        stem=re.sub('[^a-z0-9]+','_',name.lower())
        filename=stem+'.ply'
        with open(target/filename,'wb') as fp:
            fp.write(('ply\nformat binary_little_endian 1.0\nelement vertex %d\n'%len(pts)+
               ''.join('property float '+c+'\n' for c in ['x','y','z','nx','ny','nz','s','t'])+
               'element face %d\nproperty list uchar int vertex_indices\nend_header\n'%len(f)).encode('ascii'))
            fp.write(pts.tobytes())
            fp.write(f.tobytes())
        material={'name':name,'mesh':filename,'faces':len(tri),'color':list(m.diffuse_color[:3]),
            'rough':p.inputs['Roughness'].default_value,'metal':p.inputs['Metallic'].default_value,
            'coat':p.inputs['Coat Weight'].default_value}
        for n in m.node_tree.nodes:
            if n.type=='TEX_IMAGE' and n.image:
                path=Path(bpy.path.abspath(n.image.filepath))
                if path.name.endswith('Diffuse.jpg'):material['albedo']=str(path.relative_to(ROOT)).replace('\\','/')
                if path.name.endswith('nor_gl.jpg'):material['bump']=str(path.relative_to(ROOT)).replace('\\','/')
        yield material

def export(s,name):
    path=STUDIO/'optics'/name
    path.mkdir(parents=True,exist_ok=True)
    before=[(mod,mod.levels) for o in s.objects for mod in o.modifiers if mod.type=='SUBSURF']
    materials=list(disk_mesh(s,path))
    for mod,level in before:mod.levels=level
    bpy.context.view_layer.update()
    cam=s.camera
    d=cam.data
    base={'fov_x':math.degrees(2*math.atan(18./d.lens)),'focus':float(d.dof.focus_distance),
        'aperture':d.lens*.0005/d.dof.aperture_fstop if d.dof.use_dof else .0,
        'origin':list(cam.location),'target':list(cam.matrix_world@V((0.,0.,-1.))),
        'up':list(cam.matrix_world.to_3x3()@V((0.,1.,0.)))}
    lights=[]
    for o in s.objects:
        if o.type!='LIGHT' or o.data.type!='AREA':continue
        lights.append({'name':o.name,'pose':[list(row) for row in o.matrix_world@Matrix.Rotation(math.pi,4,'X')],
            'watts':o.data.energy,'tint':list(o.data.color),'radius':.5*o.data.size})
    w=s.world.node_tree.nodes.get('Background')
    env=[v*w.inputs[1].default_value for v in w.inputs[0].default_value[:3]]
    (path/'calibration.json').write_text(json.dumps({'materials':materials,'lights':lights,'camera':base,'env':env},indent=2),encoding='utf-8')
    print('Exchange',len(materials),'materials',sum(k['faces'] for k in materials),'triangles',base,flush=True)
