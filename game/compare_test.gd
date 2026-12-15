extends SceneTree
## The offline master records simulation tick zero at frame 1. Drive ticks
## explicitly so asynchronous viewport warmup cannot advance the pedestrians.
func _initialize()->void:
	root.visible=false
	call_deferred("_capture")

func _capture()->void:
	var v:=SubViewport.new()
	v.own_world_3d=true
	v.size=Vector2i(1672,941)
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var game:=preload("res://main.gd").new()
	game.lab=true
	v.add_child(game)
	game._resume({})
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	game.market.set_process(false)
	game.market.driving=false
	game.market.all_poses=true
	game.market.advance_life(.0)
	for j in 3:
		if int(game.panel.quality)==2:break
		game.command("quality")
	game.panel.no_hud=true
	game.player.warp(game.START,game.START_YAW,game.START_PITCH)
	game.player.position=game.START
	game.player.eyes.fov=58.
	game.weather.focus(game.player.eyes,1.,true)
	game.market.driving=true
	for step in 28:
		game.market.advance_life(1./30.)
		await process_frame
	await RenderingServer.frame_post_draw
	var target:=ProjectSettings.globalize_path("res://../tests/areas/Gate-29.png")
	var pic:=v.get_texture().get_image()
	var error:=pic.save_png(target)
	var expected:=Vector3(8.755,1.61,116.273)
	var camera:=game.player.eyes
	print("South gate 29 ",camera.global_position," direction ",-camera.global_basis.z," FOV ",camera.fov," ",pic.get_size())
	var valid:=error==OK and camera.global_position.distance_to(expected)<.0001 and pic.get_size()==v.size
	v.queue_free()
	await process_frame
	quit(0 if valid else 1)
