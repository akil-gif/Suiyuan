extends "res://world_check.gd"
## Offline route validation. Walkable cells are joined by swept body checks.
## This uses real installed collisions, drawer slides, and goods selection.
const GRID:=.227
const DELTAS:=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
var space:PhysicsDirectSpaceState3D
var probe:=PhysicsShapeQueryParameters3D.new()
var feet:=PhysicsRayQueryParameters3D.new()
var shell:Dictionary
var axes:Basis
var grid:Dictionary
var width:float
var depth:float

func point(local:Vector2i)->Vector3:
	if grid.has(local):return grid[local]
	var xx:=float(local.x)*GRID
	var zz:=float(local.y)*GRID
	if absf(xx)>width or absf(zz)>depth:return Vector3.INF
	var mid:Vector3=shell.floor+axes*Vector3(xx,.0,zz)
	grid[local]=Vector3.INF
	feet.from=mid+UP*.195
	feet.to=mid-UP*.205
	var ground:=space.intersect_ray(feet)
	if ground.is_empty() or ground.normal.y<.88:return Vector3.INF
	var pos:Vector3=ground.position+UP*.018
	probe.transform.origin=pos+UP*.874
	probe.motion=Vector3.ZERO
	if not space.intersect_shape(probe,1).is_empty():return Vector3.INF
	grid[local]=pos
	return pos

func sweep(a:Vector3,b:Vector3)->bool:
	probe.transform.origin=a+UP*.874
	probe.motion=b-a
	return space.cast_motion(probe)[0]>.9998

func index(pos:Vector3)->Vector2i:
	var loc:Vector3=axes.transposed()*(pos-shell.floor)/GRID
	return Vector2i(roundi(loc.x),roundi(loc.z))

func reachable(goal:Vector2i,landings:Dictionary)->String:
	var seen:={goal:true}
	var queue:Array[Vector2i]=[goal]
	var cursor:=0
	while cursor<queue.size():
		var cell:Vector2i=queue[cursor]
		cursor+=1
		var a:=point(cell)
		for id:String in landings:
			var stop:Vector3=landings[id]
			if stop.distance_squared_to(a)<.487 and sweep(a,stop):return id
		for delta:Vector2i in DELTAS:
			var n:=cell+delta
			if seen.has(n):continue
			var b:=point(n)
			if not b.is_finite() or not sweep(a,b):continue
			seen[n]=true
			queue.append(n)
	return ""

func entry_points()->Dictionary:
	var f:=g.city.structures
	var w:=g.player
	var options:Dictionary={}
	for id:String in shell.walls:
		var wall:Dictionary=f.sections[id]
		if not wall.has("pane"):continue
		var part:Dictionary=f.sections[wall.pane]
		var pose:=Basis(UP,part.yaw)
		for x in [.0,-.219,.219]:
			w.warp(part.p+pose.z*.868+pose.x*x,part.yaw)
			if w.vault.begin(w,part):
				var stop:=w.vault.landing
				w.vault.cancel(w.hull)
				w.warp(stop-UP*.06,part.yaw+PI)
				if w.vault.begin(w,part):
					w.vault.cancel(w.hull)
					options[part.key]=stop
					break
	return options

func look(pos:Vector3,at:Vector3)->void:
	var dir:=(at-pos-UP*1.61).normalized()
	g.player.warp(pos-UP*.06,atan2(-dir.x,-dir.z),asin(dir.y))

func _test()->void:
	g=Game.new()
	g.lab=true
	root.add_child(g)
	g._resume({})
	g.set_process(false)
	g.market.driving=false
	g.set_physics_process(false)
	await physics_frame
	await physics_frame
	space=g.player.get_world_3d().direct_space_state
	probe.shape=g.player.hull.shape.duplicate()
	probe.collision_mask=11
	probe.exclude=[g.player.get_rid()]
	feet.collision_mask=1
	feet.exclude=probe.exclude
	var f:=g.city.structures
	for k:String in f.sections:
		var part:Dictionary=f.sections[k]
		if part.kind=="glass":
			part.wear=1
			f._apply(part)
	await physics_frame
	var output:=FileAccess.open("res://../tests/visits.csv",FileAccess.WRITE)
	output.store_line("address,style,windows,sash,standing,items,draw")
	var issues:=0
	var obtained:=0
	for lot:String in f.sites:
		shell=f.sites[lot]
		grid.clear()
		axes=Basis(UP,shell.yaw)
		width=shell.width*.5-.398
		depth=shell.depth*.5-.398
		var options:=entry_points()
		var bin:Dictionary=f.sections[shell.drawer]
		var window:=""
		var handle:Vector3=bin.p+axes*Vector3(0.,.701,.406)
		var stance:=Vector3.INF
		var count:=0
		var blocked:=""
		for x in [0.,.247,-.247,.482,-.482]:
			if window!="":break
			for dz in [1.596,1.851,1.425,2.063]:
				var cell:=index(bin.p+axes*Vector3(x,0.,dz))
				var p:=point(cell)
				if not p.is_finite():continue
				if (p-bin.p).dot(axes.z)<1.326:continue
				look(p,handle)
				if g.hands.trace().get("part",{}).get("key","")!=bin.key:continue
				var valid:=reachable(cell,options)
				if valid=="":continue
				window=valid
				stance=p
				break
		if window!="":
			look(stance,handle)
			g.hands.doorway()
			for n in 15:f.advance(1./30.)
			await physics_frame
			if not bin.open or bin.angle<1.:blocked="open"
			for id:String in g.goods.stored[bin.key]:
				look(stance,g.goods.objects[id].body.position)
				if g.goods.target()==id:count+=1
			look(stance,handle+axes.z*.515)
			if issues<3 and (not f._drawer_clear(bin) or g.hands.trace().get("part",{}).get("key","")!=bin.key):
				print("Drawer diagnostic ",lot," clear ",f._drawer_clear(bin)," traced ",g.hands.trace().get("part",{}).get("key","")," at ",axes.transposed()*(stance-bin.p))
			g.hands.doorway()
			for n in 15:f.advance(1./30.)
			if bin.open or bin.angle>.001:blocked="close"
		if window=="" or count!=2 or blocked!="":
			print("Inspect ",lot," ",shell.get("asset",shell.get("lot",""))," land ",options.size()," link ",window," pick ",count," ",blocked)
			issues+=1
		obtained+=count
		output.store_csv_line(PackedStringArray([lot,str(shell.get("asset",shell.get("lot",""))),str(options.size()),window,str(stance),str(count),blocked]))
	output.close()
	print("Checked ",f.sites.size()," rooms, ",obtained," reachable drawer props, ",issues," exceptions")
	expect(issues==0 and obtained==f.sites.size()*2,"every room connects one two-way window to an operable drawer and both objects")
	quit(0 if failed==0 else 2)
