extends Node3D
## A single articulated character. The market clocks nearby players directly
## and batches distant animation steps, while routing still runs in metres.
const Equipment:=preload("res://equipment.gd")
const Rig:=preload("res://rig.gd")
var armature:=Skeleton3D.new()
var player:=AnimationPlayer.new()
var coat:MeshInstance3D
var face:MeshInstance3D
var coat_lods:Array[ArrayMesh]
var face_lods:Array[ArrayMesh]
var tier:=0
var shadowing:=true
var feet:ShaderMaterial
var variant:=0
var identity:=0
var activity:="wait"
var gait:="walk"
var phase:=0.
var pacing:=false
var rate:=1.
var watching:=false
var speaking:=false
var speaking_time:=0.
var accumulated:=.0
var distance_pending:=.0
var moved:=.0
var gaze:=Vector2.ZERO
var expression:=preload("res://expression.gd").new()
var lod_clock:=0.
var updates:=0
var home_yaw:=0.
var work_lock:=false
var hand_items:Array[Node3D]=[]
var equipment:Equipment
var social_stop:=false
var partner:Node3D
var glance:=false
var brace:=0.
var recoil:=0.
var side:=1.
var gesture:=0
var fear:=.0
var cadence:=1.
var listening:=false
var law:=false
var voice_pitch:=1.
var card:Dictionary={}

func setup(body:MeshInstance3D,style:int,role:int,offset:float,speed:float)->void:
	variant=style
	identity=role
	phase=offset
	rate=.888+.192*absf(sin(phase*2.579))
	lod_clock=fposmod(phase*3.468,.119)
	armature.name="Skeleton3D"
	player.name="AnimationPlayer"
	Rig.bind(armature)
	add_child(armature)
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.add_animation_library(&"",Rig.library)
	add_child(player)
	coat=body
	coat.name="Coat"
	face=body.get_node("Head")
	coat.remove_child(face)
	expression.create(face,role,phase)
	coat_lods=Rig.tiers[coat.mesh.get_instance_id()]
	face_lods=Rig.tiers[face.mesh.get_instance_id()]
	for mesh:MeshInstance3D in [coat,face]:
		add_child(mesh)
		mesh.skeleton=NodePath("../Skeleton3D")
		mesh.skin=Rig.skin
		mesh.custom_aabb=AABB(Vector3(-.8,-.07,-.46),Vector3(1.6,2.084,1.48))
		mesh.visibility_range_end=66.
	activity=["wait","listen","look","cold"][floori(phase*7.93)%4]
	match style:
		4:activity="stir"
		5:activity="repair"
		6:activity="dine"
		7:activity="eat"
	pacing=speed>.08
	if speed>.08:
		gait="brisk" if speed>1.275 else ("careful" if speed<.928 else ("stride" if role%2==0 else "walk"))
	work_lock=style>=4

func _ready()->void:
	_equip()
	home_yaw=rotation.y
	_start(gait if pacing else activity,0.)
	if has_node("Feet"):feet=($Feet as MeshInstance3D).material_override
	if equipment:equipment.follow(armature)

func _start(action:String,fade:float)->void:
	if player.current_animation==action:return
	player.play(action,fade)
	if fade<=.0:
		player.seek(fposmod(phase/TAU,1.)*float(Rig.clips[action].length),true)
		player.advance(.0)

func _equip()->void:
	if equipment:
		equipment.queue_free()
		equipment=null
	if activity in ["dine","eat","supper","savour","clipboard","photo","repair","carry","luggage"]:
		equipment=Equipment.new()
		equipment.hand=face
		equipment.prepare(activity)
		add_child(equipment)

func occupy(job:String,fix:bool=true)->void:
	activity=job
	work_lock=fix
	if is_node_ready() and not pacing:
		_start(job,0.)
		_equip()
		if equipment:equipment.follow(armature)

func socket(joint:String)->BoneAttachment3D:
	var piece:=BoneAttachment3D.new()
	piece.name=joint+"Socket"
	armature.add_child(piece)
	piece.bone_name=joint
	hand_items.append(piece)
	return piece

func stride(distance:float,is_walking:bool)->void:
	pacing=is_walking
	distance_pending+=distance
	moved+=distance

func talk(value:bool,line:String="",audio_time:float=0.)->void:
	if value:
		speaking_time=0.
		expression.cue(line)
		if audio_time>.1:expression.fit_to(audio_time)
	elif speaking:
		expression.cue("")
	speaking=value

func _budget(d2:float,front:bool)->void:
	var shadows:=d2<158. and (front or d2<39.)
	if shadowing!=shadows:
		shadowing=shadows
		var mode:=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		coat.cast_shadow=mode
		face.cast_shadow=mode
	var level:=3
	if front or d2<12.:
		if d2<18.:level=0
		elif d2<68.:level=1
		elif d2<191.:level=2
	# Hysteresis avoids reallocating the skin when pacing at a boundary.
	if tier!=level:
		if absi(tier-level)==1 and front:
			var threshold:float=[18.,68.,191.][mini(tier,level)]
			if absf(d2-threshold)<threshold*.085:return
		tier=level
		coat.mesh=coat_lods[tier]
		face.mesh=face_lods[tier]
		expression.apply_identity(face)
		if tier!=0:
			face.material_override.set_shader_parameter("look_shift",Vector2.ZERO)
			face.material_override.set_shader_parameter("lids",Vector2.ZERO)

