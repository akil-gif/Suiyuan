extends Node3D

const City := preload("res://city.gd")
const Market := preload("res://market.gd")
const Subway := preload("res://subway.gd")
const Kit := preload("res://kit.gd")
const Walker := preload("res://walker.gd")
const Weather := preload("res://climate.gd")
const Residents := preload("res://life.gd")
const HUD := preload("res://overlay.gd")
const START := Vector3(8.755,0,116.273)
const START_YAW := .1124
const START_PITCH := .1312
const POST := {
	"noodle":Vector3(11.74,0,112.28),"repair":Vector3(.60,0,105),
	"rail":Vector3(-94,0,14),"east":Vector3(94,0,14),
	"farm":Vector3(17,30,32),"core":Vector3(0,30,16),"below":Vector3(-2.85,-9,54)}
const LIFTS := {
	"south":[Vector3(0,0,129.65),Vector3(0,-9,72.43),0.,"换乘站  /  下行"],
	"hall":[Vector3(0,-9,74.65),Vector3(0,0,127.25),0.,"南门集市  /  上行"],
	"glass":[Vector3(-5.7,30,27.35),Vector3(0,-9,35.72),PI,"换乘站  /  下行"],
	"north":[Vector3(0,-9,33.35),Vector3(-5.7,30,29.4),PI,"内城温室  /  上行"]}
const PEOPLE := {"rail":[Color("b35b26"),.37],"east":[Color("694c39"),-.41],
	"farm":[Color("496d63"),.067],"core":[Color("414d64"),-.36],"below":[Color("9a583b"),1.57]}
var city := City.new()
var market := Market.new()
var station := Subway.new()
var weather := Weather.new()
var player := Walker.new()
var life := Residents.new()
var panel := HUD.new()
var watch:=preload("res://patrol.gd").new()
var neighbours:=preload("res://neighbours.gd").new()
var hands:=preload("res://hands.gd").new()
var goods:=preload("res://loose_goods.gd").new()
var layer := CanvasLayer.new()
var arrivals := Node3D.new()
var sleepers: Array[Node3D] = []
var local_lights: Dictionary = {}
var topic := ""
var talking := ""
var board_time := 0.
var save_time := 0.
var previous_screen := "title"
var started := false
var moving := false
var performance := false
var ui_tick := 0.
var lab := false
var jumping := false
var is_built := false
var pending := ""
var pending_time := 0.
var moved := false
var profile_dir := "user://"
var manual_ok := false

func _ready() -> void:
	lab = lab or OS.get_cmdline_user_args().has("--verify")
	if lab:
		profile_dir=ProjectSettings.globalize_path("res://../tests/checks/") if OS.has_feature("editor") else OS.get_user_data_dir().path_join("verify/")
		DirAccess.make_dir_recursive_absolute(profile_dir)
	else:
		get_tree().auto_accept_quit=false
		get_window().title = "雪线  ·  燧原城"
	add_child(layer)
	layer.layer=5
	layer.add_child(panel)
	panel.pressed.connect(command)
	_flags()
	life.reset(914)
	add_child(city)
	city.build()
	add_child(market)
	market.structures=city.structures
	market.build()
	add_child(station)
	station.build()
	add_child(weather)
	weather.setup()
	weather.flakes.fleet=market.vehicles
	city.structures.shelter(weather.flakes.states)
	city.roads.street.set_shader_parameter("inside",city.structures.rooms)
	add_child(player)
	player.footstep.connect(weather.step)
	city.roads.bind(city,market,player)
	_streets()
	goods.name="Belongings"
	add_child(goods)
	goods.setup(player,city.structures)
	watch.populate(market,player,city.wards.corners)
	market.finish_counter()
	neighbours.name="Neighbours"
	add_child(neighbours)
	neighbours.setup(market,life,player,watch,goods,city.structures)
	hands.name="PlayerArms"
	add_child(hands)
	hands.setup(player,neighbours,city.structures,goods)
	hands.message.connect(func(line:String)->void:panel.flash(line,1.57))
	_prefs()
	is_built=true
	player.warp(START,START_YAW,START_PITCH)
	weather.update(player.position,life.cold,life.power,0.,.2)
	_sync()
	_screen("title")
	if OS.get_cmdline_user_args().has("--verify"):
		if market.actors.size()<150 or watch.patrols.size()!=22 or goods.objects.size()<200 or city.structures.count_doors<140 or not FileAccess.file_exists("res://models/Block_WestInn.syb") or market.vehicles.size()!=3 or not weather.flakes.roofs or not FileAccess.file_exists("res://models/Snowbanks.syb"):
			printerr("FAILED release content")
			get_tree().quit(4)
		else:print("Verified Suiyuan ",market.actors.size()," people, ",market.vehicles.size()," vehicles, ",weather.flakes.states.size()," snowfall layers")

