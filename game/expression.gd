extends RefCounted
## Near field facial performance, driven by the actual line and by hand contact.
## Time is advanced by the same clock as the skeleton. No wall clock animation.
const Faces:=preload("res://faces.gd")
const Rig:=preload("res://rig.gd")
const N_DYNAMIC:=14
# Width at the jaw, chin, cheek projection, eye separation, bridge, nose
# width, lower face, mouth, slight left/right differences. Centred at zero.
const PROFILES:=[
	[.88,.0,.18,-.22,.41,.69,-.26,.61,-.27],
	[-.78,-.42,.46,.49,-.12,-.58,-.28,-.38,.15],
	[-.32,.81,.9,-.21,.95,.52,.64,.36,-.59],
	[.58,-.43,-.74,.38,.29,.15,-.58,.45,.41],
	[.38,.25,.56,-.25,-.03,.55,-.2,.61,.23],
	[-.63,.48,-.27,.29,.57,.04,.53,-.41,-.61],
	[.76,.47,.55,.46,.38,.76,-.12,.72,.48],
	[-.5,-.51,-.64,-.26,.08,-.6,-.51,.28,-.29],
	[-.48,.61,.48,.1,-.89,-.62,.3,-.62,.14],
	[.51,.23,.53,.61,-.58,.21,-.12,-.74,.61],
	[.98,-.34,-.41,-.19,-.4,.68,-.7,.31,.13],
	[-.44,.53,.19,.21,.77,-.21,.4,.1,-.59]]
var rng:=RandomNumberGenerator.new()
var shape:=PackedFloat32Array()
var value:=PackedFloat32Array()
var seed_phase:=0.
var asym:=.0
var elapsed:=0.
var mouth:=0.
var blink_clock:=0.
var blink_delay:=0.
var next_focus:=0.
var eyes:=Vector2.ZERO
var look:=Vector2.ZERO
var syllables:Array[Vector4]=[]
var syllable_time:=0.
var energy_curve:=PackedByteArray()
var pointer:=0
var duration:=0.
var emotion:=Vector3.ZERO
var tone:=Vector3.ZERO
var speech:=0.
var age:=0.
var meal_wait:=.0
var eating:=false
var stress:=0.

func create(mesh:MeshInstance3D,id:int,phase:float)->void:
	seed_phase=phase
	rng.seed=137873+int(phase*3910173)+518449*id
	blink_clock=rng.randf_range(.25,3.7)
	blink_delay=rng.randf_range(.006,.019)
	next_focus=rng.randf_range(.1,.79)
	value.resize(N_DYNAMIC)
	var mat:ShaderMaterial=mesh.material_override
	var base_age:float=mat.get_shader_parameter("age")
	age=clampf(base_age+rng.randf_range(-.17,.194),.02,.99)
	mat.set_shader_parameter("age",age)
	mat.set_shader_parameter("skin_tint",Vector3(rng.randf_range(.83,1.07),rng.randf_range(.82,1.02),rng.randf_range(.85,1.11)))
	for i in PROFILES[id].size():
		var control:=float(PROFILES[id][i])
		var variability:=.15 if id==4 else .735
		shape.append(clampf(control*(1.-variability*.44)+rng.randf_range(-variability,variability),-.987,.987))
	asym=shape[8]
	apply_identity(mesh)

func apply_identity(mesh:MeshInstance3D)->void:
	var total:int=mesh.mesh.get_blend_shape_count()
	var offset:int=total-shape.size()
	if total>0 and mesh.mesh.get_blend_shape_name(total-1)==&"PinchOpen":offset-=1
	if offset!=0 and offset!=N_DYNAMIC:return
	for j in shape.size():
		mesh.set_blend_shape_value(offset+j,shape[j])
	for j in offset:mesh.set_blend_shape_value(j,value[j])

func fit_to(seconds:float)->void:
	var k:=seconds/maxf(.15,duration-.33)
	for i in syllables.size():
		var s:=syllables[i]
		syllables[i]=Vector4(s.x*k,s.y*k,s.z,s.w)
	duration=seconds

