extends SceneTree
## Observe the actual instance values through repeated distance transitions.
const Builder=preload("res://market_people.gd")
const Rig=preload("res://rig.gd")
const Faces=preload("res://faces.gd")
var faults:=0
var checks:=0
func _initialize()->void:
	root.visible=false
	call_deferred("_test")

func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if faults<8:printerr("Failed ",what)
	faults+=1

func _test()->void:
	var maker:=Builder.new()
	var profiles:Dictionary={}
	var peak_jump:=0.
	var min_peak:=1.
	var offset:=Faces.SHAPES.find("JawWidth")
	var count:=0
	for n in 24:
		var role:=n%12
		var actor:=maker.figure(Color("665343"),1,0.,.154*n+.425,role)
		root.add_child(actor)
		count+=1
		var a:=actor.expression
		profiles[str(a.shape)]=true
		var face:=actor.face
		for d:float in [1.5,6.,11.,21.,11.,6.,1.5]:
			actor.update_pose(1./30.,Vector3(0,0,d),d*d)
			var first:int=face.mesh.get_blend_shape_count()-a.shape.size()
			check(first==(offset if d<4 else 0),"tier layout")
			for j in a.shape.size():
				check(face.mesh.get_blend_shape_name(first+j)==Faces.SHAPES[offset+j],"tier name")
				check(absf(face.get_blend_shape_value(first+j)-a.shape[j])<.00001,"tier value")
		actor.talk(true,"您来了？外头风冷，快进屋喝口热汤！")
		var peak:=0.
		var blink:=0.
		var round_lips:=0.
		var lift:=0.
		var previous:=0.
		var still:=0
		for j in 420:
			actor.update_pose(1./60.,Vector3(.3,0,1.5),2.34)
			var lips:=face.get_blend_shape_value(12)
			peak=maxf(peak,lips)
			peak_jump=maxf(peak_jump,absf(lips-previous))
			previous=lips
			blink=maxf(blink,face.get_blend_shape_value(0))
			round_lips=maxf(round_lips,face.get_blend_shape_value(10))
			lift=maxf(lift,face.get_blend_shape_value(7))
			check(is_finite(lips) and lips>=0. and lips<1.01,"lips")
			if lips<.02 and j>35 and j<190:still+=1
		check(blink>.71,"blink")
		check(peak>.19 and round_lips>.31 and lift>.083,"response")
		check(previous<.03 and still>2,"natural pause and end")
		min_peak=minf(min_peak,peak)
		actor.free()
	check(profiles.size()==count,"distinct profiles")
	check(peak_jump<.17,"temporal continuity")
	print("Profiles ",profiles.size(),"/",count,". Four tiers, identity weights. Minimum peak lip part ",min_peak," maximum frame delta at 60 Hz ",peak_jump)
	print("Expression checks ",checks," failures ",faults)
	quit(1 if faults else 0)
