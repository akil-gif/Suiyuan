"""Editable chamfered sections, folded sheet, trim, stained glass and pipework."""
from atelier import *
from collections import defaultdict
CODES={
'Cut':('bf9564','rough_wood',.66,.0),'RustBrick':('8e4930','worn_cracked_plaster',.85,.0),
'ClearPane':('d1e4e7',None,.082,.0),'MistPane':('c5d4cc',None,.32,.0),
'ClearRoof':('a9c1cf',None,.154,.0),'Leaf':('627644','denim_fabric_06',.794,.0),
'Brick':('876350','brick_wall_07',.76,.0),'Lime':('b1a798','worn_cracked_plaster',.77,.0),
'Mortar':('847a70','red_brick_plaster_patch_02',.74,.0),'Cast':('7d776d','chipped_concrete',.77,.0),
'Slab':('847e72','concrete_slab_wall_02',.78,.0),'Shutter':('8a857a','painted_metal_shutter',.58,.346),
'Roof':('655b4d','worn_corrugated_iron',.67,.411),'Steel':('615d53','metal_plate_02',.45,.748),
'Seam':('333638','metal_plate_02',.558,.432),'Paint':('a94720','rusty_painted_metal',.537,.233),
'Blue':('3c6262','rusty_painted_metal',.57,.289),'Oxide':('70483a','rust_coarse_01',.63,.37),
'Timber':('826044','rough_wood',.66,.0),'Boards':('6b5744','weathered_brown_planks',.611,.0),
'Snow':('d7dce0','snow_02',.678,.0),'Ice':('9fb8c8',None,.193,.139),
'Harness':('372f28','brown_leather',.69,.0),'Shadow':('14191d',None,.88,.0),
'Linen':('bcb59f','wool_boucle',.8,.0),'Felt':('625852','denim_fabric_06',.74,.0),
'Redcloth':('91402d','denim_fabric_06',.75,.0),'Bluecloth':('384654','poly_wool_herringbone',.731,.0),
'Warm':('f6ae66',None,.385,.16,1.42),'Cool':('384b5c',None,.225,.33),
'BlackGlass':('243345',None,.227,.28),'Steamglass':('ceb48d',None,.37,.11,.48),
'Filament':('ffdc9c',None,.215,.1,5.6),'Amber':('ff903b',None,.254,.16,1.27),
'Gold':('b58b55','metal_plate_02',.313,.539),'Plinth':('48443e','concrete_floor_worn_02',.63,.0),
'Pavers':('786c5e','concrete_pavement_03',.58,.0),'Silver':('acb1ae','metal_plate_02',.264,.81),
'Coach':('cbb690','rusty_painted_metal',.5,.24),'CoachBlue':('3f6865','rusty_painted_metal',.52,.213),
'Rubber':('262529',None,.61,.06),'Leather':('493835','brown_leather',.55,.0),
'Heat':('95d6ff',None,.268,.126,3.8)}
SCALE={'Brick':.524,'Slab':.315,'Shutter':.576,'Steel':.83,'Snow':.47,'Timber':.794,'Pavers':.476}
def coat(name):
    m=mat(name,*CODES[name])
    if name in ('ClearPane','ClearRoof','MistPane') and 'sy_surface' not in m:
        # Coloured scratches and surface reflections on a single thin sheet.
        # Preserve direct visibility of the interior for both camera and shadow rays.
        n=m.node_tree.nodes
        wire=m.node_tree.links.new
        p=n.get('Principled BSDF')
        p.inputs['IOR'].default_value=1.49
        p.inputs['Metallic'].default_value=.23
        p.inputs['Base Color'].default_value=(.067,.098,.134,1.)
        clear=n.new('ShaderNodeBsdfTransparent')
        clear.location=(197,234)
        clear.inputs['Color'].default_value=(.982,.992,.997,1.)
        ramp=n.new('ShaderNodeLayerWeight')
        ramp.location=(-514,406)
        weight=n.new('ShaderNodeMath')
        weight.operation='MULTIPLY_ADD'
        weight.inputs[1].default_value=.58
        weight.inputs[2].default_value={'ClearRoof':.21,'ClearPane':.084,'MistPane':.368}[name]
        weight.location=(-259,395)
        wire(ramp.outputs[0],weight.inputs[0])
        mix=n.new('ShaderNodeMixShader')
        mix.location=(441,128)
        wire(weight.outputs[0],mix.inputs[0])
        wire(clear.outputs[0],mix.inputs[1])
        wire(p.outputs[0],mix.inputs[2])
        out=n.get('Material Output')
        out.location=(665,127)
        wire(mix.outputs[0],out.inputs['Surface'])
        grunge=n.new('ShaderNodeTexNoise')
        grunge.inputs['Scale'].default_value=127.
        grunge.inputs['Detail'].default_value=4.
        grunge.location=(-541,3)
        grain=n.new('ShaderNodeBump')
        grain.inputs['Strength'].default_value=.148
        grain.inputs['Distance'].default_value=.0011
        grain.location=(-200,-52)
        wire(grunge.outputs[0],grain.inputs['Height'])
        wire(grain.outputs[0],p.inputs['Normal'])
    m['sy_surface']=name
    return m

