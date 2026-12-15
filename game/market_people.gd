extends RefCounted

# The garment stays in its bind pose until Skeleton3D applies the bone tracks.
const Rig:=preload("res://rig.gd")
const Actor:=preload("res://resident.gd")
const CLOTH = preload("res://market_cloth.gdshader")
const Faces := preload("res://faces.gd")
const PX := 0.001765
const Z := Vector3.ZERO
const SIZES := [1.01, .975, 1.032, .957, .968, 1.017, 1.0, .978]
static var sheet: Texture2D
var cache: Dictionary = {}
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var front := PackedVector2Array()
var back := PackedVector2Array()
var triangles := PackedInt32Array()
var levels: Dictionary
var cook := false
var outfit := 0
var chest := 196.
var reverse := 575.

func figure(coat: Color, style: int, pace: float, phase: float, identity: int = -1) -> Actor:
	if sheet == null:
		var photo := Image.load_from_file("res://textures/wardrobe.png")
		photo.generate_mipmaps()
		sheet = ImageTexture.create_from_image(photo)
	if identity<0:
		identity=style if style>=4 else [0,1,2,3,8,9,10,11][floori(phase*6.87)%8]
	var shape := (identity in Faces.FEMALE)
	var key := style+(16 if shape else 0)
	if not cache.has(key):
		cache[key] = _tailor(style,shape)
	var model := MeshInstance3D.new()
	model.name = "Resident"
	model.mesh = cache[key]
	var fabric := ShaderMaterial.new()
	fabric.shader = CLOTH
	fabric.set_shader_parameter("wardrobe",sheet)
	var kit:=preload("res://kit.gd")
	fabric.set_shader_parameter("weave_norm",kit.texture("poly_wool_herringbone","nor_gl"))
	fabric.set_shader_parameter("weave_detail",kit.texture("poly_wool_herringbone","Diffuse"))
	fabric.set_shader_parameter("leather_norm",kit.texture("brown_leather","nor_gl"))
	fabric.set_shader_parameter("leather",kit.texture("brown_leather","Diffuse"))
	fabric.set_shader_parameter("worn",kit.texture("rust_coarse_01","Diffuse"))
	fabric.set_shader_parameter("offset",phase)
	fabric.set_shader_parameter("style",style)
	fabric.set_shader_parameter("tint",Vector3(coat.r,coat.g,coat.b))
	fabric.set_shader_parameter("pose",fposmod(phase*3.121,.999))
	model.material_override = fabric
	Faces.attach(model,identity,fabric)
	model.extra_cull_margin = 0.52
	var actor:=Actor.new()
	actor.setup(model,style,identity,phase,pace)
	return actor

func _tailor(style: int, female: bool) -> ArrayMesh:
	vertices.clear()
	normals.clear()
	colors.clear()
	front.clear()
	back.clear()
	triangles.clear()
	levels={.007:PackedInt32Array(),.015:PackedInt32Array(),.035:PackedInt32Array()}
	outfit = style
	cook = style==4
	chest = 961. if cook else 196.
	reverse = 1342. if cook else 575.
	for side in [-1,1]:
		_leg(side)
	_coat()
	for side in [-1,1]:
		_sleeve(side)
	_collar()
	if style==1 or style==3 or style==5:
		_satchel()
	if female and not cook:
		for k in vertices.size():
			var v := vertices[k]
			v.x*=.911+.068*(1.-smoothstep(.77,1.16,v.y))
			v.z*=.943
			v.y*=1.-.013*smoothstep(1.14,1.55,v.y)
			vertices[k]=v
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = front
	arrays[Mesh.ARRAY_TEX_UV2] = back
	arrays[Mesh.ARRAY_INDEX] = triangles
	Rig.weights(arrays)
	return Rig.model(arrays,levels)

