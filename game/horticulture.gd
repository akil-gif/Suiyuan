extends RefCounted
const Kit:=preload("res://kit.gd")
const Growth:=preload("res://botany.gd")
const People:=preload("res://life.gd")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const H:=Vector3(0,0,PI*.5)
const PIPE:=Color("526064")
const CHARCOAL:=Color("212a2b")
const ZINC:=Color("888c80")
const CLAY:=Color("85412e")

var canopy:=ShaderMaterial.new()
var leaves:=ShaderMaterial.new()
var kit:Kit
var rng:=RandomNumberGenerator.new()
var lamps:Array[OmniLight3D]=[]
var species:Array=[]
var inventory:Dictionary={}

func init(helper:Kit)->void:
	kit=helper
	canopy.shader=preload("res://greenhouse.gdshader")
	canopy.set_shader_parameter("ice",Kit.texture("snow_03","Diffuse"))
	leaves.shader=preload("res://vine.gdshader")
	for shader:ShaderMaterial in [leaves,canopy]:
		shader.set_shader_parameter("noise_map",Kit._material.get_shader_parameter("grain"))
	rng.seed=37981
	var plants:=Growth.new()
	for i in 7:
		species.append([plants.model(i,i>3,false),plants.model(i,i>3,true)])

func update(state:int,heat:float)->void:
	leaves.set_shader_parameter("frost",1. if state in [People.Crop.LOST,People.Crop.CELLAR] else .0)
	leaves.set_shader_parameter("ripe",1. if state==People.Crop.RIPE else .035)
	leaves.set_shader_parameter("power",heat)
	canopy.set_shader_parameter("power",heat)
	for lamp in lamps:
		lamp.light_energy=.33+heat*2.84

func _plant(p:Vector3,yaw:float,scale:Vector3,id:int)->void:
	if not inventory.has(id):inventory[id]=[]
	var transform:=Transform3D(Basis(U,yaw).scaled_local(scale),p)
	inventory[id].append([transform,Color(rng.randf(),rng.randf()*.78,0.,1.)])

func _grow()->void:
	for id:int in inventory:
		for detail in 2:
			var group:=MultiMesh.new()
			group.transform_format=MultiMesh.TRANSFORM_3D
			group.mesh=species[id][detail]
			group.use_custom_data=true
			group.instance_count=inventory[id].size()
			for i in group.instance_count:
				group.set_instance_transform(i,inventory[id][i][0])
				group.set_instance_custom_data(i,inventory[id][i][1])
			var node:=MultiMeshInstance3D.new()
			node.multimesh=group
			node.material_override=leaves
			node.visibility_range_begin=0. if detail==0 else 16.
			node.visibility_range_end=16. if detail==0 else 50.
			if detail>0:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kit.host.add_child(node)
	inventory.clear()

