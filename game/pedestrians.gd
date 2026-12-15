extends RefCounted
## Closed walking routes are fitted through public space, in metres. Appointments
## are keyed to an actual place on the route; each resident keeps a personal pace.
const Actor:=preload("res://resident.gd")
class Trip:
	var body:Actor
	var route:Curve3D
	var desired:float
	var speed:float
	var at:float
	var offset:=0.
	var aim:=0.
	var serial:int
	var stopped:=0.
	var stop_at:=0.
	var stop_for:=0.
	var last_pos:=Vector3.ZERO
	var direction:=Vector3.FORWARD
	var waiting:=false
	var distance:=0.
	var rest_angle:=0.
	var velocity:=Vector3.ZERO
	var drive:=Vector3.ZERO
	var forward_speed:=0.
	var lateral:=0.
	var yaw_rate:=.0
	var direction_memory:=Vector3.ZERO
	var goal:=Vector3.ZERO
	var sidestep:Dictionary={}
	var wait_total:=0.
	var last_move:=0.

var routes:Array[Curve3D]=[]
var walkers:Array[Trip]=[]
var carts:Array[Node3D]=[]
var blocked:Array[Vector3]=[]
var clock:=0.
var observer:=Vector3(99,99,99)
var crowd_step:=0.

static func route(coords:Array,height:float=.0,curve:float=.29)->Curve3D:
	var path:=Curve3D.new()
	path.bake_interval=.108
	path.up_vector_enabled=false
	var pts:=PackedVector3Array()
	for c:Array in coords:pts.append(Vector3(c[0],height,c[1]))
	for i in pts.size()+1:
		var p:=pts[i%pts.size()]
		var incoming:=(p-pts[posmod(i-1,pts.size())])
		var outgoing:=(pts[(i+1)%pts.size()]-p)
		var tangent:=(incoming.normalized()+outgoing.normalized()).normalized()
		var handle:=minf(3.62,minf(incoming.length(),outgoing.length())*curve)
		path.add_point(p,-tangent*handle,tangent*handle)
	return path

func _init()->void:
	# Each curb and each market crossing is clear of the soup stools, piles
	# of timber, utility poles and the 03 terminus loading bay.
	routes.append(route([[9.14,85.4],[9.28,92.4],[9.01,100.3],[9.39,106.5],[9.21,113.71],[9.31,118.8],[8.88,119.64],[8.08,119.17],[7.937,112.17],[7.92,108.84],[7.78,103.4],[7.87,97.4],[8.04,85.1],[8.6,84.55]]))
	routes.append(route([[4.49,90.75],[4.31,95.81],[4.47,101.2],[4.24,112.3],[4.35,117.92],[3.88,119.12],[3.21,118.47],[3.24,113.19],[3.1,107.76],[3.42,100.23],[3.05,96.44],[3.22,90.88],[3.84,90.13]]))
	routes.append(route([[6.817,82.75],[6.71,90.71],[6.878,97.68],[6.51,105.29],[5.97,106.47],[5.24,105.72],[5.57,99.49],[5.269,95.91],[5.47,86.51],[5.71,82.27],[6.47,81.84]]))
	routes.append(route([[8.48,94.52],[8.91,97.39],[7.87,99.22],[4.29,101.83],[3.83,103.29],[3.79,106.549],[4.69,108.24],[7.42,109.08],[8.82,108.28],[8.56,105.181],[4.08,97.41],[3.77,95.69],[4.33,94.37],[7.49,93.42]]))

func add(body:Actor,route_id:int,speed:float,fraction:float)->Trip:
	var w:=Trip.new()
	w.body=body
	w.route=routes[route_id]
	w.at=w.route.get_baked_length()*fposmod(fraction,1.)
	w.desired=speed
	w.speed=speed
	w.serial=walkers.size()
	var destinations:Array=[.388,.872,.477,.215,.37,.798,.654,.134]
	w.stop_at=w.route.get_baked_length()*float(destinations[(w.serial+route_id*3)%destinations.size()])
	w.stop_for=1.34+fposmod(body.phase*2.89,3.61)
	w.rest_angle=1.32 if w.serial%2==0 else -1.23
	body.position=w.route.sample_baked(w.at)
	w.last_pos=body.position
	w.direction=_ahead(w,.17)
	w.forward_speed=speed
	w.drive=w.direction*speed
	w.velocity=w.drive
	w.direction_memory=w.direction
	body.rotation.y=atan2(w.direction.x,w.direction.z)
	body.activity="look" if w.serial%3==2 else ("cold" if w.serial%4==0 else "wait")
	body.watching=true
	walkers.append(w)
	return w

func _ahead(w:Trip,delta:float)->Vector3:
	var t:=w.route.get_baked_length()
	var a:=w.route.sample_baked(fposmod(w.at-.12,t))
	var b:=w.route.sample_baked(fposmod(w.at+delta,t))
	return (b-a).normalized()