func _streets() -> void:
	var kit:=Kit.new(self)
	for key: String in PEOPLE:
		var job:Array={"rail":[10,3,"clipboard"],"east":[2,2,"photo"],"farm":[1,0,"check"],"core":[0,3,"wait"],"below":[3,0,"listen"]}[key]
		var actor:=market.person(POST[key],PEOPLE[key][0],PEOPLE[key][1],job[0],job[1],job[2])
		if key in ["core","below","farm"]:actor.work_lock=false
		market.assign(key,actor)
		if key!="below":
			var lamp:=OmniLight3D.new()
			lamp.position=POST[key]+Vector3(1.,2.6,1.2)
			lamp.light_color=Color("ffc58a")
			lamp.omni_range=5.7
			add_child(lamp)
			local_lights[key]=lamp
	for j in 12:
		var p := Vector3(-3.09 if j%2==0 else 3.08,-9.,38.+float(j)*2.86)
		if absf(p.z-54.)<3.1: p.x=2.21
		var actor:=market.person(p,Market.COATS[j%8],-1.3 if p.x>0 else 1.46)
		sleepers.append(actor)
		actor.visible=false
	add_child(arrivals)
	var daughter:=market.person(Vector3(95.02,0,14.83),Color("ae3524"),-1.85,11,1,"answer")
	daughter.reparent(arrivals)
	var bag:=Kit.new(arrivals)
	bag.box(Vector3(95.47,.32,14.9),Vector3(.42,.59,.27),Color("993328"))
	bag.box(Vector3(95.47,.68,14.9),Vector3(.16,.04,.05),Color("382624"))
	for i: float in [-1,1]:
		bag.box(Vector3(95.47+.11*i,.32,14.9),Vector3(.033,.61,.28),Color("68402e"))
		bag.box(Vector3(95.47+.074*i,.638,14.9),Vector3(.021,.087,.023),Color("463732"))
	bag.flush()
	arrivals.visible=false
	market.person(Vector3(-91.29,0.,11.096),Market.COATS[0],-1.06,0,3,"look")
	market.person(Vector3(-89.393,0.,11.53),Market.COATS[1],1.31,9,2,"cold")
	market.person(Vector3(-88.583,0.,11.918),Market.COATS[2],-1.681,8,1,"listen")
	for s:float in [-1.,1.]:
		market.person(Vector3(17.*s+3.4,30.,43.105),Market.COATS[4],.028,3 if s>0 else 11,0,"tend")
		market.person(Vector3(17.*s-6.251,30.,41.048),Market.COATS[5],PI,8 if s>0 else 1,2,"sort")
		market.person(Vector3(-4.45,-9.,39.11+13.1*(s+1.)),Market.COATS[1],-1.39,11 if s>0 else 0,0,"wait")
	var ramp_lamps := [Vector3(-8,1.2,140),Vector3(-5.7,30,28),Vector3(0,0,128.43)]
	for j in ramp_lamps.size():
		var p: Vector3=ramp_lamps[j]
		var x_sign := -1 if j==0 else 1
		kit.cyl(p+Vector3(2.99*x_sign,1.16,0),.048,2.32,Color("403e3b"))
		kit.box(p+Vector3(2.99*x_sign,2.12,0),Vector3(2.69,.63,.088),Color("294450"))
		var label:=["南桥  /  内城","温室站  /  B1","南门站  /  B1"][j] as String
		for side: float in [-1.,1.]:
			kit.sign_text(label,p+Vector3(2.99*x_sign,2.13,.053*side),0. if side>0 else PI,.25,Color("f5e0bd"))
	kit.flush()

func _flags() -> void:
	panel.have_save=not _read("auto").is_empty()
	panel.can_load=not _read("hand").is_empty()
	manual_ok=panel.can_load

