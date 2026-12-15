extends RefCounted
const Kit=preload("res://kit.gd")
const RING_SECTORS:=12
static var rock:ShaderMaterial

static func update(light:float,cold:float)->void:
	if rock:
		rock.set_shader_parameter("daylight",light)
		rock.set_shader_parameter("snowfall",cold)

static func raise_peaks(host:Node3D)->void:
	if not rock:
		rock=ShaderMaterial.new()
		rock.shader=preload("res://highlands.gdshader")
		Kit.bind_maps(rock,"cliff","rock_face_03")
		rock.set_shader_parameter("powder",Kit.texture("snow_03","Diffuse"))
	for layer in 2:
		_range(host,layer)

# Each radial section intersects both neighbouring sections at identical
# world-space coordinates. The two ridges form the near foothills and far peaks.
static func _range(host:Node3D,layer:int)->void:
	var bands:=89 if layer==0 else 132
	var segments:=RING_SECTORS*bands
	var rows:=31 if layer==0 else 44
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var meta:=PackedColorArray()
	points.resize(segments*rows)
	normals.resize(segments*rows)
	meta.resize(segments*rows)
	var soil:=FastNoiseLite.new()
	soil.seed=60931+layer*72
	soil.frequency=.011
	soil.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	soil.fractal_octaves=6
	soil.fractal_gain=.431
	soil.domain_warp_enabled=true
	soil.domain_warp_amplitude=6.5
	soil.domain_warp_frequency=.015
	var fold:=FastNoiseLite.new()
	fold.seed=3311+layer
	fold.frequency=.018
	fold.fractal_type=FastNoiseLite.FRACTAL_RIDGED
	fold.fractal_octaves=5
	fold.noise_type=FastNoiseLite.TYPE_SIMPLEX
	for j in segments:
		var theta:=TAU*j/segments
		var dir:=Vector3(sin(theta),0.,cos(theta))
		var ridge:=dir*(342.+194.*layer)
		var jitter:=soil.get_noise_2d(ridge.x*.258,ridge.z*.258)
		var height:=maxf(37.,68.+layer*58.+jitter*(76.+layer*47.)+11.*sin(7.*theta+layer)+8.*cos(theta*13.))
		var reach:=174.+layer*76.+jitter*31.
		for i in rows:
			var t:=float(i)/(rows-1)
			var v:=dir*((215.+layer*141.)+reach*t)
			var roll:=soil.get_noise_2d(v.x,v.z)
			var fluting:=fold.get_noise_2d(v.x*.77,v.z*.77)
			var striation:=fold.get_noise_2d(ridge.x*.43+v.x*.25,ridge.z*.43+v.z*.25)
			var slope:=smoothstep(.0,.81,t)*(1.-smoothstep(.81,1.,t)*.43)
			v.y=-16.+slope*(height+4.)+minf(1.,t*2.21)*((26.+layer*9.)*roll+9.7*fluting+12.8*striation)
			v+=dir*roll*4.
			var index:=j*rows+i
			points[index]=v
			meta[index]=Color(.5+.5*fluting,.5+.5*roll,.5+.5*striation,1.)
	for j in segments:
		for i in rows:
			var along:=points[((j+1)%segments)*rows+i]-points[posmod(j-1,segments)*rows+i]
			var rise:=points[j*rows+mini(rows-1,i+1)]-points[j*rows+maxi(i-1,0)]
			normals[j*rows+i]=rise.cross(along).normalized()
	var idx:=PackedInt32Array()
	for j in bands:
		for i in rows-1:
			var a:=j*rows+i
			idx.append_array(PackedInt32Array([a,a+rows,a+1,a+rows,a+rows+1,a+1]))
	for part in RING_SECTORS:
		var start:=part*bands*rows
		var end:=start+(bands+1)*rows
		var vc:=points.slice(start,end)
		var nc:=normals.slice(start,end)
		var cc:=meta.slice(start,end)
		if part==RING_SECTORS-1:
			vc.append_array(points.slice(0,rows))
			nc.append_array(normals.slice(0,rows))
			cc.append_array(meta.slice(0,rows))
		var arrays:Array=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vc
		arrays[Mesh.ARRAY_NORMAL]=nc
		arrays[Mesh.ARRAY_COLOR]=cc
		arrays[Mesh.ARRAY_INDEX]=idx
		var geo:=ArrayMesh.new()
		geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var piece:=MeshInstance3D.new()
		piece.mesh=geo
		piece.material_override=rock
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(piece)
