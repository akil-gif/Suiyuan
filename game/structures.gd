extends Node3D
## Each bay owns the masonry and trim. Glass has a separate address and
## collider and doesn't count against the structure's load-bearing capacity.
const Kit=preload("res://kit.gd")
const Shop=preload("res://workshop.gd")
const Furniture=preload("res://furniture.gd")
const Shards=preload("res://shards.gd")
var openings:Dictionary={}
var glass_count:=0
signal slid(key:String,offset:Vector3)
var muted:=false
var foley:=AudioStreamPlayer3D.new()
var samples:Dictionary={}

func _ready()->void:
	foley.unit_size=1.51
	foley.max_distance=18.
	foley.max_polyphony=3
	add_child(foley)

func sound(which:String,at:Vector3)->void:
	if muted or AudioServer.get_driver_name()=="Dummy":return
	if not samples.has(which):samples[which]=AudioStreamOggVorbis.load_from_file("res://art/foley/"+which+".ogg")
	foley.stream=samples[which]
	foley.global_position=at
	foley.volume_db=-5.7 if which=="drawer" else -3.7
	foley.pitch_scale=.964+.103*absf(sin(at.x*13.6+float(hits)*7.48+at.z))
	foley.play()

const Cast=preload("res://civil.gd")
const UP:=Vector3.UP
const IRON:=Color("393638")
const DUST:=Color("796657")
const WOOD:=Color("644532")
var sites:Dictionary={}
var sections:Dictionary={}
var benches:Dictionary={}
signal overturned(address:String)

func counter(kit:Kit,side:int,z:float)->String:
	var id:="B%d_%d"%[side,roundi(z*10)]
	var x:=11.16 if side>0 else 1.24
	var p:=Vector3(x-.398*side,0,z)
	var part:=_new(id,id,"bench",p,-side*PI*.5,4.48,3)
	kit.part=part
	benches[id]=part
	return id
var changed:Dictionary={}
var swings:Dictionary={}
var falling:Dictionary={}
var loose:Array[Dictionary]=[]
var marks:Dictionary={}
var paused:=false
var hits:=0
var count_doors:=0
signal collapsed(address:String)
signal changed_wall(address:String)

var grid:Image
var roofs:ImageTexture
var rooms:ImageTexture
var floor_grid:Image
const PIXELS:=3.
const WORLD:=448.

func shelter(materials:Array[ShaderMaterial])->void:
	grid=Image.create(int(WORLD*PIXELS),int(WORLD*PIXELS),false,Image.FORMAT_RF)
	floor_grid=Image.create(int(WORLD*PIXELS),int(WORLD*PIXELS),false,Image.FORMAT_R8)
	refresh_roofs()
	rooms=ImageTexture.create_from_image(floor_grid)
	roofs=ImageTexture.create_from_image(grid)
	for mat in materials:mat.set_shader_parameter("roof_grid",roofs)
	for mat:ShaderMaterial in Kit._finishes.values():mat.set_shader_parameter("roof_grid",roofs)

func _shade(center:Vector3,yaw:float,w:float,d:float,height:float,interior:bool=false)->void:
	# Scan convert a rotated rectangle at cell centres. A whole span costs one
	# draw, so a breach never requires iterating over a million texels in script.
	var b:=Basis(UP,yaw)
	var points:Array[Vector2]=[]
	var zmin:=grid.get_height()
	var zmax:=0
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var p:Vector3=center+b.x*corner.x*w*.5+b.z*corner.y*d*.5
		var cell:=(Vector2(p.x,p.z)+Vector2.ONE*WORLD*.5)*PIXELS
		points.append(cell)
		zmin=mini(zmin,ceili(cell.y-.5))
		zmax=maxi(zmax,ceili(cell.y-.5))
	for z in range(zmin,zmax):
		var u:=1e5
		var v:=-1e5
		for i in 4:
			var a:=points[i-1]
			var end:=points[i]
			if (a.y>z+.5)==(end.y>z+.5):continue
			var x:=lerpf(a.x,end.x,(z+.5-a.y)/(end.y-a.y))
			u=minf(u,x)
			v=maxf(v,x)
		if v>u:
			var strip:=Rect2i(ceili(u-.5),z,ceili(v-.5)-ceili(u-.5),1)
			grid.fill_rect(strip,Color(height,0,0,1))
			if interior:floor_grid.fill_rect(strip,Color.WHITE)

