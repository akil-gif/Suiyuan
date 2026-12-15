extends Node3D
const Kit = preload("res://kit.gd")
var env := Environment.new()
var key := DirectionalLight3D.new()
var clouds := ShaderMaterial.new()
var flakes := preload("res://snowfall.gd").new()
var wind := AudioStreamPlayer.new()
var machinery := AudioStreamPlayer.new()
var boots := AudioStreamPlayer.new()
var dice := RandomNumberGenerator.new()
var mute := false
var playing := false
var cold := 0.3
var underground := false
var clock := 0.
var tick := 0.
var lens:=CanvasLayer.new()
var polish:=ShaderMaterial.new()

var optics:=CameraAttributesPractical.new()
var subject:=6.
var focal_distance:=6.
var meter_time:=0.
var optical:=false
var last_eye:=Vector3.ZERO
var last_axis:=Vector3.ZERO

func focus_mode(camera:Camera3D,enabled:bool)->void:
	optical=enabled
	camera.attributes=optics if enabled else null
	if enabled:
		optics.dof_blur_near_enabled=false
		optics.dof_blur_far_enabled=true
		optics.dof_blur_far_transition=22.
		meter_time=0.
		last_axis=Vector3.ZERO

# Use optical depth from scene geometry, with a long settling time for brief
# occlusions. The player and passers-by cannot drag focus off the street.
func focus(camera:Camera3D,dt:float,cut:bool=false)->void:
	if not optical:return
	var eye:=camera.global_position
	var axis:=-camera.global_basis.z
	meter_time-=dt
	var jump:=cut or last_eye.distance_squared_to(eye)>6.25 or last_axis.dot(axis)<.68
	if jump or meter_time<=0.:
		meter_time=.146
		var query:=PhysicsRayQueryParameters3D.create(eye,eye+axis*16.,1)
		if camera.get_parent() is CollisionObject3D:
			query.exclude=[camera.get_parent().get_rid()]
		var hit:=camera.get_world_3d().direct_space_state.intersect_ray(query)
		var depth:=13.5 if hit.is_empty() else eye.distance_to(hit.position)
		var target:=clampf(depth,1.3,10.)
		if jump or absf(target-subject)>.22:subject=target
	last_axis=axis
	last_eye=eye
	focal_distance=subject if jump else lerpf(focal_distance,subject,1.-exp(-dt*3.3))
	var near_subject:=1.-smoothstep(1.5,5.7,focal_distance)
	var tight:=1.-smoothstep(19.,54.,camera.fov)
	optics.dof_blur_far_distance=focal_distance+lerpf(4.1,.87,near_subject)-tight*.34
	optics.dof_blur_far_transition=lerpf(41.,7.8,near_subject)*(1.-.58*tight)
	optics.dof_blur_amount=.005+.031*near_subject+.030*tight
	optics.dof_blur_far_enabled=near_subject>.01 or tight>.05

func sample_mode(viewport: Viewport, low: bool, cinema:bool=false) -> void:
	var full:=RenderingServer.get_current_rendering_method()=="forward_plus"
	viewport.use_taa=full and cinema
	viewport.msaa_3d=Viewport.MSAA_DISABLED
	viewport.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED if cinema else (Viewport.SCREEN_SPACE_AA_SMAA if full and not low else Viewport.SCREEN_SPACE_AA_FXAA)
	if full:
		env.tonemap_mode=Environment.TONE_MAPPER_AGX if cinema else Environment.TONE_MAPPER_ACES
		env.tonemap_agx_white=13.7
		env.tonemap_agx_contrast=1.39
		env.tonemap_exposure=1.061 if cinema else .907
		env.ssil_enabled=cinema
		env.ssil_radius=2.26
		env.ssil_normal_rejection=.9
		env.ssil_intensity=.89
		env.ssil_sharpness=.965
		env.ssr_max_steps=78 if cinema else 36
		env.ssr_depth_tolerance=.142
		env.ssao_intensity=2.37 if cinema else 2.12
		env.ssao_radius=.485 if cinema else .74
		env.ssao_detail=.94
		env.ssao_power=1.66
		env.ssao_light_affect=.57
		env.volumetric_fog_temporal_reprojection_amount=.782 if cinema else .653
		env.glow_intensity=.291 if cinema else .324
		env.glow_hdr_threshold=1.09 if cinema else 1.32
		viewport.positional_shadow_atlas_size=4096 if cinema else (1024 if low else 2048)
	viewport.use_debanding=full and not low
	polish.set_shader_parameter("sharpening",.079 if cinema else .037)
	lens.visible=not low
	flakes.budget(low,viewport.use_taa)


