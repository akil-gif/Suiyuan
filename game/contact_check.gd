extends SceneTree
## Geometric units in metres. Sample the complete loops with a phase-locked clock.
const Actor=preload("res://resident.gd")
const Rig=preload("res://rig.gd")
const Maker=preload("res://market_people.gd")
const Tools=preload("res://wares.gd")
const Jig=preload("res://utensils.gd")
const Kit=preload("res://kit.gd")
var failure:=0
var host:=Node3D.new()
func _initialize()->void:
	root.visible=false
	call_deferred("_test")

func _test()->void:
	root.add_child(host)
	var _mat:=Kit.new(host)
	for trial in [4,6,7,16,17]:
		var i:int=trial%10
		var person:=Maker.new().figure(Color("614435"),i,0.,0.,i)
		host.add_child(person)
		var soup:=Vector3.ZERO
		var sieve:Tools
		if trial>=16:
			person.occupy("supper" if i==6 else "savour")
			person.position=Vector3(.0,.038,.0)
			soup=Vector3(0.,.871,.527)
		elif i==4:
			person.position=Vector3(11.74,0.,112.28)
			person.rotation.y=-PI/2.-.105
			person.scale=Vector3(.964,.997,.973)
			soup=Vector3(11.12,1.302,112.)
			sieve=Tools.new()
			person.add_child(sieve)
			sieve.strainer(person)
		else:
			person.position=Vector3(10.35,0.,111.16-(i-6)*.814)
			person.rotation.y=1.49+.094*(i-6)
			soup=Vector3(10.898,1.088,person.position.z)
		var bowl:=person.global_transform.affine_inverse()*soup
		var steps:=288
		print("job ",person.activity," bowl in actor frame ",bowl)
		var head_min:=1.
		var hits:=0
		var clearance:=1.
		var min_y:=3.
		var max_y:=0.
		var reaches:=0
		var hit_mouth:=0
		var worst_speed:=0.
		var wall_hits:=0
		var tested:=0
		var worst_wall:=1.
		var last:=Vector3.ZERO
		for j in steps+1:
			var t:=j*float(Rig.clips[person.activity].length)/steps
			person.player.seek(t,true)
			var head:=person.armature.get_bone_global_pose(Rig.HEAD)
			var mouth:=head*Vector3(.0,.016 if i in [4,7] else .027,.096 if i in [4,7] else .101)
			var palm:=person.armature.get_bone_global_pose(Rig.L_FINGERS).origin
			var wrist:=person.armature.get_bone_global_pose(Rig.L_HAND)
			var tip:=palm
			if i==4:
				var utensil:=wrist*sieve.transform
				tip=utensil.origin
				var grip_error:float=(utensil*Jig.SEAT).distance_to(wrist*Jig.PALM)
				var axis_error:float=(utensil.basis*Jig.SHANK-wrist.basis.z).length()
				if grip_error>.00004 or axis_error>.00004:hits+=1
				for sample in 131:
					var point:=person.global_transform*(utensil*Jig.ROOT.lerp(Jig.END,sample/130.))
					var offset:=point-soup
					var radial:=Vector2(offset.x,offset.z).length()
					var margin:=maxf(offset.y-.053,absf(radial-.288)-.023)
					worst_wall=minf(worst_wall,margin)
					tested+=1
					if margin<0.:wall_hits+=1
				# Include the actual rim and bottom of the sieve, also when
				# the wrist tilts it to drain and the far edge swings down.
				for sample in 48:
					var p:=Vector3(cos(TAU*sample/48.),0.,sin(TAU*sample/48.))
					for v in [p*.0775,p*.049-Vector3.UP*.021,Vector3.DOWN*.032]:
						var offset:Vector3=person.global_transform*(utensil*v)-soup
						var radius:=Vector2(offset.x,offset.z).length()
						if offset.y<.05 and (radius>.273+minf(0.,offset.y)*.21 or offset.y<-.166):hits+=1
				var end:=utensil*Jig.END
				head_min=minf(head_min,mouth.distance_to(end))
				if mouth.distance_to(end)<.066:hit_mouth+=1
			else:
				person.equipment.follow(person.armature)
				tip=person.equipment.transform*Vector3(0,0,.174)
				if person.equipment.has_method("tips"):
					tip=person.equipment.call("tips")
				for piece in person.equipment.pair:
					var st:=person.global_transform*person.equipment.transform*piece.transform
					for n in 61:
						var sample:Vector3=st*Vector3(0.,0.,.174-.004*n)-soup
						var radial:=Vector2(sample.x,sample.z).length()
						var rim:=.102+.263*(sample.y-.016)
						var margin:=maxf(sample.y-.024,absf(radial-rim)-.009)
						worst_wall=minf(worst_wall,margin)
						tested+=1
						if margin<0.:wall_hits+=1
				head_min=minf(head_min,mouth.distance_to(tip))
				var local:=head.affine_inverse()*tip
				if local.z<.095 and absf(local.x)<.048 and local.y>-.013:hit_mouth+=1
			var wrld:=person.global_transform*tip
			var h:=wrld.y-soup.y
			var rad:=Vector2(wrld.x-soup.x,wrld.z-soup.z).length()
			min_y=minf(min_y,h);max_y=maxf(max_y,h)
			var space:=(.276-.074 if i==4 else .103-.003)-rad
			if h<(.046 if i==4 else .024):
				if space<0. or h<(-.102 if i==4 else -.057):hits+=1
				clearance=minf(clearance,space)
				if h<=0. and space>0.:reaches+=1
			if j>0:worst_speed=maxf(worst_speed,last.distance_to(tip)*steps/float(Rig.clips[person.activity].length))
			last=tip
			if j%48==0:print("  phase %.2f  hand %s mouth %s  tip %s  radial %.3f  height %.3f  distances bowl %.3f lips %.3f"%[j/float(steps),palm,mouth,tip,rad,h,palm.distance_to(bowl),palm.distance_to(mouth)])
		print("contact ",trial," colliding rim ",hits," samples in soup ",reaches," face hits ",hit_mouth," min margin %.4f  face gap %.4f  height [%.4f, %.4f] peak speed %.3f"%[clearance,head_min,min_y,max_y,worst_speed])
		print("Shaft tests ",tested," hits ",wall_hits," lowest margin ",worst_wall)
		if wall_hits>0 or hits>0 or reaches==0 or hit_mouth>0 or worst_speed>1.27:failure+=1
		person.queue_free()
		await process_frame
	host.queue_free()
	await process_frame
	print("Contact failures ",failure)
	quit(1 if failure else 0)