func refresh_roofs()->void:
	if not grid:return
	grid.fill(Color.BLACK)
	floor_grid.fill(Color.BLACK)
	for i in 4:
		var a:=i*PI*.5
		_shade(Basis(UP,a).z*150.,a,9.95,4.73,13.1)
	_shade(Vector3(0,0,-21.1),0.,10.87,12.83,37.01)
	for site:Dictionary in sites.values():
		if site.cap.wear:continue
		if site.has("asset"):
			var forward:=Basis(UP,site.yaw).z
			if site.asset in ["Canteen","Fish","Dorm"]:
				var range_:Array={"Canteen":[1.82,1.33,7.991,2.692,3.18],"Fish":[1.36,1.562,9.713,3.243,3.24],"Dorm":[1.32,.946,10.11,1.982,6.24]}[site.asset]
				var t:=Basis(UP,site.yaw)
				_shade(site.floor+t.x*range_[0]+t.z*(site.depth*.5+range_[1]),site.yaw,range_[2],range_[3],range_[4])
				if site.asset=="Dorm":_shade(site.floor-t.x*4.4+t.z*(site.depth*.5+.893),site.yaw,2.625,1.821,3.29)
			if site.asset=="SouthClock":_shade(site.floor+forward*(site.depth*.5+2.74),site.yaw,11.65,5.471,6.96)
			if site.asset in ["WestInn","CarHome"]:_shade(site.floor+forward*(site.depth*.5+.978),site.yaw,12.847,2.19,site.height+site.floor.y)
		elif site.has("title"):
			_shade(site.floor+Basis(UP,site.yaw).z*(site.depth*.5+.965),site.yaw,site.width,2.162,site.floor.y+2.6)
		_shade(site.floor,site.yaw,site.width+.37,site.depth+.37,site.floor.y+site.height+.169,site.floor.y<2.)
	if rooms:rooms.update(floor_grid)
	if roofs:roofs.update(grid)

func _new(key:String,address:String,kind:String,p:Vector3,yaw:float,span:float,hp:int)->Dictionary:
	assert(not sections.has(key),key)
	var part:={"key":key,"address":address,"kind":kind,"p":p,"yaw":yaw,"span":span,"limit":hp,
		"wear":0,"slots":[],"models":[],"shapes":[],"labels":[],"angle":0.,"open":false}
	sections[key]=part
	return part

func begin(kit:Kit,ground:Vector3,yaw:float,w:float,d:float,h:float)->Dictionary:
	var id:="H%d_%d_%d"%[roundi(ground.x*100),roundi(ground.y*10),roundi(ground.z*100)]
	var cap:=_new(id,id,"shell",ground,yaw,w,1)
	var house:={"id":id,"cap":cap,"floor":ground,"width":w,"depth":d,"height":h,"yaw":yaw,"walls":[],"door":"","lamp":null}
	sites[id]=house
	kit.part=cap
	return house

func cover(kit:Kit,house:Dictionary)->void:
	kit.part=house.cap

