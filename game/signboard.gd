extends Node3D
## A piece of rough-sawn timber. Only the text coverage comes from a font atlas.
## Ink and wood are shaded in the same pass on a bowed, chipped, closed mesh.
const Kit = preload("res://kit.gd")
const OXIDE := Color("6a422a")
const IRON := Color("424144")
const RIM := Color("958270")
static var height_field: Image
static var pbr: Dictionary = {}
var rng := RandomNumberGenerator.new()
var positions := PackedVector3Array()
var normal_data := PackedVector3Array()
var coordinates := PackedVector2Array()
var geometry := PackedInt32Array()
var plank_size := Vector3(1.42,.454,.058)
var pick := Vector2.ZERO
var star := false
var upright:=false
var inscription:=""
var ink: SubViewport

func construct(title: String, size: Vector3, variety: int) -> void:
	star = variety==3
	upright = size.y>size.x
	inscription = title
	name = "HangingBoard"+str(variety)
	plank_size=size
	rng.seed=171+73*variety
	pick = Vector2(.05,.03) if star else Vector2(rng.randf()*.7,rng.randf()*.5)
	if height_field==null:
		height_field=Image.load_from_file("res://textures/rough_wood_Displacement.jpg")
		for channel in ["Diffuse","nor_gl","Rough","AO"]:
			pbr[channel]=Kit.texture("rough_wood",channel)
	var surf := ShaderMaterial.new()
	surf.shader=preload("res://woodsign.gdshader")
	for channel: String in pbr:
		surf.set_shader_parameter("oak_"+channel,pbr[channel])
	surf.set_shader_parameter("uv_pick",pick)
	surf.set_shader_parameter("board",plank_size)
	_letters(title)
	surf.set_shader_parameter("ink",ink.get_texture())
	var nx := 168 if star else (47 if upright else 54)
	var ny := 64 if star else (99 if upright else 24)
	# Bevel samples along the outer two rows, cross-grain chips along the short ends.
	for side: float in [1.,-1.]:
		var start := positions.size()
		for j in ny+1:
			var v := float(j)/ny
			for i in nx+1:
				var u := float(i)/nx
				var uv := Vector2(u,v)
				var p := _position(uv,side,star)
				positions.append(p)
				var n := Vector3(0.,0.,side)
				n.x = -.8*signf(.5-u) if i==nx or i==0 else 0.
				n.y = .71*signf(.5-v) if j==ny or j==0 else 0.
				normal_data.append(n.normalized())
				coordinates.append(uv)
				if i>0 and j>0:
					var a := start+(j-1)*(nx+1)+i-1
					_quad(a,a+1,a+nx+2,a+nx+1,side>0)
	var nface := (nx+1)*(ny+1)
	for j in range(ny):
		var x := j*(nx+1)
		_edge(x,x+nx+1,nface,Vector3.LEFT)
		_edge(x+nx,x+nx+nx+1,nface,Vector3.RIGHT)
	for i in range(nx):
		_edge(i,i+1,nface,Vector3.UP)
		_edge(i+ny*(nx+1),i+ny*(nx+1)+1,nface,Vector3.DOWN)
	var model := MeshInstance3D.new()
	var geo := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=positions
	a[Mesh.ARRAY_NORMAL]=normal_data
	a[Mesh.ARRAY_TEX_UV]=coordinates
	a[Mesh.ARRAY_INDEX]=geometry
	geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	model.mesh=geo
	model.material_override=surf
	model.visibility_range_end=48.
	add_child(model)
	_hang()
	positions.clear()
	normal_data.clear()
	coordinates.clear()
	geometry.clear()

func _position(uv: Vector2,side: float, detailed: bool) -> Vector3:
	var u := uv.x
	var v := uv.y
	var q := Vector2(v*.407,u*.973)+pick
	var s := height_field.get_size()
	var sample_x := posmod(floori(q.x*s.x),s.x)
	var sample_y := posmod(floori(q.y*s.y),s.y)
	var level := height_field.get_pixel(sample_x,sample_y).r-.5
	var h := plank_size.y
	var w := plank_size.x
	var top := minf(v,1.-v)
	var end := minf(u,1.-u)
	var chip := pow(maxf(0.,1.-top*11.),3)
	var split := pow(maxf(0.,1.-end*26.),2)
	var dx := .004*sin(v*11.2)+.002*sin(v*30.)-.003*cos(v*43.)+level*.019
	var dy := .003*sin(u*31.17)+.0013*cos(u*113.)+level*.007
	var cut := smoothstep(.393,.501,absf(u-.5))*smoothstep(.33,.49,absf(v-.5))
	var bevel := .007*(1.-smoothstep(.0,.012,minf(top*h,end*w)))
	var x := (u-.5)*w+(dx-rng.randf()*.004)*split+signf(.5-u)*cut*.017
	var y := (.5-v)*h+dy*chip+signf(v-.5)*cut*.008+sin(u*5.5)*.003
	if detailed:
		if v>.8: y+=chip*.008*exp(-absf(u-.05)*55.)
		if u<.04: x+=split*.036*exp(-absf(v-.814)*82.)
	var z := side*(plank_size.z*.5-bevel+level*.016)+sin(u*5.33)*.004+sin(v*8.)*.0018
	return Vector3(x,y,z)