func _prefs() -> void:
	var cfg:=ConfigFile.new()
	if cfg.load(profile_dir+"view.cfg")==OK:
		var original:=HUD.Quality.ECONOMY if bool(cfg.get_value("display","light",false)) else HUD.Quality.CINEMA
		var saved:=int(cfg.get_value("display","quality",original))
		panel.quality=clampi(saved,0,2) as HUD.Quality
		panel.muted=bool(cfg.get_value("sound","quiet",false))
	weather.mute=panel.muted
	neighbours.voice.muted=panel.muted
	city.structures.muted=panel.muted
	_quality()

func _quality() -> void:
	market.reduced=panel.low
	var vp:=get_viewport()
	var full:=RenderingServer.get_current_rendering_method()=="forward_plus"
	vp.scaling_3d_scale=.78 if panel.low else 1.
	var cinema:=full and panel.quality==HUD.Quality.CINEMA
	weather.sample_mode(vp,panel.low,cinema)
	weather.focus_mode(player.eyes,cinema)
	market.practicals(cinema,panel.low)
	if full:
		weather.env.volumetric_fog_enabled=not panel.low
		weather.env.ssr_enabled=not panel.low
		weather.env.ssao_enabled=not panel.low
	weather.key.directional_shadow_max_distance=43. if panel.low else 83.
	weather.key.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if panel.low else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	if not lab:
		var cfg:=ConfigFile.new()
		cfg.set_value("display","light",panel.low)
		cfg.set_value("display","quality",panel.quality)
		cfg.set_value("sound","quiet",panel.muted)
		cfg.save(profile_dir+"view.cfg")

func _read(key: String) -> Dictionary:
	for suffix: String in [".json",".bak"]:
		var path:=profile_dir+key+suffix
		if not FileAccess.file_exists(path): continue
		var record = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not record is Dictionary or int(record.get("version",0))!=2: continue
		if not record.get("world") is Dictionary or not record.get("body") is Array or record.body.size()!=5: continue
		if not record.world.get("vars") is Dictionary or int(record.world.get("version",0))!=1:continue
		var numbers:=true
		for v in record.body:
			numbers = numbers and (v is float or v is int)
		if numbers:return record
	return {}

func _save(key: String) -> bool:
	if not started or pending!="": return false
	# Resume a crossing on firm ground with the full-height capsule.
	var p:=player.vault.start if player.vault.active else player.position
	var data:={"version":2,"body":[p.x,p.y,p.z,player.rotation.y,player.eyes.rotation.x],"world":life.snapshot(),"blocks":city.structures.snapshot(),"items":goods.snapshot(),"beats":watch.snapshot(),"people":neighbours.snapshot()}
	var file:=profile_dir+key
	var writer:=FileAccess.open(file+".tmp",FileAccess.WRITE)
	if writer==null: return false
	writer.store_string(JSON.stringify(data,"",true,true))
	writer.flush()
	var ok:=writer.get_error()==OK
	writer.close()
	if not ok:return false
	var d:=DirAccess.open(profile_dir)
	if d.file_exists(key+".json"):
		if d.file_exists(key+".bak") and d.remove(key+".bak")!=OK:return false
		if d.rename(key+".json",key+".bak")!=OK:return false
	if d.rename(key+".tmp",key+".json")!=OK:return false
	if key=="hand":
		manual_ok=true
		panel.can_load=true
	else: panel.have_save=true
	save_time=0.
	return true

func _resume(data: Dictionary) -> void:
	pending=""
	panel.fade=0.
	panel.tip_time=0.
	if data.is_empty():
		life.reset(305 if lab else randi())
		player.warp(START,START_YAW,START_PITCH)
	else:
		var pos:Array=data.body
		life.restore(data.world)
		player.warp(Vector3(pos[0],pos[1],pos[2]),pos[3],pos[4])
	city.structures.restore(data.get("blocks",{}))
	goods.restore(data.get("items",{}))
	watch.restore(data.get("beats",[]))
	neighbours.restore(data.get("people",{}))
	hands.reset()
	talking=""
	started=true
	panel.no_hud=false
	save_time=0.
	board_time=0.
	weather.tick=0.
	_sync()
	_screen("play")

