extends Node3D
## One physical object per address. Keep the same evaluated Blender mesh
## while resting, carried, and put down. Only displaced objects enter a save.
const Shop:=preload("res://workshop.gd")
const Fabric:=preload("res://structures.gd")
const Walker:=preload("res://walker.gd")
const U:=Vector3.UP
const TITLES:={"Block_Teapot":"青花瓷壶","Yard_FlaskRed":"红漆暖瓶","Yard_FlaskGreen":"绿漆暖瓶","Yard_Bowls":"一摞蓝边碗",
	"Yard_BambooTin":"筷筒","Yard_Soy":"酱油壶","Porcelain":"蓝边碗","Chopstick":"竹筷","TinJar":"白铁罐","InkLedger":"旧账本",
	"Thread":"红线轴","TeaMug":"搪瓷杯","Milk":"炼乳罐头","Crock":"酱菜坛","Pocket":"怀表","TeaTray":"木托盘","Flask":"暖水瓶"}
const KINDS:=["TeaMug","Milk","InkLedger","Flask","Thread","TinJar","Crock","Pocket","TeaTray","Porcelain"]
var objects:Dictionary={}
var altered:Dictionary={}
var awake:Dictionary={}
var user:Walker
var buildings:Fabric
var held:=""
var clock:=0.
var paused:=false
var home:Dictionary={}
var donated:Dictionary={}
var stored:Dictionary={}
signal removed(key:String,where:Vector3,thing:String)
signal released(key:String,where:Vector3)