func bay(kit:Kit,house:Dictionary,side:int,j:int,n:int,inc:float,p:Vector3,yaw:float,finish:int,tone:Color)->void:
	var frame:=Basis(UP,yaw)
	var front:=frame.z
	var rot:=UP*yaw
	var a:=inc*.5+(.41 if j==0 else .0)
	var b:=inc*.5+(.41 if j==n-1 else .0)
	var key:String="%s/%d/%d"%[house.id,side,j]
	var door:=side==0 and j==0
	var part:=_new(key,house.id,"door" if door else "wall",p,yaw,1.57 if door else inc,2 if door else (3 if finish==Kit.Finish.TIN else 4))
	house.walls.append(key)
	var o:=p-front*.176
	if door:
		count_doors+=1
		house.door=key
		kit.part=house.cap
		for sign_:float in [-1.,1.]:
			var width:float=(a if sign_<0 else b)-.806
			kit.clad(o+frame.x*sign_*(.806+width*.5)+UP*1.495,Vector3(width,2.99,.332),tone,finish,rot,true)
		kit.clad(o+UP*2.657,Vector3(1.623,.666,.332),tone,finish,rot,true)
		kit.part=part
		if house.id=="H0_300_-3960":
			kit.clad(p+UP*1.164,Vector3(1.572,2.328,.166),WOOD,Kit.Finish.OAK,rot,true)
		else:
			kit.insert(Shop.mesh("Block_Door"+str(posmod(hash(house.id),3))),Transform3D(frame,p))
			box_shape(kit,p+UP*1.172,rot,Vector3(1.567,2.296,.172))
	else:
		kit.part=part
		var hole:=inc*.31
		var bottom:=1.07 if house.has("asset") else 1.266
		var top:=2.52 if house.has("asset") else 2.439
		# Collision follows the inside edges of the rebate, not the broad
		# rectangle used for the facade. A broken window is a real void.
		var size:=Vector3(hole/.8,(top-bottom)/1.2,1.)
		var clear_width:=1.46*size.x
		var sill:=bottom+.074*size.y
		var head:=bottom+1.044*size.y
		for sign_:float in [-1.,1.]:
			var width:float=(a if sign_<0 else b)-hole
			kit.clad(o+frame.x*sign_*(hole+width*.5)+UP*1.495,Vector3(width,2.99,.332),tone,finish,rot)
			var solid_w:=width+hole-clear_width*.5
			box_shape(kit,o+frame.x*sign_*(clear_width+solid_w)*.5+UP*1.495,rot,Vector3(solid_w,2.99,.344))
		kit.clad(o+UP*(bottom*.5),Vector3(hole*2.,bottom,.332),tone,finish,rot)
		kit.clad(o+UP*((top+2.99)*.5),Vector3(hole*2.,2.99-top,.332),tone,finish,rot)
		box_shape(kit,o+UP*(sill*.5),rot,Vector3(clear_width,sill,.344))
		box_shape(kit,o+UP*((head+2.99)*.5),rot,Vector3(clear_width,2.99-head,.344))
		var unit:=Transform3D(frame.scaled_local(size),p+UP*bottom)
		var style:=posmod(hash(house.id),3)
		if house.id=="H0_300_-3960":style=2
		kit.insert(Shop.mesh("Block_Jamb"+str(style)),unit)
		if not house.has("asset"):Furniture.wall_finish(kit,house,part,p,frame,inc,j)
		var frosted:bool=house.get("asset","") in ["ColdHouse","Bath"] or (side>0 and house.id!=Furniture.NORTH and posmod(hash(key),7)==0)
		window(kit,part,p-front*.127,sill,head,clear_width)
		kit.insert(Shop.mesh("Block_Light"+str(int(frosted))),unit)
		kit.part=part

static func box_shape(kit:Kit,p:Vector3,rot:Vector3,extent:Vector3)->void:
	var volume:=BoxShape3D.new()
	volume.size=extent
	kit._collide(p,rot,volume)

func window(kit:Kit,wall:Dictionary,p:Vector3,sill:float,head:float,width:float)->void:
	var key:String=wall.key+"/glass"
	var pane:=_new(key,wall.address,"glass",p,wall.yaw,width,1)
	pane.wall=wall.key
	pane.sill=sill
	pane.head=head
	wall.pane=key
	glass_count+=1
	kit.part=pane
	box_shape(kit,p+UP*((sill+head)*.5),UP*float(wall.yaw),Vector3(width,head-sill,.019))

