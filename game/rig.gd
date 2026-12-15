extends RefCounted
## The skeleton and the tracks use the same root space (+Z forward).
## Raw ASF and AMC files are never read by the game.
const BASE:="res://motion/"
const FORMAT:=(Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
enum { HIPS, SPINE, CHEST, NECK, HEAD, JAW,
	L_THIGH,L_SHIN,L_FOOT,L_TOE,L_COLLAR,L_ARM,L_FOREARM,L_HAND,L_FINGERS,
	R_THIGH,R_SHIN,R_FOOT,R_TOE,R_COLLAR,R_ARM,R_FOREARM,R_HAND,R_FINGERS }
static var rig:Array=[]
static var clips:Dictionary={}
static var library:AnimationLibrary
static var positions:=PackedVector3Array()
static var skin:Skin
static var slot:Dictionary={}
static var tiers:Dictionary={}

static func load_library()->void:
	if library:return
	var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(BASE+"clips.json"))
	rig=spec.rig
	clips=spec.clips
	library=AnimationLibrary.new()
	skin=Skin.new()
	for i in rig.size():
		var p:Array=rig[i].at
		positions.append(Vector3(p[0],p[1],p[2]))
		slot[rig[i].name]=i
		skin.add_bind(i,Transform3D(Basis.IDENTITY,-positions[i]))
	for key:String in clips:
		var info:Dictionary=clips[key]
		var buf:=FileAccess.get_file_as_bytes(BASE+key+".pose").to_float32_array()
		var stride:=3+4*rig.size()
		var frames:=int(info.frames)
		assert(buf.size()==stride*frames,key)
		var a:=Animation.new()
		a.length=info.length
		a.step=a.length/(frames-1)
		a.loop_mode=Animation.LOOP_LINEAR
		var move:=a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(move,NodePath("Skeleton3D:Hips"))
		for j in frames:
			var k:=j*stride
			a.position_track_insert_key(move,a.length*j/(frames-1),Vector3(buf[k],buf[k+1],buf[k+2]))
		for i in rig.size():
			var track:=a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(track,NodePath("Skeleton3D:"+rig[i].name))
			for j in frames:
				var k:=j*stride+3+4*i
				var q:=Quaternion(buf[k],buf[k+1],buf[k+2],buf[k+3]).normalized()
				a.rotation_track_insert_key(track,a.length*j/(frames-1),q)
		library.add_animation(key,a)

# Reducing only the index buffer leaves the skinning compute pass processing
# every source vertex. Compact all vertex streams together for distant actors.
static func model(a:Array,levels:Dictionary,expressions:Dictionary={},moving:int=0)->ArrayMesh:
	var full:=ArrayMesh.new()
	var shapes:Array[Array]=[]
	if not expressions.is_empty():
		full.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
		for key:String in expressions:
			full.add_blend_shape(key)
			shapes.append(expressions[key])
	full.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,shapes,levels,FORMAT)
	var list:Array[ArrayMesh]=[full]
	for key:float in levels:
		var source:PackedInt32Array=levels[key]
		var ids:=PackedInt32Array()
		var remap:=PackedInt32Array()
		var idx:=PackedInt32Array()
		remap.resize(a[Mesh.ARRAY_VERTEX].size())
		remap.fill(-1)
		idx.resize(source.size())
		for j in source.size():
			var v:=source[j]
			if remap[v]<0:
				remap[v]=ids.size()
				ids.append(v)
			idx[j]=remap[v]
		var data:Array=[]
		data.resize(Mesh.ARRAY_MAX)
		for stream in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
			if a[stream]==null:continue
			var original=a[stream]
			var out=original.slice(0,ids.size())
			for j in ids.size():out[j]=original[ids[j]]
			data[stream]=out
		data[Mesh.ARRAY_INDEX]=idx
		weights(data,a[Mesh.ARRAY_TEX_UV2]==null)
		var lower:=ArrayMesh.new()
		# Keep the nine individual facial proportions at every distance. Only
		# the performance (lids, lips, cheeks and brows) is near-field only.
		var minimal:Array[Array]=[]
		if not shapes.is_empty():
			lower.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
			for i in range(moving,shapes.size()):
				lower.add_blend_shape(full.get_blend_shape_name(i))
				var target:Array=[]
				target.resize(Mesh.ARRAY_MAX)
				for attr:int in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
					var basis:PackedVector3Array=shapes[i][attr]
					var reduced:=PackedVector3Array()
					reduced.resize(ids.size())
					for j in ids.size():reduced[j]=basis[ids[j]]
					target[attr]=reduced
				minimal.append(target)
		lower.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,minimal,{},FORMAT)
		list.append(lower)
	tiers[full.get_instance_id()]=list
	return full

