extends Node3D

# North is -Z. The two stalls remain on opposite sides of the raised south bridge.
const Detail := preload("res://market_detail.gd")
const Workshop:=preload("res://workshop.gd")
var authored_fronts:=false
const Fabric=preload("res://structures.gd")
var structures:Fabric
const Kit = preload("res://kit.gd")
const Clothiers = preload("res://market_people.gd")
const RUST := Color("995030")
const LACQUER := Color("b13521")
const INK := Color("282425")
const CREAM := Color("ffdfaa")
const SNOW := Color("cad7e1")
const IRON := Color("45484a")
const WOOD := Color("93603b")
const STEEL := Color("91969a")
const BRASS := Color("d99047")
const GLASS := Color("263340")
const LAMP := Color("ffb050")
const WALL := [Color("716659"),Color("55646a"),Color("69544a"),Color("575554")]
const CLOTH := [Color("873525"),Color("235362"),Color("635142"),Color("294644"),Color("9b5022")]
const COATS := [Color("a55630"), Color("375057"), Color("646052"), Color("673834"),
	Color("39495e"), Color("534738"), Color("a28055"), Color("26343d")]
const MARKETS := ["旧物行", "五金", "粮油铺", "热汤面", "", "电瓶", "机修", "皮货行"]
const ZERO := Vector3.ZERO
const ALONG_Z := Vector3(PI/2,0,0)
const ALONG_X := Vector3(0,0,PI/2)
const WEST_OFFSET := Vector3(12.4,0,0)

const Actor:=preload("res://resident.gd")
const Crowd:=preload("res://pedestrians.gd")
const Transport:=preload("res://transport.gd")
var paths:=Crowd.new()
var vehicles:Array[Transport]=[]
var parked_vehicles:Array[StaticBody3D]=[]
var cold:=.4
var traffic_peak:=false
var driving:=false
var player_velocity:=Vector3.ZERO
var route_clock:=0.
var actors:Array[Actor]=[]
var counter_guests:Array[Actor]=[]
const END_SEAT:=113.226
var posts:Dictionary={}
var observer:=Vector3(8.46,0.,116.63)
var dialogue:=""
var clock:=0.
var reduced:=false
var shadow_lights:Array[OmniLight3D]=[]
var kitchen_key:OmniLight3D

func practicals(cinema:bool,low:bool)->void:
	if kitchen_key:kitchen_key.shadow_enabled=not low
	for light in shadow_lights:
		light.shadow_enabled=cinema
		light.shadow_bias=.038
		light.shadow_normal_bias=.78
		light.shadow_blur=1.46
		light.distance_fade_shadow=9.5
var active_poses:=0

var stalls: Kit
var tailor := Clothiers.new()
var dice := RandomNumberGenerator.new()
var vapor: ShaderMaterial
var sewing := Node3D.new()
var extra_pot := Node3D.new()
var today: Label3D
var shop_state := Vector3i(-1,-1,-1)
var street: Node3D
var brush := preload("res://lettering.gd").brush()
var footprint: PlaneMesh
var contact: QuadMesh
var halo: QuadMesh

func build() -> void:
	dice.seed = 132455
	street = self
	stalls = Kit.new(self)
	_steam_material()
	_ward_steam()
	footprint = PlaneMesh.new()
	footprint.size=Vector2(1.64,1.62)
	contact = _blur(Color(.007,.006,.008,.93),false)
	halo = _blur(Color(1.0,.523,.228,.416),true)
	_lanes()
	authored_fronts=structures!=null and Workshop.has("Block_Terrace00") and FileAccess.file_exists("res://terraces.json")
	if authored_fronts:
		preload("res://terraces.gd").build(stalls,structures)
	for z: float in [86.5, 94.0, 101.5, 109.0, 117.0, 133.65]:
		_tenement(1,z,4.7 if z>125 else 6.7)
	_poles(1)
	# Different façades keep the service road readable in both directions.
	_booth(1,86.5,0)
	_booth(1,93.2,1)
	_booth(1,102.2,2)
	_booth(1,112.0,3)
	_soup()
	_diners()
	_gateway()
	_winter_street()
	_walkers()
	_story_props()
	stalls.flush()
	street = Node3D.new()
	add_child(street)
	street.position = WEST_OFFSET
	stalls = Kit.new(street)
	for z: float in [86.5, 94.0, 101.5, 109.0, 117.0]:
		_tenement(-1,z,6.7)
	_poles(-1)
	_booth(-1,89.0,5)
	_booth(-1,96.0,2)
	_booth(-1,105.0,6)
	_booth(-1,116.8,7)
	_repair()
	stalls.flush()
	street = self
	stalls = null
	for actor in actors:
		if not actor.pacing and actor.global_position.y<1.:paths.blocked.append(actor.global_position)
	for p in [Vector3(9.81,0.,111.03),Vector3(9.81,0.,110.14),Vector3(9.81,0.,END_SEAT)]:paths.blocked.append(p)
	for j in 3:
		var rider:=Transport.new()
		rider.plan(j)
		add_child(rider)
		rider.build(self)
		vehicles.append(rider)
		paths.carts.append(rider)
	_parking()

func _parking()->void:
	if not structures:return
	# Local loading bays face away from the radial pedestrian crossings.
	var bays:Dictionary={
		"SouthClock":[-8.155,2.976,PI-.173,"燧  A·0815",2],
		"ColdHouse":[4.587,4.082,-1.337,"燧  76·18",0],
		"Salvage":[-5.164,4.373,1.889,"燧  27·93",0]}
	for site:Dictionary in structures.sites.values():
		if not bays.has(site.get("asset","")):continue
		var row:Array=bays[site.asset]
		var bus:bool=row[4]!=0
		var frame:=StaticBody3D.new()
		frame.name=site.asset+"_parked"
		frame.set_meta("bay",site.asset)
		frame.set_meta("bus",bus)
		frame.position=site.floor+Basis(Vector3.UP,site.yaw)*Vector3(row[0],0.,site.depth*.5+row[1])
		frame.rotation.y=site.yaw+row[2]
		add_child(frame)
		var coach:=preload("res://coachwork.gd").new()
		coach.parked=row[3]
		coach.build(frame,self,row[4])
		var size:=Vector3(2.225,2.876,5.676) if bus else Vector3(1.207,1.23,2.534)
		var wall:=CollisionShape3D.new()
		var bounds:=BoxShape3D.new()
		bounds.size=size
		wall.position.y=size.y*.5
		wall.shape=bounds
		frame.add_child(wall)
		parked_vehicles.append(frame)