func setup(w:Walker,f:Fabric)->void:
	user=w
	buildings=f
	f.collapsed.connect(displace)
	f.overturned.connect(displace)
	f.slid.connect(_slide)
	_piece("kitchen/bowl","Porcelain",Vector3(11.359,.996,113.641),.31)
	_piece("kitchen/tea","TeaMug",Vector3(10.878,.997,113.687),-.451)
	for i in 2:_piece("kitchen/stick%d"%i,"Chopstick",Vector3(11.162,1.023,111.451+.028*i),PI*.5+.083+i*.012)
	_piece("sewing/thread","Thread",Vector3(11.239,.878,115.855),-.37)
	_piece("sewing/ledger","InkLedger",Vector3(11.162,.878,116.267),-.32)
	_piece("sewing/watch","Pocket",Vector3(11.113,.878,116.068),.163)
	_piece("sewing/flask","Flask",Vector3(11.546,.878,117.486),1.77)
	var rng:=RandomNumberGenerator.new()
	rng.seed=412350
	for address:String in f.sites:
		var site:Dictionary=f.sites[address]
		var b:=Basis(U,site.yaw)
		var kind:=rng.randi_range(0,KINDS.size()-1)
		var tally:=3 if site.has("title") else rng.randi_range(1,3)
		for j in tally:
			var name_:String=KINDS[posmod(kind+j*3,KINDS.size())]
			var loc:Vector3=site.table+b.x*(rng.randf_range(-.166,.166)+(j-1)*.65)*minf(1.,site.get("case_scale",1.))+b.z*rng.randf_range(-.176,.178)
			var angle:float=site.yaw+rng.randf_range(-.84,.92)
			if not site.has("asset"):
				loc=site.table+b.x*(-.334+.521*j)*site.case_scale+b.z*(.147 if j%2 else -.081)
				if address=="H0_300_-3960":
					name_=["TeaMug","Yard_FlaskRed","InkLedger"][j]
					loc=site.table+b.x*(-.09+.407*j)+b.z*(.104 if j==0 else -.098)
			if site.get("asset","")=="Canteen":
				# Keep the three original IDs and random sequence for old saves.
				loc=site.table+b.x*((j-1)*.714)+b.z*.258
			_piece(address+"/%d"%j,name_,loc,angle,address)
		if site.get("asset","")=="Canteen":
			var front:Vector3=site.floor+b.z*site.depth*.5
			var service:Array=[
				["TeaMug",Vector3(-.289,.804,1.237),.383],
				["Crock",Vector3(-1.313,.804,1.084),.17],
				["Porcelain",Vector3(.433,.804,1.238),-.186],
				["Chopstick",Vector3(.787,.804,1.162),.043],
				["Chopstick",Vector3(.753,.804,1.173),.053],
				["TeaTray",Vector3(-.745,.804,1.214),-.085],
				["TinJar",Vector3(2.081,.97,2.185),-.482]]
			for x:float in [-.562,2.961]:
				for z:float in [-1.647,-4.88]:
					service.append(["Porcelain",Vector3(x+.637,.78,z+.124),-.02])
					service.append(["TeaMug",Vector3(x-.932,.78,z+.156),.602])
			for row:Array in [
				["Yard_Bowls",-3.164,-7.816,.216],["Yard_Bowls",-2.936,-7.824,-.311],
				["Yard_Bowls",-2.676,-7.85,.285],["Yard_FlaskRed",-2.052,-7.826,.269],
				["Yard_FlaskGreen",-1.765,-7.825,-.071],["Yard_BambooTin",-2.367,-7.804,.731],
				["Yard_Soy",-1.28,-7.837,-.71]]:
				service.append([row[0],Vector3(row[1],.971,row[2]),row[3]])
			for x:float in [-.562,2.961]:
				for z:float in [-1.647,-4.88]:
					service.append(["Yard_BambooTin",Vector3(x-.138,.78,z+(.178 if x<0. and z> -2. else -.109)),z*.11])
					service.append(["Yard_Soy",Vector3(x+.123,.78,z+.032),x*.48])
			for i in service.size():
				_piece(address+"/meal"+str(i),service[i][0],front+b*Vector3(service[i][1]),site.yaw+service[i][2],address)
		if site.get("asset","")=="WestInn":
			var front:Vector3=site.floor+b.z*site.depth*.5
			var wares:Array=[
				["TeaMug",Vector3(3.079,.628,2.062),-.513],
				["TeaMug",Vector3(3.701,.628,1.926),.591],
				["Flask",Vector3(3.395,.628,1.817),.31],
				["InkLedger",Vector3(-3.434,.895,-4.146),-.17],
				["Porcelain",Vector3(4.676,.784,-3.193),.539],
				["Chopstick",Vector3(4.317,.784,-3.197),.121],
				["Chopstick",Vector3(4.351,.784,-3.192),.128]]
			for i in wares.size():
				_piece(address+"/inn"+str(i),wares[i][0],front+b*Vector3(wares[i][1]),site.yaw+wares[i][2],address)
		if site.has("contents"):
			for index in site.contents.size():
				var entry:Array=site.contents[index]
				_piece(address+"/tea/"+str(index),entry[0],entry[1],entry[2],address)
		if site.has("drawer"):
			var k:String=site.drawer
			var tray:Dictionary=f.sections[k]
			var assortment:=["InkLedger","Thread","Milk","Pocket","TinJar","TeaMug"]
			stored[k]=[]
			for j in 2:
				var key:=k+"/"+str(j)
				var kind_:String=assortment[posmod(hash(address)+j*3,assortment.size())]
				var where:Vector3=tray.p+b*Vector3((j*2.-1.)*site.case_scale*.174,.555,-.023+.036*j)
				_piece(key,kind_,where,site.yaw+.143-.341*j,address)
				stored[k].append(key)
				objects[key].body.set_meta("drawer",k)
	for address:String in f.benches:
		var bench:Dictionary=f.benches[address]
		var b:=Basis(U,bench.yaw)
		for j in 2:
			var loc:Vector3=bench.p+b.x*(2.164 if j==1 else -2.17)-b.z*.234+U*.996
			var key:String=KINDS[(int(abs(bench.p.z))+j*3)%8]
			_piece(address+"/%d"%j,key,loc,bench.yaw+rng.randf_range(-.43,.42),address)
	# An extra board supports the pair of individually modelled sticks.
	var base:=StaticBody3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(.51,.026,.266)
	var shape:=CollisionShape3D.new()
	shape.shape=box
	base.add_child(shape)
	base.position=Vector3(11.153,1.009,111.521)
	base.rotation.y=.097
	add_child(base)

func _piece(key:String,kind:String,bottom:Vector3,yaw:float,address:String="")->void:
	var body:=RigidBody3D.new()
	body.name=key.replace("/","_")
	body.collision_layer=4
	body.collision_mask=5
	body.freeze=true
	body.continuous_cd=true
	body.mass=.071 if kind in ["Thread","Chopstick","Pocket"] else .412
	body.angular_damp=.851
	body.linear_damp=.554
	body.physics_material_override=PhysicsMaterial.new()
	body.physics_material_override.friction=.783
	body.physics_material_override.bounce=.031
	body.set_meta("good",key)
	var mesh:=Shop.place(body,kind,Vector3.ZERO,19.)
	var bounds:=mesh.get_aabb()
	mesh.position=-bounds.get_center()
	var size:=bounds.size.max(Vector3(.014,.019,.014))
	var collision:=CollisionShape3D.new()
	var hull:=BoxShape3D.new()
	hull.size=size
	hull.margin=minf(.006,size[size.min_axis_index()]*.19)
	collision.shape=hull
	body.add_child(collision)
	body.position=bottom+U*(size.y*.5+.00054)
	body.rotation.y=yaw
	add_child(body)
	objects[key]={"body":body,"mesh":mesh,"start":body.transform,"label":TITLES[kind],"kind":kind,
		"size":size,"shape":hull,"address":address}
	if address!="":
		if not home.has(address):home[address]=[]
		home[address].append(key)

