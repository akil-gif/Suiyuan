extends SceneTree
## Deterministic road clearance, passenger and traffic checks. No user save files.
const World:=preload("res://main.gd")
const Vehicle:=preload("res://transport.gd")
const Crowd:=preload("res://pedestrians.gd")
var failure:=0
var game:=World.new()
func _initialize()->void:
	root.visible=false
	call_deferred("_test")

func check(ok:bool,label:String)->void:
	if not ok:
		printerr("FAILED ",label)
		failure+=1

func _test()->void:
	game.lab=true
	root.add_child(game)
	game.market.set_process(false)
	game.set_process(false)
	await physics_frame
	await physics_frame
	var area:=game.get_world_3d().direct_space_state
	var q:=PhysicsShapeQueryParameters3D.new()
	q.collision_mask=1
	q.exclude=[game.player.get_rid()]
	for car in game.market.vehicles:
		var dims:=BoxShape3D.new()
		dims.size=Vector3(car.footprint.x*2.+.11,1.72 if car.kind==0 else 3.078,car.footprint.y*2.+.09)
		q.shape=dims
		var span:=car.lane.get_baked_length()
		var count:=ceili(span/.21)
		var impacts:=0
		var in_hit:=false
		for j in count:
			var tf:=car.sample(span*j/count)
			tf.origin.y+=dims.size.y*.5+.123
			q.transform=tf
			var hits:=area.intersect_shape(q,1)
			if not hits.is_empty():
				if not in_hit and impacts<120:print(car.name," hit ",tf.origin," ",hits[0].collider.get_path())
				in_hit=true
				impacts+=1
			else:in_hit=false
		print(car.name," length %.1f static clearance at %d stations, blocked %d"%[span,count,impacts])
		check(impacts==0,car.name+" road clearance")
	if not OS.get_cmdline_user_args().has("--static"):
		_run()
	print("Traffic check failures ",failure)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failure else 0)

func _run()->void:
	var crowd:=game.market.paths
	var observer:=Vector3(8.46,0.,116.63)
	var rate:=20
	var duration:=213 if not OS.get_cmdline_user_args().has("--short") else 84
	var dt:=1./rate
	var count:=0
	var bad:=0
	var pair_min:=100.
	var contacts:=0
	var sample_n:=0
	var slow:=PackedFloat32Array([0.,0.,0.])
	var walker_min:=99.
	var minimum_margin:=99.
	for j in duration*rate:
		crowd.tick(dt,observer)
		for v in game.market.vehicles:
			v.advance(dt,crowd,observer,Vector3.ZERO,.61,false)
			slow[v.kind]=maxf(slow[v.kind],v.delay)
			if v.delay>=5. and v.delay-dt<5.:
				print("Delay ",v.name," at ",v.position," t ",j*dt)
				for agent in crowd.walkers:
					if v._gap(v.global_transform.affine_inverse(),agent.body.position,agent.velocity,.312)<1.15:
						print("   ",agent.serial," local ",v.to_local(agent.body.position)," waiting ",agent.waiting," goal ",agent.route.sample_baked(agent.at)," side ",agent.sidestep.get(v,.0))
		if j%2==0:
			for vehicle in game.market.vehicles:
				for other in game.market.vehicles:
					if vehicle.kind<=other.kind:continue
					var separation:=-INF
					for axis:Vector3 in [vehicle.basis.x,vehicle.basis.z,other.basis.x,other.basis.z]:
						var delta:=absf((vehicle.position-other.position).dot(axis))
						for a in [vehicle,other]:
							delta-=a.footprint.x*absf(axis.dot(a.basis.x))+a.footprint.y*absf(axis.dot(a.basis.z))
						separation=maxf(separation,delta)
					minimum_margin=minf(minimum_margin,separation)
			for w in crowd.walkers:
				var p:=w.body.position
				walker_min=minf(walker_min,p.distance_to(observer))
				for o in crowd.walkers:
					if o.serial<=w.serial:continue
					var gap:=p.distance_to(o.body.position)
					pair_min=minf(pair_min,gap)
					if gap<.435:
						if contacts<3:print("crowd t",j*dt," IDs ",w.serial,"/",o.serial," at ",p," separation ",gap)
						contacts+=1
					sample_n+=1
				for v in game.market.vehicles:
					var q:=v.to_local(p)
					var bound:=Vector2(maxf(.0,absf(q.x)-v.footprint.x),maxf(.0,absf(q.z)-v.footprint.y))
					if bound.length()<.237:
						if bad<5:print("vehicle t",j*dt," ",v.name," id ",w.serial," local ",q," at ",p)
						bad+=1
					count+=1
	for v in game.market.vehicles:
		print(v.name," drove %.1fm, stations %d, longest obstruction %.2fs, now "%[v.total,v.visits,slow[v.kind]],v.position)
		check(v.total>duration*.48 and v.visits>=1,"service "+v.name)
		check(slow[v.kind]<16.,"prolonged obstruction "+v.name)
	print("Closest body clearance ",minimum_margin)
	check(minimum_margin>.05,"vehicle hulls separated")
	print("actor pairs ",contacts,"/",sample_n," distance min ",pair_min," contacts with car ",bad,"/",count," player distance ",walker_min)
	check(bad==0,"pedestrian inside moving or stationary vehicle")
	check(pair_min>.36,"crowd overlap")
	check(walker_min>.475,"player clearance")
	# A person steps directly in front of the ring coach and waits, then leaves.
	var car:Vehicle=game.market.vehicles[2]
	var empty:=Crowd.new()
	car.distance=64.
	car.standby=0.
	car.stop_index=1
	car.transform=car.sample(64.)
	car.speed=3.5
	var person:=car.sample(73.).origin
	for j in 5*rate:car.advance(dt,empty,person,Vector3.ZERO,.6,false)
	var halt:=car.distance
	var margin:=-car.to_local(person).z-car.footprint.y
	print("Yield test stop margin ",margin," speed ",car.speed)
	check(car.speed<.03 and margin>.62 and margin<2.4,"stop before pedestrian")
	for j in 5*rate:car.advance(dt,empty,person+Vector3(7.,0.,6.),Vector3.ZERO,.6,false)
	check(car.distance>halt+3.,"resume after pedestrian leaves")
