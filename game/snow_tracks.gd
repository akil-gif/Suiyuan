extends RefCounted
## A contact print occupies a few cm, far smaller than a terrain quad. The
## unlit mask is shared by the snow displacement, wetness and tread normals.
const Rig:=preload("res://rig.gd")
const Vehicle:=preload("res://transport.gd")
const ORIGIN:=Vector2(-2.,80.)
const RATE:=36.
const SPAN:=Vector2(18.,48.)
const STEP:=.057
const PHASES:=32
var canvas:=Image.create(int(SPAN.x*RATE),int(SPAN.y*RATE),false,Image.FORMAT_L8)
var live:ImageTexture
var stamps:Dictionary={}
var contacts:Dictionary={}
var last_distance:Dictionary={}
var tick:=0.
var touched:=false
var boot_count:=0
var wheel_count:=0

func _inside(point:Vector3)->bool:
	return absf(point.y)<.39 and point.x>ORIGIN.x and point.x<ORIGIN.x+SPAN.x and point.z>ORIGIN.y and point.z<ORIGIN.y+SPAN.y

# The tread is asymmetric. Never mirror the boot direction when a person
# changes route. The rubber lug pattern alternates across the middle groove.
func _stamp(tread:int,index:int)->Array:
	var key:=index+tread*PHASES
	if stamps.has(key):return stamps[key]
	var angle:=float(index)*TAU/PHASES
	var ink:=Image.create(16,16,false,Image.FORMAT_L8)
	var mask:=Image.create(16,16,false,Image.FORMAT_LA8)
	var side:=1. if tread==0 else -1.
	for row in 16:
		for col in 16:
			var p:=(Vector2(col,row)-Vector2(7.5,7.5)).rotated(angle)/RATE
			var amount:=0.
			if tread<2:
				var x:=p.x*side
				var toe:=((Vector2(x,p.y)-Vector2(.006,.046))*Vector2(14.,9.5)).length()
				var heel:=((Vector2(x,p.y)-Vector2(-.005,-.093))*Vector2(17.,16.)).length()
				var outline:=minf(heel,toe)
				if outline>=1.09:continue
				var ridge:=absf(fposmod(p.y*21.+absf(x)*8.,1.)-.5)
				amount=(1.-smoothstep(.78,1.09,outline))*(.48+.52*smoothstep(.08,.28,ridge))
				if outline>.8:amount=maxf(amount,.51)
			else:
				var half_width:float=[.054,.078,.13][tread-2]
				if absf(p.x)>half_width or absf(p.y)>.040:continue
				var seam:=absf(p.x)/half_width
				var lug:=absf(fposmod(absf(p.x)*6.9+p.y*9.+float(tread%2)*.5,1.)-.5)
				amount=(.34+.66*smoothstep(.077,.269,lug))*(.59+.41*smoothstep(.049,.166,absf(seam-.49)))
				if seam>.78:amount=.89
			ink.set_pixel(col,row,Color(amount,amount,amount))
			mask.set_pixel(col,row,Color.WHITE)
	stamps[key]=[ink,mask]
	return stamps[key]

func put(p:Vector3,heading:float,tread:int)->void:
	if not _inside(p):return
	var pixel:=Vector2i(((Vector2(p.x,p.z)-ORIGIN)*RATE).round())-Vector2i(8,8)
	var angle:=posmod(roundi(heading*PHASES/TAU),PHASES)
	var pair:=_stamp(tread,angle)
	if not live:
		canvas.blit_rect_mask(pair[0],pair[1],Rect2i(0,0,16,16),pixel)
	else:
		# A later light step cannot erase a deeper impression. Visit only
		# the sparse contact pixels, never the rest of the district image.
		var src:Image=pair[0]
		var size:=canvas.get_size()
		for j in range(maxi(0,-pixel.y),mini(16,size.y-pixel.y)):
			for i in range(maxi(0,-pixel.x),mini(16,size.x-pixel.x)):
				var v:=src.get_pixel(i,j)
				if v.r>0. and v.r>canvas.get_pixel(pixel.x+i,pixel.y+j).r:
					canvas.set_pixel(pixel.x+i,pixel.y+j,v)
	touched=true
	if tread>=2:wheel_count+=1
	else:boot_count+=1