func cue(text:String)->void:
	energy_curve=PackedByteArray()
	syllables.clear()
	pointer=0
	syllable_time=.0
	duration=.156
	emotion=Vector3.ZERO
	if text.is_empty():return
	if text.contains("？") or text.contains("?"):emotion.x=.81
	for word:String in ["断","别","冷","危险","没了","小心","失踪","找不到","赶紧","封","停","坏","要命","！","等不"]:
		if text.contains(word):emotion.y=maxf(emotion.y,.81)
	for word:String in ["谢","好","放心","您","来了","回来","对了","吃","暖","热汤","尝","慢走","辛苦","帮我"]:
		if text.contains(word):emotion.z=maxf(emotion.z,.76)
	var accent:=.8
	for letter in text:
		if "。！？……!?".contains(letter):
			duration+=.43
			accent=1.
			continue
		if "、，,：；— \n".contains(letter):
			duration+=.231
			accent=.76
			continue
		if "「」“”‘’".contains(letter):continue
		var closed:="不白没帮别面包妈买门补碰马北铺办卖每忙明边".contains(letter)
		var round_lip:="我过都路水住出多回冷风送有走物火炉工给同好坐后屋用".contains(letter)
		var wide:="也你已现别天些别谢给街米几一点新修西里吃边去器见气谁".contains(letter)
		var stress:=.32 if "的了啊着得子和在是就".contains(letter) else (accent+.335)
		var span:=rng.randf_range(.157,.227)+.027*stress+.016*age
		var intensity:=rng.randf_range(.39,.75)+.129*stress-.118*float(round_lip or wide)
		var vowel:=.92 if round_lip else (-.77 if wide else .0)
		syllables.append(Vector4(duration,span,intensity,vowel+4.*float(closed)))
		duration+=span
		accent*=.68

func _gesture()->Vector4:
	while pointer<syllables.size() and syllable_time>syllables[pointer].x+syllables[pointer].y*1.31:
		pointer+=1
	var out:=Vector4.ZERO
	for j in range(pointer,mini(pointer+3,syllables.size())):
		var s:=syllables[j]
		var t:=(syllable_time-s.x)/s.y
		if t<-.35 or t>1.31:continue
		var closure:=s.w>2.
		var vowel:=s.w-4.*float(closure)
		var wave:=smoothstep(.075 if closure else -.26,.47,t)*(1.-smoothstep(.57,1.32,t))
		var lip:=smoothstep(-.32,.29,t)*(1.-smoothstep(.65,1.25,t))
		if closure:out.w=maxf(out.w,smoothstep(-.35,-.04,t)*(1.-smoothstep(.02,.32,t)))
		out.x=maxf(out.x,s.z*wave)
		out.y=maxf(out.y,lip*vowel*.85)
		out.z=maxf(out.z,lip*-vowel*.8)
	return out

static func _blink(t:float)->float:
	return smoothstep(-.088,-.006,t)*(1.-smoothstep(.017,.15,t))

