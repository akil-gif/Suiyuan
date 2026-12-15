extends AnimatableBody3D
const Roads:=preload("res://pedestrians.gd")
const Coachwork:=preload("res://coachwork.gd")
const UP:=Vector3.UP
enum {CARGO,SHUTTLE,RING}
var kind:=CARGO
var lane:Curve3D
var footprint:=Vector2(.695,1.345)
var distance:=.0
var speed:=.0
var total:=.0
var standby:=.0
var clock:=.0
var record_axles:=false
var stop_index:=1
var stops:=PackedFloat32Array()
var blocked:=false
var delay:=.0
var brake:=1.
var steering:=.0
var signal_dir:=.0
var model:=Node3D.new()
var cabin:=Coachwork.new()
var visits:=0
var wheel_angle:=0.
var door_open:=0.
var service_time:=.0
var winter:=.4
var lap:=0
var gate:=.0
var release:=.0
var held:=false

func plan(which:int)->void:
	kind=which
	name=["Delivery","Shuttle","Line08"][kind]
	# Locations are metres. The short service loops run on opposite sides of
	# the south arcade. The ring coach never cuts through the inner district.
	var points:Array
	var pauses:Array
	if kind==CARGO:
		points=[[7.073,110.681],[6.766,99.97],[6.83,90.3],[6.73,82.23],[7.21,79.73],[9.65,78.3],[21.36,78.18],[26.69,79.68],[29.02,84.56],[29.46,101.6],[30.52,116.53],[29.96,121.33],[25.43,123.29],[13.25,123.6],[8.54,121.65],[6.82,118.32]]
		pauses=[0,6,9]
		standby=1.86
	elif kind==SHUTTLE:
		footprint=Vector2(1.124,2.855)
		points=[[3.403,85.91],[4.35,90.36],[4.641,96.181],[4.66,105.27],[4.628,113.5],[4.432,118.36],[2.26,122.49],[-1.68,123.93],[-10.81,124.25],[-16.05,122.81],[-18.88,118.04],[-19.15,102.1],[-18.98,89.52],[-17.32,82.32],[-12.37,79.24],[-3.26,78.94],[1.41,80.28]]
		pauses=[0,7,11]
		standby=18.6
	else:
		footprint=Vector2(1.124,2.855)
		points=[]
		for j in 104:
			var a:=(float(j)/104.+.224)*TAU
			var radius:=124.93+1.37*(1.-smoothstep(.051,.219,absf(a-1.85)))
			# The outer lane skirts the lay-by at the south lift.
			radius+=3.321*(1.-smoothstep(.249,.345,absf(angle_difference(.0,a))))
			points.append([radius*sin(a),radius*cos(a)])
		pauses=[0,28,56,76,94]
		standby=1.317
	lane=Roads.route(points,0.,.348)
	if kind==CARGO:
		gate=lane.get_closest_offset(lane.get_point_position(13))
		release=lane.get_closest_offset(lane.get_point_position(5))
	elif kind==SHUTTLE:
		release=lane.get_closest_offset(lane.get_point_position(7))
	stops.clear()
	for i:int in pauses:
		stops.append(lane.get_closest_offset(lane.get_point_position(i)))
	stops[0]=0.
	service_time=standby
	transform=sample(.0)
	sync_to_physics=false
	collision_layer=2
	collision_mask=1

func build(market:Node3D)->void:
	var volume:=BoxShape3D.new()
	var height:=1.22 if kind==CARGO else 2.66
	volume.size=Vector3(footprint.x*1.96,height,footprint.y*1.99)
	var hit:=CollisionShape3D.new()
	hit.shape=volume
	hit.position.y=height*.5+.136
	add_child(hit)
	add_child(model)
	model.name="Suspension"
	cabin.build(model,market,kind)
	cabin.pose(0.,0.,1.,0.,0.,0.,.0)

func sample(s:float)->Transform3D:
	var span:=lane.get_baked_length()
	var target:=lane.sample_baked(fposmod(s,span),true)
	var baseline:=.659 if kind==CARGO else 1.357
	var delta:=lane.sample_baked(fposmod(s+baseline,span),true)-lane.sample_baked(fposmod(s-baseline,span),true)
	return Transform3D(Basis(UP,atan2(-delta.x,-delta.z)),target)

func in_arcade()->bool:
	if kind==RING:return false
	if kind==SHUTTLE:return distance>.006 and distance<release-.012
	return distance>gate+.01 or distance<release

func _gap(inv:Transform3D,point:Vector3,vel:Vector3,r:float)->float:
	var rel:=inv*point
	var ahead:=-rel.z
	if absf(rel.y)>1.9 or ahead<.0 or ahead>17.:return INF
	var travel:=inv.basis*vel
	var space:=ahead-footprint.y-r
	var t:=clampf(space/maxf(.74,speed+travel.z),.0,1.29)
	var margin:=footprint.x+r+.084
	var later:=rel.x+travel.x*t
	# Avoid a phantom stop after a crossing walker has already cleared the lane.
	if minf(absf(rel.x),absf(later))>margin and rel.x*later>.0:return INF
	if space>2. and absf(later)>margin+.32 and absf(later)>absf(rel.x):return INF
	return maxf(.0,space+minf(0.,-travel.z*t*.32))

