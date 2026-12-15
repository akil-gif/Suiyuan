extends SceneTree

const City = preload("res://city.gd")
const Walker = preload("res://walker.gd")
var failed := false
var city: City

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	city = City.new()
	root.add_child(city)
	var now := Time.get_ticks_msec()
	city.build()
	var count := 0
	for node in city.get_children():
		if node is MultiMeshInstance3D:
			count += node.multimesh.instance_count
	print("build ms ",Time.get_ticks_msec()-now," instances ",count)
	await physics_frame
	await physics_frame
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.75
	capsule.radius = .34
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsule
	var space := city.get_world_3d().direct_space_state
	for center: Vector3 in [Vector3(-94,0,14),Vector3(94,0,14),Vector3(17,30,32),Vector3(0,30,16),Vector3(0,30,26),Vector3(0,0,131)]:
		var bad := 0
		for i in 180:
			var radius := 3.14 if center.z==26 or center.z==131 else 3.65
			q.transform.origin = center + city._polar(i*TAU/180.0,radius,.92)
			if not space.intersect_shape(q,1).is_empty():
				bad += 1
		print("circle ",center," blocked=",bad)
		failed = failed or bad>0
	for i in 4:
		var b:=Basis(Vector3.UP,i*PI*.5)
		for side:float in [0.,-2.,2.]:
			var blocks:=0
			for j in 288:
				q.transform.origin=b*Vector3(side,.92,140.+j*.223)
				if not space.intersect_shape(q,1).is_empty():
					if blocks==0:print("First blocked gate sample ",q.transform.origin)
					blocks+=1
			print("Gate ",i," offset ",side," blocked=",blocks)
			failed=failed or blocks>0
	print("Addresses ",city.structures.sites.size()," sections ",city.structures.sections.size()," doors ",city.structures.count_doors)
	for ring: float in [80.0,125.0,182.0]:
		var bad := 0
		var reported:Dictionary={}
		for i in 1500:
			q.transform.origin = city._polar(i*TAU/1500.0,ring,.92)
			var hit:=space.intersect_shape(q,1)
			if not hit.is_empty():
				bad += 1
				var body:CollisionObject3D=hit[0].collider
				var owner:=body.shape_find_owner(hit[0].shape)
				var mesh:=body.shape_owner_get_owner(owner) as CollisionShape3D
				if mesh and not reported.has(mesh):
					print("blocked at ",q.transform.origin," by ",mesh.global_position," size ",mesh.shape.get_debug_mesh().get_aabb().size," yaw ",mesh.global_rotation.y)
					reported[mesh]=true
		print("ring ",ring," blocked=",bad)
		failed = failed or bad>0
	var walker := Walker.new()
	root.add_child(walker)
	for angle: float in [PI/2,-PI/2]:
		for lateral: float in [0.0,3.98,-3.98]:
			var side := Basis(Vector3.UP,angle).x*lateral
			walker.warp(city._polar(angle,119.0)+side,angle)
			await physics_frame
			for j in 611:
				walker.tick(1.0/60,Vector2.UP,true,false)
			var success := absf(walker.position.y-30.0)<.1 and walker.position.length()<67
			print("bridge ",angle," offset=",lateral," up ",walker.position," ",success)
			failed = failed or not success
			for j in 705:
				walker.tick(1.0/60,Vector2.DOWN,true,false)
			success = absf(walker.position.y)<.1 and walker.position.length()>117
			print("bridge ",angle," offset=",lateral," down ",walker.position," ",success)
			failed = failed or not success
	for offset: float in [0,-2.61,2.61]:
		for backwards: bool in [false,true]:
			var anchors: Array = City.SPANS.duplicate()
			anchors.push_front(Vector3(-8,0,142.33))
			anchors.push_back(Vector3(0,30,30))
			if backwards:
				anchors.reverse()
			walker.warp(anchors[0]+Vector3.RIGHT*offset)
			await physics_frame
			var total := 0
			for i in range(1,anchors.size()):
				var target: Vector3 = anchors[i]+Vector3.RIGHT*offset
				for step in 510:
					var v := target - walker.position
					if v.length()<.39:break
					var stick := Vector2(v.x,v.z).normalized()
					walker.tick(1.0/60,stick,true,false)
					total+=1
				if walker.position.distance_to(target)>.5:
					print("STALLED ",walker.position," target ",target)
					failed = true
					break
			print("south ",offset," ",backwards," ",walker.position," steps ",total)
	if DisplayServer.get_name()!="headless":
		var weather := preload("res://climate.gd").new()
		root.add_child(weather)
		weather.setup()
		var market := preload("res://market.gd").new()
		root.add_child(market)
		market.build()
		for p: Vector3 in [Vector3(8.3,0,116.5),Vector3(0,164,309),Vector3(0,30,28),Vector3(17,30,32)]:
			walker.warp(p,.15,.16)
			walker.eyes.fov=64
			if p.y>50: walker.eyes.look_at(Vector3(0,0,0))
			if p.x==17: walker.eyes.look_at(Vector3(17,32,42))
			weather.update(p,.18,.8,0,1.0)
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://city_%d.png" % p.z)
	quit(1 if failed else 0)
