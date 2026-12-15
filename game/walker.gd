extends CharacterBody3D

var eyes := Camera3D.new()
var vault:=preload("res://vault.gd").new()
var hull:=CollisionShape3D.new()
var turn_rate := 0.00225
var pace := 0.0
var sway := 0.0
var step_count := 0
var last_physics:=Vector3.ZERO
var lens_from:=Vector3.ZERO
var lens_to:=Vector3.ZERO
var interpolating:=false
signal footstep(running: bool)

func _ready() -> void:
	collision_mask=11
	floor_snap_length = 0.46
	floor_constant_speed = true
	safe_margin = 0.015
	var shape := CapsuleShape3D.new()
	shape.height = 1.75
	shape.radius = 0.34
	hull.position.y = 0.875
	hull.shape = shape
	add_child(hull)
	eyes.fov = 58
	eyes.near = 0.055
	eyes.far = 1150
	eyes.current = true
	eyes.position.y = 1.61
	add_child(eyes)

func warp(to: Vector3, yaw: float=0.0, pitch: float=0.0) -> void:
	if vault.active:vault.cancel(hull)
	global_position = to + Vector3.UP*0.06
	rotation.y = yaw
	eyes.rotation.x = pitch
	velocity = Vector3.ZERO
	interpolating=false
	sway=.0
	eyes.position=Vector3.UP*1.61
	eyes.rotation.z=.0
	eyes.fov=58.
	last_physics=global_position
	lens_from=Vector3(1.61,.0,58.)
	lens_to=lens_from
	reset_physics_interpolation()

func turn(relative: Vector2) -> void:
	rotation.y -= relative.x * turn_rate
	eyes.rotation.x = clampf(eyes.rotation.x - relative.y * turn_rate,-1.34,1.34)

func tick(dt: float, stick: Vector2, run: bool, jump: bool) -> void:
	last_physics=global_position
	lens_from=lens_to
	interpolating=true
	if vault.active:
		lens_to=vault.step(self,hull,dt)
		if not vault.active:footstep.emit(false)
		sway=0.
		return
	var direction := basis * Vector3(stick.x,0,stick.y).limit_length(1)
	var speed := 7.6 if run else 4.1
	var accel := 30.0 if is_on_floor() else 6.0
	velocity.x = move_toward(velocity.x,direction.x * speed,accel * dt)
	velocity.z = move_toward(velocity.z,direction.z * speed,accel * dt)
	if is_on_floor():
		velocity.y = 5.2 if jump else -0.5
	else:
		velocity.y = maxf(velocity.y - 17.0 * dt,-29)
	move_and_slide()
	var velocity_xz := Vector2(velocity.x,velocity.z).length() if is_on_floor() else 0.0
	pace += velocity_xz * dt * (1.51 if run else 2.03)
	sway = lerpf(sway, minf(1, velocity_xz / speed), minf(dt * 9,1))
	# One position sample per physics step. Mouse yaw and pitch stay immediate.
	var step_lift:=sin(pace*2.)*sway*(.014 if run else .0086)
	var toe_roll:=cos(pace)*sway*(.004 if run else .0021)
	lens_to=Vector3(1.61+step_lift,toe_roll,lerpf(lens_to.z,58.+sway*(1.8 if run else 0.),1.-exp(-dt*3.41)))
	if floori(pace/PI) > step_count:
		step_count = floori(pace/PI)
		footstep.emit(run)

func present(alpha:float)->void:
	if not interpolating:return
	var lens:=lens_from.lerp(lens_to,alpha)
	var error:=(last_physics-global_position)*(1.-alpha)
	eyes.position=global_basis.inverse()*error+Vector3.UP*lens.x
	eyes.rotation.z=lens.y
	if absf(eyes.fov-lens.z)>.0001:eyes.fov=lens.z
