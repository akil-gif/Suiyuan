extends RefCounted
## Separate unsprung wheels, an articulated door, and painted or woven parts
## in model space. Rust and road dirt stay on the chassis through every turn.
const Forms:=preload("res://forms.gd")
const Workshop:=preload("res://workshop.gd")
const Kit:=preload("res://kit.gd")
const Gear:=preload("res://equipment.gd")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const BLACK:=Color("202124")
const TYRE:=Color("211f1f")
const STEEL:=Color("7e827f")
const IRON:=Color("45434a")
const CREAM:=Color("ebdfb9")
const FIRE:=Color("c16122")
const OXIDE:=Color("753622")
const RUST:=Color("a5572e")
const CYAN:=Color("34656b")
const BONE:=Color("b49f7d")
const POWDER:=Color("c8d0dd")
const WOOD:=Color("ac8052")
const RED:=Color("ff291b")
const AMBER:=Color("ff991d")
const WARM:=Color("ffe8ac")
const V:=Vector3.ZERO
var host:Node3D
var frame:=Forms.new()
var body:MeshInstance3D
var glass:ShaderMaterial
var door:MeshInstance3D
var wheels:Array[MeshInstance3D]=[]
var axles:Array[Vector3]=[]
var rolling:Array[float]=[]
var last_spin:=.0
var brakes:Array[OmniLight3D]=[]
var wipers:Array[MeshInstance3D]=[]
var parked:=""
var cargo:=false
var paint:=CYAN
var rng:=RandomNumberGenerator.new()
var window:=Forms.new()
var worker:Node3D
var helper:Kit
static var wheel_cache:Dictionary={}

func _skin(color:Color,kind:int=0,v:float=.0)->void:
	frame.pigment=color
	frame.tag=Vector2(kind,v)

func box(p:Vector3,size:Vector3,color:Color,kind:int=0,r:float=.0,rot:Vector3=V,variant:float=.0)->void:
	_skin(color,kind,variant)
	frame.box(p,size,r,rot)

func rod(p:Vector3,q:Vector3,r:float,color:Color,kind:int=2,sides:int=9)->void:
	_skin(color,kind)
	frame.line(p,q,r,r,sides)

func cap(p:Vector3,normal:Vector3,r:float,color:Color,kind:int=2)->void:
	_skin(color,kind)
	frame.line(p,p+normal*r*.56,r,r*.91,7)
	frame.orb(p+normal*r*.5,Vector3.ONE*r*.864,4,7)

func build(shell:Node3D,market:Node3D,job:int)->void:
	host=shell
	worker=market
	helper=Kit.new(host)
	rng.seed=2913+job*202
	cargo=job==0
	paint=FIRE if cargo else (CYAN if job==1 else OXIDE)
	if cargo:_trike()
	else:_coach(job)
	if cargo and parked.is_empty() and Workshop.has("T1_Lights"):
		body=Workshop.place(host,"T1_Lights",V,125.)
	else:
		body=frame.attach(host,Gear.finish(),V,125.)
	body.name="Painted shell"
	if not window.points.is_empty():
		glass=ShaderMaterial.new()
		glass.shader=preload("res://windscreen.gdshader")
		glass.set_shader_parameter("grime",Kit.texture("rust_coarse_01","Diffuse"))
		window.attach(host,glass,V,103.,false)
		if door and door.name=="Coach_Door":
			var door_light:=Forms.new()
			door_light.box(Vector3(1.087,1.866,-.65),Vector3(.018,1.246,.774))
			door_light.attach(door,glass,V,103.,false)
	helper.flush()
	frame=null
	window=null
	worker=null
	helper=null

func _driver(p:Vector3,role:int,job:String)->void:
	if not parked.is_empty():return
	var person:Node3D=worker.person(V,Color("60473b") if role==6 else Color("4c5a5d"),PI,role,0,job)
	person.reparent(host,false)
	person.position=p
	person.scale=Vector3.ONE if job!="bench" else Vector3.ONE*.965