func dresser(kit:Kit,house:Dictionary,anchor:Vector3,sx:float=1.,variant:int=-1)->void:
	var rot:=UP*float(house.yaw)
	var b:=Basis(UP,house.yaw)
	var placed:=Transform3D(b.scaled_local(Vector3(sx,1.,1.)),anchor)
	var paint:=posmod(hash(house.id+"/case"),3) if variant<0 else variant
	house.table=anchor+UP*.946
	house.case_scale=sx
	kit.part=house.cap
	kit.insert(Shop.mesh("Block_Case"+str(paint)),placed)
	box_shape(kit,placed*Vector3(0.,.288,.0),rot,Vector3(2.156*sx,.462,.764))
	box_shape(kit,placed*Vector3(0.,.906,.0),rot,Vector3(2.247*sx,.08,.847))
	box_shape(kit,placed*Vector3(0.,.697,-.366),rot,Vector3(2.156*sx,.358,.049))
	for s:float in [-1.,1.]:
		box_shape(kit,placed*Vector3(.756*s,.688,.0),rot,Vector3(.628*sx,.35,.751))
	var key:String=house.id+"/drawer"
	var bin:=_new(key,house.id,"drawer",anchor,house.yaw,.866*sx,1)
	house.drawer=key
	kit.part=bin
	kit.insert(Shop.mesh("Block_Drawer"+str(paint)),placed)
	box_shape(kit,placed*Vector3(0.,.687,.366),rot,Vector3(.864*sx,.307,.079))
	box_shape(kit,placed*Vector3(0.,.546,.036),rot,Vector3(.822*sx,.018,.605))
	box_shape(kit,placed*Vector3(0.,.657,-.251),rot,Vector3(.814*sx,.219,.021))
	for s:float in [-1.,1.]:
		box_shape(kit,placed*Vector3(s*.403,.655,.036),rot,Vector3(.018*sx,.21,.601))
	kit.part=house.cap

func room(kit:Kit,house:Dictionary,floor_id:int)->void:
	var p:Vector3=house.floor
	var b:=Basis(UP,house.yaw)
	var rot:=UP*float(house.yaw)
	var w:float=house.width
	var d:float=house.depth
	kit.part=house.cap
	if house.id==Furniture.NORTH:
		Furniture.place(kit,"Boarding",b,p)
		kit.box(p+UP*.005,Vector3(w-.513,.034,d-.513),Color("352519"),rot)
		box_shape(kit,p+UP*.026,rot,Vector3(w-.446,.06,d-.446))
	else:
		kit.clad(p+UP*.026,Vector3(w-.446,.06,d-.446),Color("786555"),Kit.Finish.OAK if floor_id%2 else Kit.Finish.TILE,rot,true)
	kit.box(p+UP*2.91,Vector3(w-.3,.116,d-.3),Color("5e5145"),rot)
	for i in 3:
		kit.box(p+b*Vector3(0.,2.791,(i-1)*d*.31),Vector3(w-.31,.18,.14),IRON,rot)
	var fit:=minf(1.,(w*.5-.445)/2.516)
	var loc:=p+b*Vector3(-w*(.267 if w>6. else .244),.0,-d*.5+.833)
	if house.id==Furniture.NORTH:loc+=b*Vector3(-.206,.0,.177)
	dresser(kit,house,loc,fit,1 if house.id==Furniture.NORTH else -1)
	Furniture.furnishings(kit,house)
	kit.part={}

func panel_at(hit:Dictionary)->String:
	if hit.is_empty() or not hit.collider is StaticBody3D:return ""
	var obj:StaticBody3D=hit.collider
	var owner_id:=obj.shape_find_owner(hit.shape)
	var shape:=obj.shape_owner_get_owner(owner_id)
	if not is_instance_valid(shape) or not shape.has_meta("section"):return ""
	var key:=str(shape.get_meta("section"))
	if not sections.has(key) or sections[key].kind=="shell":return ""
	return key

