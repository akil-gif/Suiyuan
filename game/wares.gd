extends MeshInstance3D
const Workshop:=preload("res://workshop.gd")
const Actor:=preload("res://resident.gd")

# Small-radius lathe work, wire and enamelware, all in one mesh per counter.
const BRASS := Color("a98358")
const BLUE := Color("244f72")
const CREAM := Color("efe2c6")
const GUNMETAL := Color("575453")
const STEEL := Color("bfb2a1")
const BROTH := Color("9c6030")
const SOOT := Color("322d2c")
const CEDAR := Color("ba854d")
const COPPER := Color("b37342")
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var tints := PackedColorArray()
var surface := PackedVector2Array()
var indices := PackedInt32Array()
var random := RandomNumberGenerator.new()

func _ring(center: Vector3, shape: Array, color: Color, metallic: float = 0., roughness: float = .39, sides: int = 32, rotation: Basis=Basis.IDENTITY) -> void:
	var start := vertices.size()
	for j in shape.size():
		var a := Vector2(shape[j][0],shape[j][1])
		var p: Array = shape[maxi(0,j-1)]
		var q: Array = shape[mini(shape.size()-1,j+1)]
		var slope := Vector2(q[0]-p[0],q[1]-p[1]).normalized()
		for i in sides:
			var t := TAU*float(i)/sides
			var n := Vector3(cos(t),0,sin(t))
			vertices.append(center+rotation*(a.x*n+Vector3.UP*a.y))
			normals.append(rotation*(n*slope.y-Vector3.UP*slope.x))
			tints.append(color)
			surface.append(Vector2(metallic,roughness))
			if j>0:
				var k := start+(j-1)*sides+i
				var l := start+(j-1)*sides+((i+1)%sides)
				indices.append_array(PackedInt32Array([k,l,k+sides,l,l+sides,k+sides]))

func _rod(a: Vector3, b: Vector3, r: float, c: Color, metal: float=0., sides: int=7) -> void:
	var axis := b-a
	var h := axis.length()
	if h < .0001: return
	var rot := Basis(Quaternion(Vector3.UP,axis/h))
	_ring(a,[[r,0.],[r,h],[.0,h]],c,metal,.38,sides,rot)

func _band(p: Vector3, radius: float, thick: float, c: Color, metallic: float=.4, sides: int=32) -> void:
	var shape := []
	for j in 7:
		var t := TAU*j/6.
		shape.append([radius+thick*cos(t),thick*sin(t)])
	_ring(p,shape,c,metallic,.28,sides)

func _soup(p: Vector3, radius: float, garnish: int) -> void:
	_ring(p,[[radius,-.003],[radius,0],[0,0]],BROTH,0.0,.08,40)
	for i in garnish:
		var t := i*2.399
		var pos := p+Vector3(cos(t),0,sin(t))*sqrt((i+.4)/garnish)*radius*.91
		var col := [Color("83a653"),Color("d78945"),Color("658341"),Color("e2c085"),Color("576a33")][i%5] as Color
		if i%3==0:
			_band(pos+Vector3.UP*.001,.005,.002,col,.0,8)
		else:
			_rod(pos,pos+Vector3(.008*cos(t),.002,.008*sin(t)),.003,col)
	for j in 8:
		var angle := j*2.31
		var mid := p+Vector3(cos(angle),.039,sin(angle))*radius*.48
		var prev := mid
		for i in 10:
			var rad := angle+.36*i
			var q := mid+Vector3(cos(rad)*.035,.002*sin(i*.59),.024*sin(rad))
			if i>0: _rod(prev,q,.0024,Color("ddbc73"),0.,5)
			prev=q

func _bowl(p: Vector3, full: bool) -> void:
	if full:
		Workshop.place(self,"Porcelain",p,26.)
		Workshop.place(self,"NoodleSoup",p,14.,false)
		return
	_ring(p,[[.044,.0],[.057,.0],[.058,.013],[.082,.031],[.102,.061],[.115,.108],[.113,.112],
		[.109,.109],[.091,.063],[.075,.038],[.047,.023],[.0,.023]],CREAM,.043,.24)
	_band(p+Vector3.UP*.109,.113,.0035,BLUE)
	_band(p+Vector3.UP*.095,.113,.0016,BLUE)
	_band(p+Vector3.UP*.015,.058,.0017,BLUE)
	_band(p+Vector3.UP*.026,.052,.0021,BLUE)

