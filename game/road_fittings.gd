extends RefCounted
## Cast iron is recessed just below the kerb. The cover and grilles remain
## flush with the melt-water channel, the loading ramp has a dropped kerb.
const Meshwork:=preload("res://civil.gd")
const U:=Vector3.UP
const Z:=Vector3.BACK
const X:=Vector3.RIGHT
const TAR:=Color("171b1b")
const SLATE:=Color("615f59")
const IRON:=Color("69655b")
const EDGE:=Color("969183")
const SALT:=Color("aaa89f")
const DUST:=Color("635749")
const ORE:=Color("78482d")
const FROST:=Color("d9dce0")
var rng:=RandomNumberGenerator.new()
var p:=Meshwork.new()
var city:Node3D

func build(host:Node3D)->void:
	city=host
	rng.seed=17280148
	for s:float in [-1.,1.]:
		var x:=9.664 if s>0. else 2.745
		var start:=83.59 if s>0. else 86.23
		var distance:=start
		while distance<119.45:
			var l:=minf(rng.randf_range(.684,1.264),120.31-distance)
			_curbstone(s,x,distance,l)
			distance+=l+.012
		for i in 5:
			var z:float=([86.63,95.23,102.36,111.71,118.97] if s>0. else [89.12,94.47,104.62,110.33,116.76])[i]
			_inlet(Vector3(x-s*.273,0.,z),.0)
	for pt:Vector3 in [Vector3(8.217,0.,114.58),Vector3(5.787,0.,105.174),Vector3(8.194,0.,91.19),Vector3(1.526,0.,78.479)]:
		_lid(pt,rng.randf()*2.,.319)
	_flush(45.)
	for s:float in [-1.,1.]:
		_crumble(s)
	_flush(24.)
	for x:float in [-94.,94.]:
		for i in 2:
			_lid(Vector3(x+(3.68-i*9.24),.0,14.739+i*.179),rng.randf(),.365)
			_inlet(Vector3(x+1.43-i*5.42,.0,10.94),PI*.5)
		for i in 22:
			p.space(Vector3(x-9.341+i*.882,0.,10.374),PI*.5)
			p.flagstone(Vector3(.0,-.022,.0),Vector3(.258,.116,.873),.021,SALT.darkened(.24*rng.randf()))
		_flush(50.)
	for q:Vector3 in [Vector3(11.32,30.,30.66),Vector3(-2.351,30.,23.17),Vector3(-16.51,30.,35.43),Vector3(3.96,30.,11.83)]:
		_lid(q,.128,.314)
	_flush(45.)
	for i in 6:
		for j in 7:
			var a:=(i*7+j)*TAU/42.
			var axis:=Vector3(sin(a),0,cos(a))
			_lid(axis*77.61,a,.314,false)
			_inlet(axis*121.59,PI*.5+a)
		_flush(46.)

func _flush(radius:float)->void:
	if p.points.size()>0:
		var item:=p.build(city,radius,false)
		item.name="Ironwork"
	p=Meshwork.new()

func _curbstone(s:float,x:float,z:float,length:float)->void:
	var position:=Vector3(x,.0,z+length*.5)
	var bay:float=absf(position.z-(111.93 if s>0. else 105.))
	var h:=rng.randf_range(.038,.061)*(.31+.69*smoothstep(1.57,2.59,bay))
	p.space(position+X*rng.randf_range(-.012,.012),rng.randf_range(-.011,.011))
	var tone:=SALT.darkened(.14+rng.randf()*.224)
	var split:=rng.randf()<.15
	if split:
		var joint:=rng.randf_range(.24,.57)*length
		for k in 2:
			var len1:=joint if k==0 else length-joint
			var middle:=.5*(joint-length) if k==0 else .5*joint
			p.flagstone(Vector3(.002*k,-.018,middle),Vector3(.177,.036+2.*h-.022*k,len1-.012),.018,tone,Meshwork.STONE,.66)
	else:
		p.flagstone(Vector3(.0,-.017,.0),Vector3(.174,.034+2.*h,length),.018,tone,Meshwork.STONE,.78)
	p.flagstone(Vector3(-s*.142,-.038,0.),Vector3(.086,.093,length-.008),.008,SLATE)
	if rng.randf()<.3:
		p.flagstone(Vector3(s*.032,h-.006,.0),Vector3(.084,.025,length*.684),.009,FROST.darkened(rng.randf()*.2),Meshwork.SNOW)

