extends RefCounted
## Leaf rachis, compound leaves, flower trusses and two stages of fruit.
const Forms:=preload("res://forms.gd")
const U:=Vector3.UP
var rng:=RandomNumberGenerator.new()
var form:=Forms.new()
var reduced:=false

func _leaf(origin:Vector3,forward:Vector3,l:float,w:float,pitch:float,curve:float,roll:float,calyx:bool=false)->void:
	var right:=forward.cross(U).normalized()
	var normal:=U*cos(roll)-right*sin(roll)
	var axis:=right*cos(roll)+U*sin(roll)
	var start:=form.points.size()
	var steps:=4 if reduced else 8
	var mid:=rng.randf_range(-.25,.25)
	var tint:=rng.randf()
	form.tag=Vector2(4 if calyx else 1,tint)
	for i in steps+1:
		var v:=float(i)/steps
		var width:=w*pow(maxf(0.,sin(PI*pow(v,.86))),.718)*(1. if i%2==0 else .81)
		var o:=origin+forward*l*v+U*(pitch-curve*v)*l*v+axis*(l*mid*v*v)
		var n:=(normal-forward*(pitch-2.*curve*v)).normalized()
		for side:float in [-1.,0.,1.]:
			var curl:=.279+sin(v*13.+tint*6.2+side*1.59)*.192
			var p:=o+axis*width*side+normal*absf(side)*width*curl
			form.point(p,n-axis*curl*side,Vector2(.5+.5*side,v))
	form.grid(start,steps,2,true)

func _sprig(p:Vector3,dir:Vector3,length:float,angle:float)->void:
	var branch:=p+dir*length+U*angle
	var across:=dir.cross(U)
	form.tag=Vector2(0,0)
	form.stem(PackedVector3Array([p,(p+branch)*.5+U*.028,branch]),.0045,.0018,4)
	for i in (1 if reduced else 2):
		for q:float in [-1.,1.]:
			var pos:=p.lerp(branch,.3+.36*i+q*.061)+U*.017
			var facing:=(dir*.68+across*q).normalized()
			var scale:=rng.randf_range(.86,1.15)
			_leaf(pos,facing,.124*scale,.046*scale,rng.randf_range(.12,.66),rng.randf_range(.53,.93),rng.randf_range(-.51,.51))
	_leaf(branch,dir,.122,.049,.16,.63,.08)

func _fruit(p:Vector3,dir:Vector3,count:int)->void:
	var across:=dir.cross(U)
	var node:=p+dir*.18+U*.037
	form.tag=Vector2(0,0)
	form.stem(PackedVector3Array([p,p+dir*.08+U*.064,node]),.0046,.0033,5)
	for j in count:
		var q:=1 if j%2==0 else -1
		var r:=rng.randf_range(.034,.055)
		var c:=node+across*q*.061+dir*(.035*j)-U*(.11+.069*j)
		var top:=c+U*(r*.902)
		form.tag=Vector2(4,0.)
		form.line(node,top,.0029,.002,4)
		form.tag=Vector2(2,rng.randf())
		form.orb(c,r*Vector3(1.,.93,1.02),5 if reduced else 8,8 if reduced else 14,.027)
		if not reduced:
			for i in 5:
				var a:=TAU*i/5.
				var tip:=top+Vector3(cos(a)*r*.82,.002,sin(a)*r*.82)
				_leaf(top,(tip-top).normalized(),.039,.008,.42,.75,.0,true)

func _bloom(p:Vector3,dir:Vector3)->void:
	var c:=p+dir*.18-U*.039
	var across:=dir.cross(U)
	form.tag=Vector2(0,0)
	form.line(p,c,.002,.001,4)
	for j in 5:
		var d:=across*cos(j*TAU/5.)+U*sin(j*TAU/5.)
		form.tag=Vector2(3,0)
		form.line(c,c+d*.019+dir*.009,.005,.0007,5)

func model(index:int,small:bool,lod:bool)->ArrayMesh:
	reduced=lod
	rng.seed=6312+index*573
	form=Forms.new()
	if small:
		for j in (8 if lod else 19):
			var a:=j*2.401
			var d:=Vector3(cos(a),0.,sin(a))
			var h:=rng.randf_range(.11,.27)
			_leaf(d*.03,d,h,h*.34,rng.randf_range(.73,1.72),rng.randf_range(.27,.83),rng.randf_range(-.63,.63))
	else:
		var trace:=PackedVector3Array()
		var a0:=rng.randf_range(.0,TAU)
		for j in 13:
			var h:=j*.117
			var v:=a0+j*.78
			var p:=Vector3(cos(v)*.04,h,sin(v)*.062)
			trace.append(p)
			if j<1:continue
			var rad:=a0+j*2.4
			var dir:=Vector3(cos(rad),0.,sin(rad))
			if j in [3,6,9] and (not lod or j!=6):
				_fruit(p,dir,2+index%2)
			else:
				_sprig(p,dir,rng.randf_range(.176,.259),rng.randf_range(-.062,.122))
			if j==11 and not lod:_bloom(p,-dir)
		form.tag=Vector2(0,0)
		form.stem(trace,.0091,.0035,7)
	return form.mesh()
