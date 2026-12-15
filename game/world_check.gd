extends SceneTree
const Game=preload("res://main.gd")
const Actor=preload("res://resident.gd")
const UP:=Vector3.UP
var g:Game
var ok:=0
var failed:=0

func _initialize()->void:call_deferred("_test")
func expect(valid:bool,title:String)->void:
	if valid:
		ok+=1
		print("PASS ",title)
	else:
		failed+=1
		print("FAILED ",title)

func aim(pos:Vector3,where:Vector3)->void:
	var dir:=(where-pos-UP*1.67).normalized()
	g.player.warp(pos,atan2(-dir.x,-dir.z),asin(dir.y))
	g.neighbours._refresh()
	g._hud()

func key(code:Key)->void:
	var press:=InputEventKey.new()
	press.keycode=code
	press.pressed=true
	g._input(press)
func click()->void:
	var press:=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	g._input(press)

func elapse(t:float)->void:
	for i in ceili(t*30.):
		g.city.structures.advance(1./30.)
		g.goods.advance(1./30.)
		g.hands.advance(1./30.)
		g.neighbours.advance(1./30.)
		g.watch.advance(1./30.)

func _test()->void:
	g=Game.new()
	g.lab=true
	root.add_child(g)
	g.profile_dir=ProjectSettings.globalize_path("res://../tests/world-save/")
	DirAccess.make_dir_recursive_absolute(g.profile_dir)
	g._resume({})
	g.set_process(false)
	g.market.set_process(false)
	g.set_physics_process(false)
	await physics_frame
	await physics_frame
	var f:=g.city.structures
	var goods:=g.goods
	var people:=g.neighbours
	var assets:Dictionary={}
	var intact:=0
	var enough:=0
	for house:Dictionary in f.sites.values():
		if house.has("asset"):assets[house.asset]=house
		var door:Dictionary=f.sections[house.door]
		if door.shapes.size()>0 and (door.slots.size()>0 or door.models.size()>0):intact+=1
		var uv:Vector2=(Vector2(house.floor.x,house.floor.z)+Vector2(224,224))*3.
		if f.grid.get_pixelv(Vector2i(uv)).r>house.floor.y+2.886:enough+=1
	print("Population ",people.population.size()," offices ",g.watch.patrols.size()," goods ",goods.objects.size()," shops ",f.benches.size()," addressable ",f.sites.size()," bays ",f.sections.size())
	expect(f.count_doors==f.sites.size() and intact==f.sites.size(),"every home has a door and a shape")
	var expected_shells:=["SouthClock","WestInn","ColdHouse","Salvage","Seed","Clinic","CarHome","Bath","Canteen","Fish","Pump","Dorm"]
	expect(assets.size()==expected_shells.size() and assets.has_all(expected_shells),"all twelve urban landmarks accounted for")
	expect(enough==intact,"roof grid covers every home")
	expect(goods.objects.size()>=250,"items distributed across city")
	expect(people.population.size()==people.known.size(),"unique names")
	expect(people.population.size()>=170 and g.watch.patrols.size()==22,"residents and paired patrols")
	var initial_state:={"version":2,"body":[8.,.03,117.,0.,0.],"world":g.life.snapshot()}
	for id:String in ["Canteen","Fish","Pump","Dorm"]:
		var site:Dictionary=assets[id]
		var basis:=Basis(UP,site.yaw)
		var entryway:Dictionary=f.sections[site.door]
		var pos:Vector3=entryway.p
		aim(pos+basis.z*1.374,pos+UP*1.31)
		await physics_frame
		expect(g.hands.trace().get("part",{}).get("key","")==site.door,id+" points to the physical doorway")
		key(KEY_E)
		elapse(.71)
		await physics_frame
		expect(entryway.open and entryway.angle>.997 and entryway.models[0][0].global_position.distance_to(pos)>.697,id+" opens on its offset hinge")
		for step in 60:g.player.tick(1./60.,Vector2.UP,false,false)
		expect((g.player.position-pos).dot(basis.z)<-.74,id+" can be entered from the pavement")
		g._resume(initial_state)
		await physics_frame
	for pair:Array in [["WestInn","/inn0"],["Canteen","/meal2"]]:
		var place:Dictionary=assets[pair[0]]
		var basis:=Basis(UP,place.yaw)
		var code:String=place.id+pair[1]
		var item:Dictionary=goods.objects[code]
		var at:Vector3=item.body.global_position
		aim(at+basis.z*1.196-UP*at.y,at)
		await physics_frame
		key(KEY_Q)
		expect(goods.held==code,pair[0]+" tableware can be picked up")
		g._resume(initial_state)
		await physics_frame
	expect(g.market.parked_vehicles.size()==3 and g.market.vehicles.size()==3,"three loading bays separate from moving traffic")
	var unlit:=true
	for vehicle in g.market.parked_vehicles:
		if not vehicle.find_children("*","Light3D",true,false).is_empty() or vehicle.get_shape_owners().size()!=1:unlit=false
	expect(unlit,"parked vehicles have solid bodies and no live lights")
	var refectory:Dictionary=assets.Canteen
	var facing:=Basis(UP,refectory.yaw)
	var all_sashes:=0
	for place:Dictionary in assets.values():
		for handle:String in place.walls:
			var panel:Dictionary=f.sections[handle]
			if not panel.has("pane"):continue
			var glazing:Dictionary=f.sections[panel.pane]
			var framed:=false
			for slot:Array in panel.slots:
				if slot[0].mesh.resource_name.begins_with("Block_Jamb"):framed=true
			if framed and glazing.slots.size()==1 and glazing.shapes.size()==1 and glazing.slots[0][0].mesh.resource_name.begins_with("Block_Light"):all_sashes+=1
	expect(all_sashes==118,"glazed returns on all twelve community buildings")
	var guest:Actor
	var diners:=0
	for person in g.watch.seated:
		if not person.has_meta("meal_key"):continue
		var bowl:Dictionary=goods.objects[person.get_meta("meal_key")]
		var centre:Vector3=person.global_transform.affine_inverse()*bowl.body.global_position
		if is_equal_approx(centre.z,.527) and person.equipment and person.equipment.is_meal:diners+=1
		if person.activity=="supper":guest=person
	expect(diners==3,"three seated diners hold chopsticks aligned with their own bowls")
	expect(g.market.counter_guests.size()==3,"three occupied noodle counter seats")
	for diner in g.market.counter_guests:
		var serving:String=diner.get_meta("meal_key")
		var meal:Vector3=goods.objects[serving].body.global_position
		aim(meal-Vector3(1.16,meal.y,0.),meal)
		await physics_frame
		key(KEY_Q)
		elapse(.173)
		expect(goods.held==serving and diner.activity=="bench" and not diner.equipment,"street meal picked up "+serving)
		g._resume(initial_state)
		await physics_frame
		expect(diner.activity==diner.get_meta("seat_job") and diner.equipment and diner.equipment.is_meal,"street meal restored "+serving)
	if guest:
		var code:String=guest.get_meta("meal_key")
		var target:Vector3=goods.objects[code].body.position
		aim(target-facing.x*1.207-UP*target.y,target)
		await physics_frame
		key(KEY_Q)
		elapse(.173)
		expect(goods.held==code and guest.activity=="bench" and not guest.equipment,"lifting a served bowl stops the diner")
		g._save("dinner")
		g._resume(initial_state)
		expect(guest.activity=="supper" and guest.equipment and guest.equipment.is_meal,"new game restores bowl and eating animation")
		g._resume(g._read("dinner"))
		expect(goods.held==code and guest.activity=="bench" and not guest.equipment,"save retains interrupted meal")
		g._resume(initial_state)
		await physics_frame
	for kind:String in ["Yard_FlaskRed","Yard_BambooTin","Yard_Bowls","Yard_Soy"]:
		var took:=false
		for obj_id:String in goods.home[refectory.id]:
			var prop:Dictionary=goods.objects[obj_id]
			if prop.kind!=kind:continue
			var target:Vector3=prop.body.global_position
			aim(target+facing.z*1.066-UP*target.y,target)
			await physics_frame
			if goods.target()!=obj_id:continue
			key(KEY_Q)
			took=goods.held==obj_id
			g._resume(initial_state)
			await physics_frame
			if took:break
		expect(took,"service cupboard pickup "+kind)
	var bay:Dictionary=f.sections[refectory.id+"/2/1"]
	for pass_ in int(bay.limit):f.strike(bay.key,bay.p+UP*1.667,-facing.z)
	var light:Dictionary=f.sections[bay.pane]
	expect(bay.models.size()==1 and not bay.models[0][0].visible and light.shapes[0][0].disabled and bay.shapes[0][0].disabled,"lining and casement follow damaged wall")
	for wall_id:String in refectory.walls:
		var piece:Dictionary=f.sections[wall_id]
		for pass_ in int(piece.limit):f.strike(wall_id,piece.p+UP*1.377,facing.z)
		if refectory.cap.wear>0:break
	elapse(.79)
	expect(refectory.cap.wear>0 and guest and guest.activity=="cold" and guest.position.y==refectory.floor.y and not guest.equipment,"diners stand after losing their bench")
	g._resume(initial_state)
	await physics_frame
	expect(guest and guest.activity=="supper" and bay.models[0][0].visible and not light.shapes[0][0].disabled and not bay.shapes[0][0].disabled,"reset repairs furniture windows and seated pose")
	var house:Dictionary=assets.Clinic
	var b:=Basis(UP,house.yaw)
	var door:Dictionary=f.sections[house.door]
	var front:Vector3=door.p
	aim(front+b.z*1.371,front+UP*1.386)
	await physics_frame
	var ray:=g.hands.trace()
	expect(ray.get("part",{}).get("key","")==house.door,"aim at actual clinic lock")
	key(KEY_E)
	elapse(.71)
	await physics_frame
	expect(door.open and door.angle>.997 and door.models[0][0].global_position.distance_to(front)>.697,"hinge swings with the actual door mesh")
	expect(g.hands.trace(2.13).is_empty(),"door clearance")
	for i in 60:g.player.tick(1./60.,Vector2.UP,false,false)
	expect((g.player.position-front).dot(b.z)<-.74,"player can walk inside")
	var legacy:={"version":2,"body":[8.,.03,117.,0.,0.],"world":g.life.snapshot()}
	g._resume(legacy)
	await physics_frame
	expect(not door.open and door.angle==0.,"previous save compatibility")
	var panel:Dictionary=f.sections[house.id+"/R"]
	aim(panel.p+b.z*1.381,panel.p+UP*1.71)
	await physics_frame
	for i in int(panel.limit):
		key(KEY_F)
		elapse(.711)
		await physics_frame
	print("Damage ",panel.wear," / ",panel.limit," action ",g.panel.action)
	expect(panel.wear==panel.limit and not panel.models[0][0].visible and panel.shapes[0][0].disabled,"F breaks a real wall and collision")
	expect(f.marks.has(panel.key),"physical debris left behind")
	var a:Dictionary=assets.SouthClock
	var entry:Dictionary=f.sections[a.door]
	var bb:=Basis(UP,a.yaw)
	aim(entry.p+bb.z*1.246,entry.p+UP*1.13)
	await physics_frame
	key(KEY_E)
	elapse(.71)
	await physics_frame
	expect(entry.open,"second district door")
	var item:Dictionary=goods.objects["sewing/watch"]
	var at:Vector3=item.body.position
	aim(Vector3(10.147,0.,116.083),at)
	await physics_frame
	expect(goods.target()=="sewing/watch","small watch targeted")
	key(KEY_Q)
	elapse(.189)
	expect(goods.held=="sewing/watch" and g.hands.hand.visible and item.body.collision_layer==0,"physical carry by hand")
	expect(g._save("full"),"save while carrying")
	g._resume({})
	await physics_frame
	expect(not entry.open and panel.wear==0 and not panel.shapes[0][0].disabled and goods.held=="","new game restores house and belongings")
	g._resume(g._read("full"))
	await physics_frame
	expect(entry.open and panel.wear==panel.limit and goods.held=="sewing/watch","save restores held prop, open door, breach")
	aim(Vector3(4.21,0.,127.1),Vector3(4.41,.0,125.85))
	key(KEY_Q)
	elapse(.114)
	for i in 35:await physics_frame
	var dropped:Vector3=item.body.position
	print("Dropped at ",dropped)
	expect(goods.held=="" and dropped.y>.007 and dropped.y<.075 and dropped.distance_to(at)>3.,"Q puts prop down on another surface")
	aim(dropped+Vector3(0,-dropped.y,1.1),dropped)
	key(KEY_Q)
	expect(goods.held=="sewing/watch","reacquire displaced object")
	g._resume({})
	await physics_frame
	var stand:Dictionary=f.benches.values()[0]
	var rot:=Basis(UP,stand.yaw)
	aim(stand.p+rot.z*1.266,stand.p+UP*.596)
	await physics_frame
	for j in 3:
		key(KEY_F)
		elapse(.717)
		await physics_frame
	expect(stand.wear==3 and goods.awake.has(stand.key+"/0"),"counter destroyed and loose stock loses support")
	var shell:Dictionary=assets.Bath
	for part_id:String in shell.walls:
		var part:Dictionary=f.sections[part_id]
		for i in int(part.limit):f.strike(part_id,part.p+UP,Vector3.FORWARD)
		if shell.cap.wear:break
	elapse(2.)
	await physics_frame
	var q:Vector2i=Vector2i((Vector2(shell.floor.x,shell.floor.z)+Vector2(224,224))*3.)
	expect(shell.cap.wear==1 and not shell.cap.models[0][0].visible and f.marks.has(shell.id),"structural collapse and surviving rubble")
	expect(f.grid.get_pixelv(q).r<.1,"snow enters after roof is gone")
	g._save("roof")
	g._resume({})
	await physics_frame
	expect(shell.cap.models[0][0].visible and f.grid.get_pixelv(q).r>5.,"reset roof and all meshes")
	g._resume(g._read("roof"))
	await physics_frame
	expect(not shell.cap.models[0][0].visible and f.marks.has(shell.id) and stand.wear==3,"restore collapse and broken counter")
	g._resume({})
	await physics_frame
	var a1:Actor=g.watch.civil[0]
	var a2:Actor=g.watch.civil[1]
	var scene:Vector3=a1.global_position
	var place:=scene+Vector3.RIGHT*1.366
	aim(place,scene+UP*1.46)
	await physics_frame
	expect(people.chat(a1,a2) and a1.speaking and a1.partner==a2,"neighbour starts conversation with another resident")
	var first:=people.voice.caption
	var duration:=people.voice.time_left
	elapse(duration+.561)
	expect(people.zone_voices>=2 and a2.speaking and people.voice.caption!=first,"different person answers in turn")
	expect(people.voice.loaded>0,"spatial voice take decoded")
	key(KEY_E)
	expect(g.panel.screen=="talk" and g.talking=="local/"+str(a1.card.id),"E interrupts pair for direct conversation")
	key(KEY_1)
	expect(g.panel.screen=="play" and a1.card.trust==1,"choice updates personal memory")
	key(KEY_E)
	key(KEY_2)
	expect(a1.card.favour and int(people.scores[a1.card.group])>=3,"local relationship builds")
	key(KEY_E)
	expect(people.answers[0]=="join","earned invitation")
	key(KEY_1)
	expect(people.player_group==a1.card.group,"group affiliation")
	var trust_before:int=a2.card.trust
	click()
	elapse(.225)
	expect(g.hands.hits>0 and a1.card.clashes>0 and a1.recoil>.1,"nonlethal contact, recoil and memory")
	print("Peer trust ",trust_before," -> ",a2.card.trust," state ",a2.card.state," until ",a2.card.incident," clock ",people.beat)
	expect(a2.card.incident>people.beat and a2.card.trust<trust_before and a2.card.state=="protect","witness reacts autonomously")
	expect(g.watch.calls>0 and not g.watch.active_event.is_empty() and g.watch.active_event.team.beat==0,"inner street watch takes incident")
	elapse(6.)
	expect(g.watch.active_event.get("arrived",false),"watch reaches incident on foot")
	g._save("people")
	g._resume({})
	expect(a1.card.clashes==0 and people.player_group==-1 and g.watch.active_event.is_empty(),"no social carry-over in new game")
	g._resume(g._read("people"))
	expect(a1.card.clashes>0 and people.player_group==a1.card.group and not g.watch.active_event.is_empty(),"load trusts, conflict and patrol")
	g._resume({})
	await physics_frame
	aim(Vector3(10.144,0.,116.023),at)
	key(KEY_Q)
	aim(place,scene+UP*1.52)
	key(KEY_E)
	key(KEY_2)
	expect(goods.held=="" and goods.donated.has("sewing/watch") and not item.body.visible,"a real object can be given away")
	g._save("give")
	g._resume({})
	g._resume(g._read("give"))
	expect(not item.body.visible and a1.card.gift=="sewing/watch","gift retained across load")
	g._resume({})
	await physics_frame
	aim(scene+Vector3.LEFT*1.4,scene+UP*1.44)
	var before:int=a1.card.clashes
	var divider:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var wall:=BoxShape3D.new()
	wall.size=Vector3(.17,2.822,2.64)
	shape.shape=wall
	divider.add_child(shape)
	divider.position=scene+Vector3(-.689,1.31,0)
	g.add_child(divider)
	await physics_frame
	await physics_frame
	click()
	elapse(.31)
	expect(a1.card.clashes==before and not people.target(),"wall occludes attacks and dialogue")
	divider.queue_free()
	print("World checks ",ok," passed ",failed," failed")
	g.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
