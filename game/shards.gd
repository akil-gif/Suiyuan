extends RefCounted
## Independent 4 mm edge chips, seed stable across save/reload.
const UP:=Vector3.UP
static var glass:StandardMaterial3D
static var splinters:Array[ArrayMesh]=[]

static func _triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,colour:Color)->void:
	var normal:=(b-a).cross(c-a).normalized()
	st.set_normal(normal)
	st.set_color(colour)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)

static func _sliver(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
	var normal:=(b-a).cross(c-a).normalized()*.004
	var tint:=Color(.364,.598,.666,.142)
	var edge:=Color(.457,.732,.742,.558)
	_triangle(st,a,b,c,tint)
	_triangle(st,a+normal,c+normal,b+normal,tint)
	for pair:Array in [[a,b],[b,c],[c,a]]:
		var l:Vector3=pair[0]
		var r:Vector3=pair[1]
		_triangle(st,l,l+normal,r,edge)
		_triangle(st,l+normal,r+normal,r,edge)

static func _sheet()->SurfaceTool:
	if not glass:
		glass=StandardMaterial3D.new()
		glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.cull_mode=BaseMaterial3D.CULL_DISABLED
		glass.vertex_color_use_as_albedo=true
		glass.roughness=.092
		glass.metallic_specular=.67
		glass.metallic=.131
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(glass)
	return st

static func remains(host:Node3D,part:Dictionary)->Node3D:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(part.key)
	var st:=_sheet()
	var half_width:float=part.span*.5
	var h:float=part.head-part.sill
	for s:float in [-1.,1.]:
		# Larger pieces stay in the putty at the corners. Across an open
		# edge, alternate bare sections and clusters with unequal lengths.
		for edge in 2:
			var a:=Vector3(-half_width,part.sill if s<0 else part.head,0.) if edge==0 else Vector3(s*half_width,part.sill,0.)
			var along:=Vector3.RIGHT if edge==0 else UP
			var inward:=-s*(UP if edge==0 else Vector3.RIGHT)
			var extent:float=part.span if edge==0 else h
			var cursor:=rng.randf_range(.0,.038)
			while cursor<extent-.031:
				var length:=minf(extent-cursor,rng.randf_range(.016,.147))
				var corner:=minf(cursor,extent-cursor-length)<.079
				var deep:=rng.randf_range(.037,.089) if corner else rng.randf_range(.004,.039)
				var left:=a+along*cursor
				var right:=left+along*length
				var tip:=left.lerp(right,rng.randf_range(.053,.95))+inward*deep
				var split:=tip.lerp(right,.318)+inward*rng.randf_range(-.003,.014)
				split.z+=rng.randf_range(-.006,.005)
				_sliver(st,left,tip,split)
				_sliver(st,left,split,right)
				cursor+=length+rng.randf_range(.001,.028 if corner else .216)
		for i in 19:
			var z:=s*rng.randf_range(.45,1.237)
			var center:=Vector3(rng.randf_range(-half_width,half_width),.062 if z<0. else .019,z)
			var basis:=Basis(UP,rng.randf()*TAU)
			var r:=rng.randf_range(.013,.054)
			_sliver(st,center+basis.x*r,center-basis.x*r,center+basis.z*r*.71+UP*.004)
	var obj:=MeshInstance3D.new()
	obj.mesh=st.commit()
	obj.visibility_range_end=24.
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.transform=Transform3D(Basis(UP,part.yaw),part.p)
	host.add_child(obj)
	return obj

static func burst(host:Node3D,part:Dictionary,point:Vector3,normal:Vector3,loose:Array[Dictionary])->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(point)
	var face:=Basis(UP,part.yaw)
	while splinters.size()<6:
		var st:=_sheet()
		var r:=.012+.006*splinters.size()
		_sliver(st,Vector3(-r,-r*.79,0.),Vector3(r,-r*.46,.0),Vector3(rng.randf_range(-r,r),r*1.38,0.))
		splinters.append(st.commit())
	for i in mini(22,52-loose.size()):
		var body:=RigidBody3D.new()
		var k:=rng.randi_range(0,splinters.size()-1)
		var obj:=MeshInstance3D.new()
		obj.mesh=splinters[k]
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(obj)
		var col:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=Vector3(.022+.008*k,.023+.01*k,.009)
		col.shape=box
		body.add_child(col)
		body.collision_layer=0
		body.collision_mask=1
		body.mass=.012
		body.continuous_cd=true
		var direction:=-1. if i%4 else 1.
		var p:Vector3=part.p+face*Vector3(part.span*rng.randf_range(-.443,.443),rng.randf_range(part.sill+.057,part.head-.057),.0)
		body.transform=Transform3D(face,p.lerp(point,.28)+normal*.037*direction)
		body.linear_velocity=normal*direction*rng.randf_range(.47,2.58)+face.x*rng.randf_range(-.84,.84)+UP*rng.randf_range(-.67,1.07)
		body.angular_velocity=Vector3(rng.randfn(0.,8.),rng.randfn(0.,7.),rng.randfn(0.,9.))
		host.add_child(body)
		loose.append({"body":body,"ttl":rng.randf_range(1.91,3.17)})
