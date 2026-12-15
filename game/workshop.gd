extends RefCounted
## Compact batches evaluated by Blender 4.5 from the editable sources.
## Positions are in metres, Y up. Source mesh colours are in sRGB.
const Kit=preload("res://kit.gd")
const PATH="res://models/"
const FINISH=preload("res://workshop.gdshader")
const SURFACES={
	"OakBrown":[17,"rough_wood"],"OakDark":[17,"rough_wood"],"OakHoney":[17,"rough_wood"],"Page":[16,"worn_cracked_plaster"],
	"PitchPine":[18,"rough_wood"],"Crazed":[12,"worn_cracked_plaster"],"DadoGreen":[10,"worn_cracked_plaster"],
	"QuiltBlue":[8,"poly_wool_herringbone"],"QuiltBinding":[8,"denim_fabric_06"],"Kilim":[8,"wool_boucle"],
	"KilimBorder":[8,"wool_boucle"],"KilimInk":[8,"wool_boucle"],"Shade":[13,"rusty_painted_metal"],"Chintz":[8,"poly_wool_herringbone"],
	"HX Iron":[1,"metal_plate_02",.231],"HX Body":[13,"rusty_painted_metal"],"HX Vermilion":[13,"rusty_painted_metal"],
	"HX Zinc":[1,"metal_plate_02",.121],"HX Spun":[1,"metal_plate_02",.063],"HX Oxide":[1,"rust_coarse_01",.807],
	"HX Brass":[1,"metal_plate_02",.139],"HX Bronze":[1,"metal_plate_02",.237],"HX Enamel":[13,"metal_plate_02"],
	"HX Black":[6,"metal_plate_02"],"HX Paper":[16,"metal_plate_02"],"HX Pearl":[16,"metal_plate_02"],
	"HX Mask":[16,"metal_plate_02"],"HX Dip":[16,"metal_plate_02"],
	"SnowFir":[11,"rough_wood"],"DampFir":[11,"rough_wood"],"Larch":[11,"rough_wood"],
	"TableOak":[18,"rough_wood"],"Milled":[2,"rough_wood"],"GlazeGreen":[10,"rough_wood"],
	"Blackboard":[15,"concrete_wall_004"],"OldOchre":[12,"worn_cracked_plaster"],
	"SlateBlue":[14,"metal_plate_02"],"Pottery":[14,"metal_plate_02"],
	"Shell":[13,"metal_plate_02"],"Brushed":[1,"metal_plate_02",.097],
	"Oxblood":[13,"rusty_painted_metal"],"EnamelGreen":[13,"rusty_painted_metal"],"GlassBulb":[7,"metal_plate_02",3.38],
	"Cut":[2,"rough_wood"],"RustBrick":[0,"worn_cracked_plaster"],"Brick":[0,"brick_wall_07"],"Lime":[0,"worn_cracked_plaster"],"Cast":[0,"chipped_concrete"],
	"Mortar":[0,"red_brick_plaster_patch_02"],"Slab":[0,"concrete_slab_wall_02"],
	"Plinth":[0,"concrete_floor_worn_02"],"Pavers":[0,"concrete_pavement_03"],
	"Shutter":[1,"painted_metal_shutter"],"Roof":[1,"worn_corrugated_iron"],
	"Steel":[1,"metal_plate_02"],"Seam":[1,"metal_plate_02"],"Silver":[1,"metal_plate_02",.18],
	"Paint":[1,"rusty_painted_metal"],"Blue":[1,"rusty_painted_metal"],"Oxide":[1,"rust_coarse_01",.91],
	"Coach":[1,"rusty_painted_metal",.31],"CoachBlue":[1,"rusty_painted_metal",.31],"Gold":[1,"metal_plate_02",.21],
	"Timber":[2,"rough_wood"],"Boards":[2,"weathered_brown_planks"],
	"Leaf":[8,"denim_fabric_06"],"Snow":[3,"snow_02"],"Snowbank":[9,"snow_02"],"Ice":[4,"snow_02"],"Warm":[5,"metal_plate_02",.65],
	"Cool":[5,"metal_plate_02",.027],"BlackGlass":[5,"metal_plate_02",.007],
	"Steamglass":[5,"metal_plate_02",.535],"Shadow":[6,"metal_plate_02"],"Rubber":[6,"brown_leather"],
	"Filament":[7,"metal_plate_02",3.4],"Heat":[7,"metal_plate_02",2.99],"Amber":[7,"metal_plate_02",1.58],
	"Linen":[8,"wool_boucle"],"Felt":[8,"denim_fabric_06"],"Bluecloth":[8,"poly_wool_herringbone"],
	"Redcloth":[8,"denim_fabric_06"],"Harness":[8,"brown_leather"],"Leather":[8,"brown_leather"]}