func _motion(part:Dictionary,drop:float=0.)->Transform3D:
	if part.kind=="bench":return Transform3D.IDENTITY
	if part.kind=="drawer":
		return Transform3D(Basis.IDENTITY,Basis(UP,part.yaw).z*(.515*smoothstep(.0,1.,part.angle)))
	var ground:Vector3=sites[part.address].floor
	if drop>0.:
		var b:=Basis(Vector3.RIGHT,drop*.039)
		return Transform3D(b,ground-b*ground-UP*(float(sites[part.address].height)+2.)*drop*drop)
	if part.kind!="door":return Transform3D.IDENTITY
	var pivot:Vector3=part.p-Basis(UP,part.yaw).x*.775
	var rot:=Basis(UP,part.angle*1.53)
	return Transform3D(rot,pivot-rot*pivot)

func _apply(part:Dictionary,drop:float=0.)->void:
	var absent:bool=part.wear>=part.limit or (part.kind!="bench" and sections[part.address].wear>0)
	if part.kind=="glass":
		var wall:Dictionary=sections[part.wall]
		if wall.wear>=wall.limit or sections[part.address].wear>0:
			absent=true
			openings.erase(part.key)
			_erase_mark(part.key)
		elif part.wear:openings[part.key]=part
		else:openings.erase(part.key)
	elif part.has("pane"):_apply(sections[part.pane])
	var moving:=_motion(part,drop)
	var gone:=absent and drop<=0.
	if part.kind=="drawer" and not absent:slid.emit(part.key,moving.origin)
	if part.kind=="shell" and sites[part.address].has("drawer"):
		var cabinet:String=sites[part.address].drawer
		if absent:swings.erase(cabinet)
		_apply(sections[cabinet])
	for item:Array in part.slots:
		var mm:MultiMesh=item[0]
		var t:Transform3D=item[2]
		var shade:Color=item[3]
		if gone:
			t=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.0001),Vector3(t.origin.x,-2.,t.origin.z))
		else:
			t=moving*t
			if part.wear>0:
				shade=shade.darkened(.157*part.wear)
				shade.a=0.
		mm.set_instance_transform(item[1],t)
		mm.set_instance_color(item[1],shade)
	for prop:Array in part.models:
		var model:MeshInstance3D=prop[0]
		model.visible=not gone
		if not gone:model.transform=moving*prop[1]
	for v:Array in part.shapes:
		var col:CollisionShape3D=v[0]
		col.disabled=absent
		if not absent:col.transform=moving*v[1]
	for label:Node3D in part.labels:label.visible=not absent
	if part.kind=="shell" and sites[part.address].lamp:
		sites[part.address].lamp.visible=not absent
	if marks.has(part.key) and not absent:marks[part.key].transform=moving

func toggle(key:String,feet:Vector3)->bool:
	if not sections.has(key):return false
	var part:Dictionary=sections[key]
	if part.kind not in ["door","drawer"] or part.wear>=part.limit or sections[part.address].wear:return false
	var inside:Vector3=Basis(UP,-part.yaw)*(feet-part.p)
	if part.kind=="drawer":
		if not part.open and absf(inside.x)<.5*part.span+.357 and inside.z<1.316:return false
		if part.open and not _drawer_clear(part):return false
		sound("drawer",part.p+UP*.75)
	elif inside.z<.28 and inside.z> -1.944 and inside.x> -1.126 and inside.x<1.116:
		return false
	part.open=not part.open
	changed[key]=true
	swings[key]=part.angle
	return true