func _wheel(p:Vector3,r:float,width:float)->void:
	var key:=Vector2(r,width)
	if not wheel_cache.has(key):
		var file:="T1_Front" if width<.15 else ("T1_Rear" if width<.2 else "Coach_Wheel")
		if Workshop.has(file):wheel_cache[key]=Workshop.mesh(file)
		else:wheel_cache[key]=preload("res://machined.gd").new().wheel(r,width)
	var tyre:=MeshInstance3D.new()
	tyre.mesh=wheel_cache[key]
	tyre.material_override=Gear.finish()
	tyre.position=p
	tyre.visibility_range_end=99.
	host.add_child(tyre)
	wheels.append(tyre)
	axles.append(p)
	rolling.append(.0)
	worker._shadow(host,Vector3(p.x,.003,p.z),Vector2(width*3.26,r*3.62))

func _beam(p:Vector3,hue:Color,power:float,reach:float)->OmniLight3D:
	var lit:=OmniLight3D.new()
	lit.light_color=hue
	lit.position=p
	lit.omni_range=reach
	lit.light_energy=power
	lit.omni_attenuation=1.321
	lit.light_size=.058
	lit.distance_fade_enabled=true
	lit.distance_fade_begin=18.
	lit.distance_fade_length=9.
	host.add_child(lit)
	return lit

func _headlamp(p:Vector3)->void:
	if not cargo:
		box(p,Vector3(.176,.126,.052),IRON,2,.013)
		box(p-Z*.033,Vector3(.146,.093,.027),WARM if parked.is_empty() else STEEL,8 if parked.is_empty() else 2,.009)
		for j in 4:box(p+Vector3(.03*j-.045,0,-.047),Vector3(.005,.092,.009),BONE,2)
	if not parked.is_empty():return
	var glow:=SpotLight3D.new()
	glow.position=p-Z*.106
	glow.rotation.x=-.243
	glow.spot_angle=32.
	glow.spot_range=8.81
	glow.spot_angle_attenuation=.79
	glow.light_energy=3.1
	glow.light_color=Color("ffcd92")
	glow.distance_fade_enabled=true
	glow.distance_fade_begin=26.
	glow.distance_fade_length=9.
	host.add_child(glow)

func _rear(p:Vector3,s:float)->void:
	box(p,Vector3(.27,.134,.071),BLACK,1,.013)
	box(p+Z*.036-X*s*.038,Vector3(.153,.094,.031),RED if parked.is_empty() else OXIDE,7 if parked.is_empty() else 0,.014)
	box(p+Z*.037+X*s*.085,Vector3(.068,.094,.034),AMBER,9 if parked.is_empty() else 0,.011,V,s)
	for i in 5:box(p+Z*.051-X*s*(.093-.028*i),Vector3(.0017,.081,.0024),Color("912013"),7 if parked.is_empty() else 0)
	if not parked.is_empty():return
	var rear:=_beam(p+Z*.194,Color("f2280c"),.035,1.108)
	rear.light_volumetric_fog_energy=.016
	rear.light_specular=.074
	brakes.append(rear)

func _trike()->void:
	worker._shadow(host,Vector3(0,.003,.0),Vector2(2.64,4.38))
	worker._shadow(host,Vector3(0,.01,.21),Vector2(1.881,3.51))
	if Workshop.has("T1_Bed"):
		Workshop.place(host,"T1_Bed",V,86.)
	else:
		preload("res://freight.gd").new().build(host)
	for s:float in [-1.,1.]:
		_wheel(Vector3(s*.526,.294,.62),.292,.164)
		_rear(Vector3(s*.376,.447,1.219),s)
	helper.sign_text("燧  62·07" if parked.is_empty() else parked,Vector3(0,.474,1.275),0.,.062,CREAM)
	_wheel(Vector3(0,.294,-1.021),.292,.114)
	_headlamp(Vector3(0,.919,-1.11))
	_driver(Vector3(0,.226,-.483),6,"steer")

