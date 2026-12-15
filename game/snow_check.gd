extends SceneTree
## Render the same distribution over black at two exposure modes. No terrain,
## post filters or lights participate. Look for disappearing layers after TAA.
const Snow:=preload("res://snowfall.gd")
func _initialize()->void:
	root.visible=false
	call_deferred("_verify")

func _verify()->void:
	var v:=SubViewport.new()
	v.own_world_3d=true
	v.size=Vector2i(960,540)
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var cam:=Camera3D.new()
	v.add_child(cam)
	cam.position=Vector3(8.755,1.62,116.273)
	cam.rotation=Vector3(.1312,.1124,0.)
	cam.fov=58.
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color.BLACK
	var snow:=Snow.new()
	v.add_child(snow)
	snow.setup()
	var fails:=0
	for j in 2:
		v.use_taa=j==1
		snow.budget(false,v.use_taa)
		for k in 4:
			for i in 3:snow.pieces[i].visible=k==3 or i==k
			for f in 17:
				snow.fall(1./30.,.394,.743)
				await process_frame
			await RenderingServer.frame_post_draw
			var img:=v.get_texture().get_image()
			img.save_png(ProjectSettings.globalize_path("res://../tests/snow_%d_%d.png"%[j,k]))
			img.convert(Image.FORMAT_L8)
			var pixels:=0
			var max_grey:=0
			for value in img.get_data():
				if value>22:pixels+=1
				max_grey=maxi(max_grey,value)
			print("TAA ",v.use_taa," shell ",k," pixels ",pixels," max ",max_grey)
			if pixels<490 or (k==3 and pixels<3200):fails+=1
	v.queue_free()
	await process_frame
	quit(1 if fails>0 else 0)
