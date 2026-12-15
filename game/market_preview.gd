extends SceneTree
func _initialize() -> void:
	root.visible=false
	call_deferred("_probe")
func _probe() -> void:
	var v := SubViewport.new()
	v.size=Vector2i(1280,800)
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	v.own_world_3d=true
	root.add_child(v)
	var city=load("res://city.gd").new()
	v.add_child(city)
	city.build()
	var m=load("res://market.gd").new()
	v.add_child(m)
	m.build()
	var c:= Camera3D.new()
	v.add_child(c)
	var cl=load("res://climate.gd").new()
	v.add_child(cl)
	cl.setup()
	var i=0
	for q in [[Vector3(8.3,1.61,116.5),Vector3(9,1.6,100)], [Vector3(9,1.65,113.1),Vector3(11.9,1.4,112.)], [Vector3(9,1.56,117),Vector3(12,1.46,116.6)]]:
		c.position=q[0]
		c.look_at(q[1])
		c.fov=64.
		if i==0: c.rotation=Vector3(.16,.05,0)
		if i>0:
			m.update_shop(Vector3i(1,1,1))
		for j in 17:
			cl.update(c.position,.34,.73,0,.05)
			await process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png("res://market_preview"+str(i)+".png")
		i+=1
	quit()