func person(pos:Vector3,coat:Color,yaw:float,role:int=-1,style:int=-1,motion:String="")->Actor:
	var actor:=_resident(pos,coat,yaw,dice.randi_range(0,3) if style<0 else style,0.,role)
	if motion!="":actor.occupy(motion)
	return actor

func assign(id:String,actor:Actor)->void:
	posts[id]=actor
	actor.watching=true
	actor.name="Resident_"+id

func converse(id:String,line:String="")->void:
	dialogue=id
	for key:String in posts:posts[key].talk(key==id,line)


func _resident(pos: Vector3, coat: Color, yaw: float, outfit: int, pace: float, identity: int=-1) -> Actor:
	var model := tailor.figure(coat,outfit,pace,dice.randf_range(0.0,TAU),identity)
	model.position = pos
	model.rotation.y = yaw
	var h := dice.randf_range(.949,1.043)
	model.scale = Vector3(dice.randf_range(.94,1.074), h, 1.0)
	street.add_child(model)
	actors.append(model)
	var shade:=MeshInstance3D.new()
	shade.name="Feet"
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.mesh=footprint
	shade.position=Vector3.UP*.029
	shade.visibility_range_end=29.
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://contact.gdshader")
	model.feet=mat
	shade.material_override=mat
	model.add_child(shade)
	return model

func _walkers() -> void:
	for group in 4:
		var count:int=[6,6,5,4][group]
		for i in count:
			var speed:=dice.randf_range(.797,1.369)
			var role:int=[0,3,8,1,2,9,10,11,5,7,6][(i*3+group)%11]
			var body:=_resident(ZERO,COATS[(i+group*2)%COATS.size()],.0,(group+i)%4,speed,role)
			var fraction:=(i+.291+group*.127+dice.randf_range(-.095,.095))/count
			# Allow a clear departure from the delivery bay. Once the routes
			# advance, both sides of the arcade stay open to foot traffic.
			if group==0 and i==3:fraction=.646
			if group==0 and i==2:fraction=.294
			paths.add(body,group,speed,fraction)
	# Groupless silhouettes pause by the products, outside the two marked walkways.
	person(Vector3(10.48,0,103.38), COATS[6],1.76)
	person(Vector3(2.086,0,116.43), COATS[1],-1.42)
	person(Vector3(2.052,0,94.82), COATS[0],-1.85)
	person(Vector3(10.49,0,88.20), COATS[7],1.67)
	person(Vector3(2.135,0,106.24), COATS[7],-1.41)
	person(Vector3(2.096,0,103.827), COATS[3],-1.49)
	for i in 12:
		var px := dice.randf_range(3.,10.)
		if px < 7 or px > 8.98:
			person(Vector3(px,0,dice.randf_range(72.,79.)),COATS[i%8],dice.randf()*TAU)

func _process(delta: float) -> void:
	advance_life(minf(delta,.104))

# The offline camera can cut to any district in the same take.
var all_poses:=false
func advance_life(dt:float)->void:
	var cam:=get_viewport().get_camera_3d()
	var aim:=-cam.global_basis.z if cam else Vector3.FORWARD
	if cam:observer=cam.global_position-Vector3.UP*1.6
	clock+=dt
	for pair:Array in ward_plumes:
		var jet:CPUParticles3D=pair[0]
		var show_jet:bool=pair[1].wear==0 and jet.position.distance_squared_to(observer)<49.*49.
		if show_jet!=jet.visible:
			jet.visible=show_jet
			jet.emitting=show_jet
			if show_jet:jet.restart()
	# Physics and the visible meshes consume the same continuous distance.
	# Split a slow display frame rather than snapping through a collision.
	var local:=observer.y> -3. and absf(observer.x)<51. and observer.z>54. and observer.y<17.
	# When re-entering the street only the walkers owe a deferred update.
	if local and route_clock>0.:
		var backlog:=maxi(1,ceili(route_clock*30.))
		for part in backlog:paths.tick(route_clock/backlog,observer)
		route_clock=0.
	route_clock+=dt
	if local or route_clock>=.145:
		var n:=maxi(1,ceili(route_clock*30.-.001))
		var step:=route_clock/n
		for part in n:
			paths.tick(step,observer)
			if driving and local:
				for v in vehicles:v.advance(step,paths,observer,player_velocity,cold,traffic_peak)
		route_clock=0.
	if driving and not local:
		var steps:=maxi(1,ceili(dt*30.-.001))
		for part in steps:
			for v in vehicles:v.advance(dt/steps,paths,observer,player_velocity,cold,traffic_peak)
	active_poses=0
	for actor in actors:
		if all_poses:
			actor.update_pose(dt,observer,minf(23.,actor.global_position.distance_squared_to(observer)),true)
			continue
		var diff:=actor.global_position-observer
		var depth:=diff.dot(aim)
		var d2:=diff.length_squared()
		var prev:=actor.updates
		if (actor.global_position.y< -3.)!=(observer.y< -3.):
			if actor.tier<3:actor._budget(5500.,false)
			continue
		var in_front:=depth>-.61 and (depth*depth>.214*d2 or d2<20.)
		actor.update_pose(dt,observer,d2*(1.19 if reduced else 1.),in_front)
		if actor.updates>prev:active_poses+=1

