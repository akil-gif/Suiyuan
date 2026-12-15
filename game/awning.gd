extends Node3D
const Kit = preload("res://kit.gd")
const VERT := Vector3.UP
var rng := RandomNumberGenerator.new()
var cloth := SurfaceTool.new()
var ice := SurfaceTool.new()
var phase := 0.
var seed_value := 0
var side := 1.
var height_offset := 0.
var base := Color.WHITE

func build(orientation: int, pos_z: float, kind: int, fabric: Color) -> void:
	position.z=pos_z
	seed_value=kind*531+19
	rng.seed=seed_value
	side = orientation
	phase=rng.randf()*TAU
	base = fabric
	height_offset=rng.randf_range(-.025,.055)
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	ice.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sail(false)
	_sail(true)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://waxcloth.gdshader")
	mat.set_shader_parameter("dye",Vector3(fabric.r,fabric.g,fabric.b))
	Kit.bind_maps(mat,"fabric","denim_fabric_06")
	mat.set_shader_parameter("smut",Kit.textures["res://textures/rust_coarse_01_Diffuse.jpg"])
	mat.set_shader_parameter("snow",Kit.textures["res://textures/snow_03_Diffuse.jpg"])
	_finish(cloth,mat)
	for i in 45:
		var v := rng.randf_range(.014,.988)
		var tip := _point(0.,v,false)
		var radius := rng.randf_range(.006,.026)
		var length := (.11+(.5+.5*sin(v*TAU*4+phase))*.32)*rng.randf_range(.31,1.03)
		tip.x-=side*rng.randf_range(.043,.067)
		tip.y+=.039
		_needle(tip,length,radius)
	var glaze:=ShaderMaterial.new()
	glaze.shader=preload("res://rime.gdshader")
	_finish(ice,glaze)
	var bars:=Kit.new(self)
	for j in 5:
		var z:float=-2.57+j*1.285
		var h := 2.526+height_offset+.132
		bars.cyl(Vector3(11.88*side,h+.336,z),.031,4.62,Color("332c27"),Vector3(0,0,side*(1.571+.2)),false,.0,10)
	bars.cyl(Vector3(10.84*side,2.655,0),.045,5.53,Color("686360"),Vector3(PI/2,0,0),false,0.,16)
	for i in 2:
		bars.cyl(Vector3(10.84*side,2.71,-.5+i*1.),.027,.43,Color("5b463e"))
	bars.flush()

func _sail(flap: bool) -> void:
	var nx:=11 if flap else 34
	var nz:=96
	var start:=0 if not flap else 35*97
	for j in nz+1:
		var v:=float(j)/nz
		for i in nx+1:
			var u:=float(i)/nx
			var p:=_point(u,v,flap)
			var du:=_point(u+.001,v,flap)-_point(u-.001,v,flap)
			var dv:=_point(u,v+.001,flap)-_point(u,v-.001,flap)
			var n:Vector3=dv.cross(du).normalized()*side
			if flap: n=-n
			cloth.set_normal(n)
			cloth.set_uv(Vector2(u,v))
			cloth.set_uv2(Vector2(phase,1. if flap else 0.))
			cloth.add_vertex(p)
			if i and j:
				var a:=start+(j-1)*(nx+1)+i-1
				var idxs: Array=[a,a+1,a+nx+1,a+1,a+nx+2,a+nx+1]
				if (side<0)!=flap: idxs.reverse()
				for k: int in idxs: cloth.add_index(k)

func _point(u: float,v: float,flap: bool) -> Vector3:
	var z := (v-.5)*5.53
	var ripple := sin(z*11.6+phase)*.019+sin(z*17.45+phase)*.016+sin(z*32.+phase)*.009
	var seam := 2.64+height_offset+.023*sin(4.767*z)+.017*sin(3.1*z)+ripple*.4
	var bow := sin(v*PI*4.)
	var hem := (1.-cos(v*TAU*4.))*.016
	var line := 9.624 + .028*sin(6.63*z+phase)
	if flap:
		var hang := .246+.057*sin(4.826*z+phase)+ripple*1.8+.022*sin(1.3*z+phase)
		return Vector3(side*(line-.035-ripple*.5-.072*sin(PI*u*.75)+ripple*2.6*u),seam-u*hang+.06*pow(u,4.)*sin(29.*z),z+.015*bow*u)
	var height := seam+.912*u+.012*sin(14.*z+7.*u+phase)
	height -= sin(PI*u)*(.144+.022*sin(z*3.6)+hem+ripple)
	height += ripple*sin(PI*u*2.)*.5
	return Vector3(side*(line+4.542*u),height,z)

func _needle(p: Vector3,h: float,r: float) -> void:
	var bend:=rng.randf_range(-.017,.017)
	var sides:=7
	var start:=_ice_offset
	for j in 8:
		var t:=float(j)/7.
		var mid:=p+Vector3(bend*t,-h*t,bend*sin(t*5.)*.37)
		var radius:=r*(.074+.926*pow(1.-t,.88))*(1.+.19*sin(j*2.7))
		for i in sides:
			var a:=TAU*i/sides
			var n:=Vector3(cos(a),0,sin(a))
			ice.set_normal((n-Vector3.UP*.116).normalized())
			ice.set_uv(Vector2(float(i)/sides,t))
			ice.add_vertex(mid+n*radius*rng.randf_range(.91,1.09))
			if j>0:
				var idx:=start+(j-1)*sides+i
				var b:=start+(j-1)*sides+(i+1)%sides
				for k: int in [idx,idx+sides,b,b,idx+sides,b+sides]: ice.add_index(k)
	_ice_offset+=8*sides

var _ice_offset:=0

func _finish(source: SurfaceTool, material: Material) -> void:
	var geo := MeshInstance3D.new()
	geo.mesh=source.commit()
	source.clear()
	geo.material_override=material
	geo.visibility_range_end=74.
	add_child(geo)