func _quad(a: int,b: int,c: int,d: int,forward: bool) -> void:
	if forward: geometry.append_array(PackedInt32Array([a,b,c,a,c,d]))
	else: geometry.append_array(PackedInt32Array([c,b,a,d,c,a]))

func _edge(a: int,b: int,half: int,n: Vector3) -> void:
	var base := positions.size()
	for idx: int in [a,b,b+half,a+half]:
		positions.append(positions[idx])
		normal_data.append(n)
		coordinates.append(coordinates[idx])
	var fwd := (positions[base+2]-positions[base]).cross(positions[base+1]-positions[base]).dot(n)>0
	_quad(base,base+1,base+2,base+3,fwd)

func _letters(title: String) -> void:
	ink = SubViewport.new()
	ink.name="BrushStrokes"
	ink.set_meta("caption",title)
	ink.disable_3d=true
	ink.transparent_bg=true
	ink.size=Vector2i(2048,690) if star else (Vector2i(512,1152) if upright else Vector2i(896,336))
	ink.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(ink)
	var brush:=preload("res://lettering.gd").brush()
	var n:=title.length()
	for i in n:
		var glyph:=Label.new()
		glyph.text=title[i]
		glyph.add_theme_font_override("font",brush)
		glyph.add_theme_font_size_override("font_size",int(ink.size.y*(.884 if star else .8)))
		glyph.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		glyph.size=Vector2(ink.size.y*1.09,ink.size.y*1.21)
		glyph.pivot_offset=glyph.size*.5
		var x := .5+(i-(n-1)*.5)*(.268 if n==3 else .346)
		glyph.position=Vector2(ink.size.x*x,ink.size.y*(.476+rng.randf_range(-.031,.031)))-glyph.pivot_offset
		if upright:
			glyph.add_theme_font_size_override("font_size",386)
			glyph.size=Vector2(490,569)
			glyph.pivot_offset=glyph.size*.5
			glyph.position=Vector2(256,353+464*i)-glyph.pivot_offset
		glyph.rotation=rng.randf_range(-.063,.06)
		glyph.scale=Vector2(.98,rng.randf_range(1.,1.064))
		ink.add_child(glyph)

func _hang() -> void:
	var k:=Kit.new(self)
	for s: float in [-1.,1.]:
		var x:=s*plank_size.x*.407
		var y:=plank_size.y*.31
		var z:=plank_size.z*.5
		var p:=Vector3(x,y,z)
		for dir: float in [-1.,1.]:
			var pt:=Vector3(x,y,z*dir)
			k.cyl(pt+Vector3(0,0,.003*dir),.026,.008,OXIDE,Vector3(PI/2,0,0),false,0.,22)
			k.cyl(pt+Vector3(0,0,.009*dir),.019,.007,IRON,Vector3(PI/2,0,0),false,0.,18)
			k.cyl(pt+Vector3(0,0,.015*dir),.013,.009,RIM,Vector3(PI/2,0,0),false,0.,6)
			k.box(pt+Vector3(0,0,.02*dir),Vector3(.015,.002,.002),IRON,Vector3(0,0,rng.randf_range(-1.,1.)))
		k.box(Vector3(x,y+.066,-z-.006),Vector3(.03,.181,.016),IRON)
		k.cyl(Vector3(x,y+.131,0),.008,.074,OXIDE,Vector3(PI/2,0,0))
		var rise:=.61 if upright else .376
		var ceiling:=Vector3(x,rise+.091*x,0)
		k.cyl(Vector3(x,(ceiling.y+y+.1)*.5,.0),.008,ceiling.y-y-.1,IRON)
		k.cyl(ceiling,.025,.069,OXIDE)
		for j in 5:
			k.cyl(Vector3(x,y+.134+j*.011,.0),.014,.008,RIM)
		if star:
			for j in 8:
				var theta:=j*PI/4
				var delta:=Vector3(cos(theta),sin(theta),0)*.027
				k.cyl(p+delta+Vector3.BACK*.019,.004,.024,OXIDE,Vector3(0,0,theta),false,0.,8)
			for j in 5:
				var up:=Vector3(x,y+.206+j*.032,0)
				for t: float in [-1.,1.]:
					k.cyl(up+Vector3(t*.009,0.,0.),.0028,.036,IRON,Vector3(.42*t,0,0),false,0.,6)
	# Crossbeam beyond the canopy ties both suspensions into the frame.
	k.box(Vector3(0,.61 if upright else .376,0),Vector3(plank_size.x+.23,.068,.081),Color("684332"),Vector3(0,0,.091))
	k.flush()