func _tenement(side: int, z: float, width: float) -> void:
	var floors := 1 if side < 0 and z>93 else dice.randi_range(2,4)
	var h := 3.12*floors+.55
	var x := side*dice.randf_range(13.85,14.4)
	var depth := 6.9 if side > 0 else 1.68
	var colour: Color = WALL[dice.randi_range(0,WALL.size()-1)]
	if authored_fronts:
		# Carved ground floors already have their own walls. Keep the original
		# generation order for the neighbouring service yard and storefronts.
		for _window in floors*3:dice.randi()
		dice.randf_range(.84,depth*.79)
		if z<119 and side>0:
			var rear_h:=dice.randf_range(5.5,11)
			var rear:=Vector3(24.4,rear_h*.5,z)
			stalls.clad(rear,Vector3(4.4,rear_h,width),colour.darkened(.13),Kit.Finish.BRICK,ZERO,true)
			stalls.box(Vector3(24.4,rear_h+.08,z),Vector3(4.8,.22,width+.21),SNOW)
			for j in 3:
				var pos:=Vector3(26.61,rear_h-1.42,z+2*(j-1))
				stalls.box(pos,Vector3(.13,1.22,1.32),INK)
				stalls.box(pos+Vector3.RIGHT*.054,Vector3(.054,1.062,1.21),LAMP if j<2 else GLASS,ZERO,false,.67 if j<2 else .0)
				stalls.box(pos+Vector3.RIGHT*.091,Vector3(.048,1.143,.047),IRON)
				stalls.box(pos+Vector3(.092,-.558,.0),Vector3(.247,.06,1.41),SNOW)
		return
	var kind:=roundi(z/7.5)+side
	var skin:int=[Kit.Finish.BRICK,Kit.Finish.PLASTER,Kit.Finish.TIN,Kit.Finish.BRICK,Kit.Finish.TIN][kind%5]
	stalls.clad(Vector3(x+.5*depth*side,h*.5,z),Vector3(depth,h,width),colour,skin,ZERO,true)
	Detail.repair(stalls,side,x,z,h,width,kind)
	stalls.box(Vector3(x+.5*depth*side,h+.08,z),Vector3(depth+.56,.17,width+.43),IRON)
	stalls.box(Vector3(x+.5*depth*side,h+.24,z),Vector3(depth+.59,.18,width+.52),SNOW)
	for floor_idx in floors:
		var y := 1.72+3.12*floor_idx
		stalls.box(Vector3(x-.039*side,y+1.31,z),Vector3(.32,.165,width+.08),STEEL)
		for j: int in [-1,0,1]:
			var wz := z+j*width*.305
			var c := [GLASS,Color("d9954e"),Color("8a613f"),GLASS][dice.randi()%4] as Color
			var glow := .045 if c==GLASS else .89
			stalls.box(Vector3(x-.032*side,y,wz),Vector3(.1,1.42,1.33),INK)
			stalls.box(Vector3(x-.087*side,y,wz),Vector3(.052,1.26,1.18),c,ZERO,false,glow)
			stalls.box(Vector3(x-.13*side,y,wz),Vector3(.045,1.3,.054),IRON)
			stalls.box(Vector3(x-.13*side,y+.25,wz),Vector3(.045,.054,1.28),IRON)
			stalls.box(Vector3(x-.17*side,y-.69,wz),Vector3(.37,.064,1.42),SNOW)
	stalls.cyl(Vector3(x-.21*side,h*.5,z+width*.459),.101,h+.29,RUST)
	var cx := x+side*dice.randf_range(.84,depth*.79)
	stalls.cyl(Vector3(cx,h+.95,z-.91),.22,1.74,IRON)
	stalls.cyl(Vector3(cx,h+1.78,z-.91),.32,.19,RUST)
	if z < 119 and side>0:
		# A second row leaves a narrow service lane behind the worked frontage.
		var back_height := dice.randf_range(5.5,11)
		var rear := 24.4*side
		stalls.box(Vector3(rear,back_height*.5,z),Vector3(4.4,back_height,width),colour.darkened(.13),ZERO,true)
		stalls.box(Vector3(rear,back_height+.08,z),Vector3(4.8,.22,width+.21),SNOW)
		for j in 3:
			stalls.box(Vector3(rear+side*2.21,back_height-.95,z+2*(j-1)),Vector3(.14,.66,1.15),LAMP,ZERO,false,.66)

func _booth(side: int, z: float, kind: int) -> void:
	var x := side*11.88
	var canvas: Color = CLOTH[kind%CLOTH.size()]
	if kind == 3:
		canvas = LACQUER
	if kind == 6:
		canvas = Color("316471")
	var tilt := Vector3(0,0,side*.203)
	if not Workshop.has("Market_Canopy"):
		var sail:=preload("res://awning.gd").new()
		street.add_child(sail)
		sail.build(side,z,kind,canvas)
		stalls.cyl(Vector3(9.69*side,2.67,z),.055,5.68,IRON,ALONG_Z)
	for edge: int in [-1,1]:
		var edge_z := z+edge*2.57
		stalls.cyl(Vector3(10.91*side,1.244,edge_z),.049,2.488,IRON,ZERO,true)
		if not Workshop.has("Market_Canopy"):
			stalls.box(Vector3(x,2.978,edge_z),Vector3(4.6,.082,.08),WOOD,tilt)
		stalls.box(Vector3(12.97*side,1.42,edge_z),Vector3(2,.057,.086),WOOD)
		for ring in 3:
			stalls.cyl(Vector3(10.91*side,.5+ring*.64,edge_z),.058,.064,STEEL)
	# Painted sign plus a split-flap style projecting lightbox.
	_sign(kind,side,z,canvas)
	# Counter collision leaves enough room to talk to the proprietor.
	var bench:Dictionary={}
	if structures and kind not in [3,6]:
		structures.counter(stalls,side,z)
		bench=stalls.part
	Detail.bench(stalls,side,z,kind)
	for j: int in [-1,1]:
		_bulb(Vector3(side*10.795,2.419 if kind==3 and j==1 else 2.316,z+j*1.496))
	for shelf in 3:
		for j in (0 if kind==3 else 10):
			var jar_h := dice.randf_range(.221,.421)
			stalls.cyl(Vector3(side*13.295,.533+.572*shelf+jar_h*.5,z+(j-4.5)*.406),
				.128,jar_h,WALL[j%WALL.size()],ZERO,false,.0,8)
	# Lamps attach to the two hooks. A softer light picks up the reflected
	# warmth of the wood counter below the nearest shade.
	var near:=1 if kind in [0,1,3,7] else -1
	var strength:=1.985 if kind==3 else (2.64 if kind==6 else (1.67 if kind in [0,7,1] else 1.013))
	_lit(Vector3(side*10.788,2.224 if kind==3 else 2.164,z+near*1.496),4.46,strength)
	if kind in [3,6,0,7]:
		_lit(Vector3(side*10.794,2.171,z-near*1.496),4.22,strength*.754)
	if kind==3:
		# Low, weak stove bounce. A cooler window edge separates hair from the shelves.
		_lit(Vector3(side*11.13,1.38,z+.061),1.53,.119)
		var edge:=OmniLight3D.new()
		edge.position=Vector3(12.32,2.24,111.06)
		edge.light_color=Color("b6c9e0")
		edge.light_size=.386
		edge.light_energy=.851
		edge.omni_range=2.636
		edge.light_specular=.226
		edge.distance_fade_enabled=true
		edge.distance_fade_begin=9.5
		edge.distance_fade_length=6.
		street.add_child(edge)
	if kind not in [3,6]:
		stalls.part=bench
		for j in 4:
			_crate(side*11.13,.996,z+(j-1.5)*1.034,kind)
		stalls.part={}
		_barrel(Vector3(side*12.23,.0,z+2.0))
		_resident(Vector3(side*11.96,0,z+.184),COATS[kind],-side*PI*.5,kind%4,.0)