static var materials:Dictionary={}
static var models:Dictionary={}
static var occluders:Dictionary={}
static var depth_material:StandardMaterial3D

## The market spans many individual light volumes. The visible batch remains
## intact. For the shadow pass, reject remote groups before drawing them. An
## edited Blender export falls back to its own geometry until re-indexed.
static func _shadow_cells(key:String)->Array:
	if occluders.has(key):return occluders[key]
	occluders[key]=[]
	var file_name:=PATH+key+".shadows.bin"
	if not FileAccess.file_exists(file_name):return []
	var stream:=FileAccess.open(file_name,FileAccess.READ)
	if stream==null or stream.get_32()!=0x53484331:return []
	var number:=stream.get_32()
	if number<1 or number>256:return []
	if stream.get_buffer(32).hex_encode()!=FileAccess.get_sha256(PATH+key+".syb"):return []
	if not depth_material:
		depth_material=StandardMaterial3D.new()
		depth_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	var parts:Array[ArrayMesh]=[]
	for i in number:
		var n:=stream.get_32()
		var count:=stream.get_32()
		if n<3 or count%3!=0 or stream.get_position()+n*24+count*4>stream.get_length():return []
		var a:Array=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=stream.get_buffer(n*12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=stream.get_buffer(n*12).to_vector3_array()
		a[Mesh.ARRAY_INDEX]=stream.get_buffer(count*4).to_int32_array()
		var part:=ArrayMesh.new()
		part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		part.surface_set_material(0,depth_material)
		parts.append(part)
	if stream.get_position()!=stream.get_length():return []
	occluders[key]=parts
	return parts

static func surface(key:String)->Material:
	if key.begins_with("Stove_"):
		if not materials.has(key):
			var items:=["Bamboo","Brass","Bubble","Dough","Edge","Fuel","Gap","Heart","Inside","Leek","Patina","Polish","Smut","Stockliquid","Tea","Wood","Stock"]
			var index:=items.find(key.trim_prefix("Stove_"))
			assert(index>=0,key)
			var metal:=ShaderMaterial.new()
			metal.resource_name=key
			metal.shader=preload("res://foundry.gdshader")
			metal.set_shader_parameter("alloy",index)
			materials[key]=metal
		return materials[key]
	if key=="Enamel":return load("res://equipment.gd").finish()
	if materials.has(key):return materials[key]
	if key=="GaugeGlass":
		var lens:=StandardMaterial3D.new()
		lens.resource_name=key
		lens.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		lens.albedo_color=Color(.93,.96,1.,.057)
		lens.roughness=.114
		lens.metallic_specular=.486
		materials[key]=lens
		return lens
	if key in ["ClearPane","MistPane","ClearRoof"]:
		var glass:=ShaderMaterial.new()
		glass.resource_name=key
		glass.shader=preload("res://fenestra.gdshader")
		glass.set_shader_parameter("grime",Kit.texture("rust_coarse_01","Diffuse"))
		glass.set_shader_parameter("ice",Kit.texture("snow_02","Diffuse"))
		glass.set_shader_parameter("noise_map",Kit._material.get_shader_parameter("grain"))
		glass.set_shader_parameter("mist",1. if key=="MistPane" else .0)
		glass.set_shader_parameter("roof",key=="ClearRoof")
		materials[key]=glass
		return glass
	if key in ["Supper","Bamboo"]:
		var dish:=ShaderMaterial.new()
		dish.resource_name=key
		dish.shader=preload("res://supper.gdshader")
		dish.set_shader_parameter("is_bamboo",key=="Bamboo")
		dish.set_shader_parameter("timber",Kit.texture("rough_wood","Diffuse"))
		dish.set_shader_parameter("micro",Kit.texture("rough_wood","nor_gl"))
		dish.set_shader_parameter("stains",Kit.texture("rust_coarse_01","Diffuse"))
		dish.set_shader_parameter("brushed",Kit.texture("metal_plate_02","nor_gl"))
		materials[key]=dish
		return dish
	if not SURFACES.has(key):
		push_error("Missing surface: "+key)
		return load("res://equipment.gd").finish()
	var row:Array=SURFACES[key]
	var m:=ShaderMaterial.new()
	m.shader=preload("res://snowbank.gdshader") if key=="Snowbank" else FINISH
	m.resource_name=key
	Kit.bind_maps(m,"skin",row[1])
	m.set_shader_parameter("grime",Kit.texture("rust_coarse_01","Diffuse"))
	m.set_shader_parameter("freeze",Kit.texture("snow_03" if key=="Snowbank" else "snow_02","Diffuse"))
	m.set_shader_parameter("noise_map",Kit._material.get_shader_parameter("grain"))
	if key!="Snowbank":m.set_shader_parameter("coating",row[0])
	if row.size()>2:m.set_shader_parameter("patina" if row[0]==1 else "watt",row[2])
	materials[key]=m
	return m

static func power(v:float)->void:
	for key:String in ["Warm","Cool","Steamglass","Filament","Amber","Heat","GlassBulb"]:
		if materials.has(key):materials[key].set_shader_parameter("supply",v)

static func has(key:String)->bool:
	return FileAccess.file_exists(PATH+key+".syb")

static func mesh(key:String)->ArrayMesh:
	if models.has(key):return models[key]
	var f:=FileAccess.open(PATH+key+".syb",FileAccess.READ)
	if not f or f.get_32()!=0x53594231:
		push_error("Cannot open Blender mesh "+key)
		return null
	var count:=f.get_32()
	if count<1 or count>128:return null
	var result:=ArrayMesh.new()
	result.resource_name=key
	for j in count:
		var s:=f.get_32()
		var v:=f.get_32()
		var n:=f.get_32()
		if s<1 or s>96 or v<3 or n%3!=0 or f.get_position()+s+v*56+n*4>f.get_length():
			push_error("Invalid geometry data "+key)
			return null
		var token:=f.get_buffer(s).get_string_from_utf8()
		var a:Array=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=f.get_buffer(v*12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=f.get_buffer(v*12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV]=f.get_buffer(v*8).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2]=f.get_buffer(v*8).to_vector2_array()
		a[Mesh.ARRAY_COLOR]=f.get_buffer(v*16).to_color_array()
		a[Mesh.ARRAY_INDEX]=f.get_buffer(n*4).to_int32_array()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		result.surface_set_name(j,token)
		result.surface_set_material(j,surface(token))
	if f.get_position()!=f.get_length():return null
	models[key]=result
	return result

static func place(host:Node3D,key:String,at:Vector3=Vector3.ZERO,limit:float=.0,shadows:bool=true)->MeshInstance3D:
	var m:=mesh(key)
	if not m:return null
	var obj:=MeshInstance3D.new()
	obj.name=key
	obj.mesh=m
	obj.position=at
	obj.visibility_range_end=limit
	var cells:=_shadow_cells(key) if shadows else []
	if not shadows or not cells.is_empty():
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part:ArrayMesh in cells:
		var caster:=MeshInstance3D.new()
		caster.mesh=part
		caster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		caster.visibility_range_end=limit
		caster.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		obj.add_child(caster)
	host.add_child(obj)
	return obj