func _pot(p: Vector3) -> void:
	_ring(p,[[.24,.0],[.257,.02],[.264,.06],[.287,.199],[.294,.212],[.29,.219],
		[.285,.215],[.281,.196],[.26,.075],[.237,.025]],Color("9a9187"),.78,.37,60)
	_band(p+Vector3.UP*.214,.29,.007,STEEL,.71,64)
	_band(p+Vector3.UP*.187,.287,.0015,SOOT,.6,56)
	_band(p+Vector3.UP*.013,.254,.009,SOOT,.61,56)
	_soup(p+Vector3.UP*.177,.279,68)
	for side in [-1,1]:
		var h:=p+Vector3(0,.165,side*.312)
		for s in [-1,1]:
			_rod(h+Vector3(s*.084,0,-.055*side),h+Vector3(s*.084,0,.046*side),.0117,STEEL,.84)
			_rod(h+Vector3(s*.084,-.036,-.054*side),h+Vector3(s*.084,.0,.044*side),.0083,STEEL,.84)
		_rod(h+Vector3(-.087,0,.046*side),h+Vector3(.087,0,.046*side),.017,SOOT,.26,15)
	for j in 21:
		var t := j*TAU/21.
		var d := Vector3(cos(t),0,sin(t))
		_rod(p+d*.225-Vector3.UP*.026,p+d*.246-Vector3.UP*.002,.009,SOOT,.71,8)
	
# One rigid wire skimmer in its own metric frame. The centre of the rim
# is the origin. All pieces from the weld to the end cap share one axis.
const Jig:=preload("res://utensils.gd")
func strainer(cook: Actor) -> void:
	var scoop := Vector3.ZERO
	_band(scoop,.074,.0033,STEEL,.82,48)
	_band(scoop-Vector3.UP*.004,.073,.00145,BRASS,.69,44)
	# Two crossed sets of fine wire follow the concave strainer bowl.
	for i in 23:
		var x := (i-11)*.00615
		var r:=sqrt(.073*.073-x*x)
		for axis in 2:
			var last:=Vector3.ZERO
			for k in 15:
				var y:=r*(k/7.-1.)
				var h:=.031*(1.-(x*x+y*y)/(.073*.073))
				var v:=Vector3(x,-h,y) if axis==0 else Vector3(y,-h+.00097,x)
				if k:_rod(last,scoop+v,.00054,STEEL,.77,5)
				last=scoop+v
	var axis:=Basis(Quaternion(Vector3.UP,Jig.SHANK))
	var stock:=Jig.START.distance_to(Jig.ROOT)
	# Riveted clevis on the rim and two small welds under it.
	for sign_z:float in [-1.,1.]:
		var foot:=Vector3(.068,-.002,.029*sign_z)
		_rod(foot,Jig.ROOT+.032*Jig.SHANK,.0022,STEEL,.88,10)
		_rod(foot,foot+Vector3(.003,.003,.002*sign_z),.0036,STEEL,.79,12)
	_ring(Jig.ROOT,[[.003,-.002],[.0061,.002],[.0064,.009],[.0057,.012],[.0057,stock-.008],
		[.0078,stock-.006],[.008,stock],[.006,stock+.002]],STEEL,.9,.247,28,axis)
	_ring(Jig.START,[[.008,-.005],[.0112,-.004],[.0145,.0],[.0154,.003],[.0154,.015],
		[.015,.016],[.014,.016]],BRASS,.8,.301,36,axis)
	_ring(Jig.START,[[.0145,.013],[.015,.017],[.015,.146],[.0148,.154],[.0139,.158],
		[.012,.161],[.009,.163],[.005,.164],[.0,.164]],Color("915535"),.035,.38,36,axis)
	for t:float in [.005,.011,.019,.022,.14,.144,.149]:
		var radius:=.01556 if t<.014 else .0151
		_ring(Jig.START+Jig.SHANK*t,[[radius-.0002,-.00088],[radius+.00012,-.00042],
			[radius+.00012,.00042],[radius-.0002,.00088]],BRASS if t<.014 else Color("4b2e21"),.71 if t<.014 else .03,.28,32,axis)
	_bake()
	var mat:=material_override as ShaderMaterial
	mat.set_shader_parameter("grip",true)
	var hand:=cook.socket("LeftHand")
	reparent(hand,false)
	transform=Transform3D(Jig.HAND,Jig.SHIFT).affine_inverse()
	extra_cull_margin=.3