func _inlet(position:Vector3,yaw:float)->void:
	p.space(position,yaw)
	p.flagstone(Vector3(0,-.037,0),Vector3(.363,.095,.814),.014,SLATE)
	p.beam(U*.012,Vector3(.302,.012,.724),TAR,Meshwork.BLACK)
	for s:float in [-1.,1.]:
		p.beam(X*s*.151+U*.018,Vector3(.022,.014,.748),IRON,Meshwork.CAST)
		p.beam(Z*s*.365+U*.017,Vector3(.307,.019,.021),IRON,Meshwork.CAST)
		for e:float in [-1.,1.]:
			p.coin(Vector3(e*.145,.027,s*.339),.008,.003,EDGE,Meshwork.CAST,6)
	p.beam(U*.019,Vector3(.017,.014,.72),SLATE,Meshwork.CAST)
	for i in 13:
		p.beam(Vector3(0,.021,(i-6)*.056),Vector3(.291,.012,.016),IRON.darkened(.17*rng.randf()),Meshwork.CAST)

func _lid(position:Vector3,yaw:float,r:float,detailed:bool=true)->void:
	p.space(position,yaw)
	p.coin(-U*.022,r+.062,.062,DUST,Meshwork.STONE,28)
	p.coin(-U*.012,r+.032,.054,SLATE,Meshwork.CAST,40)
	p.coin(U*.016,r+.009,.005,TAR,Meshwork.BLACK,40)
	p.coin(U*.018,r,.007,IRON.darkened(.21),Meshwork.CAST,40)
	for rr:float in [r-.015,r-.047,.112]:
		var band:=PackedVector3Array()
		for j in 37:
			var angle:=TAU*j/36.
			band.append(Vector3(rr*cos(angle),.021,rr*sin(angle)))
		p.pipe(band,.0057,EDGE,Meshwork.CAST,5)
	if not detailed:return
	for i in 24:
		var a:=TAU*i/24.
		var v:=(X*sin(a)+Z*cos(a))
		var len1:=r-.186
		p.beam(v*(.129+len1*.5)+U*.022,Vector3(.013,.008,len1),IRON.lightened(.125),Meshwork.CAST,.0,U*a)
		if i%4==0:
			p.coin(v*(r-.03)+U*.024,.009,.007,EDGE,Meshwork.CAST,6)
	for i:float in [-1.,1.]:
		p.coin(X*.067*i+U*.0225,.014,.003,TAR,Meshwork.BLACK,12)
		p.beam(Vector3(i*.021,.024,.0),Vector3(.016,.006,.115),EDGE,Meshwork.CAST)
	p.beam(U*.024,Vector3(.09,.007,.016),EDGE,Meshwork.CAST)

func _crumble(s:float)->void:
	# Sloughed clumps and street cinders gather against the drainage lip.
	var x:=9.794 if s>0. else 2.416
	for cluster in 52:
		var z:=rng.randf_range(85.,119.6)
		var bare:bool=(absf(z-111.89)<2.15 if s>0. else absf(z-104.98)<1.97)
		var pivot:=Vector3(x+rng.randf_range(-.36,.33)-s*.173,0.,z)
		var count:=rng.randi_range(3,9)
		for bit in count:
			var stone:=bare or rng.randf()<.717
			var h:=rng.randf_range(.006,.023) if stone else rng.randf_range(.007,.029)
			var loc:=pivot+Vector3(rng.randfn(.0,.269),.003,rng.randfn(.0,.238))
			p.skin(Meshwork.AGGREGATE if stone else Meshwork.SNOW,(DUST if stone else FROST).darkened(rng.randf_range(.06,.35)))
			p.orb(loc,Vector3(h*1.24,h*.437,h*rng.randf_range(1.13,2.19)),3,6,.106)
	for cluster in 48:
		var z:=rng.randf_range(85.,119.4)
		var center:=Vector3(6.759+s*rng.randf_range(.744,1.51),.001,z)
		for j in 6:
			var r:=rng.randf_range(.008,.029)
			p.skin(Meshwork.SNOW,FROST.darkened(rng.randf_range(.13,.41)))
			p.orb(center+Vector3(rng.randfn(.0,.086),.0,rng.randfn(.0,.203)),Vector3(r,r*.381,r*1.29),3,5,.15)
