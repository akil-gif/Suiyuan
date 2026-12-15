extends SceneTree
## Motion measured in metres, seconds and radians, outside the player profile.
const GAME:=preload("res://main.gd")
const VIEW:=Vector3(8.658,.0,116.971)
var game:=GAME.new()
var failed:=0

func _initialize()->void:
	root.visible=false
	call_deferred("_run")

func check(pass_test:bool,label:String)->void:
	if not pass_test:
		printerr("FAILED ",label)
		failed+=1

func _run()->void:
	game.lab=true
	root.add_child(game)
	game.market.set_process(false)
	game.set_process(false)
	game.set_physics_process(false)
	await physics_frame
	await physics_frame
	var market:=game.market
	var paths:=market.paths
	var space:=game.get_world_3d().direct_space_state
	var q:=PhysicsShapeQueryParameters3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.height=1.625
	capsule.radius=.261
	q.shape=capsule
	q.collision_mask=1
	q.exclude=[game.player.get_rid()]
	var fastest:=0.
	var peak_turn:=.0
	var worst:=Vector3.ZERO
	var stalls:=0
	var discontinuities:=0
	var impacts:=0
	var distance:=0.
	var tested:=0
	var distances:=PackedFloat32Array()
	var last_motion:Array[Vector3]=[]
	var frames:=30
	var seconds:=87
	for option:String in OS.get_cmdline_user_args():
		if option.begins_with("rate="):frames=int(option.substr(5))
		if option.begins_with("seconds="):seconds=int(option.substr(8))
	var dt:=1./frames
	for _w in paths.walkers:last_motion.append(Vector3.ZERO)
	for i in seconds*frames:
		paths.tick(dt,VIEW)
		for car in market.vehicles:
			car.advance(dt,paths,VIEW,Vector3.ZERO,.38,false)
		for w in paths.walkers:
			var delta:=w.body.position-w.last_pos
			var speed:=delta.length()/dt
			var jump:=(delta-last_motion[w.serial]).length()/dt
			var old:=last_motion[w.serial]
			if i>4:distances.append(jump)
			if jump>1.11 and i>4:
				if discontinuities<6:print("motion gap ",i," ",w.serial," dv ",snappedf(jump,.01)," at ",w.body.position)
				discontinuities+=1
			if i>4 and old.length()>.45*dt and speed>.45:
				var angle:=old.angle_to(delta)
				peak_turn=maxf(peak_turn,angle)
				if angle>1.3:stalls+=1
			last_motion[w.serial]=delta
			if speed>fastest:
				fastest=speed
				worst=w.body.position
			distance+=delta.length()
			if i%3!=0:continue
			tested+=1
			q.transform=Transform3D(Basis.IDENTITY,w.body.position+Vector3.UP*.902)
			var hit:=space.intersect_shape(q,1)
			if not hit.is_empty():
				if impacts<3:
					var target:Node=hit[0].collider
					var shape:=target.shape_owner_get_owner(target.shape_find_owner(hit[0].shape)) as CollisionShape3D
					print("walk obstacle ",i," ",w.serial," ",w.body.position," ",shape.global_position," ",shape.shape)
				impacts+=1
	distances.sort()
	print("rate ",frames," steps ",distances.size()," path metres ",snappedf(distance,.01)," peak speed ",snappedf(fastest,.001)," at ",worst)
	print("p95 dv ",distances[int(distances.size()*.95)]," p99 ",distances[int(distances.size()*.99)]," peak ",distances[-1]," abrupt changes ",discontinuities," reversals ",stalls," max radians ",peak_turn)
	print("static body contact ",impacts,"/",tested)
	check(impacts==0,"walking into fixtures")
	check(fastest<2.15,"maximum walking velocity")
	check(distance>float(seconds)*13.,"not stuck")
	check(distances[int(distances.size()*.99)]<.36,"motion continuity")
	check(discontinuities<3,"one-frame displacement spikes")
	print("Kinematics failures ",failed)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
