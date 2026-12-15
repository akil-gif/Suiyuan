extends Node3D
## World-space crystals. Crossing the wrap plane happens outside the visible
## envelope. The camera can turn, walk or warp without dragging the air along.
const FLAKE=preload("res://flakes.gdshader")
const LAYERS=[
	[8352,Vector4(13.,12.,.035,5.88),.0142],
	[25088,Vector4(38.,36.,3.8,17.85),.0159],
	[34944,Vector4(106.,82.,13.,50.),.0193]]
var states:Array[ShaderMaterial]=[]
var pieces:Array[MultiMeshInstance3D]=[]
var clock:=0.
var advection:=Vector2.ZERO
var roofs:ImageTexture
var bounds:=Vector4.ZERO
var wind:=Vector2(.381,.133)
var intensity:=.35
var supply:=1.
var fleet:Array=[]

func _load_grid()->void:
	var f:=FileAccess.open("res://models/shelter.syd",FileAccess.READ)
	if not f or f.get_length()<24:
		push_error("Missing snow interception data")
		return
	var w:=f.get_32()
	var h:=f.get_32()
	bounds=Vector4(f.get_float(),f.get_float(),f.get_float(),f.get_float())
	if w*h*2!=f.get_length()-24 or w<8 or h<8:
		push_error("Invalid snow interception data")
		return
	var height:=Image.create_from_data(w,h,false,Image.FORMAT_RH,f.get_buffer(w*h*2))
	roofs=ImageTexture.create_from_image(height)

func setup()->void:
	_load_grid()
	var random:=RandomNumberGenerator.new()
	random.seed=7743821
	for k in LAYERS.size():
		var layer:Array=LAYERS[k]
		var draw:=MultiMeshInstance3D.new()
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		var mesh:=QuadMesh.new()
		var mat:=ShaderMaterial.new()
		mat.shader=FLAKE
		mat.set_shader_parameter("limits",layer[1])
		mat.set_shader_parameter("diameter",layer[2])
		mat.set_shader_parameter("shell",float(k))
		mat.set_shader_parameter("intercepts",roofs)
		mat.set_shader_parameter("parcel",bounds)
		mesh.material=mat
		mm.mesh=mesh
		mm.instance_count=layer[0]
		var data:=PackedFloat32Array()
		data.resize(mm.instance_count*16)
		for j in mm.instance_count:
			var base:=j*16
			data[base]=1.
			data[base+5]=1.
			data[base+10]=1.
			for i in 4:data[base+12+i]=random.randf()
		mm.buffer=data
		mm.custom_aabb=AABB(Vector3(-500.,-60.,-500.),Vector3(1000.,350.,1000.))
		draw.multimesh=mm
		draw.name=["Near snow","Street snow","Distant snow"][k]
		draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		draw.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		draw.ignore_occlusion_culling=true
		draw.sorting_offset=1.-k*3.
		add_child(draw)
		pieces.append(draw)
		states.append(mat)

func budget(low:bool,temporal:bool=false)->void:
	for j in pieces.size():
		states[j].set_shader_parameter("history_filter",1. if temporal else .0)
		var mm:=pieces[j].multimesh
		mm.visible_instance_count=int(mm.instance_count*([.913,.731,.518][j] if low else 1.))

func _cab(index:int)->Vector4:
	if index>=fleet.size():return Vector4(9999.,9999.,1.,0.)
	var tr:Transform3D=fleet[index].global_transform
	return Vector4(tr.origin.x,tr.origin.z,tr.basis.x.x,tr.basis.x.z)

func fall(dt:float,cold:float,energy:float)->void:
	clock+=dt
	intensity=move_toward(intensity,cold,.52*dt)
	supply=energy
	var gust:=sin(clock*.484)+.58*sin(clock*1.148+.336)+.239*cos(clock*1.89)
	wind=Vector2(.184+intensity*(.866+intensity*1.426)+(.144+.38*intensity)*gust,
		.062+.117*sin(.341*clock)+.217*intensity*cos(.841*clock))
	advection+=wind*dt
	var vans:=[_cab(0),_cab(1),_cab(2)]
	for mat in states:
		mat.set_shader_parameter("elapsed",clock)
		mat.set_shader_parameter("drift",advection)
		mat.set_shader_parameter("wind",wind)
		mat.set_shader_parameter("storm",intensity)
		mat.set_shader_parameter("power",energy)
		mat.set_shader_parameter("t1",vans[0])
		mat.set_shader_parameter("shuttle",vans[1])
		mat.set_shader_parameter("line",vans[2])
