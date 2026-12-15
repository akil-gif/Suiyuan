extends "res://world_check.gd"
## One continuous visit, actual body movement and key handling. No warp
## between breaking the pane and leaving by the same window.
var clip:=false
var frames:=false
var view:SubViewport
var folder:=""
var imprint:=PackedStringArray()

func _initialize()->void:
	root.visible=false
	call_deferred("_test")

func face(point:Vector3,rate:float)->void:
	var v:Vector3=(point-g.player.eyes.global_position).normalized()
	g.player.rotation.y=lerp_angle(g.player.rotation.y,atan2(-v.x,-v.z),rate)
	g.player.eyes.rotation.x=lerpf(g.player.eyes.rotation.x,asin(v.y),rate)

func walk(where:Vector3)->Vector2:
	var rel:=g.player.global_basis.transposed()*(where-g.player.global_position)
	return (Vector2(rel.x,rel.z)*2.294).limit_length(.82)

func _test()->void:
	var args:=OS.get_cmdline_user_args()
	clip="movie" in args
	frames=clip or "still" in args
	if frames:
		view=SubViewport.new()
		view.size=Vector2i(1920,1080) if "hd" in args else Vector2i(1280,720)
		view.own_world_3d=true
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(view)
	folder=ProjectSettings.globalize_path("res://../tests/entry/")
	DirAccess.make_dir_recursive_absolute(folder)
	g=Game.new()
	g.lab=true
	if frames:view.add_child(g)
	else:root.add_child(g)
	g.profile_dir=ProjectSettings.globalize_path("res://../tests/inside-save/")
	DirAccess.make_dir_recursive_absolute(g.profile_dir)
	g._resume({})
	g.set_process(false)
	g.market.driving=false
	g.set_physics_process(false)
	g.panel.no_hud=not ("hud" in args)
	var f:=g.city.structures
	var w:=g.player
	var goods:=g.goods
	var room:Dictionary=f.sites["H0_300_-3960"]
	var pane:Dictionary=f.sections[room.id+"/0/1/glass"]
	var drawer:Dictionary=f.sections[room.drawer]
	var axis:=Basis(UP,pane.yaw)
	var first:String=goods.stored[room.drawer][0]
	var second:String=goods.stored[room.drawer][1]
	var tray:Dictionary=goods.objects[first]
	var target:Vector3=pane.p+UP*1.718
	var handle:Vector3=drawer.p+axis*Vector3(.015,.696,.397)
	var where:Vector3=drawer.p+axis*Vector3(.079,.0,1.629)
	var outside:Vector3=pane.p+axis*Vector3(-.093,.0,1.586)
	var inside:Vector3=pane.p+axis*Vector3(.01,.0,-1.423)
	var last:Vector3
	var shift:=.0
	aim(outside,target)
	g.weather.update(w.position,g.life.cold,g.life.power,.0,.1)
	g.weather.focus(w.eyes,1.,true)
	await physics_frame
	await physics_frame
	g._hud()
	if frames:
		for warmup in 14:await process_frame
	var groups:=0
	var ok_size:=0
	for k:String in goods.stored:
		groups+=1
		for id:String in goods.stored[k]:
			var o:Dictionary=goods.objects[id]
			var local:Vector3=Basis(UP,-f.sections[k].yaw)*(o.start.origin-f.sections[k].p)
			var aabb: AABB=Transform3D(Basis(UP,-f.sections[k].yaw)*o.start.basis,local)*AABB(-o.size*.5,o.size)
			var span:float=f.sections[k].span*.448
			if aabb.end.y<.85 and aabb.position.z>-.238 and aabb.end.z<.329 and aabb.position.x>-span and aabb.end.x<span:ok_size+=1
			elif id.begins_with(room.id):print("Size ",id," ",o.kind," ",aabb)
	print("Stored ",groups," in bounds ",ok_size," first ",tray.kind," ",tray.size)
	expect(groups==f.sites.size() and ok_size==groups*2,"drawer contents fit without intersecting slide or cover")
	last=w.position
	for i in 420:
		var stick:=Vector2.ZERO
		if i<41:face(target,.142)
		elif i<87:face(pane.p+axis*Vector3(-.322,1.53,-4.881),.124)
		elif i<172:
			face(handle+UP*(1.-smoothstep(105.,147.,i))*.65,.129)
			stick=walk(where)
		elif i<201:face(goods.objects[first].body.position,.195)
		elif i<248:face(handle+axis.z*.436,.103)
		elif i<346:
			face(target,.112)
			if i>267:stick=walk(inside)
		elif i<390:face(pane.p+axis*Vector3(-.727,1.692,5.8),.096)
		else:face(pane.p+axis*Vector3(-4.773,2.031,5.66),.058)
		# move_and_slide uses the engine's current step, irrespective of
		# the supplied dt. Keep traversal on genuine 60 Hz physics ticks.
		for n in 2:
			await physics_frame
			w.tick(1./60.,stick,false,false)
		w.present(1.)
		if i in [21,46,160,201,231,346]:
			g._hud()
			print("At ",i," ",w.position," ",g.panel.action," target ",g.hands.trace().get("part",{}).get("key","")," prop ",goods.target())
			key(KEY_F if i==21 else (KEY_Q if i==201 else KEY_E))
		if i==43:expect(pane.wear and not room.cap.wear,"first impact frees pane")
		if i==81:expect((w.position-pane.p).dot(axis.z)<-.67,"feet inside after vault")
		if i==179:
			expect(drawer.open and drawer.angle==1. and absf(tray.body.position.distance_to(tray.start.origin)-.515)<.005,"pulling drawer exposes held tray")
			expect(g._save("open"),"save open drawer")
		if i==214:
			expect(goods.held==first,"pick up the actual stored object")
			expect(g._save("take"),"save object in hand")
		if i==247:expect(not drawer.open and drawer.angle==0. and goods.held==first,"close without duplicating item")
		if i==393:expect((w.position-pane.p).dot(axis.z)>.728 and goods.held==first and not f.sections[room.door].open,"leave holding item without using door")
		shift=maxf(shift,w.position.distance_to(last))
		last=w.position
		if frames:
			g._process(1./30.)
		else:elapse(1./30.)
		imprint.append("%d,%.5f,%.5f,%.5f,%.5f,%.5f,%d,%.4f,%s"%[i,w.position.x,w.position.y,w.position.z,w.hull.shape.height,w.eyes.global_position.y,pane.wear,drawer.angle,goods.held])
		if frames:
			await RenderingServer.frame_post_draw
			if clip or i in [15,28,43,62,84,110,151,176,198,219,245,308,352,390]:
				var image:=view.get_texture().get_image()
				if clip:image.save_jpg(folder+"frame_%04d.jpg"%i,.975)
				if i in [15,28,43,62,84,110,151,176,198,219,245,308,352,390]:image.save_png(folder+"visit_%03d.png"%i)
		else:await process_frame
	var record:=FileAccess.open(folder+"positions.csv",FileAccess.WRITE)
	record.store_line("frame,x,y,z,height,eye_y,broken,drawer,carried")
	record.store_line("\n".join(imprint))
	record.close()
	print("Max step ",shift)
	expect(shift<.285,"continuous traversal without position jumps")
	g._resume(g._read("open"))
	await physics_frame
	expect(goods.held=="" and drawer.open and absf(tray.body.position.distance_to(tray.start.origin)-.515)<.005,"restore unclaimed item with drawer")
	g._resume(g._read("take"))
	await physics_frame
	expect(goods.held==first and drawer.open and pane.wear and goods.objects[second].body.has_meta("drawer"),"restore broken pane and one remaining prop")
	g._resume({})
	await physics_frame
	expect(not drawer.open and not pane.wear and goods.held=="" and tray.body.has_meta("drawer") and tray.body.position.distance_to(tray.start.origin)<.004,"new game returns item to closed cabinet")
	print("Visit checks ",ok," passed ",failed," failed")
	quit(0 if failed==0 else 2)