func _cup(p: Vector3, idx: int) -> void:
	Workshop.place(self,"TinJar",p,24.)
	var container:=MultiMeshInstance3D.new()
	var bundle:=MultiMesh.new()
	bundle.transform_format=MultiMesh.TRANSFORM_3D
	bundle.mesh=Workshop.mesh("Chopstick")
	bundle.instance_count=17 if idx==0 else 23
	for i in bundle.instance_count:
		var t:=i*2.399963+idx*.33
		var d:=Vector3(cos(t),0,sin(t))*sqrt((i+.57)/bundle.instance_count)
		var tip:=d*.029+Vector3.UP*.005
		var axis:=(-d*.126-Vector3.UP).normalized()
		var rot:=Basis(Quaternion(Vector3.BACK,axis))*Basis(Vector3.BACK,t*.767)
		bundle.set_instance_transform(i,Transform3D(rot,tip-axis*.174))
	container.multimesh=bundle
	container.position=p
	container.name="BambooBundle%d"%idx
	container.visibility_range_end=16.
	add_child(container)

const SEALS := ["陈醋","盐","辣","花椒","芝麻","酱","面","糖","卤","油","茶","腌菜"]
var ink: SubViewport

func _stamps() -> void:
	ink=SubViewport.new()
	ink.name="JarInk"
	ink.transparent_bg=true
	ink.disable_3d=true
	ink.size=Vector2i(1024,768)
	ink.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(ink)
	var pen:=preload("res://lettering.gd").brush()
	for j in SEALS.size():
		var text:=Label.new()
		ink.add_child(text)
		text.position=Vector2(j%4,floori(j*.25))*256.
		text.size=Vector2(256,256)
		text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		text.add_theme_font_override("font",pen)
		text.add_theme_font_size_override("font_size",168 if SEALS[j].length()==1 else 106)
		text.text=SEALS[j]

func _jar_tag(p: Vector3,r: float,h: float,tag: int) -> void:
	var start:=vertices.size()
	var angle:=random.randf_range(-.31,.13)
	var wide:=1.06 if SEALS[tag].length()==2 else .71
	var tone: Color=[Color("b69d70"),Color("916a43"),Color("cfc4ab")][tag%3]
	for j in 6:
		var v:=float(j)/5.
		for i in 17:
			var u:=float(i)/16.
			var a:=angle+(u-.5)*wide*1.53
			var n:=Vector3(-cos(a),0,sin(a))
			var height:=.728-v*.457+.018*u+random.randf_range(-.01,.01)
			var dist:=r*(1.011-(.43-height)*.248 if height<.43 else 1.009-(height-.43)*.102)
			vertices.append(p+n*(dist+.0021)+Vector3.UP*height*h)
			normals.append(n)
			tints.append(tone)
			surface.append(Vector2((float(tag%4)+u)/4.,2.+(floorf(tag*.25)+v)/3.))
			if i and j:
				var k:=start+j*17+i
				indices.append_array(PackedInt32Array([k-18,k-17,k,k-18,k,k-1]))

func _pickle(p: Vector3, r: float, h: float, idx: int, tag: int) -> void:
	var col: Color=[Color("32241e"),Color("67372a"),Color("434533"),Color("292728"),Color("664531")][idx%5]
	_ring(p,[[0.,.0],[r*.71,0],[r*.777,.009],[r*.792,.014],[r*.925,h*.167],
		[r,h*.43],[r*.976,h*.679],[r*.932,h*.793],[r*.853,h*.85],[r*.68,h*.896],
		[r*.54,h*.927],[r*.541,h*.971],[r*.634,h*.98],[r*.65,h],[r*.618,h+.01],[.0,h+.01]],col,.067,.36,34)
	for fraction: float in [.146,.819,.857]:
		_band(p+Vector3.UP*(fraction*h),r*(.917 if fraction<.2 else (.902 if fraction<.84 else .837)),.0023,col.lightened(.048),.0)
	var rim:=p+Vector3.UP*h
	if idx%3==1:
		_ring(rim,[[r*.66,.008],[r*.68,.017],[r*.66,.021],[r*.28,.03],[r*.23,.052],[0,.058]],col.lightened(.086),.033,.56,24)
	else:
		var fabric: Color=[Color("923321"),Color("916951"),Color("6c382c")][idx%3]
		_ring(rim,[[r*.75,-.041],[r*.69,-.018],[r*.666,.012],[r*.56,.018],[.0,.025]],fabric,.0,.895,32)
		for k in 25:
			var a:=TAU*k/25.+idx*2.
			var n:=Vector3(cos(a),0,sin(a))
			_rod(rim+n*r*.626+Vector3.UP*.012,rim+n*r*.744-Vector3.UP*random.randf_range(.036,.053),r*.041,fabric.darkened(.19),.0,5)
		for k in 3:
			_band(rim-Vector3.UP*(.009+.003*k),r*.695,.0026,Color("977749"),.0,23)
	if tag>=0: _jar_tag(p,r,h,tag)

