extends SceneTree
const Builder=preload("res://market_people.gd")
const Rig=preload("res://rig.gd")
const Market=preload("res://market.gd")
var fails:=0
func _initialize()->void:
	root.visible=false
	call_deferred("_test")
func _test()->void:
	var builder:=Builder.new()
	for job:String in ["drive","bench","steer","dine","eat"]:
		var who:=builder.figure(Color("54443c"),6 if job=="dine" else (7 if job=="eat" else 0),.0,.44,10)
		root.add_child(who)
		who.occupy(job)
		who.player.play(job)
		var data:=who.coat.mesh.surface_get_arrays(0)
		var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var ids:PackedInt32Array=data[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
		var min_y:=90.
		var max_y:=-90.
		var toe:=-1.
		var knee:=-1.
		var seat:=2.
		var back:=.0
		for frame in 21:
			who.player.seek(float(Rig.clips[job].length)*frame/20.,true)
			var transforms:Array[Transform3D]=[]
			for k in 24:transforms.append(who.armature.get_bone_global_pose(k)*Rig.skin.get_bind_pose(k))
			for j in points.size():
				var v:=Vector3.ZERO
				for l in 4:
					var w:=weights[j*4+l]
					if w>0.:v+=(transforms[ids[j*4+l]]*points[j])*w
				min_y=minf(min_y,v.y)
				max_y=maxf(max_y,v.y)
				if v.y<.235:toe=maxf(toe,v.z)
				if v.y>.31 and v.y<.72:knee=maxf(knee,v.z)
				if v.y>.308 and absf(v.x)<.157 and v.z<.181 and v.z>-.164:seat=minf(seat,v.y)
				if v.y>.473 and v.y<1.09:back=minf(back,v.z)
		print(job," shoe base %.4f coat max %.4f toe %.4f knee %.4f seat %.4f back %.4f"%[min_y,max_y,toe,knee,seat,back])
		if job=="drive":
			var shoe:=min_y+.868-.8675
			var wall:=2.636-.177*.5-1.906-toe
			var shins:=2.567-.153*.5-1.906-knee
			print("Driver sole-to-deck, toe-to-wall, shin-to-dashboard ",Vector3(shoe,wall,shins))
			if shoe<-.001 or shoe>.004 or wall<.015 or shins<.045:fails+=1
		elif job=="bench":
			if min_y*.965+.868<.867 or min_y*.965+.887<.886:fails+=1
		elif job in ["dine","eat"]:
			var gap:=seat-Market.COUNTER_SEAT_TOP
			print("Diner clearance toe, knee, seat ", Vector3(11.089-.043*.5-10.35-toe,10.86-.024-10.35-knee,gap))
			if 10.35+toe>11.065 or 10.35+knee>10.831 or gap<-.0001 or gap>.001:fails+=1
		who.free()
	print("Cabin and diner failures ",fails)
	quit(fails)
