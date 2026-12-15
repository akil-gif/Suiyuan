extends "res://world_check.gd"
## Repeatable integration path through live input, collision, room and saves.
func _test()->void:
	g=Game.new()
	g.lab=true
	root.add_child(g)
	g.profile_dir=ProjectSettings.globalize_path("res://../tests/window-save/")
	DirAccess.make_dir_recursive_absolute(g.profile_dir)
	g._resume({})
	g.set_process(false)
	g.market.set_process(false)
	g.set_physics_process(false)
	await physics_frame
	await physics_frame
	var f:=g.city.structures
	var w:=g.player
	var v:=w.vault
	var populated:=0
	var forms:=0
	for site:Dictionary in f.sites.values():
		var count:=0
		for handle:String in site.walls:
			var wall:Dictionary=f.sections[handle]
			if not wall.has("pane"):continue
			var panel:Dictionary=f.sections[wall.pane]
			if panel.span>.915 and panel.head-panel.sill>.9 and panel.slots.size()==1 and panel.shapes.size()==1 and wall.shapes.size()>=4:
				count+=1
				forms+=1
		if count>0:populated+=1
	print("Registered ",f.glass_count," lights in ",populated," of ",f.sites.size()," buildings")
	expect(populated==f.sites.size() and forms==f.glass_count and forms>1500,"each ground floor has individually registered glass")
	var site:Dictionary=f.sites["H0_300_-3960"]
	var wall:Dictionary=f.sections[site.id+"/0/1"]
	var pane:Dictionary=f.sections[wall.pane]
	var door:Dictionary=f.sections[site.door]
	var face:=Basis(UP,pane.yaw)
	var from:Vector3=pane.p+face.z*1.328
	var target:Vector3=pane.p+UP*1.718
	aim(from,target)
	await physics_frame
	expect(g.hands.trace().get("part",{}).get("key","")==pane.key,"outside ray hits glass")
	key(KEY_E)
	expect(not v.active and not door.open,"intact window is closed")
	key(KEY_F)
	elapse(.62)
	await physics_frame
	expect(pane.wear==1 and wall.wear==0 and site.cap.wear==0 and not door.open and pane.shapes[0][0].disabled,"hand breaks only glazing")
	expect(f.openings.size()==1 and f.marks.has(pane.key) and not f.loose.is_empty(),"loose shards and persistent broken edge")
	expect(g.hands.trace().is_empty(),"no invisible panel left")
	expect(g._save("broken"),"save glass state")
	var obstacle:=StaticBody3D.new()
	var node:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(1.88,1.93,.614)
	node.shape=box
	obstacle.add_child(node)
	obstacle.position=pane.p-face.z*1.055+UP*1.006
	g.add_child(obstacle)
	await physics_frame
	key(KEY_E)
	expect(not v.active and w.position.distance_to(from)<.08,"no entry through cupboard")
	obstacle.queue_free()
	await physics_frame
	await physics_frame
	g._hud()
	print("Action ",g.panel.action)
	key(KEY_E)
	expect(v.active,"crossing starts")
	if v.active:
		var valid:=true
		var last:=w.position
		var peak:=0.
		for i in 85:
			w.tick(1./60.,Vector2.ZERO,false,false)
			w.present(1.)
			var local:Vector3=face.transposed()*(w.position-pane.p)
			var lens:Vector3=face.transposed()*(w.eyes.global_position-pane.p)
			if absf(local.z)<.39 and (local.y<pane.sill+.06 or local.y+w.hull.shape.height>pane.head-.04 or lens.y>pane.head-.04 or lens.y<pane.sill+.06):valid=false
			if w.position.distance_to(last)>.15:valid=false
			last=w.position
			peak=maxf(peak,local.y)
			if i==37:g._save("halfway")
		expect(valid and peak>1.38 and not v.active and is_equal_approx(w.hull.shape.height,1.75),"capsule and lens clear both edges continuously")
		expect((w.position-pane.p).dot(face.z)<-.667 and not door.open,"actually indoors with door closed")
		var pos:=w.position
		g._resume(g._read("halfway"))
		expect(not v.active and w.position.distance_to(from)<.17 and f.openings.has(pane.key),"mid-crossing save restores to safe feet")
		await physics_frame
		aim(pos,target)
		await physics_frame
		key(KEY_E)
		expect(v.active,"can leave from inside")
		for i in 80:w.tick(1./60.,Vector2.ZERO,false,false)
		expect((w.position-pane.p).dot(face.z)>.64,"back outside")
	g._resume({})
	await physics_frame
	expect(f.openings.is_empty() and not pane.shapes[0][0].disabled and not f.marks.has(pane.key),"new world repairs glass")
	g._resume(g._read("broken"))
	await physics_frame
	expect(pane.shapes[0][0].disabled and f.marks.has(pane.key) and f.openings.has(pane.key) and f.loose.is_empty(),"load retains edge without replaying shards")
	for i in int(wall.limit):f.strike(wall.key,wall.p+UP*.81,face.z)
	expect(f.openings.is_empty() and not f.marks.has(pane.key) and pane.shapes[0][0].disabled,"demolition erases remaining glass and ledge")
	g._resume({})
	for i in int(wall.limit):f.strike(wall.key,wall.p+UP*.76,face.z)
	expect(pane.shapes[0][0].disabled and pane.wear==0,"wall demolition removes intact panel")
	g._resume({})
	await physics_frame
	expect(not pane.shapes[0][0].disabled and f.snapshot().is_empty(),"old saves with no glass keys")
	print("Window checks ",ok," passed ",failed," failed")
	quit(0 if failed==0 else 2)