func _leg(side: int) -> void:
	var leg := 2 if side<0 else 1
	# v, centre, radius, depth, forward, texture centre, texture radius, texture v
	var rows := [
	[491,55,33,50,0,56,30,568],[529,55,60,78,-3,56,47,572],
	[566,55,59,76,-2,56,48,581],[611,54,57,68,1,55,47,616],
	[655,56,56,61,6,56,46,666],[684,57,54,56,12,57,43,691],
	[706,60,53,60,15,58,43,707],[728,61,55,61,14,59,42,733],
	[743,62,49,56,10,60,42,746],[756,63,54,57,7,61,42,754],
	[768,65,56,62,6,65,42,769],[779,66,50,53,4,66,42,777],
	[809,68,50,57,-1,68,43,810],[831,68,48,57,-2,68,41,834],
	[842,68,51,55,0,68,44,842],[854,68,48,52,1,68,42,854],
	[865,68,41,48,2,68,38,860],[867,68,36,39,2,68,32,866]]
	if cook:
		for row: Array in rows:
			row[5] = 60
			row[6] = 33
			row[7] = clampf(row[7],731,899)
	_profile(leg,side,rows,18,0.7)
	var boots := [[853,68,40,44,2,68,33,868],[869,68,41,46,3,68,31,873],
		[886,68,38,44,1,68,29,885],[915,68,37,44,0,68,28,909],
		[927,69,39,48,4,69,29,921],[938,70,38,56,10,70,30,942],
		[950,70,43,68,21,70,29,951],[962,70,46,84,38,70,30,961],
		[971,70,47,88,41,70,29,971],[985,70,46,87,42,70,27,981],
		[990,70,47,89,42,70,25,990],[1003,70,47,89,42,70,24,997],
		[1007,70,42,86,42,70,23,999],[1008,70,0,0,42,70,0,999]]
	if cook:
		for row: Array in boots:
			row[5] = 62
			row[6] = 28
			row[7] = clampf(row[7],921,997)
	_profile(leg,side,boots,20,0.15)

func _coat() -> void:
	if cook:
		_profile(0,1,[[160,0,32,38,9,0,29,180],[169,0,41,46,8,0,35,186],[177,0,51,51,8,0,48,192],[183,0,79,63,4,0,68,196],
		[202,0,97,68,1,0,94],[221,0,109,74,0,0,100],[261,0,107,81,3,0,94],
		[322,0,98,89,4,0,85],[365,0,96,81,4,0,90],[398,0,105,82,3,0,97],
		[422,0,108,88,4,0,97],[457,0,110,93,0,0,101],[515,0,115,91,0,0,103],
		[527,0,115,87,0,0,104],[535,0,112,71,0,0,103,523],[538,0,0,0,0,0,0,522]],30,.52)
		# An apron is a hanging curved surface open to the rear, not a second torso.
		_profile(0,1,[[256,0,50,18,64,0,44],[282,0,58,25,67,0,57],
		[327,0,70,31,69,0,66],[406,0,102,65,30,0,93],
		[440,0,109,74,26,0,98],[493,0,110,75,27,0,102],
		[523,0,114,69,26,0,105],[581,0,119,63,31,0,110],
		[642,0,123,60,39,0,115],[691,0,124,62,43,0,113]],26,.56,true)
	else:
		_profile(0,1,[[163,0,36,40,-4,0,32,184],[167,0,55,60,0,0,49,184],
		[170,0,70,66,-3,0,66,189],[181,0,95,79,-3,0,86],[194,0,113,80,-3,0,96],
		[215,0,118,84,-1,0,102],[237,0,115,87,0,0,99],[263,0,109,86,1,0,89],
		[298,0,103,86,1,0,90],[337,0,101,83,2,0,92],[350,0,103,80,2,0,91],
		[372,0,99,77,2,0,95],[380,0,103,81,4,0,96],[396,0,108,86,5,0,99],
		[435,0,117,91,4,0,104],[466,0,117,96,1,0,107],[490,0,118,95,2,0,109],
		[522,0,121,96,2,0,109],[536,0,121,95,2,0,110,532],[541,0,118,93,2,0,107,534],
		[543,0,0,0,2,0,0,532]],30,1.)
		_profile(0,1,[[131,0,40,37,-33,0,42,147],[146,0,68,44,-58,0,60,164],
		[157,0,82,51,-58,0,67,177],[194,0,80,57,-55,0,74,196],
		[213,0,57,47,-53,0,52,208],[227,0,21,28,-52,0,32,219]],24,.7)