func _coach(job:int)->void:
	if not Workshop.has("Coach_Body") or not Workshop.has("Coach_Door"):
		_legacy_coach(job)
		return
	worker._shadow(host,Vector3(0,.011,0.),Vector2(4.59,9.038))
	worker._shadow(host,Vector3(0,.014,0.),Vector2(2.71,7.411))
	var shell:=Workshop.place(host,"Coach_Body",V,135.)
	door=Workshop.place(host,"Coach_Door",V,128.)
	for part:MeshInstance3D in [shell,door]:
		part.set_instance_shader_parameter("fleet",float(job))
	var bays:=[-2.594,-1.152,-.138,.787,1.693,2.578]
	for s:float in [-1.,1.]:
		for z:float in [-1.748,1.648]:
			_wheel(Vector3(s*.959,.437,z),.433,.284)
		for i in bays.size()-1:
			if s>0. and i==1:continue
			var mid:float=(bays[i]+bays[i+1])*.5
			window.box(Vector3(s*1.039,2.069,mid),Vector3(.012,1.043,bays[i+1]-bays[i]-.104))
		for d:float in [-1.,1.]:
			window.box(Vector3(s*.447,2.052,d*2.692),Vector3(.851,.997,.012))
		_headlamp(Vector3(.77*s,.919,-2.79))
		_rear(Vector3(.772*s,.924,2.796),s)
		box(Vector3(.92*s,1.25,-2.771),Vector3(.147,.071,.027),AMBER,9 if parked.is_empty() else 0,.009,V,s)
		var blade:=Forms.new()
		blade.pigment=BLACK
		blade.tag=Vector2(1.,0.)
		blade.line(V,Vector3(.044,.481,.0),.013,.008,7)
		blade.box(Vector3(.051,.527,.018),Vector3(.023,.5,.028),.005,Vector3(0.,0.,-.155))
		var arm:=blade.attach(host,Gear.finish(),Vector3(.451*s,1.559,-2.761),38.,false)
		wipers.append(arm)
		var yaw:=PI if s<0. else .0
		helper.sign_text(("南 门   03" if job==1 else "环 线   08") if parked.is_empty() else "停 运",Vector3(0,2.593,2.831*s),yaw,.162,WARM)
		helper.sign_text(("燧  A·0306" if job==1 else "燧  A·0872") if parked.is_empty() else parked,Vector3(0.,.636,2.869*s),yaw,.079,CREAM)
		helper.sign_text("燧原客运",Vector3(1.064*s,1.266,.485),PI*.5*s,.121,BLACK)
	_driver(Vector3(-.404,.868,-1.906),10,"drive")
	if job==1:
		_driver(Vector3(.702,.887,.18),3,"bench")
		_driver(Vector3(-.648,.868,1.028),8,"bench")
	if not parked.is_empty():return
	_beam(Vector3(0.,2.39,-1.211),Color("ffbb78"),2.15,2.748)
	_beam(Vector3(0.,2.396,1.101),Color("ffd498"),1.89,2.616)