func _avoid(w:Trip,point:Vector3,radius:float,priority:bool,solid:bool)->void:
	var delta:=point-w.body.position
	if absf(delta.y)>.84:return
	var forward:=delta.dot(w.direction)
	if forward<-.17 or forward>2.81:return
	var normal:=Vector3(w.direction.z,0.,-w.direction.x)
	var across:=delta.dot(normal)
	if absf(across)>radius+.31:return
	var advance:=1.-smoothstep(.55,2.64,forward)
	var freedom:=smoothstep(.43*radius,radius,absf(across))
	if solid or w.wait_total>.48:
		var away:=-1. if across>.046 else 1.
		if absf(across)<.095:away=-1.
		w.aim+=away*(1.-freedom)*advance*(radius+.131)
	if priority:
		var limit:=maxf(freedom,smoothstep(radius*.833,radius+1.028,forward))
		w.speed=minf(w.speed,w.desired*maxf(.37,limit))
	elif forward>0. and forward<radius+.134 and freedom<.27:
		w.speed=minf(w.speed,.43*w.desired)

func _steer(w:Trip)->void:
	var pos:=w.body.position
	w.direction=_ahead(w,.231)
	w.aim=.103*sin(w.at*.743+w.body.phase)+.048*cos(clock*.51+w.body.phase)
	w.speed=w.desired*(.976+.046*cos(clock*.63+w.body.phase))
	var curve:=w.direction.dot(_ahead(w,1.23))
	w.speed*=lerpf(.56,1.,smoothstep(.17,.926,curve))
	var dist_to_stop:=fposmod(w.stop_at-w.at,w.route.get_baked_length())
	if w.waiting:
		w.speed=.0
	elif dist_to_stop<.99:
		w.speed=minf(w.speed,.147+w.desired*smoothstep(.0,.994,dist_to_stop))
	_avoid(w,observer,.805,true,true)
	for other in walkers:
		if other==w:continue
		if pos.distance_squared_to(other.body.position)>8.61:continue
		var same:=other.direction.dot(w.direction)>.65
		var front:=w.direction.dot(other.body.position-pos)
		var priority:=other.waiting or (front>.043 if same else w.serial>other.serial)
		_avoid(w,other.body.position,.665,priority,not same or other.waiting)
	for point in blocked:
		if pos.distance_squared_to(point)<8.75:_avoid(w,point,.673,true,true)
	w.aim=clampf(w.aim,-.882,.882)
	if w.speed<.15 and not w.waiting:w.wait_total+=.091
	else:w.wait_total=maxf(0.,w.wait_total-.105)

func _advance(w:Trip,dt:float)->void:
	if w.body.social_stop:
		w.last_pos=w.body.position
		w.goal=w.last_pos
		w.forward_speed=0.
		w.speed=0.
		w.drive=Vector3.ZERO
		return
	var circumference:=w.route.get_baked_length()
	var until:=fposmod(w.stop_at-w.at,circumference)
	if w.waiting:
		w.stopped+=dt
		if w.stopped>w.stop_for:
			w.stopped=.0
			w.waiting=false
			w.stop_at=fposmod(w.stop_at+circumference*(.442+fposmod(w.body.phase+.1*clock,.235)),circumference)
	w.forward_speed=move_toward(w.forward_speed,w.speed,dt*(1.52 if w.speed>w.forward_speed else 2.671))
	var inc:=w.forward_speed*dt
	if w.route.sample_baked(w.at).distance_squared_to(w.body.position)>5.77:inc*=.27
	if not w.waiting and inc>=until:
		w.waiting=true
		w.forward_speed=.0
		inc=until
		w.speed=.0
	w.last_pos=w.body.position
	w.at=fposmod(w.at+inc,circumference)
	w.direction=_ahead(w,.159)
	var right:=Vector3(w.direction.z,0.,-w.direction.x)
	var max_slide:=.79 if not w.waiting else .063
	w.lateral=move_toward(w.lateral,clampf((w.aim-w.offset)*3.7,-max_slide,max_slide),dt*2.88)
	w.offset+=w.lateral*dt
	var target:=w.route.sample_baked(w.at)+right*w.offset
	var evasion:=Vector3.ZERO
	for car in carts:
		var distance_sq:=w.last_pos.distance_squared_to(car.position)
		if distance_sq>150.:
			w.sidestep.erase(car)
			continue
		var local:=car.to_local(w.last_pos)
		var half:Vector2=car.footprint
		var ahead:=-local.z-half.y
		var lead:float=3.412+car.speed*.69
		if ahead>lead or local.z>half.y+.47:
			w.sidestep.erase(car)
			continue
		var t:Vector3=car.to_local(target)
		var safe:=half.x+.682
		var across:=absf(w.direction.dot(car.global_basis.x))
		# A person already crossing finishes crossing. Anyone approaching
		# along the carriageway takes a side and keeps it until the rear passes.
		if across>.682 and ahead>1.13 and not w.sidestep.has(car):continue
		if not w.sidestep.has(car):
			if absf(local.x)>safe+.94:continue
			var preferred:=signf(local.x)
			if absf(local.x)<.219:preferred=1. if car.kind==0 else -1.
			if car.kind==1 and car.position.z<91.:preferred=-1.
			w.sidestep[car]=preferred
		var side:float=w.sidestep[car]
		var weight:=1.-smoothstep(1.15,lead,ahead)
		if t.x*side<safe:
			t.x=lerpf(t.x,side*safe,weight)
			target=car.to_global(t)
		if local.x*side<safe and ahead<2.45:
			evasion+=car.global_basis.x*side*minf(1.,(safe-side*local.x)*2.8)*weight
	# Follow a continuous velocity through turns. A centimetre of error must
	# never force an immediate full-speed reversal when two targets alternate.
	var shift:=target-w.last_pos
	var ease:=.145
	var capacity:=w.desired+.318
	var wish:=(shift/maxf(dt,ease)).limit_length(capacity)
	if evasion.length_squared()>.001:
		wish=wish.lerp(evasion.limit_length(1.)*1.266,.71*smoothstep(.0,.63,evasion.length()))
	var accel:=4.7 if evasion.length_squared()>.16 else 3.25
	w.drive=w.drive.move_toward(wish,accel*dt)
	w.goal=w.last_pos+w.drive*dt
	w.goal.y=w.last_pos.y