func update_pose(dt:float,observer:Vector3,d2:float,front:bool=true)->void:
	accumulated=minf(1.33,accumulated+dt)
	lod_clock+=dt
	_budget(d2,front)
	if not visible or d2>4392. or not is_visible_in_tree():
		distance_pending=0.
		return
	if not front and d2>9. and not speaking:
		distance_pending=0.
		return
	var tick:=.0 if d2<506.25 or (pacing and d2<1024.) else (.036 if d2<1764. else .074)
	if lod_clock<tick and not speaking:return
	lod_clock=fmod(lod_clock,tick) if tick>0. and dt<tick else .0
	var elapsed:=minf(accumulated,.115)
	accumulated=0.
	updates+=1
	var desired:=gait if pacing else activity
	if listening and not pacing and not work_lock:desired="listen"
	if speaking:
		speaking_time+=elapsed
		if not work_lock and not pacing:
			desired="explain" if gesture%3==0 else ("answer" if gesture%3==1 else "listen")
	_start(desired,.29 if pacing else .345)
	if pacing:
		var info:Dictionary=Rig.clips[gait]
		var cycle:=float(info.length)
		var distance_scale:=maxf(.1,global_basis.z.length())
		player.advance(distance_pending*cycle/(float(info.stride)*distance_scale))
	else:
		player.advance(elapsed*rate*cadence)
	distance_pending=0.
	if d2<21. or speaking or listening or gaze.length_squared()>.0001:
		var target:=Vector2.ZERO
		var other:=partner.global_position if is_instance_valid(partner) else observer
		var v:=global_transform.affine_inverse()*(other+Vector3.UP*1.595)-Vector3(0.,1.6,.106)
		var angle:=atan2(v.x,v.z)
		var attention:=1. if speaking else (.817 if listening or glance else (.46 if watching and d2<7.5 else .0))
		if not speaking and absf(angle)>1.64:attention=0.
		target.x=clampf(angle,-.974,.974)*attention
		target.y=clampf(-atan2(v.y,maxf(.22,Vector2(v.x,v.z).length()))-.076,-.21,.192)*attention
		if speaking and activity in ["repair","tend","photo","stir"]:target.y-=.236
		gaze=gaze.lerp(target,1.-exp(-elapsed*5.33))
		var head:=armature.get_bone_pose_rotation(Rig.HEAD)
		var neck:=armature.get_bone_pose_rotation(Rig.NECK)
		var rot:=Quaternion(Vector3.UP,gaze.x)*Quaternion(Vector3.RIGHT,gaze.y)
		armature.set_bone_pose_rotation(Rig.HEAD,head*Quaternion.IDENTITY.slerp(rot,.704))
		armature.set_bone_pose_rotation(Rig.NECK,neck*Quaternion.IDENTITY.slerp(rot,.296))
	if recoil>.001 or brace>.001:
		var chest:=armature.get_bone_pose_rotation(Rig.CHEST)
		var pitch:=-recoil*.23+brace*.174
		armature.set_bone_pose_rotation(Rig.CHEST,chest*Quaternion(Vector3.RIGHT,pitch)*Quaternion(Vector3.BACK,side*recoil*.208))
		var head_rot:=armature.get_bone_pose_rotation(Rig.HEAD)
		armature.set_bone_pose_rotation(Rig.HEAD,head_rot*Quaternion(Vector3.RIGHT,.247*brace-.151*recoil)*Quaternion(Vector3.UP,side*recoil*.31))
		if not work_lock and not equipment:
			for joint:int in [Rig.L_FOREARM,Rig.R_FOREARM]:
				var base:=armature.get_bone_pose_rotation(joint)
				var swing:=-brace*(.718 if (joint==Rig.L_FOREARM)==(side>0.) else .521)
				armature.set_bone_pose_rotation(joint,base*Quaternion(Vector3.RIGHT,swing))
	expression.stress=clampf(maxf(fear,brace*.72)+recoil*.54,.0,1.)
	if tier==0 or speaking or expression.mouth>.0001:
		expression.step(face,armature,elapsed,activity,speaking,gaze)
	if equipment and d2<900.:equipment.follow(armature)
	if feet and d2<324.:
		var l:=armature.get_bone_global_pose(Rig.L_FOOT)
		var r:=armature.get_bone_global_pose(Rig.R_FOOT)
		feet.set_shader_parameter("left",l*Vector3(0.,-.09,.065))
		feet.set_shader_parameter("right",r*Vector3(0.,-.09,.065))
