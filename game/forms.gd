extends RefCounted
## Shared indexed geometry for irregular, close-up objects. Units in metres.
var points:=PackedVector3Array()
var normals:=PackedVector3Array()
var tex:=PackedVector2Array()
var info:=PackedVector2Array()
var indices:=PackedInt32Array()
var tag:=Vector2.ZERO
var pigment:=Color.WHITE
var colors:=PackedColorArray()

func point(v:Vector3,n:Vector3,uv:Vector2)->void:
	points.append(v)
	normals.append(n.normalized())
	tex.append(uv)
	info.append(tag)
	colors.append(pigment)

func grid(start:int,rows:int,cols:int,flip:bool=false)->void:
	for r in rows:
		for c in cols:
			var a:=start+r*(cols+1)+c
			var b:=a+cols+1
			if flip:
				indices.append_array(PackedInt32Array([a,b,a+1,a+1,b,b+1]))
			else:
				indices.append_array(PackedInt32Array([a,a+1,b,a+1,b+1,b]))

func stem(path:PackedVector3Array,r0:float,r1:float,sides:int=6)->void:
	var start:=points.size()
	var length:=path.size()-1
	var guide:=Vector3.FORWARD
	for j in length+1:
		var t:=float(j)/length
		var dir:=(path[mini(j+1,length)]-path[maxi(0,j-1)]).normalized()
		if absf(dir.dot(guide))>.999:guide=Vector3.UP if absf(dir.y)<.9 else Vector3.RIGHT
		var tangent:=guide.cross(dir).normalized()
		guide=dir.cross(tangent).normalized()
		for i in sides+1:
			var f:=float(i)/sides
			var n:=tangent*cos(f*TAU)+guide*sin(f*TAU)
			point(path[j]+n*lerpf(r0,r1,t),n,Vector2(f,t))
	grid(start,length,sides,true)

func line(a:Vector3,b:Vector3,r0:float,r1:float,sides:int=6)->void:
	stem(PackedVector3Array([a,b]),r0,r1,sides)

func orb(center:Vector3,size:Vector3,stacks:int=8,slices:int=12,lobe:float=.0)->void:
	var start:=points.size()
	for j in stacks+1:
		var t:=float(j)/stacks
		var phi:=(t-.5)*PI
		for i in slices+1:
			var u:=float(i)/slices
			var k:=u*TAU
			var n:=Vector3(cos(k)*cos(phi),sin(phi),sin(k)*cos(phi))
			var p:=n*(1.+lobe*cos(5.*k)*cos(phi))
			p.y-=lobe*2.7*pow(maxf(0.,n.y),14.)
			point(center+size*p,n/size,Vector2(u,t))
	grid(start,stacks,slices)

# A local radius is shared across the edges and corners, so broad painted
# panels still pick up a narrow reflection when seen at grazing incidence.
func box(center:Vector3,size:Vector3,radius:float=.0,rot:Vector3=Vector3.ZERO)->void:
	var bounds:=size.abs()*.5
	var inside:=bounds-Vector3.ONE*minf(radius,minf(bounds.x,minf(bounds.y,bounds.z))*.924)
	var turn:=Basis.from_euler(rot)
	for axis in 3:
		var a:=(axis+1)%3
		var b:=(axis+2)%3
		for sign_axis:float in [-1.,1.]:
			var start:=points.size()
			var plane:=Vector3.ZERO
			plane[axis]=sign_axis
			var steps:=1 if radius<.0001 else 5
			for j in steps+1:
				for i in steps+1:
					var v:=plane*bounds
					if steps>1:
						var u:float=[-1.,-.704,0.,0.,.704,1.][i]
						var w:float=[-1.,-.704,0.,0.,.704,1.][j]
						v[a]=inside[a]*(-1. if i<3 else 1.)+(bounds[a]-inside[a])*u
						v[b]=inside[b]*(-1. if j<3 else 1.)+(bounds[b]-inside[b])*w
					else:
						v[a]=bounds[a]*(i*2.-1.)
						v[b]=bounds[b]*(j*2.-1.)
					var base:=v.clamp(-inside,inside)
					var normal:=(v-base).normalized() if steps>1 else plane
					var pt:=base+normal*(bounds.x-inside.x) if steps>1 else v
					point(center+turn*pt,turn*normal,Vector2(v[a]/size[a]+.5,v[b]/size[b]+.5))
			grid(start,steps,steps,sign_axis>0.)
	
func mesh()->ArrayMesh:
	var arrays:Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=tex
	arrays[Mesh.ARRAY_TEX_UV2]=info
	arrays[Mesh.ARRAY_INDEX]=indices
	arrays[Mesh.ARRAY_COLOR]=colors
	var surface:=ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return surface

func attach(host:Node3D,mat:Material,location:Vector3=Vector3.ZERO,limit:float=0.,shade:bool=true)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.mesh=mesh()
	piece.material_override=mat
	piece.position=location
	piece.visibility_range_end=limit
	if not shade:piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(piece)
	return piece