func _bulb(p: Vector3) -> void:
	_glow(p+Vector3(0,-.084,.077),.377)
	Detail.lantern(stalls,p)

func _lit(p: Vector3, reach: float, energy: float) -> void:
	var light := OmniLight3D.new()
	light.position = p
	light.light_energy = energy*.799
	light.light_color = Color("ffaf69")
	light.light_size=.129
	light.light_specular=.455
	light.light_volumetric_fog_energy=1.17
	light.omni_range = reach
	light.omni_attenuation = 1.24
	light.distance_fade_enabled = true
	light.distance_fade_begin = 27.0
	light.distance_fade_length = 9.0
	# Only nearby pendants are shadow casters. Cold ambient fill must remain
	# visible behind the foreground cook and at the bottom of the awning.
	if (absf(p.z-113.496)<.02 and p.x>10.) or (absf(p.z-103.504)<.02 and p.x<0.):
		shadow_lights.append(light)
		light.light_size=.086
		light.light_specular=.723
		light.light_color=Color("ffbe83")
	street.add_child(light)
	

func _barrel(p: Vector3) -> void:
	stalls.cyl(p+Vector3.UP*.466,.31,.932,RUST,ZERO,true,0.,16)
	for h: float in [.014,.32,.6,.934]:
		stalls.cyl(p+Vector3.UP*h,.321,.036,STEEL)
	stalls.cyl(p+Vector3.UP*.968,.304,.032,SNOW)

func _crate(x: float, base: float, z: float, kind: int) -> void:
	var c := BRASS if kind%2 else WOOD
	stalls.box(Vector3(x,base+.076,z),Vector3(.576,.149,.876),c)
	for s: int in [-1,1]:
		for h: float in [.14,.244]:
			stalls.box(Vector3(x+s*.282,base+h,z),Vector3(.058,.093,.88),c)
			stalls.box(Vector3(x,base+h,z+s*.436),Vector3(.588,.093,.051),c)
	for i in 8:
		var pos := Vector3(x+.119*((i%2)*2-1),base+.214,z+(floori(i*0.5)-1.5)*.203)
		if kind == 2:
			stalls.cyl(pos,.086,dice.randf_range(.201,.239),Color("659341"),ZERO,false,0.,7,.117)
		else:
			stalls.cyl(pos,.091,dice.randf_range(.186,.436),WALL[i%4],ZERO,false,0.,8,.071)

func _steam_material() -> void:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = .022
	n.fractal_octaves = 5
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 34.
	var t := n.get_seamless_image(512,512)
	t.generate_mipmaps()
	vapor = ShaderMaterial.new()
	vapor.shader = preload("res://wisps.gdshader")
	vapor.set_shader_parameter("turbulence",ImageTexture.create_from_image(t))

var ward_plumes:Array[Array]=[]
func _ward_steam()->void:
	if not structures:return
	var sources:Dictionary={
		"Canteen":[[3.164,1.351,1.939,.947],[4.57,1.641,1.982,.541],[-5.381,5.502,-3.133,3.1]],
		"ColdHouse":[[1.779,.718,1.112,1.219]],
		"Pump":[[3.476,13.661,-3.487,5.61],[1.69,1.499,2.49,1.074]],
		"WestInn":[[-3.457,11.36,-6.113,3.121]],
		"Dorm":[[-1.461,8.879,-4.369,2.784]],
		"Bath":[[-4.937,8.416,-4.447,4.17],[4.937,8.416,-4.447,3.653]]}
	for lot:Dictionary in structures.sites.values():
		if not sources.has(lot.get("asset","")):continue
		var b:=Basis(Vector3.UP,lot.yaw)
		for pos:Array in sources[lot.asset]:
			var q:Vector3=lot.floor+b*Vector3(pos[0],pos[1],pos[2]+lot.depth*.5)
			var rise:float=pos[3]
			var v:=_steam(q)
			v.amount=37 if rise<1.7 else 48
			v.initial_velocity_min=.278*rise
			v.initial_velocity_max=.758*rise
			v.scale_amount_min=.194*rise
			v.scale_amount_max=.759*rise
			v.set_instance_shader_parameter("source_height",q.y)
			v.set_instance_shader_parameter("rise",rise)
			v.emitting=false
			v.visible=false
			ward_plumes.append([v,lot.cap])

func _steam(where: Vector3) -> CPUParticles3D:
	var mist := CPUParticles3D.new()
	mist.amount = 53
	mist.lifetime = 2.19
	mist.direction = Vector3(-.35,.9,-.15)
	mist.initial_velocity_min = .298
	mist.initial_velocity_max = .69
	mist.gravity = Vector3(-.139,.082,-.029)
	mist.spread = 33.0
	mist.scale_amount_min = .312
	mist.scale_amount_max = .872
	mist.preprocess = 2.19
	var g := Gradient.new()
	g.colors = PackedColorArray([Color.WHITE,Color(1.,1.,1.,.0)])
	mist.color_ramp = g
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = vapor
	mist.mesh = quad
	mist.position = where
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mist)
	return mist