func _drawer_clear(part:Dictionary)->bool:
	# A prop dropped onto an open drawer must not be crushed through the
	# cabinet. Factory contents stay on their tray until taken by hand.
	var query:=PhysicsShapeQueryParameters3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(part.span+.025,.351,.556)
	query.collision_mask=4
	query.shape=box
	var b:=Basis(UP,part.yaw)
	query.transform=Transform3D(b,part.p+b*Vector3(.0,.699,.687))
	for hit:Dictionary in get_world_3d().direct_space_state.intersect_shape(query,12):
		if hit.collider.get_meta("drawer","")!=part.key:return false
	return true

func _erase_mark(key:String)->void:
	if marks.has(key):
		var old:Node3D=marks[key]
		old.visible=false
		old.queue_free()
		marks.erase(key)

func _scar(part:Dictionary)->void:
	_erase_mark(part.key)
	if part.wear==0:return
	if part.kind=="glass":
		if openings.has(part.key):marks[part.key]=Shards.remains(self,part)
		return
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(part.key)
	var debris:=Cast.new()
	var yaw:float=part.yaw
	var base:Vector3=part.p
	var b:=Basis(UP,yaw)
	var gone:bool=part.wear>=part.limit
	if gone:
		var total:int=52 if part.kind=="shell" else 16
		for i in total:
			var q:=base+b*Vector3(rng.randf_range(-.47,.47)*part.span,0.,rng.randf_range(-.306,.454))
			if part.kind=="shell":
				q.z+=rng.randf_range(-.43,.43)*float(sites[part.address].depth)
			var size:=rng.randf_range(.043,.218)*(2.61 if part.kind=="shell" else 1.)
			var tall:=size*rng.randf_range(.24,.51)
			debris.beam(q+UP*tall*.42,Vector3(size*1.551,tall,size*.753),WOOD if part.kind=="door" else DUST.lerp(IRON,rng.randf()),Cast.MORTAR,tall*.18,Vector3(rng.randf_range(-.16,.16),rng.randf()*TAU,.116))
	else:
		# Irregular, branching fissures on the outside of the damaged bay.
		var plane:=.169 if part.kind=="door" else (-.092 if part.kind=="bench" else .037)
		for i in 2+int(part.wear):
			var point:=base+b*Vector3(.045,.502 if part.kind=="bench" else 1.531,plane)
			var a:=rng.randf()*TAU
			for j in 6:
				a+=rng.randf_range(-.53,.53)
				var next:=point+b*Vector3(sin(a),cos(a),.0)*rng.randf_range(.018,.101)
				debris.tube(point,next,.0064-j*.0007,Color("231a17"),Cast.BLACK,4)
				point=next
	var scar:=debris.build(self,51.,false)
	if not gone:scar.transform=_motion(part)
	marks[part.key]=scar

func chips(p:Vector3,n:Vector3,tint:Color,amount:int=9)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(p)+hits
	for i in mini(amount,40-loose.size()):
		var body:=RigidBody3D.new()
		var size:=Vector3(.083,.045,.066)*rng.randf_range(.31,1.74)
		var sh:=BoxShape3D.new()
		sh.size=size
		var shape:=CollisionShape3D.new()
		shape.shape=sh
		body.add_child(shape)
		var fragment:=Cast.new()
		fragment.beam(Vector3.ZERO,size,tint.lerp(IRON,rng.randf()*.56),Cast.STONE,size.y*.23)
		fragment.build(body,17.,false)
		body.mass=.19
		body.collision_layer=0
		body.collision_mask=1
		body.position=p+n*.114+Vector3(rng.randfn(0.,.038),rng.randfn(0.,.074),rng.randfn(0.,.038))
		body.linear_velocity=n*rng.randf_range(.23,1.06)+Vector3(rng.randf_range(-.65,.65),rng.randf_range(.147,1.64),rng.randf_range(-.79,.86))
		body.angular_velocity=Vector3(rng.randf_range(-7.,7.),rng.randf_range(-7.,7.),rng.randf_range(-7.,7.))
		add_child(body)
		loose.append({"body":body,"ttl":rng.randf_range(2.4,6.6)})