func advance(dt:float,pedestrians:Roads,player:Vector3,player_velocity:Vector3,cold:float,demand:bool)->void:
	clock+=dt
	winter=cold
	var span:=lane.get_baked_length()
	var dist:=fposmod(stops[stop_index]-distance,span)
	var clearance:=INF
	# The arcade is single track. Wait in the lay-by or beyond the junction,
	# never around a blind corner or alongside the other vehicle.
	if kind!=RING and not in_arcade():
		for other in pedestrians.carts:
			if other==self or other.kind==RING:continue
			if other.in_arcade():
				clearance=maxf(0.,gate-distance) if kind==CARGO else (.0 if distance<=.006 else INF)
	held=clearance<.01
	var inv:=global_transform.affine_inverse()
	var near:=_gap(inv,player,player_velocity,.362)
	for traveller in pedestrians.walkers:
		var actor:Node3D=traveller.body
		if actor.global_position.distance_squared_to(global_position)>310.:continue
		near=minf(near,_gap(inv,actor.global_position,traveller.velocity,.312))
	for other in pedestrians.carts:
		if other==self or not other.visible:continue
		var rel:Vector3=inv*other.global_position
		if rel.z>=.0 or rel.z< -19.:continue
		var size:Vector2=other.footprint
		var a:=absf(global_basis.z.dot(other.global_basis.z))
		var b:=absf(global_basis.z.dot(other.global_basis.x))
		var w:=a*size.x+b*size.y
		var l:=b*size.x+a*size.y
		if absf(rel.x)<w+footprint.x+.196:near=minf(near,maxf(.0,-rel.z-footprint.y-l))
	var turn:=angle_difference(rotation.y,sample(distance+2.75).basis.get_euler().y)
	var limit:=3.97 if kind==CARGO else (3.47 if kind==SHUTTLE else 6.61)
	if absf(position.x)<10. and position.z>77.:limit*=.685
	limit*=lerpf(1.,.78,cold)
	limit*=lerpf(1.,.518,smoothstep(.09,.79,absf(turn)))
	var decel:=2.75-.59*cold
	var stop_limit:=sqrt(maxf(.0,2.*1.32*dist))
	var yield_limit:=sqrt(maxf(.0,2.*decel*(near-.537)))
	limit=minf(limit,minf(minf(stop_limit,yield_limit),sqrt(2.74*clearance)))
	blocked=near<1.13 and not held
	delay=delay+dt if blocked and standby<=.0 else .0
	if standby>.0:
		standby=maxf(0.,standby-dt)
		limit=0.
	var previous:=speed
	var acceleration:=1.061 if kind==CARGO else .882
	speed=move_toward(speed,limit,dt*(acceleration if speed<limit else decel))
	var progress:=minf(clearance,minf(.5*(previous+speed)*dt,maxf(.0,near-.29)))
	if progress>=dist-.004 and standby<=.0:
		progress=dist
		speed=0.
		standby=(5.1 if kind==CARGO else 7.4)+(2.4 if demand else .0)
		if stop_index==0:standby+=4.24
		service_time=standby
		stop_index=(stop_index+1)%stops.size()
		visits+=1
	if progress<=.001*dt and limit<=.01:speed=0.
	total+=progress
	if distance+progress>=span:lap+=1
	distance=fposmod(distance+progress,span)
	var next:=sample(distance)
	if progress>.0:transform=next
	var target:=1. if previous>speed+.01 or speed<.129 else .0
	brake=move_toward(brake,target,dt*8.2)
	steering=lerpf(steering,clampf(turn*.57,-.48,.48),minf(1.,dt*6.1))
	var ahead:=angle_difference(rotation.y,sample(distance+5.21).basis.get_euler().y)
	signal_dir=-signf(ahead) if absf(ahead)>.398 and fmod(clock,1.02)<.54 else .0
	door_open=move_toward(door_open,1. if standby>1.23 and standby<service_time-.31 else .0,dt*1.14)
	wheel_angle=fposmod(wheel_angle-progress/(.292 if kind==CARGO else .433),TAU)
	if not record_axles and player.distance_squared_to(global_position)>9216.:return
	model.position.y=(.00216*sin(total*4.137)+.00483*sin(total*1.71))*minf(1.,speed)
	model.rotation.x=lerpf(model.rotation.x,clampf((speed-previous)/maxf(dt,.001)*.004,-.011,.005),minf(1.,dt*5.21))
	model.rotation.z=lerpf(model.rotation.z,.017*steering*speed,1.-exp(-dt*5.042))
	cabin.pose(wheel_angle,steering,brake,signal_dir,door_open,speed,clock)