func _kettle(p: Vector3) -> void:
	var tin:=Color("aaaa99")
	_ring(p,[[.093,0],[.13,.007],[.145,.042],[.147,.107],[.135,.167],[.111,.197],[.082,.205],[.071,.215],[.0,.217]],tin,.77,.38,45)
	_band(p+Vector3.UP*.203,.098,.005,SOOT,.75)
	_band(p+Vector3.UP*.155,.141,.002,tin,.75)
	_ring(p+Vector3.UP*.217,[[.027,.0],[.021,.018],[.032,.026],[.03,.035],[0,.036]],SOOT,.05,.5)
	var a:=p+Vector3(.0,.185,-.112)
	for i in 17:
		var t:=PI*(i+1)/17.
		var b:=p+Vector3(.0,.185+.182*sin(t),-.112*cos(t))
		_rod(a,b,.012 if i in range(5,12) else .005,SOOT,.42,10)
		a=b
	_ring(p+Vector3(-.109,.107,.045),[[.051,0],[.037,.107],[.021,.145],[.028,.187],[.032,.194],[.016,.194],[.014,.136]],tin,.82,.42,22,Basis(Quaternion(Vector3.UP,Vector3(-.56,.68,.27).normalized())))

func _bundle(p: Vector3) -> void:
	for j in 13:
		var a:=TAU*j/13.
		var center:=p+Vector3(0.,.041+.023*cos(a),.029*sin(a))
		var bend:=Vector3(0,random.randf_range(.015,.06),random.randf_range(-.05,.06))
		var start:=center+Vector3(-.104,.0,-.02)
		var end:=center+Vector3(.217,.012,.07)+bend
		_rod(start,center,.008,Color("e3ddb3"),0.,8)
		_rod(center,end,.0079,Color("71914e").darkened(j*.027),0.,7)
		for q in 3:
			_rod(start,start+Vector3(-.041,q*.004,.006),.00065,CEDAR)
	_ring(p+Vector3(0,.04,0),[[.035,.0],[.038,.012],[.036,.017]],Color("96744e"),.0,.69,23,Basis(Vector3.FORWARD,PI*.5))

func _jars() -> void:
	for level in 3:
		var y:=.524+.572*level
		var z:=109.98+level*.056
		var idx:=0
		while z<114.107:
			var p:=Vector3(random.randf_range(13.028,13.398),y,z)
			var h:=random.randf_range(.199,.396)
			var r:=random.randf_range(.093,.164)
			var code:=idx+level*11
			if code%5==1:
				for count in random.randi_range(2,6):
					_bowl(p+Vector3(random.randf_range(-.007,.007),.029*count,.0),false)
			elif code%8==4:
				_kettle(p)
			elif code%6==0:
				_bundle(p)
			else:
				_pickle(p,r,h,code,code%12 if code%4!=0 else -1)
			z+=r+.177+random.randf_range(.006,.104)
			if idx==2+level: z+=.312
			idx+=1
	# The jars by the bowls are within reach, with their labels facing the public.
	_pickle(Vector3(10.98,.996,113.314),.079,.141,3,2)
	_pickle(Vector3(11.081,.996,113.475),.088,.174,4,0)
	_kettle(Vector3(11.346,.996,113.158))
	_bundle(Vector3(11.136,1.024,111.524))

