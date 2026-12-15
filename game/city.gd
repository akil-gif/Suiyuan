extends Node3D
## 燧原城。坐标单位为米，原点位于热井轴线，南门在 +Z 方向。
## 相同种子只影响街区和细节，不改变地坪、车站、桥梁及出入口。
const Kit = preload("res://kit.gd")
const Roads = preload("res://winter_roads.gd")
const Workshop=preload("res://workshop.gd")
const HIGH := 30.0
const SPANS := [
	Vector3(-8.0, 0.0, 141.8), Vector3(-8.0, 11.6, 114),
	Vector3(-8.0, 13.0, 95), Vector3(-8.0, 13.5, 85),
	Vector3(-6.3, 14.0, 75), Vector3(-2.2, 15.9, 65),
	Vector3(0, 18.5, 55), Vector3(0, 19, 54),
	Vector3(0, HIGH, 32)
]

func _deck_face(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	if normal.y < 0.:
		normal = -normal
		mesh.set_normal(normal)
		mesh.add_vertex(c)
		mesh.add_vertex(b)
		mesh.add_vertex(a)
	else:
		mesh.set_normal(normal)
		mesh.add_vertex(a)
		mesh.add_vertex(b)
		mesh.add_vertex(c)

func _sheet(mesh: SurfaceTool, material: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh.commit()
	mi.material_override = material
	add_child(mi)
	mi.create_trimesh_collision()

func _upper_disc(surf: Material) -> void:
	# Leave a rectangular opening in the southern lip for a real inclined
	# entry hall. The crest of the south ramp is twenty-two metres inboard.
	var ring := SurfaceTool.new()
	ring.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1,1]:
		var apex := Vector3(4.0*s,HIGH,0.0)
		var prev := Vector3(4.0*s,HIGH,53.85)
		var start := asin(4.0 / 54.0)
		for j in 96:
			var p := _polar(s*lerpf(start,PI-start,(j+1)/96.0),54,HIGH)
			_deck_face(ring,apex,prev,p)
			prev = p
	_deck_face(ring,Vector3(4,HIGH,32),Vector3(-4,HIGH,32),Vector3(-4,HIGH,-53.85))
	_deck_face(ring,Vector3(4,HIGH,32),Vector3(-4,HIGH,-53.85),Vector3(4,HIGH,-53.85))
	_sheet(ring,surf)

func _proxy(p:Vector3,size:Vector3,angle:Vector3=Vector3.ZERO)->void:
	var solid:=BoxShape3D.new()
	solid.size=size
	kit._collide(p,angle,solid)

func _practical(pos:Vector3,color:Color,power:float,reach:float)->void:
	var lamp:=OmniLight3D.new()
	lamp.light_color=color
	lamp.light_energy=power
	lamp.light_volumetric_fog_energy=.784
	lamp.light_size=.292
	lamp.position=pos
	lamp.light_specular=.54
	lamp.omni_range=reach
	lamp.omni_attenuation=1.067
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=65.
	lamp.distance_fade_length=28.
	add_child(lamp)

func _south_bridge() -> void:
	var built:=Workshop.has("Viaduct")
	if built:
		Workshop.place(self,"Viaduct")
		Workshop.place(self,"Rampart")
		Workshop.place(self,"Winterhouse")
		for s:float in [-1.,1.]:
			_proxy(Vector3(8.13*s,12.41,55.32),Vector3(3.21,24.82,4.327))
			_practical(Vector3(4.44*s,21.04,57.56),Color("ff922f"),7.59,8.639)
			_practical(Vector3(7.84*s,30.77,52.4),Color("ffbc64"),4.21,8.7)
		_practical(Vector3(.0,22.64,55.99),Color("ffae52"),8.79,11.56)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SPANS.size()-1:
		var low: Vector3 = SPANS[i]
		var high: Vector3 = SPANS[i+1]
		var side := Vector3(4,0,0)
		_deck_face(mesh,low+side,low-side,high+side)
		_deck_face(mesh,high+side,low-side,high-side)
		var v := low-high
		var distance := v.length()
		var pitch := atan2(-v.y,Vector2(v.x,v.z).length())
		var yaw := atan2(v.x,v.z)
		var rot := Vector3(pitch,yaw,0)
		var center := (low+high)*.5
		var runs := maxi(1,roundi(distance/2.95))
		if built and i<=6:
			for s:float in [-1.,1.]:
				var foot:=center+side*s
				_proxy(foot-UP*.10,Vector3(.41,.97,distance+.42),rot)
				_proxy(foot+UP*1.15,Vector3(.13,.14,distance+.25),rot)
				if s>0. and i<6:_practical(foot+Vector3(.53,-.693,.0),Color("ffd098"),1.52,5.712)
			if i in [1,2,3,4,5]:_pier(low)
			if i==1:_pier(low.lerp(high,.51))
			for j in runs:
				var p:=low.lerp(high,(j+.5)/runs)
				kit.box(p+UP*.019,Vector3(.089,.019,1.357),FROST,rot)
			continue
		kit.box(center-UP*.89,Vector3(7.84,1.52,distance+.35),DARK,rot)
		for signx: float in [-1,1]:
			var edge := center+side*signx
			kit.box(edge-UP*.51,Vector3(.51,1.43,distance+.28),PEBBLE,rot)
			kit.box(edge-UP*1.17,Vector3(.62,.27,distance+.37),STEEL,rot)
			kit.box(edge+UP*.19,Vector3(.44,.33,distance+.26),FROST,rot)
			# Passable road surface, rigid side rails and a lighter pipe guard.
			kit.box(edge-UP*.10,Vector3(.41,.97,distance+.42),DARK,rot,true)
			kit.box(edge+UP*.79,Vector3(.105,.10,distance+.23),STEEL,rot)
			kit.box(edge+UP*1.15,Vector3(.13,.14,distance+.25),PEBBLE,rot,true)
			kit.box(edge+UP*1.25,Vector3(.17,.067,distance+.23),SNOW,rot)
			kit.box(edge-Vector3(signx*.52,1.31,0),Vector3(.34,.48,distance+.42),OXIDE,rot)
			for j in runs:
				var p := low.lerp(high,float(j)/runs)+side*signx
				kit.box(p+UP*.75,Vector3(.099,1.0,.11),STEEL)
				kit.box(p-UP*.54,Vector3(.57,1.45,.09),STEEL)
				if j%3==0:
					kit.box(p+Vector3(signx*.35,-.84,0),Vector3(.15,.43,1.36),DARK,rot)
					kit.box(p+Vector3(signx*.44,-.84,0),Vector3(.055,.16,1.15),WHITE,rot,false,1.13)
					kit.box(p+UP*1.34,Vector3(.12,.17,.12),CARROT,rot,false,2.1)
		for j in runs:
			var p := low.lerp(high,(j+.5)/runs)
			kit.box(p+UP*.022,Vector3(.11,.024,1.47),FROST,rot)
			kit.box(p-UP*1.64,Vector3(7.97,.24,.31),DARK,UP*yaw)
		if i >= 1 and i<=5:
			_pier(low)
		if i == 1:
			_pier(low.lerp(high,.51))
	_sheet(mesh,roads.deck)
	kit.box(Vector3(-8,.45,137.4),Vector3(7.91,2.52,10.01),STEEL,Vector3(.395,0,0),true)
	for s: float in [-1.0,1.0]:
		# The road rises through the actual throat of the gate. Flank walls
		# keep players on the inside ramp until they reach the upper street.
		kit.box(Vector3(s*4.48,24.25,43),Vector3(.96,11.50,22),DARK,Vector3.ZERO,true)
		kit.box(Vector3(s*4.42,30.52,39.10),Vector3(.61,1.04,13.8),STEEL,Vector3.ZERO,true)
		kit.box(Vector3(s*4.42,31.07,39.10),Vector3(.64,.10,13.86),FROST)
		kit.box(Vector3(s*5.87,14.96,54.14),Vector3(3.23,29.92,5.49),DARK,Vector3.ZERO,true)
		kit.box(Vector3(s*5.12,19.5,57.03),Vector3(.48,16.9,.46),STEEL)
		kit.box(Vector3(s*4.81,21.98,57.04),Vector3(.17,7.23,.14),CARROT,Vector3.ZERO,false,1.25)
		for j in 7:
			kit.box(Vector3(s*5.87,1.69+j*4.31,56.91),Vector3(3.32,.37,.45),LIP)
			kit.box(Vector3(s*6.28,1.88+j*4.31,57.12),Vector3(.24,.24,.16),LAMP,Vector3.ZERO,false,1.5)
		for j in 8:
			var z := 54.5-j*1.73
			kit.box(Vector3(s*3.86,23,z),Vector3(.23,8,.27),PEBBLE)
			kit.box(Vector3(s*3.69,23+j*.5,z),Vector3(.13,2.84,.12),LAMP,Vector3.ZERO,false,1.41)
	kit.box(Vector3(0,8.9,54.77),Vector3(8.76,17.8,2.16),DARK,Vector3.ZERO,true)
	kit.box(Vector3(0,27.54,51.25),Vector3(9.0,4.98,10.34),DARK,Vector3.ZERO,true)
	kit.box(Vector3(0,28.11,56.49),Vector3(8.87,3.54,.21),STEEL)
	kit.box(Vector3(0,26.6,56.69),Vector3(9.17,.23,.23),LIP)
	kit.box(Vector3(0,25.81,56.67),Vector3(8.61,.14,.12),CARROT,Vector3.ZERO,false,1.78)
	kit.sign_text("内  城   /   01",Vector3(0,27.89,56.73),0,.87,WHITE)
	for j in 4:
		kit.box(Vector3(0,25.05,55-j*2.7),Vector3(7.73,.19,.41),PEBBLE)
		kit.box(Vector3(0,24.92,55-j*2.7),Vector3(3.97,.08,.28),WHITE,Vector3.ZERO,false,2.0)
		kit.box(Vector3(0,24.84+j*.92,45-j*2.08),Vector3(5.52,.11,.08),LAMP,Vector3.ZERO,false,1.45)
	var golden := OmniLight3D.new()
	golden.position = Vector3(0,22.26,52.77)
	golden.omni_range = 10.77
	golden.light_color = Color("ff9c48")
	golden.light_energy = 5.32
	add_child(golden)

func _pier(road: Vector3) -> void:
	var h := road.y-1.6
	var p := Vector3(road.x,0,road.z)
	if Workshop.has("Viaduct"):
		_proxy(p+UP*h*.5,Vector3(1.698,h,2.273))
		_proxy(p+UP*.51,Vector3(2.251,1.02,2.941))
		return
	kit.box(p+UP*h*.5,Vector3(1.63,h,2.25),PEBBLE,Vector3.ZERO,true)
	kit.box(p+UP*.51,Vector3(2.21,1.02,2.91),STEEL,Vector3.ZERO,true)
	kit.box(p+UP*(h-.43),Vector3(8.41,.84,2.57),PEBBLE)
	kit.box(p+UP*(h-.04),Vector3(8.81,.26,2.76),STEEL)
	for s: float in [-1,1]:
		kit.box(p+Vector3(s*1.66,h-1.53,0),Vector3(1.11,4.1,2.57),PEBBLE,Vector3(0,0,-s*.88))
		kit.box(p+Vector3(s*.86,(h-1.4)*.5,0),Vector3(.17,h-1.4,1.12),STEEL)
		for j in 4:
			kit.box(p+UP*(h*(j+1)*.19),Vector3(1.72,.061,2.34),STEEL)

const STEEL := Color("495663")
const DARK := Color("283340")
const LIP := Color("1d2b37")
const PEBBLE := Color("7b8286")
const FROST := Color("b1bdc5")
const SNOW := Color("d0dae2")
const CARROT := Color("c07036")
const OXIDE := Color("8c4334")
const STRIPE := Color("e6ad58")
const LAMP := Color("ffac56")
const WHITE := Color("ffe6ae")
const ICE := Color("75cfff")
const YAW := PI / 2.0
const UP := Vector3.UP
const EXITS := [0.0, YAW, -YAW]

var kit: Kit
var rng := RandomNumberGenerator.new()
var glass: ShaderMaterial
var street_surface:ShaderMaterial
var roads:=Roads.new()
const Heritage:=preload("res://heritage.gd")
const Out:=preload("res://outworks.gd")
var wards:=Out.new()
var structures:=preload("res://structures.gd").new()
var latest:Dictionary={}
var crops:=preload("res://horticulture.gd").new()

func build() -> void:
	rng.seed = 827499
	kit = Kit.new(self)
	structures.name="Buildings"
	add_child(structures)
	_ground()
	preload("res://road_fittings.gd").new().build(self)
	_ramparts(false)
	_ramparts(true)
	_south_bridge()
	for angle: float in [YAW,-YAW]:
		_bridge(angle)
	_furnace()
	_glasshouses()
	_blocks()
	_west_station()
	_east_street()
	_industrial()
	_horizon()
	_upper_skyline()
	preload("res://skyline.gd").new().build(self,kit)
	wards.build(self,kit,structures,_house)
	kit.flush()
	kit = null

func _upper_skyline() -> void:
	# Apartment clusters frame the thermal stack. Preserve a cross-street to both domes.
	for s: float in [-1,1]:
		for i in 2:
			var mid := Vector3((15.7+i*10.15)*s,HIGH,18.8-i*4.9)
			var levels := 10 if (i==1)==(s==1) else 8
			_house(mid,.12*s,8.2,7.3,levels,true)
			structures.cover(kit,latest)
			var roof := mid+UP*(levels*3.0+.38)
			kit.cyl(roof+UP*2.4,.083,4.85,DARK)
			kit.cyl(roof+UP*4.85,.16,.19,OXIDE,Vector3.ZERO,false,4.)
			for j in 3:
				kit.box(roof+UP*(2.81+j*.57),Vector3(2.-j*.39,.06,.06),STEEL)
			kit.part={}
		for i in 5:
			var level := Vector3(s*8.29,3.55+i*4.47,55.15)
			kit.box(level,Vector3(1.64,.33,1.21),PEBBLE)
			kit.box(level+Vector3(0,.32,.48),Vector3(1.1,.14,.32),LAMP,Vector3.ZERO,false,.97)
			for j in 3:
				kit.box(level+Vector3(0,.17+j*.265,.62),Vector3(1.69,.056,.065),DARK)
		for j in 4:
			var q := Vector3(s*(7.4+j*.284),14.73,55.61)
			kit.cyl(q,.13,29.,STEEL if j%2==0 else OXIDE,Vector3.ZERO,false,.0,9)
			for n in 9:
				kit.cyl(q+UP*(n*3.3-13.),.145,.19,LIP)
		for z in [52,49,46,43]:
			var light := OmniLight3D.new()
			light.position = Vector3(2.42*s,23.46,z)
			light.omni_range = 7.5
			light.light_energy = 6.65
			light.light_color = Color("ff9435")
			light.light_volumetric_fog_energy = 1.0
			add_child(light)
	# Dark rows with lit attic windows beyond the first market block.
	for s: float in [-1,1]:
		for i in 2:
			var q := Vector3((17.0+i*14.)*s,0,67.15-2.78*i) # respect the 80 m ring and its verge
			_house(q,-.066*s,10.25,9.4,3+i,false)
			structures.cover(kit,latest)
			var vent := q+Vector3(3.1,10.+i*3.,3.8)
			kit.cyl(vent,.33,3.8,PEBBLE)
			kit.cyl(vent+UP*1.83,.46,.21,STEEL)
			kit.part={}

func _polar(angle: float, radius: float, y: float = 0.0) -> Vector3:
	return Vector3(sin(angle)*radius, y, cos(angle)*radius)

func reflections(cart:Node3D)->void:
	var pt:=cart.global_transform*Vector3(0.,.454,1.246)
	var v:=cart.global_basis.x*.376
	street_surface.set_shader_parameter("tail_left",pt-v)
	street_surface.set_shader_parameter("tail_right",pt+v)
	street_surface.set_shader_parameter("tail_power",.164+.836*cart.brake)

func _ground() -> void:
	roads.prepare(self)
	street_surface=roads.street
	_upper_disc(roads.terrace)
	var body:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var cylinder:=CylinderShape3D.new()
	cylinder.radius=380.
	cylinder.height=.35
	shape.shape=cylinder
	shape.position.y=-.175
	body.add_child(shape)
	add_child(body)
	# Seal the space behind the sloped buttresses.
	kit.cyl(Vector3(0,8.48,0), 54.0, 16.96, STEEL, Vector3.ZERO, false, 0.0, 64)

func _ramparts(inner: bool) -> void:
	var n := 52 if inner else 96
	var r := 54.0 if inner else 150.0
	var h := HIGH if inner else 13.0
	var width := 2.0 * r * tan(PI/n)
	for i in n:
		var theta := TAU * i / n
		var yaw := UP * theta
		var b := Basis(UP, theta)
		var p := _polar(theta, r)
		var entrance := i == 0 or (inner and (i * 4 == n or i * 4 == n * 3))
		if inner and (entrance or i==1 or i==n-1):
			continue
		if not inner and i%24==0:
			# Preserve the existing facade seed sequence when a span is replaced.
			for consumed in 7:rng.randf()
			Out.passage(kit,floori(i/24.),theta,width)
			continue
		var normal := 1.0 if inner else -1.0
		var c := STEEL.lerp(DARK, rng.randf_range(0.0,.6)) if inner else PEBBLE.lerp(STEEL, rng.randf_range(.04,.62))
		var face := p + b.z * normal * .6
		kit.box(p - b.z * normal * 1.22 + UP*(h*.5-.12), Vector3(width+.18,h-.04,2.52), c, yaw, not inner)
		# Tapered plating, orange service gallery and recessed ventilation slots.
		kit.box(face + UP*(h*.42), Vector3(width-.18,h*.84,1.28), c, yaw + Vector3(-normal*.051,0,0), true)
		kit.box(face + UP*(h-1.11),Vector3(width+.1,1.45,.62),LIP,yaw)
		kit.box(face + UP*(h-.32),Vector3(width+.24,.48,.85),STEEL,yaw)
		kit.box(p + UP*(h-.09),Vector3(width+.1,.18,2.1),FROST,yaw)
		for j in 6:
			var pane := face + b * Vector3((j-2.5)*width/7.1,h-1.10,normal*.32)
			var bright := rng.randf() > .27
			kit.box(pane,Vector3(width/8.5,.4,.06), LAMP if bright else STEEL, yaw, false, 1.5 if bright else 0.0)
		var rib := face + b.x*width*.5
		kit.box(rib+b.z*.53+UP*h*.48,Vector3(.68,h*.97,1.94),DARK,yaw + Vector3(-normal*.066,0,0))
		kit.box(rib + b.z*normal*1.1 + UP*1.2,Vector3(1.0,2.4,1.38),PEBBLE,yaw, true)
		kit.box(rib + b.z*normal*.95 + UP*2.52,Vector3(1.06,.22,1.65),CARROT,yaw)
		# The second wall's parapet deliberately breaks only at bridge landings.
		if inner:
			# Reinforced cladding with recessed service doors, weather streaks and edge cables.
			for j in 3:
				var rail_y := 5.2 + j*7.7
				kit.box(face+b.z*.93+UP*rail_y, Vector3(width+.1,.071,.18),LIP,yaw)
				for s in [-1,1]:
					kit.box(face+b.z*1.04+UP*(rail_y+.14)+b.x*2.7*s, Vector3(.3,.4,.18),PEBBLE,yaw)
			for s in [-1,1]:
				kit.box(face+b.z*1.22+UP*14.2+b.x*2.93*s,Vector3(.17,28.5,.17),PEBBLE,yaw+Vector3(-.052,0,0))
				for j in 5:
					kit.box(face+b.z*.69+UP*(26.3+.21*j)+b.x*1.4*s,Vector3(2.42,.106,.47),LIP,yaw)
			if i%2==0:
				kit.box(face+b.z*1.23+UP*12.,Vector3(1.81,2.4,.31),DARK,yaw)
				kit.box(face+b.z*1.43+UP*12.98,Vector3(.82,.105,.15),LAMP,yaw,false,1.3)
			kit.box(face+UP*28+b.z*.74,Vector3(width,.29,.41),LIP,yaw)
			for j in 6:
				var cpos := face+b*Vector3((j-2.5)*width/6.1,28.83,1.07)
				kit.box(cpos,Vector3(width/7.25,.40,.06),Color("ff8e33"),yaw,false,1.24 if j%5!=1 else .18)
				kit.box(cpos+b.z*.045,Vector3(.045,.45,.042),DARK,yaw)
				kit.box(cpos+b.z*.09-UP*.26,Vector3(width/6.1,.08,.35),STEEL,yaw)
			kit.box(face+UP*27.41+b.z*.81,Vector3(width,.11,.66),DARK,yaw)
			for j in 7:
				var p1:=face+UP*27.62+b.z*1.2+b.x*(j-3)*.92
				kit.box(p1,Vector3(.052,.75,.048),PEBBLE,yaw)
			var length := width + .12
			var shift := 0.0
			for turn: float in EXITS:
				var diff := wrapf(theta-turn,-PI,PI)
				if absf(diff) < TAU/n*1.1:
					length -= 2.17
					shift = signf(diff)*1.09
			var rail := p - b.z*.36 + b.x*shift
			kit.box(rail + UP*.5 + UP*h, Vector3(length,1.08,.72), DARK, yaw, true)
			kit.box(rail + UP*(h+1.07), Vector3(length,.08,.8), FROST, yaw)
			kit.box(rail + UP*(h+.78) - b.z*.38, Vector3(length,.08,.04), STRIPE, yaw)
		elif i % 4 == 0:
			kit.box(p+UP*(h+1.1),Vector3(5,2.28,4),STEEL,yaw)
			kit.box(p+UP*(h+1.4)-b.z*2.05,Vector3(4.3,.57,.13),WHITE,yaw,false,1.15)
			kit.box(p+UP*(h+2.36), Vector3(5.3,.26,4.3),SNOW,yaw)
			kit.box(p+UP*(h+3.86),Vector3(.12,3,.12),DARK,yaw)
			kit.box(p+UP*(h+5.36),Vector3(.18,.26,.18),OXIDE,yaw,false,3.8)
	if inner:
		for s: float in [-1,1]:
			kit.box(Vector3(s*8.46,14.99,53.35),Vector3(3.21,29.98,2.34),STEEL,Vector3.ZERO,true)
			kit.box(Vector3(s*8.76,30.55,53.23),Vector3(3.01,1.13,1.5),STEEL,Vector3.ZERO,true)
	for s: float in [-1.0,1.0]:
		if not inner:
			var column := Vector3(8.5*s,0,145.8)
			kit.box(column+UP*7.9, Vector3(4,15.8,5.8), DARK, Vector3.ZERO, true)
			kit.box(column+UP*12, Vector3(4.5,2,6.1), STEEL)
			kit.box(column+Vector3(0,12,-3.1), Vector3(3.9,.61,.12), LAMP,Vector3.ZERO,false,1.7)
			kit.box(column+Vector3(0,16,0),Vector3(4.4,.28,6.1),SNOW)
			for j in 12:
				kit.box(column+Vector3(0,.41+j*.44,-2.98),Vector3(2.6,.24,.14),CARROT)
	if not inner:
		kit.box(Vector3(0,8.1,146.45),Vector3(13.5,3.25,1.95),LIP,Vector3.ZERO,true)
		for i in 8:
			kit.box(Vector3(0,6.78+i*.34,145.38),Vector3(12.88,.28,.22),DARK)
		kit.box(Vector3(0,11.7,145.8),Vector3(13.45,3.8,5.7),STEEL)
		kit.box(Vector3(0,9.95,142.8),Vector3(12.62,.21,.23),LAMP,Vector3.ZERO,false,2.9)
		kit.sign_text("燧  原    /    南  门",Vector3(0,11.81,142.85),PI,1.08,WHITE)

func _bridge(theta: float) -> void:
	# Rotate the entire slab about its top face. The two endpoints are exactly
	# (0, 0, 116) and (0, 30, 54) in the southern ramp's frame.
	var pitch := atan2(HIGH,62.0)
	var rot := Vector3(pitch,theta,0)
	var b := Basis.from_euler(rot)
	var center := _polar(theta,85,15)
	var distance := Vector2(62.0,HIGH).length()
	kit.box(center - b.y*.43, Vector3(10,.86,distance), STEEL,rot,true)
	roads.deck_quad(self,center+b.y*.008,rot,Vector2(8.93,distance))
	kit.box(_polar(theta,53.35,29.57),Vector3(10,.86,1.30),STEEL,UP*theta,true)
	for j in 15:
		kit.box(center + b*Vector3(0,.013,-28.0+4*j), Vector3(.093,.016,2.2),FROST,rot)
	for s: float in [-1.0,1.0]:
		kit.box(center + b*Vector3(4.73*s,.52,0),Vector3(.54,1.12,distance+.46),DARK,rot,true)
		kit.box(center + b*Vector3(4.73*s,1.125,0),Vector3(.61,.106,distance+.48),SNOW,rot)
		kit.box(center + b*Vector3(4.44*s,.69,0),Vector3(.08,.14,distance+.18),STRIPE,rot)
		kit.box(center + b*Vector3(4.96*s,-.68,0),Vector3(.42,.93,distance),LIP,rot)
		kit.box(center + b*Vector3(4.4*s,-1,0),Vector3(.42,.73,distance),OXIDE,rot)
		for j in 17:
			var edge := center + b*Vector3(4.73*s,0,-30.0+j*3.75)
			kit.box(edge + UP*.58,Vector3(.68,1.22,.15),PEBBLE,UP*theta)
			kit.box(edge + UP*1.23,Vector3(.41,.19,.37),LAMP,UP*theta,false,2.4)
			if j % 4 == 0:
				kit.box(edge+UP*2.3,Vector3(.11,4.59,.11),DARK,UP*theta)
				kit.box(edge+UP*4.55-b.x*s*.48,Vector3(1.05,.14,.38),DARK,UP*theta)
				kit.box(edge+UP*4.46-b.x*s*.56,Vector3(.81,.08,.34),WHITE,UP*theta,false,2.3)
		var gate := _polar(theta,54.45) + b.x*6.37*s
		kit.box(gate + UP*17.37,Vector3(2.64,34.74,4.0), LIP,UP*theta,true)
		kit.box(gate + UP*32.32,Vector3(2.91,4.87,4.22),STEEL,UP*theta,true)
		kit.box(gate + UP*34.77,Vector3(3.0,.19,4.44),FROST,UP*theta)
		kit.box(gate + UP*31.88 + _polar(theta,2.12),Vector3(.39,3.14,.18),LAMP,UP*theta,false,2.6)
		kit.box(gate + UP*28 + _polar(theta,2.12),Vector3(2.21,.38,.16),OXIDE,UP*theta)
	var bar := _polar(theta,54.45,34.46)
	kit.box(bar,Vector3(11,1.44,3.88), DARK,UP*theta)
	kit.box(bar+UP*.77,Vector3(11.45,.14,4.05),SNOW,UP*theta)
	kit.box(bar-UP*.74,Vector3(9.86,.13,1.22), LAMP,UP*theta,false,2.32)
	kit.sign_text("内 城   /   01",bar+_polar(theta,2.03),theta,.75,WHITE)
	for r: float in [61.0, 73.0, 88.0, 100.0]:
		var height := (116.0-r)*HIGH/62.0 - .68
		kit.box(_polar(theta,r,height*.5),Vector3(2.36,height,2.77),PEBBLE,UP*theta,true)
		kit.box(_polar(theta,r,height-.38),Vector3(8.74,.77,2.93),STEEL,UP*theta)
		kit.box(_polar(theta,r,.44),Vector3(3.14,.88,3.45),STEEL,UP*theta,true)
	# Block the taper under the ramp before the headroom drops below 1.9 m.
	kit.box(_polar(theta,111.0,.48),Vector3(9.8,2.74,11.0),DARK,rot,true)

func _furnace() -> void:
	var axis := Vector3.ZERO
	var raise := UP*(HIGH-10)
	kit.cyl(raise+UP*11.83,11.50,3.66,DARK,axis,true,0,24)
	kit.cyl(raise+UP*13.73,11.93,.36,PEBBLE,axis,false,0,24)
	kit.cyl(raise+UP*14.14,10.36,.52,CARROT,axis,false,0,24)
	kit.cyl(raise+UP*16.5,9.81,4.14,LIP,axis,false,0,24,7.44)
	kit.cyl(raise+UP*19.0,8.05,1.18,STEEL,axis,false,0,24)
	kit.cyl(raise+UP*35.4,4.95,32.0,DARK,axis,false,0,18,2.4)
	kit.cyl(raise+UP*54.2,2.36,8.0,Color("62c3ff"),axis,false,1.36,24,1.22)
	for j in 28:
		var y := 20.25 + 1.14*j
		kit.cyl(raise+UP*y,5.12-.091*j,.28,LIP if j%4!=0 else LAMP,axis,false,0. if j%4!=0 else .81,28)
	for i in 7:
		var dx: float=(i-3)*.32
		kit.box(raise+Vector3(dx,37.8,3.8),Vector3(.16,32.+i*.33,.13),Color("5496e6"),Vector3(-.08,0,0),false,1.47+.21*cos(i))
	# Three buttresses taper towards the beam. Leave a gap towards the south
	# for a line of sight from the market to the illuminated heat exchanger.
	for i in 3:
		var theta := (i*2.0+1.0)*PI/3.0
		var b := Basis(UP,theta)
		var rot := Vector3(-.116,theta,0)
		var spine := raise + _polar(theta,7.26,36.73)
		kit.box(spine, Vector3(5.61,46.6,4.23),STEEL,rot)
		kit.box(spine+b.z*2.10, Vector3(4.31,46.7,.58),DARK,rot)
		kit.box(spine+b.z*2.49,Vector3(1.05,46.9,.26),LIP,rot)
		for s: float in [-1.0,1.0]:
			for inx in 5:
				var q := spine+b.x*s*(.27+inx*.41)+b.z*2.21
				kit.cyl(q,.105,45.5,PEBBLE if inx%2==0 else DARK,rot,false,0.,7)
			for inx in 10:
				var q := spine+Basis.from_euler(rot).y*(inx*4.37-19.42)+b.x*s*2.86
				kit.box(q,Vector3(.22,2.34,.45),DARK,rot)
				kit.box(q+b.x*s*.14,Vector3(.19,.16,.46),LAMP,rot,false,1.66)
			kit.box(spine+b.z*2.26+b.x*s*2.10,Vector3(.34,46.7,.39),PEBBLE,rot)
			kit.box(spine+b.z*1.72+b.x*s*2.70,Vector3(.39,46.7,.39),FROST,rot)
			for k in 6:
				kit.box(spine + b.x*s*2.88 + Basis.from_euler(rot).y*(3.52*k-14.9), Vector3(.16,2.46,1.04),ICE,rot,false,1.72)
		for j in 12:
			var beam := spine+Basis.from_euler(rot).y*(j*3.71-20.80)
			kit.box(beam,Vector3(5.94,.37,4.91),LIP,rot)
			kit.box(beam+b.z*2.53,Vector3(4.23,.14,.12),LAMP,rot,false,1.4)
		kit.box(spine + Basis.from_euler(rot).y*23.49,Vector3(1.04,.26,1.21),OXIDE,rot,false,4.3)
	for j in 24:
		var theta := TAU*j/24.0
		var post := raise + _polar(theta,11.52,11.83)
		kit.box(post,Vector3(.38,3.66,.35),PEBBLE,UP*theta)
		kit.box(post+_polar(theta+PI/2.0,1.45,1.0),Vector3(1.55,.37,.11),LAMP,UP*(theta+.13),false,1.8)
	for s: float in [-1.0,1.0]:
		for z in [-2.0,2.0]:
			var q := raise + Vector3(12.0*s,12.81,z)
			kit.cyl(q,1.36,8.0,PEBBLE,Vector3(0,0,YAW),false,0,16)
			for i in 5:
				kit.cyl(q+Vector3(i*s*.78,0,0),1.42,.19,OXIDE if i==3 else STEEL,Vector3(0,0,YAW),false,0,16)
			kit.box(raise + Vector3(s*15.3,11.28,z),Vector3(2.84,2.92,3.02),DARK,Vector3.ZERO,true)
	kit.box(raise+Vector3(0,11.39,11.78),Vector3(6.7,1.56,.23),LIP)
	kit.box(raise+Vector3(0,11.39,11.92),Vector3(6.38,1.36,.08),OXIDE)
	kit.sign_text("热井   /   01",raise + Vector3(0,11.39,12.0),0,.74,WHITE)
	var shaft := MeshInstance3D.new()
	var jet := CylinderMesh.new()
	jet.top_radius = 7.9
	jet.bottom_radius = 1.21
	jet.height = 43.0
	jet.cap_top = false
	jet.cap_bottom = false
	jet.radial_segments = 24
	shaft.mesh = jet
	shaft.position.y = 79.00 + raise.y
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var haze := ShaderMaterial.new()
	haze.shader = preload("res://city_vapour.gdshader")
	shaft.material_override = haze
	add_child(shaft)

func _glass(pos: Vector3, size: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = pos
	item.rotation = rot
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.material_override = glass
	add_child(item)

func _glasshouses() -> void:
	crops.init(kit)
	glass=crops.canopy
	# Preserve the surrounding districts of older saves when the nursery changes.
	for old_plot in 8*18*2*3*2:rng.randf()
	for wing: float in [-1.0,1.0]:
		# A barrel vault with an open, centred pedestrian entrance on each side.
		var hub := Vector3(17.0*wing,HIGH,42.1)
		crops.room(hub)
		for s: float in [-1.0,1.0]:
			kit.box(hub + Vector3(s*9.39,1.32,0), Vector3(.21,2.64,8.20),DARK,Vector3.ZERO,true)
			for j in 7:
				var z := (j-3)*1.13
				var high := sqrt(4.1*4.1-z*z)
				kit.box(hub+Vector3(s*9.39,2.57+high*.5,z),Vector3(.21,high,1.12),STEEL)
				kit.box(hub+Vector3(s*9.39,.87,z),Vector3(.30,1.49,.22),PEBBLE)
			for side: float in [-1.0,1.0]:
				var foot := hub + Vector3(s*5.48,0,side*4.10)
				kit.box(foot + UP*.41,Vector3(7.86,.82,.16),STEEL,Vector3.ZERO,true)
				_glass(foot + UP*1.67,Vector3(7.84,1.7,.04))
				kit.box(foot + UP*2.48,Vector3(7.89,.12,.17),STEEL)
				kit.box(foot + UP*.84,Vector3(7.89,.08,.23),FROST)
				for k in 5:
					var f := hub+Vector3(s*(1.55+k*1.96),1.28,side*4.10)
					kit.box(f,Vector3(.135,2.56,.155),DARK)
				# Raised beds. The central corridor aligns with both doors.
				crops.bed(hub+Vector3(s*5.55,0.,side*2.36),side,-int(s))
		crops.finish()
		for k in 12:
			var angle := (k+.5)*PI/12
			var arch := hub + Vector3(0,2.54+4.10*sin(angle),4.10*cos(angle))
			var rot := Vector3(-angle,0,0)
			_glass(arch,Vector3(18.86,1.08,.044),rot)
			kit.box(arch+Basis.from_euler(rot).y*.54,Vector3(18.88,.07,.07),DARK,rot)
			for j in 11:
				kit.box(arch+Vector3(j*1.886-9.43,0,0),Vector3(.13,1.12,.16),STEEL,rot)
		kit.box(hub+Vector3(0,2.92,-4.18),Vector3(4.61,.91,.16),DARK)
		kit.sign_text("温室  03" if wing>0 else "温室  02",hub+Vector3(0,2.9,-4.31),PI,.53,WHITE)
	crops.release_helper()

func _blocks() -> void:
	# Leave cross-streets, the two continuous circular roads, and the rail yard
	# free of procedural parcels. Landmarks never depend on the building seed.
	for radius: float in [67.0,94.0,109.0,137.0]:
		var pieces := floori(TAU * radius / 16.8)
		for j in pieces:
			var theta := TAU * j / pieces
			var foot := _polar(theta,radius)
			if absf(foot.x)<41.0 and foot.z>58.0:
				continue
			if absf(foot.z)<26.0 or absf(foot.x)<13.4:
				continue
			if foot.x < -74.0 and absf(foot.z)<62.0:
				continue
			if foot.x > 74.0 and absf(foot.z)<43.0:
				continue
			if foot.z < -85.0 and absf(foot.x) < 52.0:
				continue
			var width := rng.randf_range(9.3,12.95)
			var depth := rng.randf_range(8.7,10.8)
			var count := rng.randi_range(1,4) if radius < 126.0 else rng.randi_range(2,5)
			if foot.z > 0.0:
				count = mini(count,3)
			_house(foot,theta if radius==67.0 or radius==109.0 else theta+PI,width,depth,count,false)
	for j in 17:
		var theta := (j+.5)*TAU/17.0
		var foot := _polar(theta,39.6,HIGH)
		if foot.z>27 or absf(foot.z)<10.5:
			continue
		var floors := rng.randi_range(5,9) if foot.z < 0 else rng.randi_range(3,5)
		_house(foot,theta+PI,10.7,9.0,floors,true)
	for j in 20:
		var theta := (j+.5)*TAU/20.0
		var foot := _polar(theta,47.5,HIGH)
		if foot.z > 29.0 or absf(foot.z)<9.0:
			continue
		_lamppost(foot,theta)
	for r: float in [75.4,120.4]:
		for i in 36:
			var theta := TAU * i / 36
			var foot := _polar(theta,r)
			if (foot.z>0 and absf(foot.x)<35.0) or absf(foot.z)<25.0 or (absf(foot.z)<61 and foot.x<0):
				continue
			_lamppost(foot,theta)

func _lamppost(p: Vector3, theta: float) -> void:
	var rot := UP * theta
	kit.box(p+UP*2.52,Vector3(.124,5.04,.124),DARK,rot)
	kit.box(p+UP*.59,Vector3(.26,1.18,.26),STEEL,rot)
	kit.box(p+UP*1.04,Vector3(.29,.2,.29),CARROT,rot)
	kit.box(p+_polar(theta,.55,4.95),Vector3(.17,.18,1.25),STEEL,rot)
	kit.box(p+_polar(theta,1.03,4.85),Vector3(.42,.17,.89),DARK,rot)
	kit.box(p+_polar(theta,1.03,4.73),Vector3(.36,.09,.81),WHITE,rot,false,2.1)

func _house(foot: Vector3, yaw: float, w: float, d: float, floors: int, central: bool) -> Dictionary:
	var b := Basis(UP,yaw)
	var rot := UP*yaw
	var h := floors*3.0+.37
	var concrete := PEBBLE.lerp(STEEL,rng.randf_range(.03,.94))
	var trim := OXIDE if rng.randf()>.55 else DARK
	if central:
		concrete = FROST.lerp(PEBBLE,rng.randf_range(.22,.97))
		trim = STEEL
	var block_style:=absi(roundi(foot.z*5.31+foot.x*2.15))%6
	var finish:=Kit.Finish.BRICK if block_style<2 else (Kit.Finish.PLASTER if block_style<5 else Kit.Finish.TIN)
	var house:=structures.begin(kit,foot,yaw,w,d,h)
	var north:bool=house.id==Heritage.NORTH
	var setback:=central and foot.z<=-10.5 and absf(Vector2(foot.x,foot.z).length()-39.6)<.04
	var inhabited:=central or ((absf(foot.x)>32. or foot.z< -65.) and foot.length()<147. and floors>=2)
	var porch:=inhabited and block_style in [0,3,5]
	latest=house
	var upper:=foot+UP*(2.974+h)*.5
	var extent:=Vector3(w,h-2.974,d)
	if north:
		# Stop the precast core at the room backs, keep the old volume solid.
		Heritage.solid(kit,upper+b.z*(d*.5-.8),yaw,Vector3(w,h-2.974,1.6))
		upper-=b.z*.8
		extent.z-=1.6
	if central and block_style!=2:
		kit.box(upper,extent,concrete,rot,true)
	else:
		kit.clad(upper,extent,concrete,finish,rot,true)
	kit.box(foot + UP*h, Vector3(w+.43,.33,d+.43),trim,rot)
	kit.box(foot + UP*(h+.17), Vector3(w+.49,.18,d+.49),SNOW,rot)
	var manifold:=rng.randf()>.5
	if not setback:
		var hood := foot + b*Vector3(.21*w,h+.63,-1.05)
		kit.box(hood,Vector3(3.12,.98,2.68),STEEL,rot)
		kit.box(hood+UP*.48,Vector3(3.23,.16,2.72),FROST,rot)
		for j in 3:
			kit.box(hood+b*Vector3(0,j*.22-.24,1.36),Vector3(2.42,.11,.08),LIP,rot)
		var tube := foot + b*Vector3(-.25*w,h+1,.18*d)
		kit.box(tube,Vector3(.42,2.08,.42),LIP,rot)
		kit.box(tube+UP*.99,Vector3(.86,.14,.86),STEEL,rot)
		if manifold:
			for j in 3:
				kit.box(tube+b*Vector3(.49*j+.53,.43,.0),Vector3(.23,1.64,.23),PEBBLE,rot)
	if central:
		for s: float in [-1,1]:
			for edge: float in [-1,1]:
				if north and edge>0.:continue
				kit.box(foot+b.x*(s*w*.49)+b.z*edge*(d*.5-.2)+UP*h*.5,Vector3(.54,h+.39,.81),DARK,rot)
	for side in 4:
		var angle := yaw + side*YAW
		var frame := Basis(UP,angle)
		var length := w if side%2==0 else d
		var offset := d*.5 if side%2==0 else w*.5
		var wall := foot + frame.z * (offset+.017)
		var windows := floori(length/2.42)
		var inc := (length-.82)/windows
		var face := UP*angle
		var style := side==0 or side==2
		for i in floors:
			var level := wall + UP*(1.85+3*i)
			if i != 0 and style and not (side==0 and north):
				kit.box(level-UP*1.45, Vector3(length+.12,.14,.18),trim,face)
			for j in windows:
				if i==0:
					var origin:=wall+frame.x*(j-.5*(windows-1))*inc
					structures.bay(kit,house,side,j,windows,inc,origin,angle,finish,concrete)
				if side==0 and i==0 and j==0:
					continue
				var pane := level + frame.x*(j-.5*(windows-1))*inc
				var lit := rng.randf() < (.63 if central else .41)
				var tint := LAMP.lerp(WHITE,rng.randf()) if lit else LIP
				var energy := rng.randf_range(.78,1.64) if lit else .045
				# Draw lighting variation before branching so unrelated districts
				# retain their layout and building IDs when a facade changes.
				if i==0 or (side==0 and north):continue
				if side==0 and inhabited and i>0 and Heritage.projecting_bay(house,i,windows)==j:continue
				kit.box(pane,Vector3(inc*.62,1.18,.07),tint,face,false,energy)
				if i<2 and not central:
					for edge:float in [-1.,1.]:
						kit.box(pane+frame.x*edge*inc*.313+frame.z*.035,Vector3(.063,1.216,.097),trim,face)
					kit.box(pane+UP*.61+frame.z*.048,Vector3(inc*.67,.064,.203),STEEL,face)
					if not style:kit.box(pane-UP*.625,Vector3(inc*.655,.083,.23),PEBBLE,face)
				if style and (i < 2 or central):
					kit.box(pane+frame.z*.05,Vector3(.078,1.24,.08),STEEL,face)
					kit.box(pane-UP*.63,Vector3(inc*.67,.12,.27),FROST,face)
			structures.cover(kit,house)
			if i > 0 and side==0 and i%2==0 and not north:
				kit.box(level-UP*1.26+frame.z*.37,Vector3(length-.75,.13,.86),DARK,face)
				kit.box(level-UP*.92+frame.z*.76,Vector3(length-.75,.66,.08),STEEL,face)
		if side==0 and north:
			var flat_door:=wall-frame.x*((windows-1)*inc*.5)
			Heritage.mount(kit,structures.sections[house.door],"NorthDoor",flat_door,angle,84.)
			kit.box(flat_door+frame.z*.211+UP*.031,Vector3(1.841,.062,.421),PEBBLE,face)
			continue
		if side==0:
			var door := wall-frame.x*((windows-1)*inc*.5)
			if not porch:
				kit.box(door+UP*2.65+frame.z*.45,Vector3(2.51,.19,1.31),trim,face)
				kit.box(door+UP*2.76+frame.z*.45,Vector3(2.56,.09,1.33),SNOW,face)
				kit.box(door+UP*2.50+frame.z*.45,Vector3(1.32,.11,.16),WHITE,face,false,1.72)
		if side==0:
			var sill:=wall-frame.x*((windows-1)*inc*.5)
			kit.box(sill+frame.z*.187+UP*.034,Vector3(1.85,.068,.438),PEBBLE,face)
			kit.box(sill+frame.z*.058+frame.x*1.094+UP*1.47,Vector3(.24,.364,.133),DARK,face)
			kit.box(sill+frame.z*.134+frame.x*1.094+UP*1.542,Vector3(.127,.055,.029),ICE,face,false,.72)
			if not porch:
				for edge:float in [-1.,1.]:
					kit.box(sill+frame.x*edge*1.077+frame.z*.459+UP*2.291,Vector3(.052,.079,.938),STEEL,Vector3(-.748,angle,0))
		if style:
			kit.box(wall + UP*h*.5+frame.x*(length*.5-.35),Vector3(.14,h,.2),trim,face)
			for j in 3:
				kit.box(wall+frame.x*(length*.5-.35)+UP*(.56+j*1.34),Vector3(.24,.09,.28),PEBBLE,face)
	if inhabited:
		Heritage.flats(kit,house,block_style,w,d,floors)
	structures.room(kit,house,block_style)
	return house

func _west_station() -> void:
	# Leave the street at z=14 clear, linking both ring roads to the station.
	for i in 3:
		var x := -99.5 - i*5.2
		for side: float in [-1.0,1.0]:
			kit.box(Vector3(x+side*.81,.037,-7.0),Vector3(.082,.074,105),STEEL)
		for j in 121:
			kit.box(Vector3(x,.018,j*.86-58.4),Vector3(2.48,.038,.24),Color("574137"))
		for j in 4:
			var z := j*10.4-42.0-i*1.15
			_wagon(Vector3(x,0,z),i+j)
		for k in 2:
			_wagon(Vector3(x,0,26+k*10.4),i+k+1)
		kit.box(Vector3(x,1.17,44),Vector3(2.6,.67,.67),OXIDE,Vector3.ZERO,true)
	Heritage.build(kit,structures,Vector3(-86.27,0.,-21.77),0.,"CarHome")
	var station := Vector3(-89.5,0,7.63)
	_house(station,0,10.36,4.48,2,false)
	structures.cover(kit,latest)
	kit.box(station+Vector3(0,4.52,2.39),Vector3(9.7,1.68,.23),Color("23494c"))
	kit.sign_text("西  货  站",station+Vector3(0,4.56,2.57),0,.99,WHITE)
	kit.box(station+Vector3(-6.0,3.54,0), Vector3(3.0,.22,4.42),DARK)
	kit.box(station+Vector3(-6.0,3.70,0), Vector3(3.0,.17,4.42),SNOW)
	for j in 2:
		kit.box(station+Vector3(-7.12,1.77,j*4-2.0),Vector3(.16,3.54,.16),STEEL)
		kit.box(station+Vector3(-6.34,3.37,j*4-2.0),Vector3(1.46,.11,.14),WHITE,Vector3.ZERO,false,2.25)
	kit.part={}
	for k in 2:
		var center := Vector3(-104.75,0,32-k*56)
		for s: float in [-1.0,1.0]:
			var p := center + Vector3(s*10.99,0,0)
			kit.box(p+UP*6.66,Vector3(1.13,13.32,1.76),OXIDE,Vector3.ZERO,true)
			kit.box(p+UP*.84,Vector3(1.91,1.68,4.9),DARK,Vector3.ZERO,true)
			kit.box(p+UP*8.01,Vector3(.54,6.11,5.98),OXIDE)
			for signx: float in [-1.0,1.0]:
				kit.box(p+UP*5.54+Vector3(0,0,signx*1.94),Vector3(.62,11.0,.72),CARROT,Vector3(signx*.32,0,0))
		kit.box(center+UP*12.61,Vector3(28.55,1.93,2.62),OXIDE)
		kit.box(center+UP*13.62,Vector3(28.61,.14,2.68),SNOW)
		kit.box(center+Vector3(7.5,10.66,0),Vector3(2.68,2.12,2.48),CARROT)
		kit.box(center+Vector3(7.5,10.89,0),Vector3(2.84,.93,2.54),WHITE,Vector3.ZERO,false,1.2)
		for j in 2:
			kit.box(center + Vector3(1.8*j,9.56,0),Vector3(.055,4.41,.055),LIP)
		kit.box(center+Vector3(.9,7.27,0),Vector3(3.07,.42,.71),STRIPE)
	for j in range(3,5):
		for i in 2:
			var p := Vector3(-87.25,-.0,-11.2-j*6.46)+Vector3(i*3.1,0,0)
			_container(p, i+j)
	for i in 3:
		var p := Vector3(-87.9,0,23.9+i*8.3)
		kit.cyl(p+UP*3.71,3.16,7.42,PEBBLE,Vector3.ZERO,true,0.0,16)
		kit.cyl(p+UP*8.15,3.21,1.52,FROST,Vector3.ZERO,false,0.0,16,1.0)
		for j in 3:
			kit.cyl(p+UP*(1.9+j*2.17),3.22,.25,OXIDE,Vector3.ZERO,false,0.0,16)

func _wagon(base: Vector3, slot: int) -> void:
	kit.box(base+UP*.75,Vector3(2.72,.47,10.2),LIP,Vector3.ZERO,true)
	for j in 2:
		for s: float in [-1.0,1.0]:
			kit.cyl(base+Vector3(0,.41,(3.25+j*.89)*s),.42,2.39,DARK,Vector3(0,0,YAW),false,0,10)
	_container(base+UP*.98,slot,9.43)

func _container(base: Vector3, slot: int, length: float = 5.94) -> void:
	var palette := [Color("814335"), Color("344e55"), Color("866236"), Color("494b52")]
	var color: Color = palette[slot%4]
	kit.box(base+UP*1.25,Vector3(2.53,2.5,length),color,Vector3.ZERO,true)
	kit.box(base+UP*2.52,Vector3(2.58,.13,length+.02),FROST)
	for k in 12:
		kit.box(base+Vector3(0,1.21,(k-5.50)*length/12.0),Vector3(2.63,2.36,.1),color.darkened(.17))
	for s: float in [-1.0,1.0]:
		kit.box(base+Vector3(.69*s,1.22,0),Vector3(.08,2.36,length+.17),STEEL)

func _east_street() -> void:
	var names := ["五金行","缝补","东街澡堂","药房","工人食堂","旧书店"]
	for j in 3:
		var x := 91.0 + j*14.12
		if j==2:
			x = 137.0
		for k in 2:
			var theta := PI if k == 0 else 0.0
			var foot := Vector3(x,0,25.9 if k==0 else -13.1)
			var b := Basis(UP,theta)
			if j==2 and k==0:
				Heritage.build(kit,structures,foot,theta,"Bath")
				continue
			_house(foot,theta,11.36,9.23,2+j,false)
			structures.cover(kit,latest)
			var center := foot + b.z*4.74
			var col := OXIDE if (j+k)%2==0 else Color("235253")
			kit.box(center+UP*3.17,Vector3(10.21,1.1,.24),col,UP*theta)
			kit.box(center+UP*3.83,Vector3(10.31,.25,.73),FROST,UP*theta)
			kit.sign_text(names[k*3+j],center+UP*3.17+b.z*.15,theta,.76,WHITE)
			kit.box(center + UP*2.51+b.z*.66,Vector3(10.03,.15,1.38),col,Vector3(.12,theta,0))
			for n in 8:
				kit.box(center +UP*2.34+b.z*1.29+b.x*(n*1.26-4.41), Vector3(1.25,.25,.07),col if n%2==0 else FROST,UP*theta)
			kit.part={}
			_lamppost(center + b.x*4.54+b.z*2.09,theta)
	for j in 3:
		_house(Vector3(89.54+j*12.16,0,-31),0,9.58,10.2,3,false)
	kit.box(Vector3(112,6.76,6.4),Vector3(.87,.86,39),DARK)
	for i in 3:
		kit.box(Vector3(112.0,7.3+i*.72,6.4),Vector3(.49,.48,39),OXIDE if i==0 else PEBBLE)
	for j in 3:
		var foot := Vector3(112,0,-6.7+j*12.7)
		kit.box(foot+UP*3.26,Vector3(.47,6.53,.67),STEEL,Vector3.ZERO,true)
		kit.box(foot+UP*4.11,Vector3(1.92,.17,.67),STEEL)
		kit.box(foot+UP*4.0,Vector3(1.87,.08,.56),WHITE,Vector3.ZERO,false,2.1)

func _industrial() -> void:
	for j in range(-5,6):
		var yaw:=TAU*j/52.
		var loc:=-Basis(UP,yaw).z*53.64+UP*31.104
		# Low pipe bridges overlook the flats. The taller ventilators
		# stay on the outer wings, with maintenance access between them.
		var plant:=3 if j in [-2,-1,0,1] else posmod(j*2+1,3)
		Workshop.place(self,"Block_Ledge"+str(plant),loc,151.).rotation.y=yaw
	for s: float in [-1.0,1.0]:
		for i in 3:
			var p := Vector3(s*(8.23+i*12.03),0,-98.0)
			kit.cyl(p+UP*7.0,4.81,14,STEEL,Vector3.ZERO,true,0.0,16)
			for j in 5:
				kit.cyl(p+UP*(1.63+2.88*j),4.97,.41,OXIDE if j==3 else DARK,Vector3.ZERO,false,0.0,16)
			kit.cyl(p+UP*14.67,4.99,1.35,FROST,Vector3.ZERO,false,0,16,1.47)
			var type_:int=posmod(i+(1 if s<0. else 0),3)
			Workshop.place(self,"Block_Return"+str(type_),p,233.)
			p.z = -111.6
			_container(p, i)
		_house(Vector3(s*18.6,0,-136.9),0,23.68,9.83,3,false)
		_house(Vector3(s*40,0,-131.6),0,15.2,8.35,3,false)

func _horizon() -> void:
	preload("res://highlands.gd").raise_peaks(self)
	for j in 32:
		var theta := TAU*j/32.0
		var base := _polar(theta,rng.randf_range(241.0,304.0))
		var rot := Vector3(rng.randf_range(-.29,.29),theta,0.0)
		var b := Basis.from_euler(rot)
		var levels := rng.randi_range(5,15)
		for s: float in [-1,1]:
			var p := base+b.x*4.15*s
			kit.box(p+b.y*(levels*1.6-2),Vector3(1.64,levels*3.2+4,7.67),STEEL,rot)
		for k in levels:
			var p := base+b.y*3.2*k
			if k == levels-1 and j%2==0:
				break
			kit.box(p,Vector3(10.8,.61,8.48),PEBBLE,rot)
			kit.box(p+UP*.34,Vector3(10.94,.18,8.6),SNOW,rot)
			if k%3==0:
				kit.box(p+UP*1.44,Vector3(2.42,3.8,7.8),DARK,rot)