func _soup() -> void:
	var cook := _resident(Vector3(11.74,0,112.28),Color("a34c31"),-PI/2-.105,4,0)
	cook.scale = Vector3(.964,.997,.973)
	assign("noodle",cook)
	# Charcoal brazier, copper stockpot with rolled rim, strainer and six bowls.
	if not Workshop.has("HotSoup"):
		stalls.cyl(Vector3(11.12,1.049,112.0),.287,.099,INK,ZERO,false,0.,32)
		stalls.cyl(Vector3(11.12,1.111,112.0),.24,.043,Color("ff6a17"),ZERO,false,2.8,36)
	var counter := preload("res://wares.gd").new()
	add_child(counter)
	counter.build()
	var spoon:=preload("res://wares.gd").new()
	cook.add_child(spoon)
	spoon.strainer(cook)
	_steam(Vector3(11.12,1.316,112))
	# Propped painted shop-hours board, deliberately not a floating icon.
	stalls.box(Vector3(12.038,.827,114.576),Vector3(.986,1.56,.087),WOOD,Vector3(-.113,0,0),true)
	stalls.box(Vector3(12.038,.83,114.64),Vector3(.921,1.473,.049),Color("23362e"),Vector3(-.113,0,0))
	today = stalls.sign_text("今日有面\n热汤免费",Vector3(12.038,.89,114.69),0,.193,CREAM)
	today.rotation.x = -.113

func finish_counter()->void:
	# Append the new customer after the established roster for stable save IDs.
	var guest:=person(Vector3(10.35,0.,END_SEAT),Color("604e43"),1.49,5,6,"dine")
	guest.scale=Vector3.ONE
	guest.set_meta("stall","收工的车夫")
	counter_guests.append(guest)
	paths.blocked.append(guest.global_position)
	for index in counter_guests.size():
		var diner:=counter_guests[index]
		diner.set_meta("workplace","")
		diner.set_meta("meal_key","kitchen/noodles%d"%index)
		diner.set_meta("seat_job",diner.activity)
	# Keep the queue on the cleared apron, outside the wheel path. Each
	# customer is part of the resident registry and the foot-traffic solver.
	for row:Array in [
		[2.039,105.086,-1.294,10,1,"look","等修车的货工","535044"],
		[2.127,109.535,-.217,8,2,"cold","卸货工","3f4b52"],
		[2.244,110.579,-2.892,3,0,"wait","夜班工人","6b4337"],
		[2.152,96.438,-1.668,11,3,"look","采购员","47494b"],
		[10.284,101.597,1.203,2,0,"wait","送货人","635740"],
		[10.331,93.54,1.863,1,2,"cold","学徒","484e55"]]:
		var customer:=person(Vector3(row[0],0.,row[1]),Color(row[7]),row[2],row[3],row[4],row[5])
		customer.set_meta("stall",row[6])
		paths.blocked.append(customer.global_position)

const COUNTER_SEAT_TOP:=.4262
const SEAT_BOARD:=.061
func _diners() -> void:
	# Low stools and a narrow shelf wrap the end of the counter. The public lane stays clear.
	for j in 3:
		var z := END_SEAT if j==2 else 111.16-j*.814
		if j<2:
			var c := Color("684c3b") if j==0 else Color("405552")
			var seated := _resident(Vector3(10.35,0,z),c,1.49+.094*j,6+j,0)
			seated.scale=Vector3.ONE
			counter_guests.append(seated)
		var center := Vector3(10.35,COUNTER_SEAT_TOP-SEAT_BOARD*.5,z)
		stalls.cyl(center,.24,SEAT_BOARD,WOOD,ZERO,true,0,20)
		for dx: float in [-1,1]:
			for dz: float in [-1,1]:
				stalls.cyl(center+Vector3(dx*.14,-.198,dz*.14),.034,.403,INK,Vector3(-dz*.11,0,dx*.11))
		var rim := Vector3(10.876,1.055,z)
		var soup := _steam(rim+Vector3.UP*.08)
		soup.amount = 10
		soup.lifetime = .72
		soup.scale_amount_min=.18
		soup.scale_amount_max=.38
	var panel := Vector3(10.69,.881,110.816)
	stalls.box(panel,Vector3(.34,.084,1.77),Color("71513d"),ZERO,true)
	var wet := OmniLight3D.new()
	kitchen_key=wet
	wet.position=Vector3(10.86,2.157,111.121)
	wet.light_color=Color("ffcb9c")
	wet.light_energy=.856
	wet.light_specular=.277
	wet.omni_range=3.83
	wet.shadow_enabled=true
	wet.shadow_bias=.032
	wet.shadow_normal_bias=.59
	wet.light_size=.112
	wet.distance_fade_enabled=true
	wet.distance_fade_begin=12.
	wet.distance_fade_length=6.
	add_child(wet)
	# Indirect light from the window strikes shoulders, crockery and the kerb.
	# Keep this within the width of the opening, away from the lantern glass.
	_bounce(Vector3(10.62,1.948,113.87),Vector3(9.862,.91,112.36),Color("ffc284"),2.38,4.02)
	_bounce(Vector3(6.29,3.39,114.37),Vector3(7.07,.71,111.86),Color("cedefd"),4.93,6.51)
	_bounce(Vector3(1.934,2.438,105.66),Vector3(3.86,.24,105.236),Color("ffc083"),3.41,5.12)

func _bounce(source:Vector3,target:Vector3,tone:Color,energy:float,reach:float)->void:
	var lamp:=SpotLight3D.new()
	lamp.position=source
	lamp.basis=Basis.looking_at(target-source,Vector3.UP)
	lamp.light_color=tone
	lamp.light_energy=energy
	lamp.light_indirect_energy=.0
	lamp.light_volumetric_fog_energy=.0
	lamp.light_specular=.14
	lamp.spot_angle=52.
	lamp.spot_angle_attenuation=1.58
	lamp.spot_range=reach
	lamp.spot_attenuation=1.67
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=12.
	lamp.distance_fade_length=7.
	add_child(lamp)

