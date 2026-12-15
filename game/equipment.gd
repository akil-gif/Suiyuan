extends MeshInstance3D
const Rig:=preload("res://rig.gd")
const Forms:=preload("res://forms.gd")
const Kit:=preload("res://kit.gd")
const Workshop:=preload("res://workshop.gd")
const U:=Vector3.UP
var pair:Array[MeshInstance3D]=[]
var bite:=0.
const Jig:=preload("res://utensils.gd")
var opening:=0.
var hand:MeshInstance3D
const Course=preload("res://lifted.gd")
var wheat:Course
var bowl:=Vector3.ZERO
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
var kind:=""
var is_board:=false
var is_meal:=false
static var wear:ShaderMaterial
static var cache:Dictionary={}

static func finish()->ShaderMaterial:
	if wear==null:
		wear=ShaderMaterial.new()
		wear.shader=preload("res://enamel.gdshader")
		Kit.bind_maps(wear,"panel","rusty_painted_metal")
		Kit.bind_maps(wear,"cloth","denim_fabric_06")
		Kit.bind_maps(wear,"plank","weathered_brown_planks")
		wear.set_shader_parameter("stain",Kit.texture("rust_coarse_01","Diffuse"))
		wear.set_shader_parameter("salt",Kit.texture("snow_03","Diffuse"))
	return wear

func prepare(job:String)->void:
	kind=job
	is_board=job in ["clipboard","photo"]
	is_meal=job in ["dine","eat","supper","savour"]
	if is_meal:
		wheat=Course.new()
		add_child(wheat)
		wheat.prepare()
		bowl=Vector3(.0,.833,.527)
		if job=="dine":bowl=Vector3(.044228,1.088,.546211)
		if job=="eat":bowl=Vector3(-.007233,1.088,.547952)
		for side in 2:
			var item:=Workshop.place(self,"Chopstick",Vector3.ZERO,16.,true)
			pair.append(item)
		return
	if not cache.has(kind):
		var form:=Forms.new()
		if is_board:
			var photo:=job=="photo"
			form.tag=Vector2(6,0)
			form.pigment=Color("523f2f")
			form.box(Vector3.ZERO,Vector3(.276,.01,.203),.004)
			form.pigment=Color("e1c7a2")
			form.box(U*.006,Vector3(.251,.003,.178))
			if photo:
				form.pigment=Color("937859")
				form.box(U*.008,Vector3(.23,.001,.148))
				form.pigment=Color("47311d")
				for i in 6:
					form.box(Vector3(i*.042-.107,.009,.01),Vector3(.028,.001,.018+.07*absf(sin(4.718*i))))
				for s:float in [-1.,1.]:
					form.orb(Vector3(.028*s,.01,-.036),Vector3(.022,.001,.031),5,10)
					form.orb(Vector3(.028*s,.01,-.001),Vector3(.014,.001,.018),5,10)
			else:
				form.pigment=Color("4d5146")
				for i in 11:
					form.box(Vector3(0,.008,i*.013-.069),Vector3(.211,.001,.0014))
				for i in 5:form.box(Vector3(-.107+i*.053,.0081,-.004),Vector3(.001,.001,.13))
				form.pigment=Color("822014")
				form.line(Vector3(-.049,.009,-.055),Vector3(-.049,.01,-.055),.016,.016,14)
				form.tag=Vector2(2.,.0)
				form.pigment=Color("938e7e")
				form.box(Vector3(0,.012,.087),Vector3(.097,.016,.034),.004)
				form.pigment=Color("dc9643")
				form.line(Vector3(.112,.014,.067),Vector3(.091,.014,-.068),.004,.004,7)
		elif job=="repair":
			form.tag=Vector2(2.,0.)
			form.pigment=Color("7f8281")
			form.line(Z*-.087,Z*.161,.012,.009)
			form.line(Z*.132-U*.056,Z*.132+U*.044,.019,.019,9)
			form.pigment=Color("592c17")
			form.line(Z*-.081,Z*.053,.018,.018,9)
		elif job=="luggage":
			form.tag=Vector2(3.,0.)
			form.pigment=Color("765640")
			form.box(-U*.249,Vector3(.227,.35,.538),.03)
			form.pigment=Color("39251c")
			for s:float in [-1.,1.]:
				form.box(-U*.249+Z*.147*s,Vector3(.235,.363,.035),.007)
				form.line(-U*.087+Z*.063*s,Z*.062*s,.012,.012,8)
			form.line(Z*.065,-Z*.065,.014,.014,9)
			form.pigment=Color("af8f59")
			form.tag=Vector2(2.,0.)
			for s:float in [-1.,1.]:form.box(-U*.163+Z*.147*s-X*.121,Vector3(.012,.048,.041),.003)
		elif job=="carry":
			form.tag=Vector2(4.,0.)
			form.pigment=Color("916a3b")
			for j in 3:
				for s:float in [-1.,1.]:
					form.box(U*.059*j+Z*.128*s,Vector3(.424,.049,.022),.005)
					form.box(U*.059*j+X*.204*s,Vector3(.018,.049,.25),.004)
			for dz:float in [-1.,1.]:
				for dx:float in [-1.,1.]:form.box(Vector3(dx*.181,.062,dz*.109),Vector3(.018,.177,.017))
			form.box(-U*.041,Vector3(.419,.024,.272))
		if form.points.is_empty():return
		cache[kind]=form.mesh()
	mesh=cache[kind]
	material_override=finish()
	visibility_range_end=24.
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func tips()->Vector3:
	var center:=Vector3.ZERO
	for item in pair:center+=item.transform*Vector3(0,0,.174)
	return transform*(center*.5)

func _serve(skeleton:Skeleton3D)->void:
	var act:=skeleton.get_bone_pose_rotation(Rig.L_FINGERS).get_euler()
	bite=clampf(-act.z/.63,.0,1.)
	opening=clampf(act.y/.52,.0,1.)
	transform=skeleton.get_bone_global_pose(Rig.L_HAND)
	# Lower bamboo rests at the web of the thumb and ring finger.
	# A single revolute joint is driven by the opposing fingertips.
	var base:=Basis(Jig.SEP,Jig.PIN,Jig.D)
	var upper:=Basis(Jig.PIN,Jig.TILT+opening*Jig.OPEN)*base
	pair[0].transform=Transform3D(base,Jig.LOW+base.z*(Jig.REACH-.174))
	pair[1].transform=Transform3D(upper,Jig.HIGH+upper.z*(Jig.UPPER-.174))
	wheat.pose(transform,pair[0].transform,tips(),clampf(act.x/.49,.0,1.),bite,bowl)
	if hand:
		var index:int=hand.mesh.get_blend_shape_count()-1
		if index>=0 and hand.mesh.get_blend_shape_name(index)==&"PinchOpen":
			hand.set_blend_shape_value(index,opening)

func follow(skeleton:Skeleton3D)->void:
	if is_meal:
		_serve(skeleton)
		return
	if not mesh:return
	var l:=skeleton.get_bone_global_pose(Rig.L_FINGERS).origin
	var r:=skeleton.get_bone_global_pose(Rig.R_FINGERS).origin
	if is_board or kind=="carry":
		position=(l+r)*.5+U*.021
		rotation=Vector3(-.71 if is_board else 0.,.0,clampf((l.y-r.y)*2.,-.18,.18))
	elif kind=="repair":
		position=l-U*.012
		rotation=Vector3(.118,-.48,.08)
	elif kind=="luggage":
		position=r-X*.035
		rotation=Vector3(.019,.03,.01)