func _screen(where: String) -> void:
	panel.select_screen(where)
	city.structures.freeze(where!="play")
	goods.freeze(where!="play")
	if not lab:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if where=="play" else Input.MOUSE_MODE_VISIBLE
	if where in ["album","map"]: panel.page=0
	weather.playing=where=="play"
	market.driving=where in ["play","talk"]
	neighbours.screen(where,talking,panel.muted)
	market.converse(talking if where=="talk" else "",panel.line)
	market.set_process(where in ["play","title","talk"])
	jumping=false
	_hud()

func command(id: String) -> void:
	if not is_built or pending!="": return
	var screen:=panel.screen
	match id:
		"start":
			if screen=="title":_resume(_read("auto"))
		"new":
			previous_screen=screen
			_screen("new")
		"confirm":
			_resume({})
			_save("auto")
		"album":
			_screen("album")
		"save":
			var ok:=_save("hand")
			panel.flash("已保存    "+life.time_text() if ok else "存档写入失败")
		"load":
			var data:=_read("hand")
			if not data.is_empty():
				_resume(data)
				panel.flash("已读档    "+life.time_text())
			else:
				panel.flash("还没有手动存档")
		"exit":
			if started and not _save("auto"):
				panel.flash("自动保存失败，可用 F5 再试")
				return
			if not lab:get_tree().quit()
		"home":
			if _save("auto"):
				started=false
				player.warp(START,.086,.105)
				panel.tip_time=0.
				_screen("title")
			else: panel.flash("自动保存失败")
		"mute":
			panel.muted = not panel.muted
			weather.mute=panel.muted
			neighbours.voice.muted=panel.muted
			city.structures.muted=panel.muted
			if panel.muted:city.structures.foley.stop()
			_quality()
			panel.queue_redraw()
		"quality":
			panel.quality=((panel.quality+2)%3) as HUD.Quality
			_quality()
			panel.queue_redraw()
		"back":
			if screen=="title":
				command("exit")
			elif screen=="album": _screen("title")
			elif screen=="new": _screen(previous_screen)
			elif screen=="play": _screen("pause")
			else: _screen("play")
		"1","2":
			if screen=="talk" and int(id)<=panel.choices.size():
				var result:=neighbours.reply(int(id)-1) if talking.begins_with("local/") else life.act(talking,int(id)-1)
				_sync()
				_screen("play")
				if result!="":panel.flash(result,4.4)
		_:
			if id.begins_with("page"):
				panel.page=clampi(int(id.substr(4)),0,4 if screen=="map" else 3)
				panel.queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_built or pending!="": return
	var screen:=panel.screen
	if event is InputEventMouseMotion:
		if screen=="play":
			if lab or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: player.turn(event.screen_relative)
		else: panel.pointer(event.position,false)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if screen=="play":
				if lab or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:hands.begin(false)
				elif not lab:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			else:panel.pointer(event.position,true)
	if not event is InputEventKey or not event.pressed or event.echo:return
	var key:Key=event.physical_keycode if event.physical_keycode!=0 else event.keycode
	if key==KEY_F11 and not lab:
		var window:=get_window()
		window.mode=Window.MODE_WINDOWED if window.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if key==KEY_ESCAPE:command("back")
	elif screen=="title" and key in [KEY_ENTER,KEY_KP_ENTER]:command("start")
	elif screen=="play":
		match key:
			KEY_E:interact()
			KEY_F:hands.begin(true)
			KEY_Q:
				if hands.active or player.vault.active:return
				var carrying:=goods.held!=""
				var key_:String=goods.toggle()
				if key_=="" and carrying:panel.flash("这里放不下",1.21)
				_hud()
			KEY_SPACE:
				if not player.vault.active:jumping=true
			KEY_M:_screen("map")
			KEY_H:panel.no_hud=not panel.no_hud
			KEY_F3:performance=not performance
			KEY_F5:command("save")
			KEY_F9:command("load")
	elif screen=="talk":
		if key in [KEY_E,KEY_ENTER]:command("back")
		if key in [KEY_1,KEY_KP_1]:command("1")
		if key in [KEY_2,KEY_KP_2]:command("2")
	elif screen=="pause":
		if key==KEY_F5:command("save")
		if key==KEY_F9:command("load")
	elif screen=="map" or screen=="album":
		if key==KEY_M:command("back")
		if key in [KEY_LEFT,KEY_RIGHT]:
			var advance:=1 if key==KEY_RIGHT else -1
			command("page"+str(posmod(panel.page+advance,5 if screen=="map" else 4)))