func _repair() -> void:
	_service_marker()
	assign("repair",_resident(Vector3(-11.8,0,105),Color("496377"),PI/2,5,0))
	for j in 3:
		var z := 103.479+j*1.52
		stalls.box(Vector3(-11.2,1.13,z),Vector3(.54,.249,.611),IRON)
		stalls.box(Vector3(-11.2,1.288,z),Vector3(.544,.091,.621),RUST)
		for i in 4:
			stalls.cyl(Vector3(-10.957,1.158,z+(i-1.5)*.136),.036,.084,STEEL,ALONG_X)
	# Slotted shock absorbers and rows of stacked rubber wheel rims.
	for i in 4:
		stalls.cyl(Vector3(-12.31,.121+i*.23,107.31),.413,.209,INK,ZERO,true,.0,20)
		stalls.cyl(Vector3(-12.31,.228+i*.23,107.31),.231,.018,STEEL)
		stalls.cyl(Vector3(-12.31,.24+i*.23,107.31),.145,.01,INK)
	for i in 5:
		stalls.cyl(Vector3(-11.11,1.049,105.594+i*.121),.032,.485,STEEL,ALONG_X)
	var sparks := CPUParticles3D.new()
	sparks.position = Vector3(-11.18,1.341,105.028)
	sparks.direction = Vector3(1,.838,.174)
	sparks.spread = 31
	sparks.amount = 19
	sparks.lifetime = .468
	sparks.explosiveness = .49
	sparks.randomness = .58
	sparks.gravity = Vector3(0,-11,0)
	sparks.initial_velocity_min = 1.53
	sparks.initial_velocity_max = 2.89
	sparks.particle_flag_align_y = true
	var glint := BoxMesh.new()
	glint.size = Vector3(.009,.051,.009)
	var ember := StandardMaterial3D.new()
	ember.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember.albedo_color = Color("ffcb69")
	glint.material = ember
	sparks.mesh = glint
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	street.add_child(sparks)

func _service_marker()->void:
	# A two-sided timber shingle at the service entrance, one bay south
	# of the workbench. Its welded arm meets both ends of the crossbar.
	var marker:=preload("res://signboard.gd").new()
	street.add_child(marker)
	marker.position=Vector3(-10.617,2.194,110.174)
	marker.rotation=Vector3(-.018,.477,-.051)
	marker.construct("机修",Vector3(.45,.971,.046),8)
	var left:=marker.transform*Vector3(-.205,.597,0)
	var right:=marker.transform*Vector3(.205,.618,0)
	var foot:=Vector3(-11.447,0.,110.35)
	stalls.cyl(foot+Vector3.UP*1.397,.048,2.794,IRON,ZERO,true,.0,14)
	stalls.cyl(foot+Vector3.UP*.159,.094,.317,RUST,ZERO,false,.0,12)
	Detail.rod(stalls,foot+Vector3.UP*2.764,right,.032,IRON)
	Detail.rod(stalls,foot+Vector3.UP*2.315,left,.022,RUST)
	Detail.rod(stalls,foot+Vector3.UP*2.652,Vector3(-14.28,3.014,110.35),.029,IRON)
	stalls.box(foot+Vector3.UP*2.782,Vector3(.189,.076,.151),SNOW)
	_lit(marker.position+Vector3(.539,.27,.961),2.38,.673)

func _poles(side: int) -> void:
	if Workshop.has("Market_Canopy"):return
	for i in 4:
		var z := 85.5+11.5*i
		var x := 10.77*side
		stalls.cyl(Vector3(x,2.83,z),.082,5.66,IRON,ZERO,true)
		stalls.box(Vector3(x,5.42,z),Vector3(1,.125,.152),WOOD)
		for j: int in [-1,1]:
			stalls.cyl(Vector3(x+j*.327,5.516,z),.054,.227,CREAM)
			if i < 3:
				_wire(Vector3(x+j*.327,5.513,z),Vector3(0,0,11.50),.624+j*.138)
		if i in [1,3]:
			_wire(Vector3(x,5.516,z),Vector3(side*3.35,0,0),.92)
			stalls.cyl(Vector3(x+-side*.556,3.669,z),.071,1.12,IRON,ALONG_X)
			stalls.box(Vector3(x-1.12*side,3.624,z),Vector3(.573,.18,.314),IRON)
			stalls.box(Vector3(x-1.12*side,3.511,z),Vector3(.469,.051,.277),CREAM,ZERO,false,1.52)

func _wire(start: Vector3, span: Vector3, sag: float) -> void:
	var pos := start
	for j in 8:
		var t := (j+1)/8.0
		var to := start + span*t + Vector3.DOWN*4*t*(1-t)*sag
		var line := to - pos
		stalls.cyl((pos+to)*.5,.015,line.length()+.01,INK,
			Quaternion(Vector3.UP,line.normalized()).get_euler(),false,0.,6)
		pos = to

func _gateway() -> void:
	# Leave the east-west route z=124±3 completely clear.
	var p := Vector3(11.046,2.294,120.275)
	stalls.cyl(Vector3(11.583,1.814,120.211),.058,3.628,IRON,ZERO,true)
	stalls.box(p,Vector3(.796,2.431,.128),Color("952e21"))
	stalls.box(p+Vector3.UP*1.267,Vector3(.886,.11,.221),SNOW)
	stalls.sign_text("南\n门\n集\n市",p+Vector3(0,0,.079),0,.417,CREAM)
	stalls.box(Vector3(11.341,3.48,120.218),Vector3(1.355,.085,.134),IRON)
	_lit(Vector3(10.96,2.429,120.889),3.96,1.17)
	# Weathered public telephone at the end of the market.
	stalls.box(Vector3(12.91,1.123,119.123),Vector3(.611,2.247,1.268),IRON,ZERO,true)
	stalls.box(Vector3(12.59,1.335,119.123),Vector3(.133,1.142,1.138),Color("958356"))
	stalls.box(Vector3(12.33,2.289,119.123),Vector3(1.91,.121,1.596),RUST)
	stalls.box(Vector3(12.33,2.358,119.123),Vector3(1.933,.064,1.611),SNOW)
	stalls.box(Vector3(12.506,1.54,119.123),Vector3(.065,.21,.367),Color("a4c7a6"),ZERO,false,.43)
	stalls.sign_text("公用电话",Vector3(12.496,1.811,119.123),-PI/2,.182,CREAM)
	for i in 12:
		stalls.box(Vector3(12.468,1.35-floori(i*.3334)*.078,119.123+(i%3-1)*.112),Vector3(.032,.066,.094),INK)
	stalls.cyl(Vector3(12.456,1.382,119.483),.038,.489,INK)
	for h: float in [1.144,1.624]:
		stalls.cyl(Vector3(12.422,h,119.483),.083,.116,INK,ALONG_X)

