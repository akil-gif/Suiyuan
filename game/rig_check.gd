extends SceneTree
const Actor:=preload("res://resident.gd")
const Builder:=preload("res://market_people.gd")
const Rig:=preload("res://rig.gd")
var failed:=0
var checks:=0
func _initialize()->void:
	root.visible=false
	call_deferred("_test")
func check(value:bool,name:String)->void:
	checks+=1
	if not value:
		printerr("FAILED ",name)
		failed+=1

func _test()->void:
	var builder:=Builder.new()
	for idx in 12:
		var actor:=builder.figure(Color("6e553e"),4 if idx==4 else (5 if idx==5 else idx%4),0.,.331*idx,idx)
		root.add_child(actor)
		check(actor.armature.get_bone_count()==24 and actor.player.get_animation_list().size()>=25,"rig and clips")
		for m:MeshInstance3D in [actor.coat,actor.face]:
			check(m.get_node(m.skeleton)==actor.armature and m.skin.get_bind_count()==24,"all skins bound")
			var a:=m.mesh.surface_get_arrays(0)
			if a.is_empty() or a[Mesh.ARRAY_WEIGHTS]==null:continue
			var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
			var bones:PackedInt32Array=a[Mesh.ARRAY_BONES]
			var biggest:=0.
			var good:=true
			for i in range(0,weights.size(),4):
				var s:=.0
				for j in 4:
					s+=weights[i+j]
					good=good and bones[i+j]>=0 and bones[i+j]<24
				biggest=maxf(biggest,absf(s-1.))
			check(biggest<.0002 and good,"weight normalization")
		if idx==0:_clips(actor)
		actor.queue_free()
	await process_frame
	print("Rig checks ",checks," failed ",failed)
	quit(1 if failed else 0)

func _clips(actor:Actor)->void:
	var player:=actor.player
	var sk:=actor.armature
	for key:String in Rig.clips:
		var spec:Dictionary=Rig.clips[key]
		var walk:=float(spec.stride)>.0
		player.play(key,0.)
		var previous:=PackedVector3Array()
		var planted:=0
		var drift:=PackedFloat32Array()
		var min_y:=1.
		var max_y:=0.
		var valid:=true
		for i in 121:
			var t:=float(i)/120.
			player.seek(t*float(spec.length),true)
			var left:=sk.get_bone_global_pose(Rig.L_FOOT)
			var right:=sk.get_bone_global_pose(Rig.R_FOOT)
			var hip:=sk.get_bone_global_pose(Rig.HIPS)
			valid=valid and left.is_finite() and right.is_finite() and hip.is_finite()
			var feet:=[left,right]
			for side in 2:
				var foot:Transform3D=feet[side]
				var pt:=foot*Vector3(.0,-.121,.061)+Vector3.BACK*t*float(spec.stride)
				min_y=minf(min_y,pt.y)
				max_y=maxf(max_y,pt.y)
				if i==0:previous.append(pt)
				elif pt.y<.009 and previous[side].y<.009:
					planted+=1
					drift.append(pt.distance_to(previous[side])*120./float(spec.length))
				previous[side]=pt
		check(valid,"finite keyframes "+key)
		if not walk:continue
		drift.sort()
		var median:=drift[drift.size()/2] if not drift.is_empty() else 99.
		print(key," contact samples ",planted," median foot slip %.3fm/s  max swing %.3fm  min y %.3f"%[median,max_y,min_y])
		check(planted>53 and max_y>.077 and median<.108 and min_y>-.021,"ground contact "+key)
