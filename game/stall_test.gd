extends SceneTree
func _initialize() -> void:
	root.visible=false
	call_deferred("_probe")

func _probe() -> void:
	var v:=SubViewport.new()
	v.own_world_3d=true
	v.size=Vector2i(1424,890)
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	v.use_taa=RenderingServer.get_current_rendering_method()=="forward_plus"
	root.add_child(v)
	var city:=preload("res://city.gd").new()
	v.add_child(city)
	city.build()
	var stall:=preload("res://market.gd").new()
	v.add_child(stall)
	stall.build()
	var env:=preload("res://climate.gd").new()
	v.add_child(env)
	env.setup()
	var cam:=Camera3D.new()
	v.add_child(cam)
	cam.near=.028
	var i:=0
	for a in [[Vector3(10.365,1.66,112.53),Vector3(11.65,1.472,112.326),25.],[Vector3(11.08,1.578,112.987),Vector3(11.4,1.296,112.421),35.],[Vector3(10.35,1.61,113.49),Vector3(11.59,1.465,112.29),49.],[Vector3(8.451,1.58,115.96),Vector3(11.50,1.45,112.11),55.],[Vector3(9.95,1.42,112.1),Vector3(10.53,1.16,111.0),37.]]:
		cam.position=a[0]
		cam.look_at(a[1])
		cam.fov=a[2]
		for j in 26:
			env.update(cam.position,.44,.74,.0,.033)
			await process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../tests/stall%d.png"%i))
		i+=1
	v.queue_free()
	await process_frame
	await process_frame
	quit()