func _winter_street()->void:
	for side: float in [-1.,1.]:
		for j in 5:
			var z:=92.5+j*5.12
			var x:=10.1 if side>0 else 2.35
			var p := Vector3(x,0,z)
			if absf(z-112.)<2.7: continue
			for k in 4:
				var loc:=p+Vector3(side*.12,.017+float(k)*.092,.08*float(k))
				stalls.box(loc,Vector3(.73,.076,.63),WALL[k],Vector3(-.05,.086,.015))
			stalls.box(p+Vector3(.04,.435,.1),Vector3(.51,.25,.5),Color("665342"))
			_shadow(self,p,Vector2(1.71,1.45))
	if not Workshop.has("Market_Canopy"):
		for j in 4:
			var q := Vector3(1.78,4.94+j*.118,91.34+j*.738)
			_wire(q,Vector3(9.31,.4,-4.78-j*.54),.81+j*.111)
	for i in 7:
		var p := Vector3(12.87 if i%2==0 else 1.16,5.75+i%3,87.31+i*3.08)
		var smoke := _steam(p)
		smoke.amount=21
		smoke.lifetime=5.
		smoke.scale_amount_min=1.03
		smoke.scale_amount_max=2.57
		smoke.direction=Vector3(-.5,1.,-.2)
		smoke.gravity=Vector3(-.22,.26,0)
		smoke.preprocess=3.15
		smoke.visibility_range_end=66.

# Tailor supplies stay on the table. Successful meals bring
# a working machine to the table and a second pot to the stove.
func _story_props() -> void:
	stalls.box(Vector3(11.383,.831,116.656),Vector3(.793,.093,1.975),WOOD,ZERO,true)
	for i: int in [-1,1]:
		stalls.box(Vector3(11.383,.398,116.656+i*.809),Vector3(.677,.796,.088),IRON,ZERO,true)
	# Thread spools rest on the tabletop, with wooden flanges and a hollow core.
	for i in range(1,4):
		var center:=Vector3(11.262+(i%2)*.113,.8775,115.86+(i>>1)*.127)
		var height:float=[.111,.085,.139,.096][i]
		var tint:Color=[Color("8f4937"),Color("a99372"),Color("384453"),Color("645b51")][i]
		stalls.cyl(center+Vector3.UP*height*.5,.032,height,WOOD,ZERO,false,0.,18)
		stalls.cyl(center+Vector3.UP*height*.5,.037,height-.023,tint,ZERO,false,0.,20)
		for y in [.005,height-.005]:
			stalls.cyl(center+Vector3.UP*y,.042,.01,WOOD,ZERO,false,0.,20)
		stalls.cyl(center+Vector3.UP*height,.008,.001,INK,ZERO,false,0.,12)
	sewing.name = "Tailor"
	add_child(sewing)
	var a := Kit.new(sewing)
	a.box(Vector3(11.414,.91,116.857),Vector3(.421,.061,.791),INK)
	a.box(Vector3(11.39,1.081,116.614),Vector3(.144,.301,.157),INK)
	a.box(Vector3(11.39,1.247,116.835),Vector3(.127,.14,.604),INK)
	a.cyl(Vector3(11.39,1.161,117.092),.045,.17,IRON)
	a.cyl(Vector3(11.39,1.022,117.092),.009,.16,STEEL)
	a.cyl(Vector3(11.39,1.214,116.492),.154,.047,STEEL,ALONG_Z)
	a.cyl(Vector3(11.39,1.381,116.829),.049,.124,RUST)
	a.box(Vector3(11.045,.72,117.141),Vector3(.064,.493,.547),CLOTH[1])
	a.box(Vector3(11.26,.905,117.141),Vector3(.456,.031,.547),CLOTH[1])
	a.box(Vector3(11.01,.651,116.565),Vector3(.064,.375,.767),RUST)
	a.sign_text("补 衣",Vector3(10.966,.651,116.565),-PI/2,.204,CREAM)
	a.cyl(Vector3(11.982,.469,116.891),.24,.081,WOOD,ZERO,false,0.,22)
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:a.cyl(Vector3(11.982+x*.126,.222,116.891+z*.126),.026,.451,IRON)
	a.flush()
	var tailor_actor:=person(Vector3(11.932,0,116.891),Color("5b6764"),-PI/2,9,6,"mend")
	tailor_actor.scale=Vector3.ONE
	tailor_actor.reparent(sewing)
	extra_pot.name = "Soup"
	add_child(extra_pot)
	var b := Kit.new(extra_pot)
	b.cyl(Vector3(11.119,1.11,113.944),.217,.222,STEEL)
	b.cyl(Vector3(11.119,1.228,113.944),.221,.023,CREAM)
	b.cyl(Vector3(11.119,1.245,113.944),.208,.013,BRASS)
	b.flush()
	_steam(Vector3(11.119,1.258,113.944)).reparent(extra_pot)
	update_shop(Vector3i.ZERO)

func update_shop(state: Vector3i) -> void:
	if shop_state == state:
		return
	shop_state = state
	sewing.visible = state.x == 1
	extra_pot.visible = state.y > 0 and state.z == 1
	today.text = "只剩清汤\n请自取" if state.y > 0 and state.z == 0 else "今日有面\n热汤免费"

