"""Live CJK lettering. Sign transforms use the shop's original upright XY frame."""
from atelier import *
from functools import lru_cache
@lru_cache(None)
def font(face):
    resolved=ROOT/'game'/'fonts'/('SuiyuanBrush.ttf' if face in ('simkai.ttf','brush') else 'SuiyuanText.ttf')
    if resolved.is_file():return bpy.data.fonts.load(str(resolved),check_existing=True)
    return bpy.data.fonts.get('Bfont Regular')

def label(group,txt,size,material,p=ZERO,yaw=0.,matrix=None,face='simkai.ttf',depth=.00045):
    data=bpy.data.curves.new('Sign · '+txt, 'FONT')
    lettering=font(face)
    if lettering:data.font=lettering
    data.body=txt
    data.align_x='CENTER'
    data.align_y='CENTER'
    data.size=size
    data.extrude=depth
    data.resolution_u=4
    data.bevel_depth=depth*.49
    data.bevel_resolution=0
    data.materials.append(material)
    o=link(txt,data,group)
    frame=Matrix.Translation(coord(p)) @ Matrix.Rotation(yaw,4,'Z') if matrix is None else matrix
    o.matrix_world=frame@Matrix.Rotation(math.pi*.5,4,'X')
    return o

def enamel():
    # Treat oxide as a local chip mask. The hue of the scan is not the paint.
    for name in ('Coach','CoachBlue'):
        m=bpy.data.materials.get(name)
        if not m:continue
        nodes=m.node_tree.nodes
        wire=m.node_tree.links.new
        pr=nodes.get('Principled BSDF')
        tex=nodes.new('ShaderNodeTexNoise')
        tex.inputs['Scale'].default_value=3.1
        tex.inputs['Detail'].default_value=7.2
        tex.inputs['Roughness'].default_value=.718
        tex.location=(-655,671)
        location=nodes.new('ShaderNodeTexCoord')
        location.location=(-965,728)
        wire(location.outputs['Object'],tex.inputs['Vector'])
        ramp=nodes.new('ShaderNodeValToRGB')
        ramp.location=(-314,614)
        tones=ramp.color_ramp.elements
        color=m.diffuse_color[:3]
        tones[0].position=.236
        tones[0].color=(*(a*.47 for a in color),1.)
        tones[1].position=.591
        tones[1].color=(*color,1.)
        tones.new(.642).color=(*(a*.771 for a in color),1.)
        tones.new(.672).color=(*lin('804731'),1.)
        tones.new(.71).color=(*lin('39281b'),1.)
        wire(tex.outputs['Fac'],ramp.inputs['Fac'])
        wire(ramp.outputs[0],pr.inputs['Base Color'])
        for node in nodes:
            if node.type=='NORMAL_MAP':node.inputs[0].default_value=.093

def lettering_in_grain(ob,caption,path,coordinates,normals,tri):
    """Pigment on the deformed plank, including the back. No floating type."""
    me=ob.data
    me['caption']=caption
    uv=coordinates.copy()
    uv[normals[:,2]<0,0]=1.-uv[normals[:,2]<0,0]
    uv[:,1]=1.-uv[:,1]
    # Use the actual polygon loops after the winding repair on import.
    loops=get(me.loops,'vertex_index',None,1,np.int32).ravel()
    me.uv_layers.new(name='Brush').data.foreach_set('uv',np.ascontiguousarray(uv[loops],np.float32).ravel())
    me.uv_layers.active_index=0
    w,h=np.ptp(np.array([v.co[:] for v in me.vertices])[:,[0,2]],axis=0)
    margin=np.min(np.minimum(coordinates,1.-coordinates)*[w,h],axis=1)
    edge=np.clip(1.-margin/.087,0.,1.)
    salt=np.zeros(len(edge))
    for t in [.093,.907]:
        x=(coordinates[:,0]-t)*w
        y=(coordinates[:,1]-.19)*h
        salt+=np.exp(-(x*x+y*y)/.00179)+.631*np.exp(-((x+.004*np.sin(y*74))/.009)**2)*np.clip(1.-np.abs(y-.062)/.122,0.,1.)
    whole=np.stack((edge,np.clip(salt,0.,1.),(np.abs(normals[:,2])>.571).astype(float),np.ones(len(uv))),axis=1)
    me.color_attributes.new(name='Sap',type='FLOAT_COLOR',domain='POINT').data.foreach_set('color',whole.astype('f4').ravel())
    m=me.materials[0].copy()
    m.name='Brush and pine · '+caption;me.materials[0]=m
    n=m.node_tree.nodes;wire=m.node_tree.links.new
    p=n['Principled BSDF']
    p.location=(1269,65);n['Material Output'].location=(1596,87)
    def node(k,x,y,label):
        o=n.new('ShaderNode'+k);o.location=(x,y);o.label=label;return o
    def mix(a,b,amount,x,y,title,op='MIX'):
        u=node('MixRGB',x,y,title);u.blend_type=op
        for key,v in enumerate([amount,a,b]):
            if hasattr(v,'node'):wire(v,u.inputs[key])
            else:u.inputs[key].default_value=v
        return u.outputs[0]
    edge=node('VertexColor',-1336,1101,'Handling wear');edge.layer_name='Sap'
    channels=node('SeparateXYZ',-1104,1057,'End grain and nail holes')
    wire(edge.outputs[0],channels.inputs[0])
    coords=node('UVMap',-1182,721,caption);coords.uv_map='Brush'
    ink=node('TexImage',-893,713,caption)
    ink.image=bpy.data.images.load(str(path),check_existing=True)
    ink.image.alpha_mode='CHANNEL_PACKED';ink.extension='CLIP'
    wire(coords.outputs[0],ink.inputs[0])
    scan=node('TexImage',-817,1452,'Recessed grain')
    scan.image=bpy.data.images.load(str(texpath('rough_wood','AO')),check_existing=True)
    scan.image.colorspace_settings.name='Non-Color'
    surface=p.inputs[0].links[0].from_socket
    coat=mix(surface,(*lin('d4b794'),1.),.483,-273,461,'Old lime wash')
    bare=mix(coat,(*lin('574432'),1.),channels.outputs[0],48,535,'Exposed bevel','MULTIPLY')
    trail=mix(bare,(*lin('562413'),1.),channels.outputs[1],347,579,'Iron run-off')
    alpha=node('Math',143,983,'Pigment coverage');alpha.operation='MULTIPLY'
    wire(channels.outputs[2],alpha.inputs[0]);wire(ink.outputs[1],alpha.inputs[1])
    grunge=node('MapRange',-284,1262,'Dry brush')
    for i,v in enumerate([.13,.686,.236,.996]):grunge.inputs[i+1].default_value=v
    wire(scan.outputs[0],grunge.inputs[0])
    end=node('Math',498,1117,'Paint left in pores');end.operation='MULTIPLY'
    wire(grunge.outputs[0],end.inputs[0]);wire(alpha.outputs[0],end.inputs[1])
    brush=mix(trail,(*lin('120e0a'),1.),end.outputs[0],766,799,'Ink')
    result=mix(brush,scan.outputs[0],.726,988,426,'Grain occlusion','MULTIPLY')
    wire(result,p.inputs[0]);p.inputs['Specular IOR Level'].default_value=.104
    return m