func _notification(what: int) -> void:
	if not is_built or lab:return
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if started:
			pending=""
			_save("auto")
		get_tree().quit()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT and panel.screen=="play" and pending=="":
		_screen("pause")

func _physics_process(dt: float) -> void:
	if not is_built or panel.screen!="play" or pending!="":return
	var stick:=Vector2.ZERO
	if not lab:
		stick.x=float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
		stick.y=float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
	player.tick(dt,stick,not lab and Input.is_key_pressed(KEY_SHIFT),jumping)
	jumping=false
	if player.position.y < -12. or Vector2(player.position.x,player.position.z).length()>218.:
		player.warp(START,START_YAW,START_PITCH)
		panel.flash("已回到南门集市")

func _process(dt: float) -> void:
	if not is_built:return
	if not lab and panel.screen=="play":player.present(Engine.get_physics_interpolation_fraction())
	if panel.screen in ["play","title","talk"]:
		weather.update(player.position,life.cold,life.power,life.elapsed,dt)
		weather.focus(player.eyes,dt)
		market.player_velocity=player.velocity
		city.reflections(market.vehicles[0])
		city.roads.update(market,dt,life.cold)
	if panel.screen=="talk":neighbours.voice.tick(minf(dt,.139))
	if panel.screen!="play":
		if panel.tip_time>0.:
			panel.tip_time=maxf(0.,panel.tip_time-dt)
			if panel.tip_time<=0.:panel.queue_redraw()
		return
	if pending!="":
		_ride(dt)
		return
	city.structures.advance(dt)
	goods.advance(dt)
	watch.advance(minf(dt,.138))
	neighbours.advance(minf(dt,.138))
	hands.advance(minf(dt,.138))
	if not lab:life.advance(minf(.25,dt))
	save_time+=dt
	board_time-=dt
	ui_tick-=dt
	panel.tip_time=maxf(0.,panel.tip_time-dt)
	if save_time>=48. and not lab:
		if not _save("auto"):save_time=34.
	if board_time<=0.:
		_sync()
		board_time=.35
	station.update(dt,life.power,life.train_here())
	if ui_tick<=0.:
		ui_tick=.085
		_hud()

func _sync() -> void:
	market.update_shop(life.shop_state())
	market.cold=life.cold
	market.traffic_peak=life.train_here()
	city.crops.update(life.harvest_state(),life.district_heat("farm"))
	arrivals.visible=life.reunited()
	for i in sleepers.size():
		sleepers[i].visible=i<life.shelter_count()
	for id: String in local_lights:
		var lamp:OmniLight3D=local_lights[id]
		lamp.light_energy=.62+life.district_heat(id)*1.83

func _location() -> String:
	var p:=player.position
	if p.y< -3.:return "地下  ·  换乘站"
	if Vector2(p.x,p.z).length()>148.5:return "城外  ·  "+City.Out.district(p)
	if p.y>28.8:
		if p.z< -13. and absf(p.x)<15.:return "内城  ·  北廊"
		if absf(p.x)>7. and p.z>25.:return "内城  ·  温室区"
		if p.z>22.:return "内城  ·  南站"
		return "内城  ·  热井塔" if Vector2(p.x,p.z).length()<22. else "内城  ·  住宅区"
	if p.y>1.2: return "南桥" if p.z>25. else ("东桥" if p.x>0 else "西桥")
	if p.z>64. and absf(p.x)<30.:return "外城  ·  南门集市"
	if p.x< -69. and absf(p.z)<58.:return "外城  ·  西货站"
	if p.x>70. and absf(p.z)<56.:return "外城  ·  东街"
	if p.z< -59.:return "外城  ·  北厂区"
	return "外城  ·  环街"

func _near() -> String:
	var p:=player.position
	var dir:=-player.basis.z
	for key: String in LIFTS:
		var v:Vector3=LIFTS[key][0]-p
		if v.length()<2.97 and (v.length()<1.52 or dir.dot(v.normalized())>.12):
			return key
	for key: String in POST:
		var v:Vector3=POST[key]-p
		var distance:=v.length()
		if absf(v.y)<1.4 and distance<3.72 and (distance<2.3 or dir.dot(v.normalized())>.07):
			return key
	return ""