func _blur(colour: Color, glow: bool) -> QuadMesh:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([colour,Color(colour,colour.a*.65),Color(colour,colour.a*.12),Color(colour,0.)])
	grad.offsets=PackedFloat32Array([0.,.21,.66,1.])
	var grad_texture := GradientTexture2D.new()
	grad_texture.fill = GradientTexture2D.FILL_RADIAL
	grad_texture.fill_from = Vector2(.5,.5)
	grad_texture.fill_to = Vector2(.5,0.)
	grad_texture.gradient = grad
	var b := StandardMaterial3D.new()
	b.albedo_texture = grad_texture
	b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if glow:
		b.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		b.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		b.billboard_keep_scale = true
	var shape := QuadMesh.new()
	shape.material = b
	if not glow:
		shape.orientation = PlaneMesh.FACE_Y
	return shape

func _shadow(node: Node3D, at: Vector3, size: Vector2) -> void:
	var shape := MeshInstance3D.new()
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shape.position = at+Vector3.UP*.021
	shape.scale = Vector3(size.x,1,size.y)
	shape.mesh = contact
	shape.visibility_range_end = 36.
	node.add_child(shape)

func _glow(p: Vector3, r: float) -> void:
	var shape := MeshInstance3D.new()
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shape.position = p
	shape.scale = Vector3.ONE*r
	shape.mesh = halo
	shape.visibility_range_end = 40.
	street.add_child(shape)

func _lanes() -> void:
	# Utility pipes and the cloth line on the tenements.
	if Workshop.has("Market_Canopy"):
		Workshop.place(self,"Market_Canopy",Vector3.ZERO,96.)
		# Stations, brackets and bulbs come from the same survey as the Blender mesh.
		var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://services.json"))
		for row:Dictionary in spec.feeders:
			for site:Array in row.sites:
				var base:=Vector3(row.x,.0,site[0])
				var shape:=CylinderShape3D.new()
				shape.radius=.091
				shape.height=5.62
				stalls._collide(base+Vector3.UP*2.81,ZERO,shape)
				paths.blocked.append(base)
				if site[2]<=.0:continue
				var at:=base+Vector3(row.dir*site[2],site[1]-.60,.0)
				_lit(at,7.248,3.04 if row.dir>0 else 1.81)
				_glow(at,.56)
		var anchor:=Vector3(spec.station[0],spec.station[1],spec.station[2])
		var axis:=Basis(Vector3.UP,PI*.5)
		Workshop.place(self,"Block_Heating",anchor,85.).rotation.y=PI*.5
		Workshop.place(self,"Block_HeatingDetail",anchor,27.).rotation.y=PI*.5
		var skid:=BoxShape3D.new()
		skid.size=Vector3(2.087,2.472,2.39)
		stalls._collide(anchor+axis*Vector3(0.,1.236,-.51),Vector3.UP*PI*.5,skid)
		for x:float in [-1.144,1.144]:
			var guard:=CylinderShape3D.new()
			guard.radius=.071
			guard.height=.76
			var base:=anchor+axis*Vector3(x,0.,.734)
			stalls._collide(base+Vector3.UP*.38,ZERO,guard)
			paths.blocked.append(base)
		preload("res://heritage.gd").light(stalls,{},anchor+Vector3(.32,2.183,0.),Color("ffd39b"),.89,3.6,.14)
	else:
		for h: float in [3.817,4.102]:
			stalls.cyl(Vector3(1.11,h,101.95),.118,35.86,IRON,ALONG_Z)
			stalls.cyl(Vector3(1.11,h+.067,101.95),.084,35.86,SNOW,ALONG_Z)
			for j in 17:
				stalls.cyl(Vector3(1.11,h,85.95+j*2.),.148,.074,RUST,ALONG_Z)
		_wire(Vector3(11.418,4.578,96.939),Vector3(-.96,0,9.611),.68)
		for j in 9:
			var t := (j+.5)/9.
			var p := Vector3(11.418-.96*t,4.578-.68*4*t*(1.-t)-.286,96.939+9.611*t)
			stalls.box(p,Vector3(.048,.628,.512),WALL[j%4],Vector3(.033,-.121,.13))
			for s: int in [-1,1]:
				stalls.box(p+Vector3(0,.141,s*.293),Vector3(.078,.397,.183),WALL[j%4],Vector3(s*.43,0,.13))
	if Workshop.has("Snowbanks"):
		Workshop.place(self,"Snowbanks",Vector3.ZERO,81.,false)
	# Preserve the street seed independently of how many snow vertices we draw.
	dice.state=-198751296895339751
	# Churned snow lining tire tracks and small grit at boots.
	for j in 121:
		var px := dice.randf_range(2.4,10.43)
		var pz := dice.randf_range(94.4,118.67)
		var r := dice.randf_range(.022,.061)
		if j%6==0:stalls.cyl(Vector3(px,.002,pz),r*.49,.011,WALL[j%4],Vector3(0,pz,.091),false,0,5,r*.34)
	for d in 8:
		_shadow(self,Vector3(10.855,0,86.+d*4.388),Vector2(2.248,6.311))
		_shadow(self,Vector3(1.568,0,86.+d*4.388),Vector2(2.409,6.611))

func _sign(kind: int, side: int, z: float, canvas: Color) -> void:
	var plank := preload("res://signboard.gd").new()
	street.add_child(plank)
	plank.position = Vector3((10.841 if kind==3 else 10.86)*side,2.193 if kind==3 else 2.142,z+(.416 if kind==3 else .52))
	plank.rotation = Vector3(-.044,(-1.217 if kind==3 else -.84)*side,.078 if kind==3 else .036)
	plank.construct(MARKETS[kind],Vector3(.973,.424,.044) if kind==3 else Vector3(.975,.374,.043),kind)
	if kind!=3:
		stalls.box(Vector3(side*13.53,2.26,z),Vector3(.09,.49,1.61),canvas)
		stalls.sign_text(MARKETS[kind],Vector3(side*13.459,2.26,z),-side*PI/2,.281,CREAM).font=brush
