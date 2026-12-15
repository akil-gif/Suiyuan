extends SceneTree
## Capture the editable base geometry and the assembly plan without
## rasterizing the viewport. All positions are in metres, Y up, -Z north.
const Game=preload("res://main.gd")
const Actor=preload("res://resident.gd")
const Kit=preload("res://kit.gd")
const Civil=preload("res://civil.gd")
const Clothing=preload("res://market_cloth.gdshader")
const Rig=preload("res://rig.gd")
const Vehicle=preload("res://transport.gd")
var base:=ProjectSettings.globalize_path("res://../studio/source/")
var out:FileAccess
var meshes:Dictionary={}
var seen:Dictionary={}
var document:Dictionary={"meshes":[],"objects":[],"instances":[],"text":[],"lights":[],"dressing":[],"architecture":[],"parcels":[],"actors":[],"vehicles":[],"plots":[],"surfaces":{}}
var game:=Game.new()
var special:Dictionary={}
var lettering:Dictionary={}

func _initialize()->void:
	# The dummy rendering server discards all MultiMesh instance streams.
	# Never overwrite a usable survey with a stack of identity matrices.
	if DisplayServer.get_name()=="headless" or RenderingServer.get_rendering_device()==null:
		push_error("Survey requires a real rendering device. Use the hidden Vulkan window.")
		quit(2)
		return
	root.visible=false
	call_deferred("_capture")

func _tx(t:Transform3D)->Array:
	var b:=t.basis
	return [b.x.x,b.y.x,b.z.x,t.origin.x,b.x.y,b.y.y,b.z.y,t.origin.y,b.x.z,b.y.z,b.z.z,t.origin.z]

func _vec(p:Vector3)->Array:return [p.x,p.y,p.z]
func _col(c:Color)->Array:return [c.r,c.g,c.b,c.a]

func _stream(buffer:PackedByteArray)->Array:
	var offset:=out.get_position()
	out.store_buffer(buffer)
	return [offset,buffer.size()]

func _resource(id:Mesh)->int:
	var key:=id.get_instance_id()
	if meshes.has(key):return meshes[key]
	var section:Array=[]
	var i:int=document.meshes.size()
	document.meshes.append(section)
	meshes[key]=i
	for part in id.get_surface_count():
		var a:=id.surface_get_arrays(part)
		if a.size()<=Mesh.ARRAY_INDEX:continue
		var m:Dictionary={}
		for j in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_INDEX]:
			if a[j]==null or a[j].is_empty():continue
			m[str(j)]=_stream(a[j].to_byte_array())
		section.append(m)
	return i

func _material(m:Material)->String:
	if not m:return "silver"
	if special.has(m):return special[m]
	if m is ShaderMaterial:
		if not m.shader:return "none"
		return m.shader.resource_path.get_file().get_basename()
	if m is StandardMaterial3D:return "flat_"+m.albedo_color.to_html(false)
	return "unknown"

func _scope(n:Node)->String:
	var cur:=n
	while cur:
		if cur.has_meta("bay"):return "parking"
		if cur is Vehicle:return "fleet_"+str(cur.kind)
		if cur is Actor:return "resident_"+str(game.market.actors.find(cur))
		if cur==game.city:return "citadel"
		if cur==game.market:return "arcade"
		if cur==game.station:return "station"
		cur=cur.get_parent()
	return "street"

func _owner(n:Node)->Actor:
	while n:
		if n is Actor:return n
		n=n.get_parent()
	return null

func _detail(m:Material)->Dictionary:
	var v:Dictionary={}
	if m is ShaderMaterial and m.shader:
		for param in m.shader.get_shader_uniform_list():
			var key:String=param.name
			var item:Variant=m.get_shader_parameter(key)
			if item is Vector3:v[key]=_vec(item)
			elif item is Color:v[key]=_col(item)
			elif item is float or item is int:v[key]=item
	return v

