extends SceneTree
const Game=preload("res://main.gd")
var fail:=false
func _initialize()->void:call_deferred("test")

func test()->void:
	var g:=Game.new()
	g.lab=true
	root.add_child(g)
	g._resume({})
	g.set_process(false)
	g.market.set_process(false)
	g.set_physics_process(false)
	await physics_frame
	await physics_frame
	var watch:=g.watch
	var blocked:=0
	for a in watch.civil:
		if not watch._clear(a.position):
			print("Blocked citizen ",a.position," ",a.get_meta("stall",""))
			blocked+=1
	var number:=0
	for t:Dictionary in watch.teams:
		var curve:Curve3D=t.path
		var bad:=0
		var last:=Vector3.INF
		for i in ceili(curve.get_baked_length()/.236):
			var p:=curve.sample_baked(i*.236)
			if not watch._clear(p):
				bad+=1
				if p.distance_to(last)>2.46:
					last=p
					var match_:Dictionary=g.get_world_3d().direct_space_state.intersect_shape(watch.query,1)[0]
					var ob:StaticBody3D=match_.collider
					var c:CollisionShape3D=ob.shape_owner_get_owner(ob.shape_find_owner(match_.shape))
					print("Blocked path ",number," at ",p," by ",c.global_position," size ",c.shape.get_debug_mesh().get_aabb().size," ",c.get_path())
		print("Route ",number," ",snappedf(curve.get_baked_length(),.01),"m blocked ",bad)
		number+=1
		blocked+=bad
	for step in 900:watch.advance(1./15.)
	for t:Dictionary in watch.teams:
		var lead:Node3D=t.members[0]
		var error:float=lead.position.distance_to(t.path.sample_baked(t.dist))
		print("Team ",t.beat," walked ",snappedf(t.walked,.01),"m / off route ",snappedf(error,.01))
		if error>1.27 or t.walked<28.:fail=true
	print("Patrol members ",watch.patrols.size()," streets ",watch.civil.size()," blocked ",blocked)
	fail=fail or blocked>0 or watch.patrols.size()!=22
	g.queue_free()
	await process_frame
	await process_frame
	quit(1 if fail else 0)
