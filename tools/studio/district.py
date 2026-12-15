"""Assemble editable geometry captured from the live version into a Cycles library.
Material assignment follows authored surface tags. No preview backgrounds.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from performance import *
from geo import coat,Parts
from collections import defaultdict
from signage import label
from pavement import asphalt,ground,displaced_normals
from functools import lru_cache
REF={'finish_b0':'Timber','finish_b1':'Brick','finish_b2':'Roof','finish_b3':'Mortar',
    'finish_b4':'Lime','finish_b5':'Plinth','finish_b6':'Cast','finish_b7':'Steel'}
SEALS=['陈醋','盐','辣','花椒','芝麻','酱','面','糖','卤','油','茶','腌菜']
def srgb(c):
    c=np.array(c,dtype=np.float32)
    c[...,:3]=np.maximum(0.,c[...,:3])**2.2
    return c
def painted(k):
    from geo import CODES
    source=CODES[k]
    return mat('Applied · '+k,*source[:4],tint=True)
def warm(l):
    key='Filaments %.1f'%l
    m=mat(key,'ffad5c',None,.305,.09,l,tint=True)
    p=m.node_tree.nodes['Principled BSDF']
    if not p.inputs['Emission Color'].is_linked:
        t=m.node_tree.nodes.get('Vertex Color')
        if t:m.node_tree.links.new(t.outputs['Color'],p.inputs['Emission Color'])
    return m

def geo(name,pts,n,tri,grp,mats,indices=None,uv=None,rgb=None,scale=.376,frame=None):
    if uv is None:uv=planar(pts,n,scale)
    if len(n):
        facing=np.cross(pts[tri[:,1]]-pts[tri[:,0]],pts[tri[:,2]]-pts[tri[:,0]])
        flip=np.einsum('ij,ij->i',facing,n[tri[:,0]])<0.
        if flip.any():
            tri=tri.copy();tri[flip]=tri[flip,::-1]
    mesh=meshdata(name,pts@Y,tri,uv,rgb,n@Y if len(n) else None,indices)
    for m in mats:mesh.materials.append(m)
    o=link(name,mesh,grp)
    if frame is not None:o.matrix_world=frame
    return o

def fixtures(group,center=None,radius=31.):
    if plan.get('site_count',0)<1000:
        raise ValueError('Live survey has no independent MultiMesh transforms')
    buckets=defaultdict(list)
    mats=[painted('Steel'),painted('Cast'),painted('Boards'),painted('Snow'),painted('Oxide'),
        painted('Brick'),painted('Lime'),painted('Roof'),painted('Mortar'),warm(.47),warm(2.1),warm(7.9),
        mat('Glasshouse beds','4a5631','farm_soil',.793),painted('Plinth'),painted('Seam')]
    override={'finish_b0':2,'finish_b1':5,'finish_b2':7,'finish_b3':8,'finish_b4':12,'finish_b5':13,'finish_b6':1,'finish_b7':0}
    for job in plan['instances']:
        if job['scope'] not in ('citadel','arcade','street','station') or not job['visible']:continue
        kind=job['mat']
        if kind=='silver':continue
        source=arrays(job['id'])
        t=vector(job['data'],16)
        matrix=t[:,:12].reshape(-1,3,4)
        colors=t[:,12:]
        valid=np.abs(np.linalg.det(matrix[:,:,:3]))>1.e-10
        if center is not None:
            valid &= (abs(matrix[:,0,3]-center[0])<radius)&(abs(matrix[:,2,3]-center[2])<radius)
        if not np.any(valid):continue
        matrix=matrix[valid];colors=colors[valid]
        r,g,b,lum=colors.T
        extent=np.linalg.norm(matrix[:,:,:3],axis=1)
        index=np.zeros(len(r),dtype=np.int32)
        if kind in override:index[:]=override[kind]
        elif kind=='vine':index[:]=12
        else:
            timber=(r>1.35*b)&(r>1.12*g)&(r<.75)&(g>r*.54)
            concrete=(extent.min(1)>.39)&~timber&(np.linalg.norm(extent,axis=1)>2.35)&(b<.79)
            index[concrete]=1;index[timber]=2
            index[(r>.655)&(b>.7)&(g>.665)]=3
            index[(r>.46)&(g<.48*r)]=4
            index[(b<.15)&(g<.15)&(r<.2)]=14
            index[lum>.029]=9
            index[lum>.263]=10
            index[lum>.392]=11
        for start in range(0,len(index),1100):
            m=matrix[start:start+1100]
            count=len(m)
            raw=source[0];n=source[1];tris=source[12]
            p=(np.einsum('nij,mj->nmi',m[:,:,:3],raw)+m[:,:,3][:,None,:]).reshape(-1,3)
            normal=np.einsum('nji,mj->nmi',np.linalg.inv(m[:,:,:3]),n).reshape(-1,3)
            normal/=np.maximum(1.e-9,np.linalg.norm(normal,axis=1,keepdims=True))
            tri=(tris[None,:,:]+np.arange(count)[:,None,None]*len(raw)).reshape(-1,3)
            ids=np.repeat(index[start:start+count],len(tris))
            color=np.repeat(srgb(colors[start:start+count]),len(raw),axis=0)
            uv=planar(p,normal,.492)
            wood=np.repeat(index[start:start+count]==2,len(raw));uv[wood]=uv[wood,::-1]
            matte=np.repeat(index[start:start+count]==1,len(raw));uv[matte]*=.49
            # Partition large streets by spatial cell. This also avoids very large
            # per-mesh tangent fan tables on workstations with shared graphics RAM.
            centre=np.median(m[:,:,3],axis=0)
            key='%s %d %d'%(job['scope'],math.floor((centre[0]+24)/48),math.floor((centre[2]+24)/48))
            buckets[key].append((p,normal,tri,uv,color,ids))
    for k,parts in buckets.items():
        size=0;tri=[]
        for p in parts:tri.append(p[2]+size);size+=len(p[0])
        pts,n,uv,colors,ids=[np.concatenate([a[j] for a in parts]) for j in (0,1,3,4,5)]
        subs,remap=np.unique(ids,return_inverse=True)
        geo('Block · '+k,pts,n,np.concatenate(tri),group,[mats[v] for v in subs],remap.ravel(),uv,colors)
        print('Block',k,size,'vertices',flush=True)

def crockery(entry,g):
    a=arrays(entry['id'])
    p,n,tri=a[0],a[1],a[12]
    c=srgb(a[3])
    uv=a[4];metal,rough=uv.T
    ids=np.zeros(len(n),np.int32)
    ids[metal>.45]=1;ids[metal>.77]=2
    ids[(rough<.11)&(metal<.4)]=3
    ids[rough>.78]=4
    ids[(metal<.075)&(rough>.26)&(rough<.465)&(c[:,0]>c[:,2]*1.79)]=5
    ids[rough>1.99]=6
    mats=[mat('Ceramic · glazed','ddc395',rough=.338,tint=True),mat('Blacked steel','56473c','metal_plate_02',.467,.661,tint=True),
        mat('Stock pot · oil and oxide','837968','rusty_painted_metal',.457,.649,tint=True),
        mat('Broth','8c572c',rough=.113,tint=True),mat('Drawstring','792d1f','denim_fabric_06',.722,tint=True),
        mat('Handle','ae6427','rough_wood',.618,tint=True),mat('Hand cut paper','d5ba8a',rough=.867,tint=True)]
    loc=trm(entry['tr'])
    o=geo('Wire skimmer' if entry['scope']!='arcade' else 'Cooking pots and pantry',p,n,tri,g,mats,ids[tri[:,0]],rgb=c,scale=1.99,frame=loc)
    if entry['scope']=='arcade':
        # The UV islands are laid out in a 4 by 3 atlas. Each jar has a
        # curved paper patch. Anchor its text to the ridgeline of that patch.
        marked=np.flatnonzero(ids==6)
        if len(marked):
            assert len(marked)%102==0
            for patch in marked.reshape(-1,102):
                at=p[patch].mean(0)
                axis=n[patch].mean(0);axis/=np.linalg.norm(axis)
                center=p[patch[42]]*.5+p[patch[59]]*.5
                u,v=uv[patch].mean(0)
                tag=int(u*4)+int((v-2.)*3)*4
                txt=SEALS[tag]
                h=np.ptp(p[patch,1])*.769
                label(g,txt,h*(.76 if len(txt)==2 else 1.03),mat('Jar · carbon','30170b'),center+axis*.00097,math.atan2(axis[0],axis[2]),depth=.00019)
    return o

def structure(g):
    civil=[painted(k) for k in ['Cast','Steel','Snow','Mortar','Oxide','Seam','Slab','Plinth','Ice','Rubber']]
    for obj in plan['objects']:
        if not obj['visible'] or obj['scope'] not in ('arcade','citadel','station','street'):continue
        k=obj['mat'];frame=trm(obj['tr'])
        if k=='supper':continue
        if k=='glaze':crockery(obj,g);continue
        a=arrays(obj['id']);p,n,tri=a[0],a[1],a[12]
        c=srgb(a[3]) if 3 in a else None
        if k=='civil_finish':
            ids=np.clip(a[5][tri[:,0],0].round().astype(int),0,len(civil)-1)
            geo('Civil · '+obj['name'],p,n,tri,g,civil,ids,rgb=c,scale=.472,frame=frame)
        elif k=='woodsign':
            txt=obj['inscription']
            board=mat('Washed timber','b39673','rough_wood',.832,bump=.937)
            geom=geo(txt+' · board',p,n,tri,g,[board],uv=a[4][:,::-1]*[.38,.897],frame=frame)
            if obj.get('mask'):
                from signage import lettering_in_grain
                lettering_in_grain(geom,txt,SOURCE/obj['mask'],a[4],n,tri)
                continue
            gap=float(np.max(p[:,2]))+.0017
            ink=mat('Ink · lampblack','140d0a',None,.884)
            ink.node_tree.nodes['Principled BSDF'].inputs['Specular IOR Level'].default_value=.085
            vertical=np.ptp(p[:,1])>np.ptp(p[:,0])
            width=(np.ptp(p[:,1]) if vertical else np.ptp(p[:,0]))/(len(txt)+.21)
            for side in [-1,1]:
                tr=frame@Matrix.Translation((0.,-side*gap,0.))@Matrix.Rotation((0. if side>0 else math.pi),4,'Z')
                if vertical:
                    for idx,ch in enumerate(txt):
                        label(g,ch,.329,ink,matrix=tr@Matrix.Translation((0.,0.,.182-idx*.389)),face='brush',depth=.00088)
                else:label(g,txt,min(width,.35),ink,matrix=tr,face='brush',depth=.00097)
        elif k in ('greenhouse','highlands'):
            if k=='highlands':
                # Vertex channels on terrain represent noise fields, not pigment.
                ridge,fall,cut=a[3][:,:3].T
                height=np.clip((p[:,1]-18.)/115.,.0,1.)
                drift=np.clip((n[:,1]*.57+.25*ridge+.193*cut+.284*height-.33)*2.312,.0,1.)
                value=(.089+.131*drift)*(.87+.13*cut-.224*fall)
                c=np.column_stack([value*.773,value*.906,value*1.17,np.ones_like(value)])
                material=mat('Snowbound rock','798ba1','snow_02',.849,tint=True)
                pr=material.node_tree.nodes.get('Principled BSDF')
                pr.inputs['Emission Color'].default_value=(.181,.236,.327,1.)
                pr.inputs['Emission Strength'].default_value=.58
            else:material=coat('Steamglass')
            geo('Winter · '+k,p,n,tri,g,[material],rgb=c,scale=.033,frame=frame)
        elif k=='roads':
            world=np.array(obj['tr'],np.float32).reshape(3,4)
            p=p@world[:,:3].T+world[:,3]
            pts,mask=ground(p)
            geo('Ploughed service road',pts,displaced_normals(pts,tri),tri,g,[asphalt()],uv=planar(p,n,1.),rgb=mask)
        elif k in ('bridge','paving'):
            geo('Bridge treads' if k=='bridge' else 'Terrace',p,n,tri,g,[coat('Plinth')],frame=frame)
    for entry in plan['text']:
        if not entry['visible'] or entry['scope'] not in ('arcade','citadel','station','street','parking'):continue
        t=entry['value']
        m=mat('Lettering · '+''.join('%02x'%int(x*255) for x in entry['tint'][:3]),entry['tint'])
        face='brush' if entry.get('brush') else 'text'
        size=entry['size']*(1.03 if face=='brush' else .927)
        rows=t.split('\n')
        for i,part in enumerate(rows):
            offset=Matrix.Translation((0.,0.,((len(rows)-1)*.5-i)*size*1.086))
            label(g,part,size,m,matrix=trm(entry['tr'])@offset,face=face,depth=.00088)

def main():
    s=new_scene()
    blocks=coll('Municipal fabric')
    structure(coll('Surfaces, kiosks and name boards',blocks))
    fixtures(coll('Steelwork, furniture and windows',blocks))
    camera('Inspection',(8.658,1.61,116.971),(6.34,11.02,55.),58.)
    save(LIBRARY/'District.blend')
if __name__=='__main__':main()