func _legacy_coach(job:int)->void:
	worker._shadow(host,Vector3(0,.011,0.),Vector2(4.59,9.038))
	worker._shadow(host,Vector3(0,.014,0.),Vector2(2.71,7.411))
	box(U*.529,Vector3(1.77,.405,5.518),BLACK,1,.087)
	box(U*.817,Vector3(2.084,.616,5.45),paint,0,.073)
	box(U*1.267,Vector3(2.116,.53,5.491),BONE,0,.079)
	box(U*1.012,Vector3(2.135,.049,5.493),CREAM,0,.018)
	box(U*1.524,Vector3(2.147,.082,5.51),IRON,2,.021)
	box(U*2.797,Vector3(2.191,.213,5.586),BONE,0,.098)
	box(U*2.684,Vector3(2.225,.067,5.589),paint,0,.016)
	box(U*2.91,Vector3(2.087,.09,5.407),POWDER,5,.043)
	box(Vector3(0.,3.019,.729),Vector3(1.444,.221,1.71),STEEL,0,.038)
	box(Vector3(0.,3.149,.729),Vector3(1.453,.071,1.71),POWDER,5,.029)
	for j in 19:box(Vector3(.0,2.941,-.386-j*.114),Vector3(1.899,.039,.044),POWDER,5)
	for s:float in [-1.,1.]:
		for i in 2:
			var axle:=-1.748+i*3.396
			_wheel(Vector3(s*.959,.437,axle),.433,.284)
			var arch:=PackedVector3Array()
			for j in 18:
				var a:=PI*j/17.
				arch.append(Vector3(s*1.079,.441+.509*sin(a),axle+.51*cos(a)))
			_skin(IRON,1)
			frame.stem(arch,.041,.041,8)
			box(Vector3(s*.914,.31,axle+.5),Vector3(.317,.46,.033),BLACK,1)
		box(Vector3(.995*s,2.103,-2.679),Vector3(.124,1.259,.122),BONE,0,.022)
		box(Vector3(.995*s,2.103,2.679),Vector3(.124,1.259,.122),BONE,0,.022)
		for i in 7:
			var z:=-2.612+i*.881
			box(Vector3(1.026*s,2.117,z),Vector3(.099,1.122,.078),BONE,0,.009)
			if i<6:
				if s<0 or i!=1 or job==2:
					window.box(Vector3(1.028*s,2.115,z+.435),Vector3(.031,1.114,.871))
					box(Vector3(1.048*s,2.446,z+.43),Vector3(.031,.037,.838),BLACK,1)
					box(Vector3(1.05*s,2.183,z+.452),Vector3(.028,1.123,.018),IRON,2)
			if i in [0,2,3,4,5]:
				box(Vector3(.719*s,1.483,z+.216),Vector3(.486,.714,.121),Color("5c4033"),3,.027,Vector3(-.088,0.,0.))
				rod(Vector3(.538*s,1.863,z+.187),Vector3(.888*s,1.863,z+.187),.019,STEEL)
			if i%2==0:rod(Vector3(.919*s,1.509,z),Vector3(.919*s,2.677,z),.019,Color("b8a379"))
		for h:float in [.77,1.341,2.609]:
			box(Vector3(1.076*s,h,.0),Vector3(.016,.029,5.284),STEEL,2)
		for i in 24:
			cap(Vector3(1.071*s,1.057,-2.612+i*.224),X*s,.012,STEEL)
		for j in 7:
			box(Vector3(1.071*s,.713+.038*j,2.398),Vector3(.025,.016,.379),IRON,1)
		_headlamp(Vector3(.792*s,.954,-2.762))
		_rear(Vector3(.772*s,.829,2.766),s)
		rod(Vector3(1.02*s,2.484,-2.59),Vector3(1.212*s,2.382,-2.811),.025,IRON)
		box(Vector3(1.227*s,2.267,-2.819),Vector3(.149,.274,.074),IRON,2,.031,Vector3(0.,-.331*s,0.))
		box(Vector3(.899*s,1.227,-2.769),Vector3(.139,.072,.03),AMBER,9,.008,V,s)
		for dz:float in [-1.,1.]:
			var center:=Vector3(.491*s,2.086,dz*2.702)
			window.box(center,Vector3(.927,1.074,.027))
			box(center-X*s*.476,Vector3(.056,1.242,.079),IRON,2,.011)
			box(Vector3(.962*s,.64,2.754*dz),Vector3(.154,.134,.124),STEEL,2,.019)
		var scraper:=Forms.new()
		scraper.pigment=BLACK
		scraper.tag=Vector2(1.,0.)
		scraper.line(V,Vector3(.187,.429,.0),.014,.009,7)
		scraper.box(Vector3(.185,.431,-.016),Vector3(.526,.025,.03),.003,Vector3(0.,0.,-.116))
		var arm:=scraper.attach(host,Gear.finish(),Vector3(.461*s,1.534,-2.746),34.,false)
		wipers.append(arm)
	box(Vector3(0.,.646,-2.743),Vector3(2.08,.188,.166),IRON,2,.039)
	box(Vector3(0.,.646,2.747),Vector3(2.08,.188,.166),IRON,2,.039)
	box(Vector3(0.,1.026,-2.755),Vector3(1.15,.485,.034),BLACK,1,.021)
	for j in 8:box(Vector3(0.,.834+j*.055,-2.775),Vector3(1.112,.015,.033),STEEL,2)
	box(Vector3(0.,.689,-2.845),Vector3(.431,.158,.023),Color("284359"))
	helper.sign_text("燧  A·0306" if job==1 else "燧  A·0872",Vector3(0.,.696,-2.862),PI,.074,CREAM)
	for s:float in [-1.,1.]:
		box(Vector3(0,2.51,2.764*s),Vector3(1.431,.294,.045),BLACK,1,.022)
		helper.sign_text("南 门   03" if job==1 else "环 线   08",Vector3(0,2.521,2.791*s),PI if s<0. else .0,.156,WARM)
		box(Vector3(.578*s,2.665,.0),Vector3(.071,.047,4.742),WARM,8,.018)
	for j in 12:
		box(Vector3(0.,1.+j*.039,2.759),Vector3(1.187,.023,.034),IRON,2)
	_driver(Vector3(-.521,.735,-2.15),10,"drive")
	if job==1:
		var saved:=frame
		frame=Forms.new()
		box(Vector3(1.075,1.573,-1.291),Vector3(.054,2.15,.834),paint,0,.021)
		box(Vector3(1.109,1.937,-1.291),Vector3(.025,1.219,.683),Color("35434a"),2,.019)
		box(Vector3(1.128,1.93,-1.291),Vector3(.025,1.24,.034),IRON,2)
		door=frame.attach(host,Gear.finish(),V,114.)
		frame=saved
		_driver(Vector3(.702,.744,.18),3,"bench")
		_driver(Vector3(-.648,.745,1.028),8,"bench")
	_beam(Vector3(.0,2.39,-1.211),Color("ffbb78"),2.63,2.748)
	_beam(Vector3(.0,2.396,1.101),Color("ffd498"),2.191,2.616)

