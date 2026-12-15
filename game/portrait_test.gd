extends SceneTree
const Actor:=preload("res://resident.gd")
var port: SubViewport
var cam:=Camera3D.new()
func _initialize() -> void:
	root.visible=false
	call_deferred("_study")

func _study() -> void:
	port=SubViewport.new()
	port.size=Vector2i(1440,620)
	port.own_world_3d=true
	port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	port.use_taa=RenderingServer.get_current_rendering_method()=="forward_plus"
	root.add_child(port)
	cam.fov=19
	port.add_child(cam)
	var ambience:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("495666")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e0eeff")
	env.ambient_light_energy=.41
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.ssao_enabled=port.use_taa
	env.ssao_radius=.078
	env.ssao_intensity=2.4
	ambience.environment=env
	port.add_child(ambience)
	for i in 2:
		var lit:=DirectionalLight3D.new()
		port.add_child(lit)
		lit.light_color=Color("ffd2a7") if i==0 else Color("a3c5ff")
		lit.light_energy=1.44 if i==0 else 2.05
		lit.rotation_degrees=Vector3(-31.,42 if i==0 else -132,0.)
		lit.shadow_enabled=true
		lit.directional_shadow_max_distance=4
	var maker:=preload("res://market_people.gd").new()
	for j in 4:
		for k in 3:
			var id:int=j*3+k
			var actor:=maker.figure(Color("674338"),4 if id==4 else id%4,.0,.29+id*.17,id)
			port.add_child(actor)
			actor.position=Vector3((k-1)*.42,0.,-j*2.8)
			actor.rotation.y=[.22,0.,-.7][k]
	for i in 4:
		cam.position=Vector3(0,1.565,1.41-i*2.8)
		for member in port.get_children():
			if member is Actor:
				member.visible=absf(member.position.z+i*2.8)<1.
				if member.visible:
					for t in 9:member.update_pose(1./30.,cam.position-Vector3.UP*1.61,1.6)
		for j in 22: await process_frame
		await RenderingServer.frame_post_draw
		port.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../tests/actors%d.png"%i))
	port.queue_free()
	await process_frame
	await process_frame
	quit()
