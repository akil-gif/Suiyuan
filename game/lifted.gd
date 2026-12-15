extends MeshInstance3D
## Three live strands. Control points are in the diner's space. The same
## centrelines go to Cycles as bevelled curves, with no flipbook or cards.
const LENGTHS:=[.0832,.1091,.0718]
const COUNT:=19
const SIDES:=9
const RADIUS:=.00164
var paths:=PackedVector3Array()
var amount:=0.
var surface:ShaderMaterial
static var noodles:ArrayMesh
static func build()->ArrayMesh:
	if noodles:return noodles
	var a:Array=[]
	a.resize(Mesh.ARRAY_MAX)
	var p:=PackedVector3Array()
	var tri:=PackedInt32Array()
	var uv:=PackedVector2Array()
	for j in LENGTHS.size():
		for k in COUNT:
			var start:=p.size()
			for side in SIDES:
				var angle:=TAU*side/SIDES
				p.append(Vector3(cos(angle),sin(angle),float(k+j*COUNT)))
				uv.append(Vector2(side/float(SIDES),k/float(COUNT-1)))
				if k==0:continue
				var x:=start+side
				var y:=start+(side+1)%SIDES
				tri.append_array(PackedInt32Array([x-SIDES,x,y,y,y-SIDES,x-SIDES]))
	a[Mesh.ARRAY_VERTEX]=p
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_INDEX]=tri
	noodles=ArrayMesh.new()
	noodles.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	return noodles

func prepare()->void:
	name="LiftedNoodles"
	surface=ShaderMaterial.new()
	surface.shader=preload("res://lifted.gdshader")
	surface.set_shader_parameter("radius",RADIUS)
	mesh=build()
	paths.resize(LENGTHS.size()*COUNT)
	material_override=surface
	visibility_range_end=16.
	custom_aabb=AABB(Vector3(-.55,.55,.0),Vector3(1.1,1.1,.83))
	visible=false

func pose(root:Transform3D,stick:Transform3D,tip:Vector3,carrying:float,bite:float,bowl:Vector3)->void:
	# Counter-rotate the wrist so gravity, bowl and lips remain in actor space.
	transform=root.affine_inverse()
	var axis:=root.basis*stick.basis.z
	var side:=root.basis*stick.basis.y
	var hang:=tip-axis*.0061
	var distance:=Vector2(hang.x-bowl.x,hang.z-bowl.z).length()
	var height:=hang.y-bowl.y
	amount=carrying
	visible=amount>.004
	if not visible:
		paths.fill(hang)
		return
	# Feed the free ends out of the bowl until the lift clears its rim.
	var drag:=1.-smoothstep(.014,.146,height)
	var lift:=smoothstep(.0,.58,bite)
	var sway:=Vector3(-.006,.0,.0085)*sin(bite*7.9-.48)*lift
	for i in LENGTHS.size():
		var len:float=minf(LENGTHS[i],maxf(.012,height+.011))*amount
		if distance>.064 and height<.148:len=minf(len,maxf(.001,height-.029))
		var start:=hang+axis*(i-1)*.00368
		for j in COUNT:
			var t:=float(j)/(COUNT-1)
			var drift:=sway*(t*t)+side*(i-1)*.0039*t
			var ripple:=.00144*sin(i*3.17+t*10.8-bite*8.2)*t
			var p:=start+Vector3.DOWN*len*t+(drift+side*ripple+axis*(.00174*sin(t*13.+2.3*i)*t))*amount
			var to_bowl:=Vector3(bowl.x-p.x,0.,bowl.z-p.z)
			if drag>0. and to_bowl.length()>.071:p+=to_bowl.normalized()*(to_bowl.length()-.071)*drag*t*t
			paths[i*COUNT+j]=p
	if visible:
		surface.set_shader_parameter("line",paths)
		surface.set_shader_parameter("fade",smoothstep(.0,.119,amount))
