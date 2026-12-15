extends SceneTree
func _initialize() -> void:
	root.visible = false
	call_deferred("_probe")
func _probe() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(1600,900)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.own_world_3d = true
	v.use_taa = RenderingServer.get_current_rendering_method()=="forward_plus"
	root.add_child(v)
	var city := preload("res://city.gd").new()
	v.add_child(city)
	city.build()
	var m := preload("res://market.gd").new()
	v.add_child(m)
	m.build()
	var c := Camera3D.new()
	c.fov=64
	v.add_child(c)
	var cl:=preload("res://climate.gd").new()
	v.add_child(cl)
	cl.setup()
	var i:=0
	for q in [[Vector3(8.46,1.61,116.63),0.086,0.105],[Vector3(9.0,1.55,115.93),.051,0.101],[Vector3(9.317,1.61,113.85),-.846,.105],[Vector3(10.12,1.61,113.179),-.84,.433],[Vector3(9.63,1.61,112.51),-1.55,.31]]:
		c.position=q[0]
		c.rotation=Vector3(q[2],q[1],0)
		var prev := Time.get_ticks_usec()
		for j in 35:
			cl.update(c.position,.44,.74,0,.033)
			await process_frame
			if j==14: prev = Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		print("frame msec ",(Time.get_ticks_usec()-prev)/20000.0)
		v.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../tests/view%d.png" % i))
		i+=1
	v.queue_free()
	await process_frame
	await process_frame
	quit()