func _sleeve(side: int) -> void:
	var part := 4 if side<0 else 3
	var sleeve := [[185,79,8,18,0,84,8,205],[188,89,18,35,0,94,14,211],[197,96,31,48,0,104,18,215],
	[217,103,34,57,-2,105,22,225],[242,109,39,57,-3,113,24],
	[265,114,37,52,-4,115,24],[279,116,38,54,-7,119,24],
	[291,119,36,52,-8,120,23],[314,124,39,48,-10,124,24],
	[334,128,40,48,-8,127,25],[349,129,36,45,-8,129,26],
	[357,130,38,46,-7,132,27],[372,132,35,43,-5,133,26],
	[393,135,39,45,1,134,25],[404,136,35,42,4,137,24],
	[427,140,38,46,10,139,23],[440,142,36,43,14,141,25],
	[449,144,34,43,18,144,25],[474,145,34,41,24,145,24],
	[485,145,31,38,26,145,24],[494,145,33,39,26,145,22],
	[501,145,31,36,27,145,21,495],[504,145,21,24,29,145,18,499]]
	if cook:
		for row: Array in sleeve:
			row[5] = float(row[5])*.97
			row[6] = float(row[6])*.82
		sleeve.append_array([[506,145,17,21,27,141,17,485],[509,145,14,17,27,141,14,489],[512,145,8,9,27,141,9,492],[513,145,0,0,27,141,0,492]])
	_profile(part,side,sleeve,24,.91)

func _collar() -> void:
	if cook: return
	# The scarf is cloth only. It no longer samples a mouth from the garment sheet.
	var top := 144. if outfit in [2,3] else 149.
	if outfit>=6: top=153.
	_profile(6,1,[[top,0,34,51,22],[top-2,0,43,59,17],[top,0,49,71,14],
		[top+3,0,53,74,15],[top+7,0,56,77,17],[top+13,0,57,73,17],
		[top+15,0,56,72,15],[top+18,0,62,77,17],[top+22,0,65,80,16],
		[top+28,0,65,83,13],[top+32,0,63,80,12],[top+33,0,56,76,10],
		[top+36,0,57,71,10]],40,1.12)
	_profile(6,1,[[171,0,59,72,12],[174,0,68,82,14],[176,0,71,85,14],
		[179,0,72,86,14],[182,0,71,81,13],[183,0,68,80,11],
		[184,0,72,80,13],[188,0,72,83,13],[192,0,68,85,12],[196,0,62,81,13],
		[202,0,52,77,10],[205,0,44,61,10]],40,.92)

func _satchel() -> void:
	_profile(0,1,[[219,0,28,22,-81,0,26,225],[232,0,70,37,-96,0,62,239],
		[250,0,79,43,-102,0,71,257],[268,0,82,46,-103,0,72,265],
		[296,0,81,47,-104,0,70,299],[335,0,80,49,-107,0,72,343],
		[395,0,81,47,-104,0,72,401],[431,0,76,39,-100,0,73,425],
		[449,0,65,33,-99,0,60,444],[454,0,0,0,-87,0,0,451]],18,.56)
	for side in [-1,1]:
		_profile(0,side,[[184,78,11,28,-9,80,7,191],[196,81,11,38,14,76,8,203],
		[221,78,12,13,66,80,7,230],[261,75,12,10,71,70,8,268],
		[323,69,12,10,74,76,9,325],[367,82,10,11,55,80,7,365],[389,96,9,12,25,80,8,390]],10,.2)