func room(hub:Vector3)->void:
	kit.clad(hub-U*.034,Vector3(18.76,.094,8.16),Color("9b9281"),Kit.Finish.TILE)
	for s:float in [-1.,1.]:
		kit.clad(hub+Z*s*1.457-U*.006,Vector3(18.75,.05,.24),Color("786553"),Kit.Finish.GRATE)
		kit.clad(hub+Z*s*3.88-U*.009,Vector3(18.75,.05,.29),Color("6c5743"),Kit.Finish.GRATE)
		kit.box(hub+Z*s*1.305+U*.017,Vector3(18.66,.009,.039),Color("c6a352"))
		# Primary heating circuit and the hanging truss.
		for h:float in [.34,.58,2.32]:
			for end_sign:float in [-1.,1.]:
				kit.cyl(hub+X*5.47*end_sign+Z*s*3.916+U*h,.064,7.68,PIPE,H)
				var elbow:=hub+X*1.677*end_sign+Z*s*3.916
				kit.cyl(elbow+U*h,.092,.12,CLAY,H)
				if h<.5:kit.cyl(elbow+U*1.31,.063,2.11,PIPE)
			for i in 10:
				if i==4 or i==5:continue
				var p:=hub+Vector3(-8.58+i*1.92,h,s*3.916)
				kit.cyl(p,.093,.072,CLAY,H)
				kit.box(p+Z*s*.083,Vector3(.055,.145,.178),CHARCOAL)
		for h:float in [3.67,4.88]:
			kit.cyl(hub+U*h+Z*s*1.11,.051,18.63,PIPE,H)
		var end:=hub+X*s*9.231
		kit.clad(end+U*1.34,Vector3(.088,2.64,7.83),Color("806a55"),Kit.Finish.BRICK)
		kit.box(end+U*2.73,Vector3(.113,.17,7.94),ZINC)
		kit.box(end-X*s*.086+U*1.62,Vector3(.123,.62,2.64),Color("1e463e"))
		kit.sign_text("育  种  ·  留  种  区",end-X*s*.163+U*1.627,-s*PI*.5,.204,Color("fce7bc"))
		var fan:=end+U*4.36-X*s*.061
		kit.cyl(fan,.981,.184,PIPE,H,false,0.,32)
		kit.cyl(fan-X*s*.102,.913,.052,CHARCOAL,H,false,0.,32)
		kit.cyl(fan-X*s*.225,.17,.216,ZINC,H,false,0.,16)
		for i in 7:
			var angle:=i*TAU/7
			var radial:=Vector3(0,cos(angle),sin(angle))
			kit.box(fan-X*s*.168+radial*.496,Vector3(.057,.687,.224),PIPE,Vector3(angle,.28,0))
		for i in 21:
			var y:=(i-10)*.084
			var r:=sqrt(.89*.89-y*y)
			kit.box(fan-X*s*.36+U*y,Vector3(.018,.014,2.*r),ZINC)
		for j:float in [-1.,1.]:
			kit.cyl(end-X*s*.139+Vector3(0,1.49,1.47*j),.054,2.89,PIPE)
			kit.cyl(end-X*s*.139+Vector3(0,.91,1.47*j),.086,.097,CLAY)
		# A shallow portal, with rollers over the double sliding doors.
		for zsign:float in [-1.,1.]:
			var post:=hub+Vector3(1.56*s,1.33,4.079*zsign)
			kit.box(post,Vector3(.133,2.67,.325),Color("536c65"))
			for i in 5:
				kit.box(post-U*(1.14-.175*i),Vector3(.137,.087,.331),Color("deb455"))
			kit.box(post+Vector3(.81*s,1.033,-.216*zsign),Vector3(1.98,.096,.063),PIPE)
	for i in 9:
		var x:=(i-4)*1.88
		kit.box(hub+X*x+U*3.68,Vector3(.07,.08,7.69),PIPE)
		for s:float in [-1.,1.]:
			kit.box(hub+Vector3(x,4.259,s*1.09),Vector3(.057,1.22,.062),PIPE)
			kit.box(hub+Vector3(x,4.235,s*2.178),Vector3(.055,2.45,.048),PIPE,Vector3(-s*1.07,0.,0.))
			for sign_z:float in [-1.,1.]:
				kit.cyl(hub+Vector3(x,2.61,s*4.045+sign_z*.021),.07,.047,ZINC,H)

