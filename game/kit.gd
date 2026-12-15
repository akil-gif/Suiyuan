extends RefCounted

# Small meshes share one draw per cell. Pivot locations and physics are in the parent's space.
static var _meshes: Dictionary = {}
static var _material: ShaderMaterial
enum Finish {OAK, BRICK, TIN, PLASTER, SOIL, TILE, SLAB, GRATE}
static var _finishes: Dictionary={}
const Lettering=preload("res://lettering.gd")
static var heat: float = 1.0
static var textures: Dictionary = {}
var host: Node3D
var chunks: Dictionary = {}
var bodies: Dictionary = {}
# Store handles to individual slots of destructible batches. Intact buildings
# still share draw calls with their neighbours.
var part:Dictionary={}

func _init(parent: Node3D) -> void:
	host = parent
	if _material == null:
		_material = ShaderMaterial.new()
		var s := Shader.new()
		s.code = FileAccess.get_file_as_string("res://weathered.gdshader")
		_material.shader = s
		var rng := FastNoiseLite.new()
		rng.frequency = 0.044
		rng.fractal_octaves = 5
		rng.seed = 83
		var noise := rng.get_seamless_image(256,256)
		noise.generate_mipmaps()
		_material.set_shader_parameter("grain",ImageTexture.create_from_image(noise))
		bind_maps(_material,"steel","metal_plate_02")
		bind_maps(_material,"oxidation","rust_coarse_01")
		bind_maps(_material,"stone","concrete_wall_004")
		bind_maps(_material,"wood","weathered_brown_planks")

# BC7 in GPU-native blocks, including authored mip levels. A working copy can
# fall back to the original JPEG set while the optional offline bake runs.
static func _surface(file:String)->Image:
	var path:=file.get_base_dir()+"/surfaces/"+file.get_file().get_basename()+".bcn"
	if not FileAccess.file_exists(path):return null
	var src:=FileAccess.open(path,FileAccess.READ)
	if src==null or src.get_length()<20 or src.get_32()!=0x53595032:return null
	var w:=src.get_32()
	var h:=src.get_32()
	var format:=src.get_32()
	var size:=src.get_32()
	if w<=0 or h<=0 or size!=src.get_length()-20:return null
	return Image.create_from_data(w,h,true,format as Image.Format,src.get_buffer(size))

static func texture(asset: String,channel: String) -> Texture2D:
	var file := "res://textures/%s_%s.jpg" % [asset,channel]
	if not textures.has(file):
		var bitmap:=_surface(file)
		if bitmap==null:
			bitmap=Image.load_from_file(file)
			assert(bitmap and not bitmap.is_empty(),file)
			bitmap.generate_mipmaps(channel=="nor_gl")
		textures[file]=ImageTexture.create_from_image(bitmap)
	return textures[file]

static func bind_maps(mat:ShaderMaterial, key:String, asset:String) -> void:
	for channel: String in ["Diffuse","nor_gl","Rough"]:
		mat.set_shader_parameter(key+"_"+channel,texture(asset,channel))

static func set_heat(v: float) -> void:
	heat = v
	if _material:
		_material.set_shader_parameter("power",v)

static func font() -> Font:
	return Lettering.text()

func clad(pos: Vector3,size: Vector3,color: Color,finish: int,rot: Vector3=Vector3.ZERO,solid: bool=false) -> void:
	var id:="b%d"%finish
	if not _finishes.has(id):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://cladding.gdshader")
		var scan: String=["rough_wood","brick_wall_07","worn_corrugated_iron","red_brick_plaster_patch_02",
			"farm_soil","anti_skid_tiles","concrete_floor_worn_02","metal_grate_rusty"][finish]
		bind_maps(mat,"surface",scan)
		mat.set_shader_parameter("surface_type",finish)
		mat.set_shader_parameter("grain",_material.get_shader_parameter("grain"))
		mat.set_shader_parameter("damage",texture("rust_coarse_01","Diffuse"))
		_finishes[id]=mat
		_meshes[id]=BoxMesh.new()
	_append(id,pos,size,color,rot,0.)
	if solid:
		var shape:=BoxShape3D.new()
		shape.size=size.abs()
		_collide(pos,rot,shape)

func box(pos: Vector3, size: Vector3, color: Color, rot: Vector3=Vector3.ZERO, solid: bool=false, glow: float=0.0) -> void:
	if not _meshes.has("b"):
		_meshes.b = BoxMesh.new()
	_append("b", pos, size, color, rot, glow)
	if solid:
		var shape := BoxShape3D.new()
		shape.size = size.abs()
		_collide(pos,rot,shape)