func _capture()->void:
	if OS.get_cmdline_user_args().has("live"):
		base=ProjectSettings.globalize_path("res://../studio/live/")
	DirAccess.make_dir_recursive_absolute(base)
	out=FileAccess.open(base+"geometry.bin.tmp",FileAccess.WRITE)
	game.lab=true
	root.add_child(game)
	game._resume({})
	game.market.driving=false
	game.market.set_process(false)
	game.market.all_poses=true
	game.market.advance_life(.0)
	for house:Dictionary in game.city.structures.sites.values():
		var axis:=Basis(Vector3.UP,house.yaw)
		var position:Vector3=house.floor+axis.z*house.depth*.5
		var t:=Transform3D(axis,position)
		document.parcels.append({"tr":_tx(t),"id":house.id,"name":house.get("asset",""),"zone":house.get("title",""),"w":house.width,"d":house.depth,"h":house.height})
	document.camera={"start":_vec(game.START),"yaw":game.START_YAW,"pitch":game.START_PITCH,"fov":game.get_viewport().get_camera_3d().fov}
	special[Kit._material]="weathered"
	for k:String in Kit._finishes:special[Kit._finishes[k]]="finish_"+k
	special[game.city.roads.street]="roads"
	special[game.city.roads.terrace]="paving"
	special[game.city.roads.deck]="bridge"
	for actor in game.market.actors:
		var record:Dictionary={"tr":_tx(actor.global_transform),"role":actor.identity,"style":actor.variant,"activity":actor.gait if actor.pacing else actor.activity,"phase":actor.phase,"visible":actor.is_visible_in_tree(),"id":game.market.actors.find(actor)}
		record["identity"]=Array(actor.expression.shape)
		record["playhead"]=actor.player.current_animation_position
		record["age"]=actor.expression.age
		record["dye"]=_vec(actor.coat.material_override.get_shader_parameter("tint"))
		if actor.activity=="stir":
			var skimmer:=actor.hand_items[0].get_child(0) as MeshInstance3D
			record["utensil_bind"]=_tx(skimmer.transform)
			record["wrist_rest"]=_vec(Rig.positions[Rig.L_HAND])
		document.actors.append(record)
	document["parking"]=[]
	for vehicle:StaticBody3D in game.market.parked_vehicles:
		document.parking.append({"bus":vehicle.get_meta("bus"),"tr":_tx(vehicle.global_transform),"bay":vehicle.get_meta("bay")})
	for vehicle in game.market.vehicles:
		document.vehicles.append({"tr":_tx(vehicle.global_transform),"name":vehicle.name})
	for g:Node in game.find_children("*","MeshInstance3D",true,false):
		var n:=g as MeshInstance3D
		if not n.mesh or n.is_queued_for_deletion() or n.get_parent().is_queued_for_deletion():continue
		var scope:=_scope(n)
		if scope=="parking":continue
		var m:=n.get_active_material(0) if n.mesh.get_surface_count()>0 else null
		var mat:=_material(m)
		var key:String=n.mesh.resource_name
		if key.begins_with("Block_") or key.begins_with("Lane_") or key.begins_with("Yard_") or game.goods.is_ancestor_of(n):
			if n.is_visible_in_tree() and not key.is_empty():
				document.architecture.append({"asset":key,"tr":_tx(n.global_transform)})
			continue
		if (key.begins_with("Band") or key.begins_with("Watch")) and n.get_parent() is BoneAttachment3D:
			var slot:=n.get_parent() as BoneAttachment3D
			document.dressing.append({"id":game.market.actors.find(_owner(n)),"bone":slot.bone_name,"asset":key,"tr":_tx(n.transform)})
			continue
		if mat in ["contact","lifted","wisps","flakes","city_vapour","workshop","snowbank","snowfall","bamboo"] or n.mesh is QuadMesh:continue
		if n.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:continue
		var mesh:=n.mesh
		var actor:=_owner(n)
		if actor!=null:
			if n==actor.coat:mesh=actor.coat_lods[0]
			if n==actor.face:mesh=actor.face_lods[0]
		var entry:Dictionary={"asset":mesh.resource_name,"scope":scope,"id":_resource(mesh),"tr":_tx(n.global_transform),"mat":mat,"name":str(n.name),"params":_detail(m),"visible":n.is_visible_in_tree()}
		if mat=="woodsign":
			entry["inscription"]=n.get_parent().inscription
			entry["mask"]="ink-%02d.png"%lettering.size()
			lettering[entry.mask]=n.get_parent().ink
		document.objects.append(entry)
	var sites:Dictionary={}
	for g:Node in game.find_children("*","MultiMeshInstance3D",true,false):
		var n:=g as MultiMeshInstance3D
		var data:=n.multimesh
		if not data or not data.mesh:continue
		var mat:=_material(n.material_override)
		var count:=data.instance_count if data.visible_instance_count==-1 else data.visible_instance_count
		if count<=0 or mat in ["flakes","wisps","city_vapour","snowfall"]:continue
		if data.mesh.resource_name.begins_with("Block_"):
			for j in count:
				var t:=n.global_transform*data.get_instance_transform(j)
				if absf(t.basis.determinant())>.00001:
					document.architecture.append({"asset":data.mesh.resource_name,"tr":_tx(t)})
			continue
		var stream:=PackedFloat32Array()
		stream.resize(count*16)
		for j in count:
			var tr:=n.global_transform*data.get_instance_transform(j)
			if mat=="weathered":sites[Vector3i(tr.origin*10.)]=true
			var values:=_tx(tr)
			var color:=data.get_instance_color(j) if data.use_colors else Color.WHITE
			values.append_array(_col(color))
			for k in 16:stream[16*j+k]=values[k]
			if mat.begins_with("finish_") and absf(tr.basis.x.length()-6.9)<.02 and _scope(n)=="arcade" and tr.origin.y>1.5 and tr.basis.y.length()>3.:
				document.plots.append([1,tr.origin.x-3.45,tr.origin.z,tr.basis.z.length(),6.9,roundi((tr.basis.y.length()-.55)/3.12),mat])
			if mat.begins_with("finish_") and absf(tr.basis.x.length()-1.68)<.02 and _scope(n)=="arcade" and tr.basis.y.length()>3.:
				document.plots.append([-1,tr.origin.x+.84,tr.origin.z,tr.basis.z.length(),1.68,roundi((tr.basis.y.length()-.55)/3.12),mat])
		document.instances.append({"asset":data.mesh.resource_name,"scope":_scope(n),"id":_resource(data.mesh),"mat":mat,"data":_stream(stream.to_byte_array()),"count":count,"visible":n.is_visible_in_tree()})
	for g in game.find_children("*","Label3D",true,false):
		var n:=g as Label3D
		document.text.append({"scope":_scope(n),"tr":_tx(n.global_transform),"value":n.text,"brush":n.font==preload("res://lettering.gd").brush(),"size":n.font_size*n.pixel_size,"tint":_col(n.modulate),"visible":n.is_visible_in_tree()})
	for g in game.find_children("*","Light3D",true,false):
		var n:=g as Light3D
		var r:float=n.omni_range if n is OmniLight3D else (n.spot_range if n is SpotLight3D else .0)
		document.lights.append({"scope":_scope(n),"tr":_tx(n.global_transform),"kind":n.get_class(),"tint":_col(n.light_color),"energy":n.light_energy,"range":r})
	out.close()
	document["site_count"]=sites.size()
	print("Occupied 10 cm cells ",sites.size())
	if sites.size()<1000:
		push_error("MultiMesh audit failed. No new assembly was published.")
		quit(3)
		return
	if DirAccess.rename_absolute(base+"geometry.bin.tmp",base+"geometry.bin")!=OK:
		push_error("Cannot publish geometry.bin")
		quit(4)
		return
	if OS.get_cmdline_user_args().has("live"):_motion(121)
	# Retain the actual ink coverage, never a photograph of the board.
	# Read all glyph viewports in one frame after the pose capture is over.
	for layer:SubViewport in lettering.values():layer.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	for filename:String in lettering:
		var ink:Image=lettering[filename].get_texture().get_image()
		if not ink or not ink.get_used_rect().has_area() or ink.save_png(base+filename)!=OK:
			push_error("Missing sign layer "+filename)
			quit(4)
			return
	print("Brush masks ",lettering.size())
	var road:ShaderMaterial=game.city.roads.street
	# Game-generated data textures only. Both renderers use identical tyre
	# locations and historical boot treads in the first filmed frame.
	for key:String in ["packed_snow","gravel","inside"]:
		var map:Texture2D=road.get_shader_parameter(key)
		var stamp:=map.get_image()
		stamp.clear_mipmaps()
		if stamp.save_png(base+key+".png")!=OK:
			push_error("Cannot write road data "+key)
			quit(4)
			return
	var dest:=FileAccess.open(base+"assembly.json",FileAccess.WRITE)
	dest.store_string(JSON.stringify(document,"",true,true))
	dest.close()
	var plan:=FileAccess.open(base+"plots.json",FileAccess.WRITE)
	plan.store_string(JSON.stringify(document.plots,"\t"))
	plan.close()
	print("Mesh resources ",meshes.size()," placements ",document.objects.size()," batches ",document.instances.size()," plots ",document.plots.size()," residents ",document.actors.size())
	print("Architectural assemblies ",document.architecture.size()," bone attachments ",document.dressing.size()," buildings ",document.parcels.size())
	game.queue_free()
	await process_frame
	await process_frame
	quit()