func setup() -> void:
	dice.seed = 674
	var we := WorldEnvironment.new()
	var atmosphere := Sky.new()
	var noise := FastNoiseLite.new()
	noise.frequency = 0.017
	noise.fractal_octaves = 6
	noise.seed = 9940
	var field := noise.get_seamless_image(512,512)
	field.generate_mipmaps()
	clouds.shader = preload("res://clouds.gdshader")
	clouds.set_shader_parameter("clouds",ImageTexture.create_from_image(field))
	atmosphere.sky_material = clouds
	atmosphere.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = atmosphere
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.tonemap_exposure = .926
		env.tonemap_white = 5.6
		env.ssao_enabled = true
		env.ssao_radius = .84
		env.ssao_intensity = 2.48
		env.ssao_power = 1.78
		env.ssao_detail = .79
		env.ssao_light_affect = .57
		env.ssr_enabled = true
		env.ssr_max_steps = 36
		env.glow_enabled = true
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		env.glow_intensity = .336
		env.glow_hdr_threshold = 1.25
		env.glow_hdr_scale = 1.19
		env.volumetric_fog_enabled = true
		env.volumetric_fog_length = 64.
		env.volumetric_fog_detail_spread = 2.52
		env.volumetric_fog_sky_affect = .027
		env.volumetric_fog_ambient_inject = .265
		env.volumetric_fog_anisotropy = .325
		env.volumetric_fog_albedo = Color("a9bfd2")
		env.volumetric_fog_temporal_reprojection_amount = .782
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 6.8
	env.fog_depth_curve = 1.075
	env.fog_light_color = Color("819fb6")
	env.fog_aerial_perspective = .095
	env.fog_sky_affect = 0.08
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.016
	env.adjustment_saturation = .956
	we.environment = env
	add_child(we)
	lens.layer=1
	add_child(lens)
	var rect:=ColorRect.new()
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	polish.shader=preload("res://finish.gdshader")
	rect.material=polish
	lens.add_child(rect)
	sample_mode(get_viewport(),false)
	# The diffuse winter key comes from beyond the wall, edging shoulders,
	# snowy roof lines and puddles while the practicals light the faces.
	key.light_color = Color("bdd9f7")
	key.rotation_degrees = Vector3(-46,-161,0)
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	key.directional_shadow_max_distance = 83.
	key.directional_shadow_split_1 = .115
	key.directional_shadow_split_2 = .28
	key.directional_shadow_split_3 = .566
	key.directional_shadow_blend_splits = true
	key.shadow_bias = .047
	key.shadow_normal_bias = 1.13
	key.shadow_blur = 1.5
	key.light_volumetric_fog_energy = .61
	add_child(key)
	add_child(flakes)
	flakes.setup()
	for sound in [boots,wind,machinery]:
		add_child(sound)
		sound.volume_db = -60
	boots.stream = _wave(0)
	wind.stream = _wave(1)
	machinery.stream = _wave(2)
	if DisplayServer.get_name()!="headless" and AudioServer.get_driver_name()!="Dummy":
		wind.play()
		machinery.play()

func _wave(kind: int) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	var rate := 16000
	var count := 3040 if kind == 0 else rate*6
	var pcm := PackedByteArray()
	pcm.resize(count*2)
	var lo := 0.0
	var slow := 0.0
	for i in count:
		var t := float(i)/rate
		var rng := dice.randf_range(-1.,1.)
		lo = lerpf(lo,rng,0.10)
		slow = lerpf(slow,rng,0.017)
		var sample := 0.0
		match kind:
			0:
				sample = (lo + sin(t*413.)*.2 + rng*.08) * exp(-t*23.) + 0.53*lo*exp(-absf(t-.088)*70)
			1:
				sample = (slow*2.7 + lo*.23)*(.72+.18*sin(t*PI)+.12*sin(t*TAU/6))
			2:
				sample = .12*sin(TAU*t*47)+.08*sin(TAU*t*94)+slow*.37+.04*sin(TAU*t*141.5)
		pcm.encode_s16(i*2, int(clampf(sample,-1,1)*29800))
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = pcm
	if kind != 0:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = count
	return w

func step(run: bool) -> void:
	if not mute and playing and AudioServer.get_driver_name()!="Dummy":
		boots.pitch_scale = dice.randf_range(.84,1.10)*(0.78 if underground else 1.)
		boots.volume_db = -15 if run else -19
		boots.play()

func update(player: Vector3, storm: float, power: float, elapsed: float, dt: float) -> void:
	underground = player.y < -3.
	cold = storm
	clock += dt
	var wind_gain := -58. if mute or not playing or underground else -27.+cold*12
	var hum := -58. if mute or not playing else (-18. if underground else -30.+10*(1-clampf(player.length()/65.,0.,1.)))
	wind.volume_db = move_toward(wind.volume_db,wind_gain,dt*38)
	machinery.volume_db = move_toward(machinery.volume_db,hum,dt*38)
	flakes.visible = not underground
	if not underground:flakes.fall(dt,cold,power)
	tick -= dt
	if tick>0 and key.visible==not underground:
		return
	tick = .28
	key.visible = not underground
	var day := (.5+.5*cos((1060+elapsed/3.-840)*TAU/1440.))
	var sunlight := clampf(day*1.17,.09,1.)
	var library:=preload("res://workshop.gd")
	if library.materials.has("Snowbank"):library.materials["Snowbank"].set_shader_parameter("storm",cold)
	clouds.set_shader_parameter("chill",cold)
	clouds.set_shader_parameter("daylight",sunlight)
	env.volumetric_fog_density = .0023 if underground else .0036+.0051*cold
	env.fog_depth_end = 102. if underground else 164.-68.*cold
	env.fog_density = .46 if underground else .84+.12*cold
	env.fog_light_energy = .115 if underground else .162+sunlight*.263
	env.ambient_light_color = Color("777980") if underground else Color("afc4d9")
	env.ambient_light_energy = .32 if underground else .139+sunlight*.291
	key.light_energy = (.43+1.17*sunlight)*(1.-cold*.562)
	preload("res://highlands.gd").update(sunlight,cold)
	Kit.set_heat(power)
	preload("res://workshop.gd").power(power)

func _exit_tree() -> void:
	for emitter in [wind,machinery,boots]:
		emitter.stop()
		emitter.stream=null