class Parts:
    def __init__(self,group,origin=(0,0,0),x=(1,0,0),y=(0,1,0),z=(0,0,1)):
        self.group=group
        self.origin=V(origin)
        self.basis=Matrix((x,y,z)).transposed()
        self.reverse=self.basis.determinant()<0.
        self.buckets=defaultdict(lambda:[[],[],[]])
        self.prefix=''
        self.stock=defaultdict(list)
    def add(self,name,points,faces,surface,bevel=0.,smooth=False):
        verts,polys,smooths=self.buckets[(self.prefix+name,surface,bevel)]
        n=len(verts)
        for p in points:verts.append(coord(self.origin+self.basis@V(p)))
        for face in faces:
            if self.reverse:face=face[::-1]
            polys.append(tuple(j+n for j in face))
            smooths.append(smooth)
    def box(self,name,p,dim,surface,bevel=0.,rot=None):
        d=V(dim)*.5
        vertices=[V((d.x*a,d.y*b,d.z*c)) for a,b,c in ((-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1))]
        if rot:
            q=Euler(rot,'YXZ').to_matrix()
            vertices=[q@v for v in vertices]
        faces=[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
        self.add(name,[v+V(p) for v in vertices],faces,surface,bevel)
    def path(self,name,points,r,surface,n=9,r_end=None):
        nodes=list(map(V,points))
        verts=[];faces=[]
        guide=V((0,0,1))
        for i,k in enumerate(nodes):
            direct=(nodes[min(len(nodes)-1,i+1)]-nodes[max(0,i-1)]).normalized()
            if abs(direct.dot(guide))>.976:guide=UP.copy() if abs(direct.y)<.8 else EAST.copy()
            a=guide.cross(direct).normalized()
            guide=direct.cross(a).normalized()
            width=r if r_end is None else r+(r_end-r)*i/(len(nodes)-1)
            for j in range(n):
                theta=TAU*j/n
                verts.append(k+(a*math.cos(theta)+guide*math.sin(theta))*width)
                if i:
                    m=(i-1)*n
                    following=(j+1)%n
                    faces.append((m+j,m+following,m+following+n,m+j+n))
        faces.append(tuple(reversed(range(n))))
        faces.append(tuple(range(len(verts)-n,len(verts))))
        self.add(name,verts,faces,surface,0.,n>=9)
    def rod(self,name,a,b,r,surface,n=8,r_end=None):
        self.path(name,[a,b],r,surface,n,r_end)
    def frame(self,name,p,q,width,depth,surface,bevel=0.):
        a,b=V(p),V(q)
        d=(b-a).normalized()
        guide=V((0,0,1)) if abs(d.z)<.83 else EAST
        t=guide.cross(d).normalized()
        v=d.cross(t)
        self.box(name,(a+b)*.5,(width,depth,(b-a).length),surface,bevel,Matrix((t,v,d)).transposed().to_euler('YXZ'))
    def loft(self,name,rows,surface,bevel=0.):
        # Clockwise viewed from above. Each row has a level centre, two
        # widths and a corner radius; the formwork may batter in either axis.
        pts=[];faces=[]
        for i,(x,y,z,w,d,b) in enumerate(rows):
            u,v=w*.5,d*.5
            b=min(u*.83,v*.83,max(b,.0004))
            pts.extend([(x+a,y,z+c) for a,c in [(-u+b,-v),(u-b,-v),(u,-v+b),(u,v-b),(u-b,v),(-u+b,v),(-u,v-b),(-u,-v+b)]])
            if i:
                for j in range(8):
                    k=(i-1)*8;i0=k+j;i1=k+(j+1)%8
                    faces.append((i0,i0+8,i1+8,i1))
        faces.append(tuple(range(8)))
        faces.append(tuple(reversed(range(len(pts)-8,len(pts)))))
        self.add(name,pts,faces,surface,bevel)
    def sheet(self,name,rows,cols,fn,surface,reverse=False,smooth=True):
        verts=[fn(i/rows,j/cols) for i in range(rows+1) for j in range(cols+1)]
        faces=[]
        for i in range(rows):
            for j in range(cols):
                a=i*(cols+1)+j
                q=(a,a+cols+1,a+cols+2,a+1)
                faces.append(q[::-1] if reverse else q)
        self.add(name,verts,faces,surface,0.,smooth)
    def finish(self):
        built=[]
        for (name,surface,b),parts in self.buckets.items():
            verts,faces,smooth=parts
            if len(verts)==0:continue
            label=name+'  ·  '+surface
            m=bpy.data.meshes.new(label)
            m.from_pydata(verts,[],faces,shade_flat=True)
            m.materials.append(coat(surface))
            m.update()
            m.polygons.foreach_set('use_smooth',np.asarray(smooth,dtype=bool))
            # Triplanar projection is evaluated once here, then editable in the UV workspaces.
            xyz=get(m.vertices,'co',None,3)@Y.T
            corners=get(m.loops,'vertex_index',None,1,np.int32).ravel()
            loc=xyz[corners]
            directions=np.repeat(get(m.polygons,'normal',None,3)@Y.T,get(m.polygons,'loop_total',None,1,np.int32).ravel(),axis=0)
            side=np.abs(directions[:,0])>np.abs(directions[:,2])
            top=np.abs(directions[:,1])>.68
            uv=np.stack((np.where(side&~top,loc[:,2],loc[:,0]),np.where(top,-loc[:,2],loc[:,1])),axis=1)
            uv*=SCALE.get(surface,.556)
            if name.endswith('Thin glass') and len(loc)%4==0:
                uv=np.tile(np.asarray([[0.,0.],[1.,0.],[1.,1.],[0.,1.]],dtype=float),(len(loc)//4,1))
            if surface in ('Boards','Timber','Cut'):
                if name in ('Slats','Hand planed','Grain checks'):
                    # Use the long axis of each piece. Stagger adjacent stock
                    # by the coordinates of its first end to break repetition.
                    horizontal=abs(directions[:,0])<.60
                    uv=np.column_stack((np.where(top,-loc[:,2],np.where(horizontal,loc[:,1],loc[:,2]))*.79,
                                        np.where(horizontal,loc[:,0],loc[:,1])*.287))
                    if name=='Slats':
                        uv[:,0]+=np.floor(loc[:,2]*5.17)*.037
                elif 'post' not in name.lower():uv=uv[:,::-1]
            # hewn() records local coordinates before adding each separate
            # plank to the material batch. UVs keep their own grain across
            # saw cuts, curved beams and the underside of a board.
            frames=self.stock.get((name,surface,b))
            if frames:
                metric=np.zeros((len(verts),3),dtype=np.float32)
                for start,frame in frames:metric[start:start+len(frame)]=frame
                span,thick,along=metric[corners].T
                across=np.where(top,thick,span)
                if surface=='Boards':uv=np.column_stack((along,across))
                else:uv=np.column_stack((across,along))
            m.uv_layers.new(name='UVMap').data.foreach_set('uv',np.ascontiguousarray(uv,np.float32).ravel())
            obj=link(label,m,self.group)
            if b>0:
                bevel=obj.modifiers.new('Softened edges · metres','BEVEL')
                bevel.width=b
                bevel.segments=2 if b>.006 else 1
                bevel.limit_method='ANGLE'
                bevel.angle_limit=.49
                bevel.harden_normals=True
                bevel.use_clamp_overlap=True
                wt=obj.modifiers.new('Sheet normals','WEIGHTED_NORMAL')
                wt.keep_sharp=True
            built.append(obj)
        self.buckets.clear()
        return built
