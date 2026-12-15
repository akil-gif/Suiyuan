extends RefCounted
const Rig:=preload("res://rig.gd")
const ROOT := "res://textures/people/"
const SKINS := ["middleage_male","young_female","old_male","middleage_female",
	"middleage_female","young_male","middleage_male","young_female",
	"young_male","old_female","middleage_male","young_female"]
const HAIRS := ["short04","braid01","short01","bob02","ponytail01","short02",
	"short01","bob02","short01","short04","short04","ponytail01"]
const FEMALE := [1,3,4,7,9,11]
const FACES := preload("res://faces.gdshader")
const SHAPES:=["Blink_L","Blink_R","LidTighten","BrowInner","BrowOuter_L","BrowOuter_R",
	"BrowKnit","CheekLift_L","CheekLift_R","LipPress","LipRound","LipWide","LipPart","MouthDown",
	"JawWidth","ChinLength","CheekBone","EyeSpacing","NoseBridge","NoseAla","FaceLength","MouthWidth","Asymmetry"]
static var textures := {}
static var heads := {}
static func _get_tex(name: String) -> Texture2D:
	if not textures.has(name):
		var img := Image.load_from_file(ROOT+name)
		img.generate_mipmaps()
		textures[name]=ImageTexture.create_from_image(img)
	return textures[name]

static func _read_sculpt(role:int,a:Array,count:int)->Dictionary:
	var stream:=FileAccess.open(ROOT+"face%02d.bin"%role,FileAccess.READ)
	if not stream or stream.get_32()!=0x53594633 or stream.get_32()!=count or stream.get_32()!=SHAPES.size():
		push_error("Missing facial controls or topology mismatch for %d"%role)
		return {}
	var total:=stream.get_32()
	if total<count*4 or total>count*(4+29*SHAPES.size()):
		push_error("Invalid controls byte count")
		return {}
	var raw:=stream.get_buffer(stream.get_length()-16).decompress(total,FileAccess.COMPRESSION_DEFLATE)
	if raw.size()!=total:
		push_error("Truncated facial controls")
		return {}
	var ofs:=count*4
	var jaw:=raw.slice(0,ofs).to_float32_array()
	var tags:PackedColorArray=a[Mesh.ARRAY_COLOR]
	for i in count:tags[i].b=jaw[i]
	a[Mesh.ARRAY_COLOR]=tags
	var sculpt:Dictionary={}
	for key:String in SHAPES:
		var shape:Array=[]
		shape.resize(Mesh.ARRAY_MAX)
		var changed:=raw.decode_u32(ofs)
		ofs+=4
		if changed>count or ofs+changed*28>total:
			push_error("Invalid sparse face target "+key)
			return {}
		var idx:=raw.slice(ofs,ofs+changed*4).to_int32_array()
		ofs+=changed*4
		for slot:int in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
			var values:=raw.slice(ofs,ofs+changed*12).to_vector3_array()
			ofs+=changed*12
			var full:PackedVector3Array=a[slot].duplicate()
			for j in changed:full[idx[j]]=values[j]
			shape[slot]=full
		sculpt[key]=shape
	return sculpt

static func _meal_grip(role:int,a:Array,count:int,which:String)->void:
	var grip:=FileAccess.open(ROOT+which+"%02d.bin"%role,FileAccess.READ)
	if not grip:
		push_error("Missing hand pose for %d"%role)
		return
	var first:=grip.get_32()
	var size:=grip.get_32()
	if first+size!=count or grip.get_length()!=8+24*size:
		push_error("Hand topology mismatch for %d"%role)
		return
	for slot:int in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
		var values:=grip.get_buffer(12*size).to_vector3_array()
		var full:PackedVector3Array=a[slot]
		for i in size:full[first+i]=values[i]
		a[slot]=full

static func _geometry(role: int,meal:bool=false) -> ArrayMesh:
	var key:=role+32 if meal else role
	if not heads.has(key):
		var data := FileAccess.open(ROOT+"actor%02d.bin"%role,FileAccess.READ)
		var count := data.get_32()
		var n := data.get_32()
		var a: Array=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=data.get_buffer(count*12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=data.get_buffer(count*12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV]=data.get_buffer(count*8).to_vector2_array()
		a[Mesh.ARRAY_COLOR]=data.get_buffer(count*16).to_color_array()
		a[Mesh.ARRAY_INDEX]=data.get_buffer(n*4).to_int32_array()
		var levels:Dictionary={}
		for distance:float in [.0055,.0125,.027]:
			var length:=data.get_32()
			levels[distance]=data.get_buffer(length*4).to_int32_array()
		if meal:_meal_grip(role,a,count,"grip")
		var sculpt:=_read_sculpt(role,a,count)
		if meal:
			var target:Array=[]
			target.resize(Mesh.ARRAY_MAX)
			for attr:int in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
				target[attr]=a[attr].duplicate()
			_meal_grip(role,target,count,"pinch")
			sculpt[&"PinchOpen"]=target
		Rig.weights(a,true)
		heads[key]=Rig.model(a,levels,sculpt,SHAPES.find("JawWidth"))
	return heads[key]

static func attach(body: MeshInstance3D, role: int, base: ShaderMaterial) -> MeshInstance3D:
	var face := MeshInstance3D.new()
	face.name="Head"
	face.mesh=_geometry(role,int(base.get_shader_parameter("style")) in [6,7])
	face.extra_cull_margin=.78
	var material:=ShaderMaterial.new()
	material.shader=FACES
	for prop: String in ["tint","pose","offset","style"]:
		material.set_shader_parameter(prop,base.get_shader_parameter(prop))
	material.set_shader_parameter("face_detail",base.get_shader_parameter("wardrobe"))
	material.set_shader_parameter("eye_center",[.0281,.0268,.0268,.0277,.0283,.0276,.0278,.0273,.0272,.0282,.0289,.0268][role])
	material.set_shader_parameter("skin_tex",_get_tex(SKINS[role]+".jpg"))
	material.set_shader_parameter("hair_tex",_get_tex(HAIRS[role]+".webp"))
	material.set_shader_parameter("detail_tex",_get_tex("detail.png"))
	material.set_shader_parameter("leather",base.get_shader_parameter("leather"))
	material.set_shader_parameter("shearling",preload("res://kit.gd").texture("wool_boucle","Diffuse"))
	material.set_shader_parameter("age",[.47,.12,.84,.43,.42,.18,.57,.09,.12,.83,.37,.23][role])
	material.set_shader_parameter("female",role in FEMALE)
	face.material_override=material
	body.add_child(face)
	return face
