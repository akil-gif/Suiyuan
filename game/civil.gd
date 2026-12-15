extends "res://forms.gd"
## Chamfered, tapered sections for concrete castings, stone and utility iron.
## Offsets share one material across an entire street cell.
const Kit:=preload("res://kit.gd")
enum {STONE, CAST, SNOW, MORTAR, OXIDE, PAINT, AGGREGATE, PANEL, GLASS_ICE, BLACK}
static var coat:ShaderMaterial
var center:=Vector3.ZERO
var local:=Basis.IDENTITY

static func finish()->ShaderMaterial:
	if coat:return coat
	coat=ShaderMaterial.new()
	coat.shader=preload("res://civil_finish.gdshader")
	Kit.bind_maps(coat,"cast","chipped_concrete")
	Kit.bind_maps(coat,"facing","concrete_slab_wall_02")
	Kit.bind_maps(coat,"iron","metal_plate_02")
	coat.set_shader_parameter("oxidation",Kit.texture("rust_coarse_01","Diffuse"))
	coat.set_shader_parameter("salt",Kit.texture("snow_03","Diffuse"))
	coat.set_shader_parameter("noise_map",Kit._material.get_shader_parameter("grain"))
	return coat

func skin(t:int,tone:Color,shift:float=0.)->void:
	pigment=tone
	tag=Vector2(t,shift)

func space(origin:Vector3,angle:float=.0)->void:
	center=origin
	local=Basis(Vector3.UP,angle)

func beam(p:Vector3,size:Vector3,tone:Color,t:int=STONE,chamfer:float=.0,rot:Vector3=Vector3.ZERO)->void:
	skin(t,tone,fract_seed(p))
	box(center+local*p,size,chamfer,(local*Basis.from_euler(rot)).get_euler())

func tube(a:Vector3,b:Vector3,r:float,tone:Color,t:int=CAST,n:int=8)->void:
	skin(t,tone,fract_seed(a))
	line(center+local*a,center+local*b,r,r,n)

func pipe(path:PackedVector3Array,r:float,tone:Color,t:int=CAST,n:int=9)->void:
	skin(t,tone,fract_seed(path[0]))
	stem(Transform3D(local,center)*path,r,r,n)

func fract_seed(p:Vector3)->float:
	return fposmod(p.dot(Vector3(17.686,8.928,4.119)),1.)

# Build an eight-sided outline for each horizontal slice. Sharing the
# profile at the joint keeps sharp shadow breaks without intersecting boxes.
func _outline(p:Vector3,half:Vector2,bevel:float,damage:float)->PackedVector3Array:
	var a:=minf(half.x,half.y)*.96
	var b:=minf(bevel,a)
	var result:=PackedVector3Array()
	for i in 8:
		var x:float=-half.x if i in [0,5,6,7] else half.x
		var z:float=-half.y if i in [0,1,2,7] else half.y
		var amount:=minf(a,b*(1.+damage*sin(327.64+i*23.728+p.y*13.43)))
		if i in [0,1,4,5]:x-=signf(x)*amount
		else:z-=signf(z)*amount
		result.append(center+local*(p+Vector3(x,0.,z)))
	return result

func section(rows:Array,damage:float=.0,bottom:bool=true,top:bool=true)->void:
	var prev:=PackedVector3Array()
	for j in rows.size():
		var r:Array=rows[j]
		var band:=_outline(r[0],Vector2(r[1],r[2])*.5,r[3],damage)
		if j>0:
			for i in 8:
				var next:=(i+1)%8
				var a:=prev[i]
				var b:=prev[next]
				var c:=band[i]
				var d:=band[next]
				var n:=(c-a).cross(b-a).normalized()
				var normal:=(d-b).cross(d-c).normalized()
				var mixn:=(n+normal).normalized()
				var start:=points.size()
				point(a,n,Vector2(0.,0.))
				point(b,mixn,Vector2(1.,0.))
				point(c,mixn,Vector2(0.,1.))
				point(d,normal,Vector2(1.,1.))
				indices.append_array(PackedInt32Array([start,start+1,start+2,start+1,start+3,start+2]))
		if (j==0 and bottom) or (j==rows.size()-1 and top):
			var start:=points.size()
			for i in 8:
				var k:=i if j>0 else 7-i
				point(band[k],Vector3.UP if j>0 else Vector3.DOWN,Vector2(.5,.5))
			for i in range(1,7):
				indices.append_array(PackedInt32Array([start,start+i,start+i+1]))
		prev=band

func flagstone(p:Vector3,size:Vector3,edge:float,color:Color,m:int=STONE,worn:float=.48)->void:
	var bevel:=minf(edge,minf(size.x,minf(size.y,size.z))*.38)
	skin(m,color,fract_seed(p))
	section([[p-Vector3.UP*size.y*.5,size.x,size.z,bevel],
		[p+Vector3.UP*(size.y*.5-bevel),size.x,size.z,bevel*1.25],
		[p+Vector3.UP*size.y*.5,size.x-bevel*1.57,size.z-bevel*1.57,bevel]],worn,false)

func coin(p:Vector3,radius:float,height:float,colour:Color,m:int=CAST,n:int=30)->void:
	skin(m,colour,fract_seed(p))
	var world:=center+local*p
	var start:=points.size()
	for j in 2:
		for i in n+1:
			var a:=TAU*i/n
			var direction:=Vector3(cos(a),0.,sin(a))
			point(world+direction*radius+Vector3.UP*(j-.5)*height,direction,Vector2(float(i)/n,j))
	grid(start,1,n)
	start=points.size()
	point(world+Vector3.UP*height*.5,Vector3.UP,Vector2(.5,.5))
	for i in n+1:
		var a:=TAU*i/n
		point(world+Vector3(cos(a)*radius,height*.5,sin(a)*radius),Vector3.UP,Vector2(.5+.5*cos(a),.5+.5*sin(a)))
		if i>0:indices.append_array(PackedInt32Array([start,start+i,start+i+1]))

func build(host:Node3D,range_end:float=0.,shadows:bool=true)->MeshInstance3D:
	return attach(host,finish(),Vector3.ZERO,range_end,shadows)