# A profile ring specifies the silhouette in millimetre-scale reference pixels.
# Rear sampling blends around the sides.
func _profile(part: int,side: int,rows: Array,steps: int,wrinkle: float,apron: bool=false) -> void:
	var padded:=part in [0,3,4] and steps>=24 and rows.size()>=8
	var shell:=padded or (part in [1,2] and wrinkle>.4)
	if shell:
		# Preserve the original panel boundaries, but allow fabric tension
		# around wrists, knees and bent elbows to change the silhouette.
		var expanded:Array=[]
		for j in range(rows.size()-1):
			var a:Array=rows[j]
			var b:Array=rows[j+1]
			expanded.append(a)
			var count:=clampi(ceili(absf(b[0]-a[0])/(10.5 if padded else 18.)),1,4)
			for k in range(1,count):
				var t:=float(k)/count
				var mid:Array=[]
				for axis in 8:
					mid.append(lerpf(a[axis] if axis<a.size() else a[0],b[axis] if axis<b.size() else b[0],t))
				expanded.append(mid)
		expanded.append(rows.back())
		rows=expanded
		if padded:steps+=6
	var first := vertices.size()
	var width := steps+1
	for j in rows.size():
		var a: Array = rows[j]
		var y: float = a[0]
		var x: float = a[1]*side
		var rad: float = a[2]
		var deep: float = a[3]
		var z: float = a[4]
		var u: float = (a[5] if a.size()>5 else a[1])*side
		var ru: float = a[6] if a.size()>6 else rad*.92
		var v: float = a[7] if a.size()>7 else y
		for i in width:
			var angle := (float(i)/steps-.5)*(PI if apron else TAU)
			var dx := sin(angle)
			var dz := cos(angle)
			var wave := sin(angle*6.0+y*.052)*1.3+sin(angle*10.-y*.083)*.83+sin(y*.092+dx*4.)
			if shell and rad>12.:
				var bias:=angle*side+outfit*.647
				var load:=exp(-pow((y-(355. if padded else 738.))/66.,2.))
				var crease:=y+.17*x+14.*sin(bias*2.+.22)+5.2*cos(3.*bias-y*.035)
				var pinch:=pow(.5+.5*cos(crease*.227+1.2*sin(crease*.045)),3.)
				wave+=(.51-pinch)*(2.1+4.8*load)+.86*sin(crease*.095+1.88*dx)
				if part==3 or part==4:
					wave+=1.7*exp(-pow((y-492.)/4.3,2.))-.92*exp(-pow((y-485.)/4.7,2.))
				elif part==0:
					wave+=1.57*exp(-pow((angle-.058)/.16,2.))-.92*exp(-pow((angle+.16)/.06,2.))
			var zz := z+dz*(deep+wrinkle*wave)
			var xx := x+dx*(rad+wrinkle*wave)
			var yy := 1008.-y+wrinkle*(sin(angle*4.+.042*y)*1.7)
			if part==6:
				yy+=dx*(8.9 if rows.size()==13 else -12.2)-dz*8.6-4.*maxf(dz,0.)+4.*sin(angle*3.+y*.031)
				zz+=2.7*sin(angle*5.+y*.097)+sin(angle*7.+y*.153)
			var vert := Vector3(xx,yy,zz)*PX
			vertices.append(vert)
			normals.append(Z)
			front.append(Vector2((chest+u+dx*ru)/1536.0,clampf(v,12.,1004.)/1024.0))
			if part==6:
				front[-1]=Vector2(float(i)/steps,y*.006)
			var back_v := minf(v,523.) if apron else v
			back.append(Vector2((reverse-u-dx*ru*.967)/1536.0,back_v/1024.0))
			var blend := smoothstep(-.4,.15,dz)
			colors.append(Color(blend,float(part)/8.,wrinkle,1.0))
			if i>0 and j>0:
				var b := first+(j-1)*width+i-1
				triangles.append_array(PackedInt32Array([b,b+1,b+width,b+1,b+width+1,b+width]))
	# Same silhouette and pose, with fewer intermediate rings at a distance.
	for key:float in levels:
		var coarse:PackedInt32Array=levels[key]
		var jump:=2 if key<.012 else (3 if key<.025 else 4)
		var stride:=1 if key<.012 else (2 if key<.025 else 3)
		if shell:stride+=1 if key<.025 else 2
		for y in range(0,rows.size()-1,stride):
			var next_y:=mini(y+stride,rows.size()-1)
			for x in range(0,steps,jump):
				var p:=first+y*width+x
				var b:=p+mini(jump,steps-x)
				var off:=(next_y-y)*width
				coarse.append_array(PackedInt32Array([p,b,p+off,b,b+off,p+off]))
		levels[key]=coarse
	# Cross-derivatives give smooth rings and retain the actual folds in the normals.
	for j in rows.size():
		for i in width:
			var idx := first+j*width+i
			var prev := idx-1 if i>0 else (idx if apron else idx+steps-1)
			var next := idx+1 if i<steps else (idx if apron else idx-steps+1)
			var horizontal := vertices[next]-vertices[prev]
			var vertical := vertices[mini(idx+width,first+(rows.size()-1)*width+i)]-vertices[maxi(idx-width,first+i)]
			var n := vertical.cross(horizontal).normalized()
			if n.length_squared()<.2: n=Vector3.UP if j==0 else Vector3.DOWN
			normals[idx]=n