func _slide(k:String,offset:Vector3)->void:
	for key:String in stored.get(k,[]):
		if altered.has(key):continue
		var item:Dictionary=objects[key]
		item.body.position=item.start.origin+offset

func serve(guest:Node3D)->void:
	var key:String=guest.get_meta("meal_key")
	var plate:Vector3=guest.global_transform*Vector3(.0,.742,.527)
	if key.begins_with("kitchen/"):plate=Vector3(10.898,.997,guest.global_position.z)
	_piece(key,"Porcelain",plate,guest.rotation.y,guest.get_meta("workplace"))
	var bowl:Dictionary=objects[key]
	Shop.place(bowl.body,"NoodleSoup",bowl.mesh.position,16.,false)

func _ray(a:Vector3,b:Vector3,mask:int=3)->Dictionary:
	var query:=PhysicsRayQueryParameters3D.create(a,b,mask,[user.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)

func target()->String:
	if held!="":return held
	var eye:=user.eyes.global_position
	var dir:=-user.eyes.global_basis.z
	var best:=9.
	var choice:=""
	for key:String in objects:
		var item:Dictionary=objects[key]
		var body:RigidBody3D=item.body
		if not body.visible:continue
		var d:=body.position-eye
		if d.length_squared()>5.76:continue
		var along:=d.dot(dir)
		if along<.063:continue
		var across:=(d-along*dir).length()
		var radius:float=.058+.034*along+item.size.length()*.337
		if across>radius:continue
		var error:=across+.026*along
		if error>=best:continue
		var sight:=_ray(eye,body.position,7)
		if not sight.is_empty() and sight.collider!=body:continue
		choice=key
		best=error
	return choice

func label(key:String)->String:
	return str(objects[key].label) if objects.has(key) else ""

func toggle()->String:
	if held!="":return put_down()
	var key:=target()
	if key=="":return ""
	var item:Dictionary=objects[key]
	var body:RigidBody3D=item.body
	var origin:=body.position
	body.freeze=true
	body.collision_layer=0
	body.collision_mask=0
	body.linear_velocity=Vector3.ZERO
	body.angular_velocity=Vector3.ZERO
	awake.erase(key)
	held=key
	var first:=not altered.has(key)
	if body.has_meta("drawer"):body.remove_meta("drawer")
	altered[key]=true
	advance(0.)
	if first:removed.emit(key,origin,item.label)
	return key

func _support(item:Dictionary)->Transform3D:
	var eye:=user.eyes.global_position
	var dir:=-user.eyes.global_basis.z
	var hit:=_ray(eye,eye+dir*2.37,7)
	var surface:bool=not hit.is_empty() and hit.normal.y>.724
	var target_:Vector3=hit.position if surface else eye+dir*.821
	if not surface and not hit.is_empty():
		target_=eye+dir*minf(.821,maxf(.27,eye.distance_to(hit.position)-.244))
	if not surface:
		var down:=_ray(target_,target_-U*1.92,7)
		if not down.is_empty() and down.normal.y>.827:
			target_=down.position
			surface=true
	if surface:target_+=U*(item.size.y*.5+.009)
	return Transform3D(Basis(U,user.rotation.y+(.533 if item.kind=="Chopstick" else .079)),target_)

func put_down()->String:
	if held=="":return ""
	var key:=held
	var item:Dictionary=objects[key]
	var space:=get_world_3d().direct_space_state
	var pose:=_support(item)
	var blocked:=PhysicsShapeQueryParameters3D.new()
	blocked.shape=item.shape
	blocked.collision_mask=7
	blocked.transform=pose
	# Never push an object through the back of a wall or into another prop.
	var ray:=_ray(user.eyes.global_position,pose.origin,7)
	if not ray.is_empty() or not space.intersect_shape(blocked,1).is_empty():return ""
	held=""
	item.body.transform=pose
	item.body.reset_physics_interpolation()
	_wake(key)
	# Light articles placed by hand settle flush. The solver's contact slop
	# is proportionally large for an object only a few millimetres high.
	if item.size.y<.059:_rest_small(key)
	released.emit(key,pose.origin)
	return key

func _rest_small(key:String)->void:
	var item:Dictionary=objects[key]
	var body:RigidBody3D=item.body
	if absf(body.basis.y.y)<.81:return
	var hit:=_ray(body.position,body.position-U*(item.size.y*.5+.108))
	if hit.is_empty() or hit.normal.y<.934:return
	var target_y:float=hit.position.y+.5*item.mesh.get_aabb().size.y+.0024
	if absf(hit.position.y)<.1:target_y+=.012
	body.freeze=true
	body.position.y=target_y
	body.reset_physics_interpolation()
	awake.erase(key)

func _wake(key:String)->void:
	var body:RigidBody3D=objects[key].body
	if body.has_meta("drawer"):body.remove_meta("drawer")
	altered[key]=true
	awake[key]=.0
	body.collision_layer=4
	body.collision_mask=5
	body.freeze=paused
	body.sleeping=false
	body.linear_velocity=Vector3.ZERO
	body.angular_velocity=Vector3.ZERO

func give()->String:
	if held=="":return ""
	var key:=held
	var item:Dictionary=objects[key]
	donated[key]=true
	item.body.visible=false
	held=""
	return key

func displace(address:String)->void:
	for key:String in home.get(address,[]):
		if key==held or donated.has(key):continue
		_wake(key)
	# Dislodge any other prop placed on a formerly solid counter.
	for key:String in altered:
		if key==held or donated.has(key):continue
		var body:RigidBody3D=objects[key].body
		var diff:Vector3=body.position-buildings.sections[address].p
		if absf(diff.y)<3. and Vector2(diff.x,diff.z).length()<14.:_wake(key)

func freeze(value:bool)->void:
	paused=value
	for key:String in awake:objects[key].body.freeze=value

func advance(dt:float)->void:
	clock+=dt
	if held!="":
		var item:Dictionary=objects[held]
		var grip:=Transform3D.IDENTITY
		var sway:=minf(1.,user.velocity.length()*.283)
		var w:float=item.size.length()
		grip.origin=Vector3(.179+.007*sway*sin(clock*5.3),-.131+.006*cos(clock*2.3)+.006*sway*cos(clock*10.6),-.418-w*.416)
		grip.basis=Basis.from_euler(Vector3(.21,-.51,-.091))
		if item.kind in ["Pocket","InkLedger","TeaTray"]:grip.basis=Basis.from_euler(Vector3(.943,-.134,-.247))
		if item.kind=="Chopstick":grip.basis=Basis.from_euler(Vector3(.659,1.226,-.414))
		if user.vault.active:
			var tuck:=smoothstep(.001,.183,user.vault.clock)*(1.-smoothstep(.851,.999,user.vault.clock))
			grip.origin=grip.origin.lerp(Vector3(.147,-.354,-.112),tuck)
		var world:=user.eyes.global_transform*grip
		var obstacle:=_ray(user.eyes.global_position,world.origin)
		if not obstacle.is_empty():
			world.origin=obstacle.position.lerp(user.eyes.global_position,.32)
		item.body.global_transform=world
	for key:String in awake.keys():
		var body:RigidBody3D=objects[key].body
		awake[key]+=dt
		if body.position.y< -11.:
			body.transform=objects[key].start
			body.linear_velocity=Vector3.ZERO
			body.angular_velocity=Vector3.ZERO
		if body.sleeping or (awake[key]>2.7 and body.linear_velocity.length_squared()<.001):
			body.freeze=true
			awake.erase(key)

func snapshot()->Dictionary:
	var places:Dictionary={}
	for key:String in altered:
		var body:RigidBody3D=objects[key].body
		var p:=body.position
		var r:=body.rotation
		places[key]=[p.x,p.y,p.z,r.x,r.y,r.z,donated.has(key)]
	return {"held":held,"places":places}

func restore(data:Dictionary)->void:
	held=""
	awake.clear()
	donated.clear()
	for key:String in altered:
		var body:RigidBody3D=objects[key].body
		body.freeze=true
		body.visible=true
		body.collision_layer=4
		body.collision_mask=5
		body.transform=objects[key].start
		body.reset_physics_interpolation()
	altered.clear()
	for k:String in stored:
		for key:String in stored[k]:objects[key].body.set_meta("drawer",k)
		_slide(k,buildings._motion(buildings.sections[k]).origin)
	var packed:Dictionary=data.get("places",{})
	for key:String in packed:
		if not objects.has(key) or not packed[key] is Array or packed[key].size()!=7:continue
		var v:Array=packed[key]
		var body:RigidBody3D=objects[key].body
		body.position=Vector3(v[0],v[1],v[2])
		if body.has_meta("drawer"):body.remove_meta("drawer")
		body.rotation=Vector3(v[3],v[4],v[5])
		altered[key]=true
		if v[6] or data.get("held","")==key:
			body.collision_layer=0
			body.collision_mask=0
			if v[6]:
				donated[key]=true
				body.visible=false
			else:held=key
		else:
			_wake(key)
			if objects[key].size.y<.059:_rest_small(key)
		body.reset_physics_interpolation()
	advance(0.)
