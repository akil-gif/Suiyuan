extends "res://world_check.gd"
## Exhaustive clearance survey of the authored ground-floor lots. This runs
## in a disposable scene, disabling *only* the glazing shapes for measurement.
func _test()->void:
	g=Game.new()
	g.lab=true
	root.add_child(g)
	g._resume({})
	g.set_process(false)
	g.market.set_process(false)
	g.set_physics_process(false)
	await physics_frame
	await physics_frame
	var f:=g.city.structures
	var w:=g.player
	var v:=w.vault
	var free:=0
	var both:=0
	var market:=0
	var closed:Array[String]=[]
	for k:String in f.sections:
		var part:Dictionary=f.sections[k]
		if part.kind!="glass":continue
		part.wear=1
		f._apply(part)
	await physics_frame
	var file:=FileAccess.open("res://../tests/apertures.csv",FileAccess.WRITE)
	file.store_line("building,lot,key,x,y,z,yaw,clear_width,clear_height,enter,leave")
	for key_:String in f.sites:
		var house:Dictionary=f.sites[key_]
		var exits:=0
		var entrances:=0
		var windows:=0
		for id:String in house.walls:
			var wall:Dictionary=f.sections[id]
			if not wall.has("pane"):continue
			var part:Dictionary=f.sections[wall.pane]
			var pose:=Basis(UP,part.yaw)
			var accessible:=[false,false]
			for j in 2:
				var s:=1. if j==0 else -1.
				for x in [0.,-.219,.219]:
					var p:Vector3=part.p+pose.z*.868*s+pose.x*x
					w.warp(p,part.yaw+(PI if s<0 else .0))
					if v.begin(w,part):
						v.cancel(w.hull)
						accessible[j]=true
						break
			windows+=1
			if accessible[0]:
				free+=1
				entrances+=1
			if accessible[1]:exits+=1
			if accessible[0] and accessible[1]:both+=1
			file.store_csv_line(PackedStringArray([key_,str(house.get("lot",house.get("asset",""))),part.key,str(part.p.x),str(part.p.y),str(part.p.z),str(part.yaw),str(part.span),str(part.head-part.sill),str(accessible[0]),str(accessible[1])]))
		if entrances==0 or exits==0:closed.append(key_)
		if house.has("lot"):
			market+=1
			print("Parcel ",house.lot," ",key_," windows ",windows," in ",entrances," out ",exits)
	file.close()
	print("Access ",f.sites.size()-closed.size(),"/",f.sites.size()," houses, ",free," in, ",both," two-way of ",f.glass_count," open windows. Needs attention ",closed)
	expect(closed.is_empty() and market==11 and f.glass_count>=1900,"ground floor in every registered house supports entry and exit")
	quit(0 if failed==0 else 2)