func _motion(frames:int)->void:
	# Offline record of the live market for the Blender master. Capturing each
	# wrist, body, and vehicle in the same tick keeps props and poses in phase.
	var record:=FileAccess.open(base+"motion.bin",FileAccess.WRITE)
	document.frames=frames
	document.stride=12+3+4*24+14+24
	var zero:=_tx(Transform3D.IDENTITY)
	game.market.driving=true
	document["axles"]=[]
	document["portions"]={}
	for v in game.market.vehicles:
		v.record_axles=true
		document.axles.append([])
	for frame in frames:
		if frame>0:
			game.watch.advance(1./30.)
			game.neighbours.advance(1./30.)
			game.market.advance_life(1./30.)
		var values:=PackedFloat32Array()
		for actor in game.market.actors:
			var sk:=actor.armature
			var tr:=actor.global_transform
			# The offline render keeps near-tier facial detail on the entire market.
			if actor.tier>0 and actor.is_visible_in_tree():
				actor.face.mesh=actor.face_lods[0]
				actor.expression.step(actor.face,sk,1./30.,actor.activity,actor.speaking,actor.gaze)
			values.append_array(PackedFloat32Array(_tx(tr)))
			values.append_array(PackedFloat32Array(_vec(sk.get_bone_pose_position(0))))
			for i in 24:
				var rot:=sk.get_bone_pose_rotation(i)
				values.append_array(PackedFloat32Array([rot.x,rot.y,rot.z,rot.w]))
			values.append_array(actor.expression.value)
			var a:=zero
			var b:=zero
			if actor.activity=="stir":
				var spoon:=actor.hand_items[0].get_child(0) as MeshInstance3D
				a=_tx(tr*sk.get_bone_global_pose(Rig.L_HAND)*spoon.transform)
			elif actor.equipment:
				if actor.equipment.is_meal:
					actor.equipment.follow(sk)
					var id:=str(game.market.actors.find(actor))
					if not document.portions.has(id):document.portions[id]=[]
					var noodles:=actor.equipment.wheat
					var portion:Array=[actor.equipment.opening,noodles.amount]
					for point in noodles.paths:portion.append_array(_vec(tr*point))
					document.portions[id].append(portion)
					a=_tx(actor.equipment.pair[0].global_transform)
					b=_tx(actor.equipment.pair[1].global_transform)
				else:a=_tx(actor.equipment.global_transform)
			values.append_array(PackedFloat32Array(a))
			values.append_array(PackedFloat32Array(b))
		for vehicle in game.market.vehicles:
			values.append_array(PackedFloat32Array(_tx(vehicle.global_transform)))
			var car:=vehicle as Vehicle
			var sample:Array=[_tx(car.model.transform)]
			for wheel in car.cabin.wheels:
				sample.append(_tx(car.model.transform*wheel.transform))
			if car.cabin.door:sample.append(_tx(car.cabin.door.transform))
			document.axles[car.kind].append(sample)
		assert(values.size()==game.market.actors.size()*document.stride+game.market.vehicles.size()*12)
		record.store_buffer(values.to_byte_array())
	record.close()