func strike(key:String,point:Vector3,normal:Vector3)->bool:
	if not sections.has(key):return false
	var part:Dictionary=sections[key]
	var site:Dictionary=sites.get(part.address,{})
	if part.kind in ["shell","drawer"] or part.wear>=part.limit or (not site.is_empty() and site.cap.wear):return false
	if part.kind=="glass" and sections[part.wall].wear>=sections[part.wall].limit:return false
	hits+=1
	part.wear+=1
	if part.wear>=part.limit:swings.erase(key)
	changed[key]=true
	_apply(part)
	_scar(part)
	if part.kind=="glass":
		Shards.burst(self,part,point,normal,loose)
		sound("splinter" if hits%2 else "fracture",point)
		changed_wall.emit(part.key)
		return true
	chips(point,normal,WOOD if part.kind=="door" else DUST,13 if part.wear>=part.limit else 5)
	changed_wall.emit(part.address)
	if part.kind=="bench":
		if part.wear>=part.limit:overturned.emit(part.key)
		return true
	if part.wear>=part.limit:
		var lost:=0
		for id:String in site.walls:
			if sections[id].wear>=sections[id].limit:lost+=1
		if lost>=maxi(3,ceili(site.walls.size()*.43)):
			site.cap.wear=1
			falling[site.id]=0.
			changed[site.id]=true
			for k:String in site.walls:
				swings.erase(k)
				changed[k]=true
				_erase_mark(k)
				_apply(sections[k])
			_apply(site.cap,.0001)
			refresh_roofs()
			collapsed.emit(site.id)
	return true

func advance(dt:float)->void:
	for key:String in swings.keys():
		var door:Dictionary=sections[key]
		door.angle=move_toward(door.angle,1. if door.open else 0.,dt*(2.41 if door.kind=="drawer" else 1.94))
		_apply(door)
		if door.angle==.0 or door.angle==1.:swings.erase(key)
	for id:String in falling.keys():
		falling[id]+=dt*.681
		if falling[id]>=1.:
			falling.erase(id)
			_apply(sections[id])
			_scar(sections[id])
		else:
			_apply(sections[id],falling[id])
	for i in range(loose.size()-1,-1,-1):
		var chip:=loose[i]
		chip.ttl-=dt
		if chip.ttl<=0.:
			chip.body.queue_free()
			loose.remove_at(i)

func freeze(value:bool)->void:
	paused=value
	foley.stream_paused=value
	for piece in loose:piece.body.freeze=value

func snapshot()->Dictionary:
	var state:Dictionary={}
	for key:String in changed:
		var part:Dictionary=sections[key]
		if part.wear or part.open:state[key]=[part.wear,part.open]
	return state

func restore(data:Dictionary)->void:
	openings.clear()
	foley.stop()
	for chip in loose:chip.body.queue_free()
	loose.clear()
	swings.clear()
	falling.clear()
	for key:String in marks.keys():_erase_mark(key)
	var reset:=changed.keys()
	changed.clear()
	for key:String in reset:
		var part:Dictionary=sections[key]
		part.wear=0
		part.open=false
		part.angle=0.
	for key:String in reset:_apply(sections[key])
	for key:String in data:
		if not sections.has(key) or not data[key] is Array or data[key].size()!=2:continue
		var part:Dictionary=sections[key]
		part.wear=clampi(int(data[key][0]),0,part.limit)
		part.open=bool(data[key][1]) and part.kind in ["door","drawer"]
		part.angle=1. if part.open else 0.
		changed[key]=true
		if part.kind=="shell" and part.wear:
			for sub:String in sites[key].walls:changed[sub]=true
	for key:String in changed:
		var part:Dictionary=sections[key]
		_apply(part)
		if part.kind in ["shell","bench"] or not sections[part.address].wear:_scar(part)
	if not reset.is_empty() or not changed.is_empty():refresh_roofs()