func bed(p:Vector3,side:float,section:int)->void:
	kit.clad(p+U*.427,Vector3(6.83,.818,1.36),Color("665a4a"),Kit.Finish.SLAB,Vector3.ZERO,true)
	kit.clad(p+U*.867,Vector3(6.76,.122,1.298),Color("8a725d"),Kit.Finish.SOIL)
	for edge:float in [-1.,1.]:
		for j in 3:
			var panel:=p+Z*edge*.69+U*(.19+.252*j)
			kit.clad(panel,Vector3(6.841,.237,.053),Color("92724b"),Kit.Finish.OAK)
		kit.box(p+Z*edge*.669+U*.881,Vector3(6.923,.121,.091),ZINC)
		kit.box(p+X*edge*3.421+U*.873,Vector3(.067,.127,1.394),ZINC)
		kit.clad(p+X*edge*3.431+U*.456,Vector3(.061,.729,1.353),Color("826a49"),Kit.Finish.OAK)
		for j in 7:
			var iron:=p+Vector3((j-3)*1.132,.454,edge*.717)
			kit.box(iron,Vector3(.088,.881,.043),PIPE)
			for k:float in [-.293,.31]:kit.cyl(iron+U*k+Z*edge*.025,.017,.017,ZINC,Vector3(PI*.5,0,0),false,0.,6)
		var rail:=p+Z*edge*.4+U*.966
		kit.cyl(rail,.018,6.73,CHARCOAL,H)
		kit.cyl(rail+U*1.65,.014,6.7,PIPE,H)
		for i in 3:kit.cyl(rail+X*((i-1)*3.28)+U*.836,.021,1.74,PIPE)
	# Tomatoes in the back, with a lower row of bright chard at the aisle.
	for i in 13:
		var loc:=p+Vector3((i-6)*.51+rng.randf_range(-.038,.038),.919,side*rng.randf_range(.226,.357))
		var size:=rng.randf_range(.803,1.13)
		_plant(loc,rng.randf()*TAU,Vector3(.95,size,.94),rng.randi_range(0,3))
		kit.cyl(loc+Vector3(.032,.856,.01),.0045,1.681,Color("d5bd83"))
		kit.cyl(loc+Vector3(0,.22,0),.009,.471,Color("8b6541"))
		kit.box(loc+Vector3(.031,1.68,side*.099),Vector3(.025,.057,.231),CLAY)
		var pipe:=loc+U*.037+Z*(side*.4-loc.z+p.z)
		kit.cyl(pipe,.029,.041,Color("5b6655"),H)
	for j in 32:
		var loc:=p+Vector3((j%16-7.5)*.405+rng.randf_range(-.048,.048),.918,side*(-.456+floorf(j/16.)*.356))
		_plant(loc,rng.randf()*TAU,Vector3.ONE*rng.randf_range(.61,1.052),rng.randi_range(4,6))
	for j in 3:
		var x:=(j-1)*2.216
		var c:=p+X*x+U*2.902
		kit.box(c+U*.068,Vector3(2.09,.153,.389),Color("62655b"))
		kit.box(c+U*.162,Vector3(1.87,.066,.281),PIPE)
		for s:float in [-1.,1.]:
			kit.box(c+Z*s*.199,Vector3(2.13,.146,.028),ZINC,Vector3(-s*.41,0,0))
			kit.cyl(c+Z*s*.084-U*.027,.033,2.032,Color("ffe1a3"),H,false,3.67)
			kit.cyl(c+X*s*.835+U*.473,.008,.651,PIPE)
		if j!=1:
			var lamp:=OmniLight3D.new()
			lamp.position=c-U*.316
			lamp.light_color=Color("ffdb9d")
			lamp.omni_range=3.74
			lamp.omni_attenuation=1.29
			lamp.distance_fade_enabled=true
			lamp.distance_fade_begin=19.
			lamp.distance_fade_length=9.
			kit.host.add_child(lamp)
			lamps.append(lamp)
		var tag:=p+Vector3(x+.16,.694,-side*.762)
		var code:=["西红柿","留种  07","青梗菜"][j] as String
		kit.box(tag,Vector3(.339,.142,.02),Color("912924") if j==1 else Color("cab791"))
		kit.sign_text(code,tag-Z*side*.015,PI if side>0. else 0.,.053,Color("fff6d3") if j==1 else CHARCOAL)
	var label:=p+Vector3(3.486*section,.527,0.)
	kit.box(label,Vector3(.031,.26,.432),Color("325044"))
	kit.sign_text("03 − A" if p.x>0 else "02 − B",label+X*.018*section,section*PI*.5,.102,Color("f7e5b8"))

func finish()->void:
	_grow()

func release_helper()->void:
	kit=null
	species.clear()