func step(mesh:MeshInstance3D,skeleton:Skeleton3D,dt:float,job:String,engaged:bool,attention:Vector2)->void:
	elapsed+=dt
	syllable_time+=dt
	blink_clock-=dt
	if blink_clock<-.192:
		blink_clock=rng.randf_range(1.86,5.39) if rng.randf()>.089 else .172
	if engaged and duration>.46 and syllable_time-dt<=duration and syllable_time>duration:blink_clock=minf(blink_clock,.148)
	next_focus-=dt
	var eating_now:=job in ["dine","eat","supper","savour"]
	if next_focus<0.:
		next_focus=rng.randf_range(.33,1.85)
		var amp:=.00056 if engaged else .00181
		look=Vector2(rng.randfn(.0,amp),rng.randfn(.0,amp*.62)).limit_length(.00266)
	var bias:=Vector2(attention.x,-attention.y)*.00268
	if not engaged and job in ["stir","repair","photo","clipboard","tend"]:bias.y-=.00162
	if eating_now and not engaged:bias.y-=.0012
	eyes=eyes.lerp((look+bias).limit_length(.0033),1.-exp(-dt*37.))
	var cue_active:=engaged and syllable_time<duration+.41
	var idle:=sin(elapsed*1.29+seed_phase*7.11)+.43*sin(.892*elapsed-seed_phase)
	var effort:=.083 if job in ["stir","repair","dine","eat","supper","savour","tend"] else .0
	var salience:=.34+.66*smoothstep(duration-.86,duration,syllable_time)
	var target_tone:=emotion*Vector3(salience,1.,1.) if cue_active else Vector3.ZERO
	target_tone.y=maxf(target_tone.y,stress)
	target_tone.x=maxf(target_tone.x,.38*stress)
	tone=tone.lerp(target_tone,1.-exp(-dt*4.8))
	var viseme:=_gesture() if cue_active else Vector4.ZERO
	var aperture:=viseme.x*(1.-.89*viseme.w)
	if cue_active and not energy_curve.is_empty():
		# Anticipate by 40 ms to compensate for damped jaw motion. Keep
		# consonant closures and vowel shapes, let the recording dictate rests.
		var t:=(syllable_time+.04)*50.
		var i:=floori(t)
		var energy:=0.
		if i<energy_curve.size():
			energy=lerpf(energy_curve[i],energy_curve[mini(i+1,energy_curve.size()-1)],t-i)/255.
		viseme.y*=energy
		viseme.z*=energy
		aperture=energy*(.58+.47*viseme.x)*(1.-.89*viseme.w)
	var chew:=.0
	if eating_now and not engaged:
		var progress:=-skeleton.get_bone_pose_rotation(Rig.L_FINGERS).get_euler().z/.63
		var lift:=smoothstep(.762,.97,progress)
		if eating and lift<.47:
			meal_wait=1.33
			eating=false
		if lift>.8:eating=true
		meal_wait=maxf(.0,meal_wait-dt)
		chew=sin(meal_wait*9.91)*smoothstep(.0,.34,meal_wait)
		aperture=.78*lift+.089*(1.+chew)*smoothstep(.0,.29,meal_wait)
		viseme.y=.46*lift
		viseme.w=.16*(1.-chew)*smoothstep(.0,.34,meal_wait)
	mouth=lerpf(mouth,aperture,1.-exp(-dt*22.))
	var jaw:=Quaternion(Vector3.RIGHT,mouth*.157)*Quaternion(Vector3.BACK,.012*chew)
	skeleton.set_bone_pose_rotation(Rig.JAW,jaw)
	if mesh.mesh.get_blend_shape_count()<Faces.SHAPES.size():return
	var blink_a:=_blink(-blink_clock)
	var blink_b:=_blink(-blink_clock-blink_delay)
	var narrow:=.07+age*.19+effort+.159*tone.y+.19*tone.z+.038*idle
	var raise_brow:=.112+.078*idle+.48*tone.x+.16*tone.y+.083*mouth
	var smile:=.026+.037*idle+.586*tone.z*(1.-.7*tone.y)
	var params:=PackedFloat32Array([
		blink_a,blink_b,narrow*(1.-maxf(blink_a,blink_b)),
		raise_brow,raise_brow*(.67+asym*.42),raise_brow*(.74-asym*.42),
		effort*1.34+.691*tone.y+.042*(1.-idle),smile*(.91+asym*.29),smile*(.91-asym*.29),
		viseme.w+.05*(1.-mouth),viseme.y,viseme.z,mouth*.7,.41*tone.y+.031*(1.-idle)])
	for j in N_DYNAMIC:
		var weight:=1. if j<2 else 1.-exp(-dt*(25. if j in [9,10,11,12] else 11.))
		var target:=lerpf(value[j],clampf(params[j],.0,1.),weight)
		if absf(target-value[j])>.00065 or (params[j]==0. and value[j]>.0):
			value[j]=.0 if target<.00032 else target
			mesh.set_blend_shape_value(j,value[j])
	var material:ShaderMaterial=mesh.material_override
	material.set_shader_parameter("look_shift",eyes)
	material.set_shader_parameter("lids",Vector2(blink_a,blink_b))