func _separate()->void:
	# Project each predicted step into the space left between its neighbours.
	# This also covers small timesteps at a crowded bus door.
	for pass_id in 3:
		for i in walkers.size():
			var w:=walkers[i]
			var point:=w.goal
			for j in range(i+1,walkers.size()):
				var other:=walkers[j]
				var delta:=point-other.goal
				if delta.length_squared()>.468 or absf(delta.y)>.1:continue
				var separation:=maxf(.00001,delta.length())
				if separation>=.679:continue
				var pad:=maxf(.0,.591-separation)
				if pass_id==0:pad=maxf(pad,(.679-separation)*.32)
				var shove:=delta*(pad/separation)
				var share:=.5 if other.waiting==w.waiting else (.77 if other.waiting else .23)
				point+=shove*share
				other.goal-=shove*(1.-share)
			if point.y<1.:
				if point.z>81. and point.z<120.65:
					point.x=clampf(point.x,2.796 if point.z<116.8 else 2.592,9.55)
				for anchor in blocked:
					var step:=point-anchor
					if step.length_squared()>.352:continue
					step.y=0.
					point=anchor+step.normalized()*.599
			for car in carts:
				if point.distance_squared_to(car.position)>36.0:continue
				var rel:=car.to_local(point)
				var half:Vector2=car.footprint
				var dx:=half.x+.47-absf(rel.x)
				var dz:=half.y+.389-absf(rel.z)
				if dx<=0. or dz<=0.:continue
				if dx<dz:rel.x+=signf(rel.x)*dx
				else:rel.z+=signf(rel.z)*dz
				point=car.to_global(rel)
			var from_player:=point-observer
			if from_player.length_squared()<.49 and absf(from_player.y)<.49:
				from_player.y=0.
				point.x=observer.x+from_player.normalized().x*.707
				point.z=observer.z+from_player.normalized().z*.707
			w.goal=point

func _apply(w:Trip,dt:float)->void:
	var delta:=w.goal-w.last_pos
	var delta_length:=delta.length()
	var measured:=delta/maxf(.001,dt)
	w.drive=measured.limit_length(w.desired+.33)
	w.velocity=w.velocity.lerp(measured,1.-exp(-dt*8.83))
	var speed:=w.velocity.length()
	var yaw:=w.body.rotation.y
	if speed>.162:
		w.direction_memory=w.direction_memory.lerp(w.velocity.normalized(),1.-exp(-dt*9.1))
		yaw=atan2(w.direction_memory.x,w.direction_memory.z)
	elif w.waiting:
		yaw=atan2(w.direction.x,w.direction.z)+w.rest_angle*smoothstep(.1,.74,w.stopped)*(1.-smoothstep(w.stop_for-.65,w.stop_for,w.stopped))
	if w.body.social_stop:
		var target:=w.body.partner.global_position if is_instance_valid(w.body.partner) else observer
		var diff:=target-w.body.position
		yaw=atan2(diff.x,diff.z)
	var desired_yaw:=clampf(angle_difference(w.body.rotation.y,yaw)*7.6,-2.947,2.947)
	w.yaw_rate=move_toward(w.yaw_rate,desired_yaw,dt*14.21)
	var turn:=w.yaw_rate*dt
	w.body.rotation.y+=turn
	w.body.position=w.goal
	var travel:=delta_length+.146*absf(turn)
	w.distance+=travel
	var active:=speed>.121 or absf(turn)>dt*.59
	if active:w.last_move=clock
	w.body.stride(travel,active or clock-w.last_move<.227)

func tick(dt:float,eye:Vector3)->void:
	observer=eye
	clock+=dt
	crowd_step-=dt
	if crowd_step<=0.:
		crowd_step=.087
		for w in walkers:_steer(w)
	for w in walkers:_advance(w,dt)
	_separate()
	for w in walkers:_apply(w,dt)