func _hud() -> void:
	topic=_near()
	panel.action=""
	panel.subtitles=neighbours.captions()
	panel.impact=neighbours.player_hit
	panel.company=neighbours.Lines.GROUPS[neighbours.player_group] if neighbours.player_group>=0 else ""
	if panel.screen=="play" and not panel.no_hud and pending=="" and not player.vault.active:
		var pick:=goods.target()
		var person_:=neighbours.target()
		var surface:=hands.trace()
		var passage:=player.vault.find(player,player.eyes,city.structures.openings)
		if not passage.is_empty():
			var entering:bool=Basis(Vector3.UP,passage.yaw).z.dot(player.position-passage.p)>0.
			panel.action="E    "+("翻窗进屋" if entering else "翻窗出去")
		elif not surface.is_empty() and surface.part.kind=="glass" and player.eyes.global_position.distance_to(surface.position)<1.922:
			panel.action="F    打破窗玻璃" if goods.held=="" else "Q    放下"+goods.label(goods.held)
		elif topic in LIFTS:panel.action="E    "+str(LIFTS[topic][3])
		elif pick!="" and goods.held=="":panel.action="Q    拿起"+goods.label(pick)
		elif not surface.is_empty() and surface.part.kind=="drawer":
			panel.action="E    "+("推回抽屉" if surface.part.open else "拉开抽屉")
		elif not surface.is_empty() and surface.part.kind=="door":
			panel.action="E    "+("关门" if surface.part.open else "开门")+"       F    破拆"
		elif person_:
			panel.action="E    "+str(person_.card.full)+("  ·  执法队" if person_.law else "")
		elif topic in POST:panel.action="E    "+life.name_of(topic)
		elif not surface.is_empty() and player.eyes.global_position.distance_to(surface.position)<1.922:
			panel.action="F    破拆"+("柜台" if surface.part.kind=="bench" else "墙板")
		elif goods.held!="":panel.action="Q    放下"+goods.label(goods.held)
	panel.place=_location()
	panel.time_text=life.time_text()
	panel.pocket=life.pocket()
	panel.point=player.position
	panel.yaw=player.rotation.y
	panel.temperature="−%d °C" % roundi(16.+life.cold*31.) if player.position.y> -3 else "9 °C"
	if performance:
		panel.perf="%d FPS     %d 批次     %s" % [Engine.get_frames_per_second(),int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),RenderingServer.get_current_rendering_method()]
	else:panel.perf=""
	panel.queue_redraw()

func interact() -> void:
	if hands.active or player.vault.active:return
	var passage:=player.vault.find(player,player.eyes,city.structures.openings)
	if not passage.is_empty():
		if not player.vault.begin(player,passage):panel.flash("窗边有阻挡，没法落脚",1.63)
		jumping=false
		_hud()
		return
	topic=_near()
	var a:=neighbours.target()
	if not topic in LIFTS and hands.doorway():
		_hud()
		return
	if a and not topic in LIFTS:
		if a.card.post!="":topic=a.card.post
		elif not topic in POST or player.position.distance_to(a.global_position)<player.position.distance_to(POST[topic])-.057:
			talking="local/"+str(a.card.id)
			var text_:=neighbours.greeting(a)
			panel.person=text_.name
			panel.line=text_.text
			panel.choices=text_.choices
			_screen("talk")
			return
	if topic in POST:
		talking=topic
		var answer:=life.dialogue(topic)
		panel.person=life.name_of(topic)
		panel.choices=answer.choices
		panel.line=answer.text
		_screen("talk")
	elif topic in LIFTS:
		pending=topic
		pending_time=0.
		moved=false

func _ride(dt: float) -> void:
	pending_time+=dt
	panel.fade=minf(1.,minf(pending_time*3.9,maxf(0.,(.866-pending_time)*3.9)))
	if pending_time>=.33 and not moved:
		player.warp(LIFTS[pending][1],LIFTS[pending][2],0.)
		life.advance(6.)
		weather.tick=0.
		moved=true
	if pending_time>.87:
		pending=""
		panel.fade=0.
		_sync()
		_hud()
	panel.queue_redraw()