func _pass(vehicle:Vehicle,s:float)->void:
	var tr:=vehicle.sample(s)
	if tr.origin.z<76. or tr.origin.z>132. or absf(tr.origin.x-7.)>12.:return
	var yaw:=tr.basis.get_euler().y
	if vehicle.kind==0:
		put(tr*Vector3(0.,0.,-1.021),yaw,2)
		for side:float in [-1.,1.]:
			put(tr*Vector3(side*.526,0.,.62),yaw,3)
	else:
		for side:float in [-1.,1.]:
			for z:float in [-1.748,1.648]:
				put(tr*Vector3(side*.959,.0,z),yaw,4)

func _earlier_shift(trips:Array)->void:
	# Old and fresh soles share the geometry of the tread. Keep the old
	# prints sparse. A well travelled street is mostly churned wet slush.
	var rng:=RandomNumberGenerator.new()
	rng.seed=269134
	for trip in trips:
		if int(trip.serial)%3==2:continue
		var path:=trip.route as Curve3D
		var length:=path.get_baked_length()
		if length<1.:continue
		var step:=rng.randf_range(.49,.715)
		var previous:float=trip.at-rng.randf_range(1.1,5.2)
		var trail:=rng.randf_range(-.42,.42)
		for i in rng.randi_range(8,25):
			previous-=step*rng.randf_range(.907,1.1)
			var at:=path.sample_baked(fposmod(previous,length),true)
			if not _inside(at):continue
			var lead:=path.sample_baked(fposmod(previous+.12,length),true)-at
			if lead.length_squared()<.001:continue
			var bearing:=atan2(lead.x,lead.z)
			var lateral:=Vector3.RIGHT.rotated(Vector3.UP,bearing)
			var side:=(1.-float(i%2)*2.)
			var sole:=at+lateral*(trail+side*.113+rng.randf_range(-.017,.017))
			if sole.x<1.411 or sole.x>10.196 or rng.randf()<.16:continue
			put(sole,bearing+side*.117+rng.randf_range(-.051,.063),i%2)

func bind(material:ShaderMaterial,vehicles:Array,trips:Array=[])->void:
	_earlier_shift(trips)
	# Old passes use the same axles and splines as the vehicles themselves.
	for vehicle:Vehicle in vehicles:
		if vehicle.kind==Vehicle.RING:continue
		last_distance[vehicle]=vehicle.total
		for j in ceili(vehicle.lane.get_baked_length()/STEP):
			_pass(vehicle,j*STEP)
	var old:=canvas.duplicate() as Image
	old.generate_mipmaps()
	material.set_shader_parameter("packed_snow",ImageTexture.create_from_image(old))
	canvas.fill(Color.BLACK)
	live=ImageTexture.create_from_image(canvas)
	material.set_shader_parameter("live_tracks",live)
	material.set_shader_parameter("track_origin",ORIGIN)
	material.set_shader_parameter("track_size",SPAN)
	touched=false

func walk(walker:CharacterBody3D)->void:
	var v:=walker.velocity
	if v.length_squared()<.25:return
	var heading:=atan2(v.x,v.z)
	var side:int=walker.step_count%2
	var p:=walker.global_position+Vector3.RIGHT.rotated(Vector3.UP,heading)*(.102 if side==1 else -.102)
	put(p,heading+.103*(1-2*side),side)

func _contact(actor:Node3D,index:int,side:int)->void:
	var pose:Transform3D=actor.global_transform*actor.armature.get_bone_global_pose(index)
	var sole:=pose*Vector3(.0,-.093,.064)
	if sole.y>.046 or sole.y<-.097:return
	var key:=actor.get_instance_id()*2+side
	if contacts.has(key) and sole.distance_squared_to(contacts[key])<.1225:return
	contacts[key]=sole
	put(sole,atan2(pose.basis.z.x,pose.basis.z.z),side)

func update(dt:float,market:Node3D)->void:
	tick+=dt
	if tick<.068:return
	tick=0.
	for vehicle:Vehicle in market.vehicles:
		if vehicle.kind==Vehicle.RING:continue
		var progress:=vehicle.total-float(last_distance[vehicle])
		if progress<0. or progress>2.:
			last_distance[vehicle]=vehicle.total
			continue
		while progress>STEP:
			progress-=STEP
			_pass(vehicle,vehicle.distance-progress)
		last_distance[vehicle]=vehicle.total-progress
	if absf(market.observer.x-7.)<25. and absf(market.observer.z-104.)<40. and absf(market.observer.y)<7.:
		for walker in market.paths.walkers:
			var actor:Node3D=walker.body
			if not actor.pacing or actor.tier>=3 or not _inside(actor.global_position):continue
			_contact(actor,Rig.L_FOOT,0)
			_contact(actor,Rig.R_FOOT,1)
	if touched and live:
		live.update(canvas)
		touched=false