static func bind(rig_node:Skeleton3D)->void:
	load_library()
	for i in rig.size():
		rig_node.add_bone(rig[i].name)
		var parent:=int(rig[i].parent)
		var pos:=positions[i]
		if parent>=0:
			rig_node.set_bone_parent(i,parent)
			pos-=positions[parent]
		rig_node.set_bone_rest(i,Transform3D(Basis.IDENTITY,pos))
	rig_node.reset_bone_poses()

static func weights(arrays:Array,face:bool=false)->void:
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var ns:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var tags:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var bone:=PackedInt32Array()
	var weight:=PackedFloat32Array()
	bone.resize(verts.size()*4)
	weight.resize(verts.size()*4)
	for i in verts.size():
		var p:=verts[i]
		var c:=tags[i]
		var a:=HIPS
		var b:=SPINE
		var w:=0.
		if face:
			var region:=roundi(c.r*16.)
			if region==10 or region==11:
				a=L_FOREARM if region==10 else R_FOREARM
				b=a+1
				w=1.-smoothstep(.868,.938,p.y)
			elif region==14 or region==15:
				a=HEAD
				b=JAW
				w=1. if region==14 else .76
			elif region==0:
				a=HEAD
				b=JAW
				w=c.b*.897
				if p.y<1.495 and p.z<.139:
					a=NECK
					b=HEAD
					w=smoothstep(1.437,1.494,p.y)
			else:
				a=HEAD
				b=HEAD
		else:
			var part:=roundi(c.g*8.)
			if part==1 or part==2:
				var off:=0 if part==1 else R_THIGH-L_THIGH
				if p.y>.757:
					a=HIPS
					b=L_THIGH+off
					w=1.-smoothstep(.776,.914,p.y)
				elif p.y>.269:
					a=L_THIGH+off
					b=L_SHIN+off
					w=1.-smoothstep(.411,.586,p.y)
				elif p.y>.089:
					a=L_SHIN+off
					b=L_FOOT+off
					w=1.-smoothstep(.112,.209,p.y)
				else:
					a=L_FOOT+off
					b=L_TOE+off
					w=smoothstep(.13,.215,p.z)
			elif part==3 or part==4:
				var off:=0 if part==3 else R_ARM-L_ARM
				if p.y>1.296:
					a=L_COLLAR+off
					b=L_ARM+off
					w=1.-smoothstep(1.302,1.466,p.y)+.26*smoothstep(.156,.235,absf(p.x))
				elif p.y>1.017:
					a=L_ARM+off
					b=L_FOREARM+off
					w=1.-smoothstep(1.074,1.245,p.y)
				elif p.y>.861:
					a=L_FOREARM+off
					b=L_HAND+off
					w=1.-smoothstep(.875,.947,p.y)
				else:
					a=L_HAND+off
					b=L_FINGERS+off
					w=1.-smoothstep(.793,.85,p.y)
			elif part==6:
				a=CHEST
				b=NECK
				w=.49*smoothstep(1.396,1.54,p.y)
			elif p.y>1.388:
				a=CHEST
				b=NECK
				w=.45*smoothstep(1.387,1.523,p.y)
			elif p.y>1.038:
				a=SPINE
				b=CHEST
				w=smoothstep(1.038,1.266,p.y)
			else:
				a=HIPS
				b=SPINE
				w=smoothstep(.869,1.034,p.y)
		w=clampf(w,0.,1.)
		bone[4*i]=a
		bone[4*i+1]=b
		weight[4*i]=1.-w
		weight[4*i+1]=w
	arrays[Mesh.ARRAY_BONES]=bone
	arrays[Mesh.ARRAY_WEIGHTS]=weight
	# Keep the material attached to the cloth even while the limbs turn.
	arrays[Mesh.ARRAY_CUSTOM0]=verts.to_byte_array().to_float32_array()
	arrays[Mesh.ARRAY_CUSTOM1]=ns.to_byte_array().to_float32_array()