func _hanging_tools() -> void:
	_rod(Vector3(12.514,2.195,110.08),Vector3(12.514,2.195,114.03),.012,SOOT,.24)
	for i in 7:
		var z:float=[110.12,110.338,110.92,111.268,112.811,113.212,113.562][i]
		var p:=Vector3(12.514,2.197,z)
		var low:=p+Vector3(-.042,-random.randf_range(.326,.45),.046)
		var pan:bool=i in [2,4,6]
		_rod(p,low,.012 if pan else .008,SOOT,.45)
		_rod(p+Vector3(.039,.026,.0),p+Vector3(-.04,.0,.0),.004,STEEL,.68)
		var rad:=.141 if pan else .059
		var pos:=low+Vector3(0,-rad,0)
		_ring(pos,[[0.,-.043],[rad*.63,-.04],[rad*.82,-.029],[rad,.019],[rad*.968,.027],[rad*.84,-.023],[.0,-.027]],GUNMETAL if pan else STEEL,.76,.44,32,Basis(Vector3.BACK,1.72))
		_ring(pos,[[rad,.014],[rad*1.033,.021],[rad,.028]],STEEL,.79,.34,32,Basis(Vector3.BACK,1.72))
	# Bundles of dried peppers are tied to the overhead rail.
	for i in 3:
		var p:=Vector3(12.514,2.195,111.695+.188*i)
		_rod(p,p+Vector3.DOWN*.556,.0022,CEDAR)
		var count:=random.randi_range(21,28)
		for j in count:
			var a:=j*2.392+i*1.91+random.randf_range(-.35,.35)
			var side:=Vector3(cos(a),0.,sin(a))
			var base:=p+Vector3.DOWN*(.047+.0179*j)
			var start:=base+side*.026+Vector3.DOWN*.013
			_rod(base,start,.0027,Color("72582d"),0.,5)
			var axis:=(side*random.randf_range(.33,.91)+Vector3.DOWN).normalized()
			var rot:=Basis(Quaternion(Vector3.UP,axis))
			var tint:=Color("5b1d10").lerp(Color("ac381a"),random.randf_range(.04,1.))
			var h:=random.randf_range(.066,.111)
			var r:=random.randf_range(.008,.015)
			_ring(start,[[.001,-.003],[r*.68,.0002],[r,.005],[r*.91,.011]],Color("5c4c21"),.0,.81,8,rot)
			var first:=vertices.size()
			_ring(start,[[r*.47,.003],[r,.009],[r*1.14,.016],[r,.31*h],[r*.94,.51*h],[r*.69,.73*h],[r*.38,.89*h],[r*.18,.98*h],[.0004,h]],tint,.0,.573,9,rot)
			for k in range(first,vertices.size()):
				var d:=vertices[k]-start
				var u:=d.dot(axis)/h
				var bend:=u*u*(.031+.014*sin(i+j))
				vertices[k]+=bend*(Vector3.DOWN*.64-side*.77)+normals[k]*.0017*sin((k-first)*1.963+j)

func build() -> void:
	random.seed=124
	_stamps()
	if not Workshop.has("HotSoup"):
		_pot(Vector3(11.12,1.125,112.0))
		_cup(Vector3(11.084,.996,112.751),0)
		_cup(Vector3(10.944,.996,112.949),1)
	# Full bowls are served through loose_goods, including the third place.
	for i in 3:
		for j in (4 if i==2 else 2):
			_bowl(Vector3(11.305,.997+j*.036,110.19+i*.365),false)
	# The single loose bowl is supplied by loose_goods.gd.
	_hanging_tools()
	_jars()
	_bake()

func _bake() -> void:
	var geo := ArrayMesh.new()
	var props := []
	props.resize(Mesh.ARRAY_MAX)
	props[Mesh.ARRAY_VERTEX]=vertices
	props[Mesh.ARRAY_NORMAL]=normals
	props[Mesh.ARRAY_COLOR]=tints
	props[Mesh.ARRAY_TEX_UV]=surface
	props[Mesh.ARRAY_INDEX]=indices
	geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,props)
	mesh=geo
	var material:=ShaderMaterial.new()
	material.shader=preload("res://glaze.gdshader")
	var kit=preload("res://kit.gd")
	material.set_shader_parameter("weather",kit.textures["res://textures/rust_coarse_01_Diffuse.jpg"])
	if ink!=null: material.set_shader_parameter("seal_atlas",ink.get_texture())
	material.set_shader_parameter("steel_nor",kit.textures["res://textures/rust_coarse_01_nor_gl.jpg"])
	material_override=material
	visibility_range_end=39.
	vertices.clear()
	normals.clear()
	tints.clear()
	surface.clear()
	indices.clear()
