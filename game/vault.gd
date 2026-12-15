extends RefCounted
## All coordinates are in metres. The capsule retracts while the player
## raises their feet, translates through the aperture and unfolds on landing.
const UP:=Vector3.UP
const STAND:=1.75
const TUCK:=.742
const TIME:=1.18
const MASK:=15
var active:=false
var clock:=0.
var start:=Vector3.ZERO
var takeoff:=Vector3.ZERO
var landing:=Vector3.ZERO
var rise:=.0
var retreat:=false
var obstruction:=.0
var probe:=CapsuleShape3D.new()
var query:=PhysicsShapeQueryParameters3D.new()
var pane_id:=""
var last_height:=STAND
var brace:=Transform3D.IDENTITY

func _init()->void:
	probe.radius=.34
	query.shape=probe
	query.collision_mask=MASK

func find(body:CharacterBody3D,eye:Camera3D,openings:Dictionary)->Dictionary:
	var from:=eye.global_position
	var sight:=-eye.global_basis.z
	var focus:Dictionary={}
	var nearest:=1.98
	for win:Dictionary in openings.values():
		var basis:=Basis(UP,win.yaw)
		var local:Vector3=basis.transposed()*(body.global_position-win.p)
		if absf(local.y)>.236 or absf(local.x)>win.span*.5+.112 or absf(local.z)>1.819:continue
		var crossing:=sight.dot(basis.z)
		if absf(crossing)<.46 or crossing*local.z>=0.:continue
		var d:float=(win.p-from).dot(basis.z)/crossing
		if d<=.0 or d>=nearest:continue
		var hit:Vector3=basis.transposed()*(from+sight*d-win.p)
		if absf(hit.x)>win.span*.5+.012 or hit.y<win.sill-.049 or hit.y>win.head+.017:continue
		var ray:=PhysicsRayQueryParameters3D.create(from,from+sight*(d-.02),MASK,[body.get_rid()])
		if not body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
		focus=win
		nearest=d
	return focus

func path(u:float)->Vector3:
	var grounded:=start.lerp(takeoff,smoothstep(.0,.201,u)).lerp(landing,smoothstep(.417,.747,u))
	grounded.y=lerpf(grounded.y,rise,tuck(u))
	return grounded

func tuck(u:float)->float:
	return smoothstep(.169,.419,u)*(1.-smoothstep(.745,.969,u))

func height(u:float)->float:return lerpf(STAND,TUCK,tuck(u))

func _clear(space:PhysicsDirectSpaceState3D,p:Vector3,h:float)->bool:
	# Ignore the standing floor contact only. Never disable world collisions.
	probe.height=h-.012
	query.transform=Transform3D(Basis.IDENTITY,p+UP*(h*.5+.006))
	query.motion=Vector3.ZERO
	return space.intersect_shape(query,1).is_empty()

func begin(body:CharacterBody3D,win:Dictionary)->bool:
	if active or win.is_empty() or win.head-win.sill<TUCK+.158 or win.span<.914:return false
	start=body.global_position
	var axes:=Basis(UP,win.yaw)
	var local:Vector3=axes.transposed()*(start-win.p)
	var side:=signf(local.z)
	if absf(local.z)<.329 or absf(body.velocity.y)>1.5:return false
	var x_limit:float=win.span*.5-.439
	var x:=clampf(local.x,-x_limit,x_limit)
	var root:Vector3=win.p+axes.x*x
	var facing:=axes.z*side
	var space:=body.get_world_3d().direct_space_state
	query.exclude=[body.get_rid()]
	takeoff=root+facing*.783
	takeoff.y=start.y
	landing=root-facing*.868
	var ray:=PhysicsRayQueryParameters3D.create(landing+UP*.307,landing-UP*.29,MASK,[body.get_rid()])
	var floor_hit:=space.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y<.88 or absf(floor_hit.position.y-root.y)>.17:return false
	landing.y=floor_hit.position.y+.017
	rise=root.y+win.sill+.096
	brace=Transform3D(Basis.looking_at(-facing),root+UP*(win.sill+.032)+facing*.108+axes.x*(.267*side))
	# Preflight high and low obstacles along the whole trajectory including
	# the end where the character stands up again. A cabinet blocks the route.
	for i in range(1,57):
		var u:=float(i)/56.
		if not _clear(space,path(u),height(u)):return false
	active=true
	retreat=false
	obstruction=.0
	pane_id=win.key
	clock=.0
	last_height=STAND
	body.velocity=Vector3.ZERO
	return true

func cancel(collider:CollisionShape3D)->void:
	active=false
	pane_id=""
	clock=.0
	last_height=STAND
	if collider:
		collider.shape.height=STAND
		collider.position.y=STAND*.5

func step(body:CharacterBody3D,collider:CollisionShape3D,dt:float)->Vector3:
	var space:=body.get_world_3d().direct_space_state
	var duration:=minf(dt,.12)
	while duration>.000001:
		var inc:=minf(duration,1./115.)
		duration-=inc
		var u:=clampf(clock+inc/TIME*(-1. if retreat else 1.),0.,1.)
		var p:=path(u)
		var h:=height(u)
		if not _clear(space,p,h):
			# A moving neighbour can arrive after the action was started.
			# Stay on the last clear pose, then back down the same path.
			obstruction+=dt
			if obstruction>.234:
				retreat=not retreat
				obstruction=.0
			break
		obstruction=.0
		clock=u
		last_height=h
		collider.shape.height=h
		collider.position.y=h*.5
		body.global_position=p
		if u<=.0 or u>=1.:
			cancel(collider)
			return Vector3(1.61,0.,58.)
	var rock:=-.064*sin(PI*clock)*sin(TAU*clock)
	var breath:=.107*exp(-pow((clock-.143)/.068,2.))+.113*exp(-pow((clock-.959)/.046,2.))
	return Vector3(last_height-.14-breath,rock,58.+1.18*sin(PI*clock))