func cyl(pos: Vector3, radius: float, height: float, color: Color, rot: Vector3=Vector3.ZERO, solid: bool=false, glow: float=0.0, sides: int=12, top: float=-1.0) -> void:
	var ratio := 1.0 if top < 0 else snappedf(top/maxf(radius,0.0001),0.01)
	var id := "c%d_%.2f" % [sides,ratio]
	if not _meshes.has(id):
		var cm := CylinderMesh.new()
		cm.height = 1.0
		cm.bottom_radius = 1.0
		cm.top_radius = ratio
		cm.radial_segments = maxi(3,sides)
		cm.rings = 0
		_meshes[id] = cm
	_append(id,pos,Vector3(radius,height,radius),color,rot,glow)
	if solid:
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		_collide(pos,rot,shape)

func _cell(pos: Vector3) -> Vector2i:
	return Vector2i(floori((pos.x+24)/48.0),floori((pos.z+24)/48.0))

func _append(id: String, pos: Vector3, size: Vector3, color: Color, rot: Vector3, glow: float) -> void:
	var index := _cell(pos) if id.begins_with("b") else _cell(pos*.623)
	var small:=glow>.01 or (size.abs().length()<1.44 and minf(size.x,size.z)<.23)
	if id.begins_with("c") and minf(size.x,size.z)<.121: small=true
	var key := "%s@%s_%d" % [id,index,int(small)]
	if not chunks.has(key):
		chunks[key] = [id, [], [], small, []]
	var group: Array = chunks[key]
	if not part.is_empty():group[4].append([part,group[1].size()])
	group[1].append(Transform3D(Basis.from_euler(rot).scaled_local(size),pos))
	color.a = clampf(glow / 5.0,0.0,1.0)
	group[2].append(color)

func insert(m:ArrayMesh,t:Transform3D)->void:
	# Use the native Blender material slots. Keep a per-part instance handle so
	# that breaking one pane never removes another occupant's glass.
	var id:=m.resource_name
	_meshes[id]=m
	var key:="%s@%s"%[id,_cell(t.origin*2.)]
	if not chunks.has(key):chunks[key]=[id,[],[],false,[]]
	var group:Array=chunks[key]
	if not part.is_empty():group[4].append([part,group[1].size()])
	group[1].append(t)
	group[2].append(Color.WHITE)

func _collide(pos: Vector3, rot: Vector3, shape: Shape3D) -> void:
	var cell := _cell(pos)
	if not bodies.has(cell):
		var body := StaticBody3D.new()
		host.add_child(body)
		bodies[cell] = body
	var c := CollisionShape3D.new()
	c.shape = shape
	c.transform = Transform3D(Basis.from_euler(rot),pos)
	bodies[cell].add_child(c)
	if not part.is_empty():
		c.set_meta("section",part.key)
		part.shapes.append([c,c.transform])

func sign_text(text: String,pos: Vector3,yaw: float,height: float,color: Color) -> Label3D:
	var lab := Label3D.new()
	lab.font = font()
	lab.font_size = 96
	lab.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	lab.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
	lab.pixel_size = height / 96
	lab.text = text
	lab.modulate = color
	lab.outline_size = 0
	lab.position = pos
	lab.rotation.y = yaw
	lab.double_sided = false
	lab.no_depth_test = false
	lab.visibility_range_end = maxf(48.0,height*175.0)
	host.add_child(lab)
	if not part.is_empty():part.labels.append(lab)
	return lab

func flush() -> void:
	for group: Array in chunks.values():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _meshes[group[0]]
		mm.instance_count = group[1].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,group[1][i])
			mm.set_instance_color(i,group[2][i])
		for binding:Array in group[4]:
			var k:int=binding[1]
			binding[0].slots.append([mm,k,group[1][k],group[2][k]])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		if group[0].begins_with("Block_"):
			inst.visibility_range_end=84.
			if not group[0].begins_with("Block_Jamb") and not group[0].begins_with("Block_Light") and not group[0].begins_with("Block_Door"):
				inst.visibility_range_end=32.
			if group[0].begins_with("Block_Light"):
				inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:inst.material_override = _finishes.get(group[0],_material)
		if group[3]:
			inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if group[0].begins_with("c"):inst.visibility_range_end=84.
		host.add_child(inst)
	chunks.clear()