func pose(spin:float,yaw:float,stop:float,indicator:float,open:float,speed:float,time:float)->void:
	# The body pitches on its springs. Wheel centres stay on the road and
	# follow separate inside/outside radii through a bend.
	var delta:=angle_difference(last_spin,spin)
	last_spin=spin
	var base:=1.641 if cargo else 3.396
	var inverse:=host.transform.affine_inverse()
	for i in wheels.size():
		var p:=axles[i]
		var gain:=maxf(.61,1.+tan(yaw)*p.x/base)
		var heading:=atan(tan(yaw)/gain) if p.z<.0 else .0
		rolling[i]=fposmod(rolling[i]+delta*gain/maxf(.75,cos(heading)),TAU)
		wheels[i].transform=inverse*Transform3D(Basis(U,heading)*Basis(X,rolling[i]),p)
	body.set_instance_shader_parameter("brake",stop)
	body.set_instance_shader_parameter("indicator",indicator)
	for light in brakes:light.light_energy=.0091+stop*.032
	if door:
		door.position=Vector3(.094*smoothstep(.0,.24,open),.0,.927*smoothstep(.21,1.,open))
	for arm in wipers:
		var sweep:=fmod(time,6.21 if speed>.2 else 13.39)
		arm.rotation.z=-.503+.911*(.5-.5*cos(minf(1.,sweep/1.592)*TAU))
