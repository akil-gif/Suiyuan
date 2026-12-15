extends SceneTree
## GPU regression run. All saves stay outside the player profile.
const Game:=preload("res://main.gd")
var game:=Game.new()
var view:=SubViewport.new()
var count:=0
var errors:=0
var path:=ProjectSettings.globalize_path("res://../tests/")
var capture:=true
var quick:=false
var measurements:Array=[]
func _initialize() -> void:
	root.visible=false
	call_deferred("_play")
func _check(yes:bool,subject:String)->void:
	count+=1
	if not yes:
		errors+=1
		printerr("FAILED ",subject)

func _key(code:Key)->void:
	var e:=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=code
	game._input(e)

func _click(button:String)->void:
	_check(button in game.panel.buttons,button+" available")
	if button in game.panel.buttons:
		var rect:Rect2=game.panel.buttons[button]
		game.panel.pointer(rect.get_center()*game.panel.ratio,true)

func _settle(n:int=6)->void:
	for i in n:await process_frame
	await RenderingServer.frame_post_draw

func _snap(name:String,frames:int=12)->void:
	await _settle(frames)
	if not capture:return
	var pic:=view.get_texture().get_image()
	var filename:=path+("sim/" if not quick else "eco/")+name+".png"
	_check(pic!=null and not pic.is_empty() and pic.save_png(filename)==OK,"frame "+name)
	print("saved ",name, " ", game._location(), " position ",game.player.position)
func _measure(title:String,frames:int=50)->void:
	await _settle(17)
	var ticks:Array[float]=[]
	var last:=Time.get_ticks_usec()
	for i in frames:
		await RenderingServer.frame_post_draw
		var stamp:=Time.get_ticks_usec()
		ticks.append((stamp-last)*.001)
		last=stamp
	var raw:=ticks.duplicate()
	ticks.sort()
	var stats={"scene":title,"resolution":[view.size.x,view.size.y],"ms":raw,
		"median":ticks[floori(ticks.size()*.5)],"p95":ticks[floori(ticks.size()*.95)],
		"primitives":view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		"texture_mib":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,
		"vram_mib":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
		"active_poses":game.market.active_poses,
		"draws":view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"shadow":view.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)}
	print(title," textures ",snappedf(stats.texture_mib,.01)," MiB, active ",stats.active_poses," (ms) median=",stats.median," p95=",stats.p95," primitives=",stats.primitives," draws=",stats.draws," shadows=",stats.shadow)
	measurements.append(stats)

func _play()->void:
	var opts:=OS.get_cmdline_user_args()
	capture=not opts.has("--noimages")
	quick=opts.has("--low")
	DirAccess.make_dir_recursive_absolute(path+("eco" if quick else "sim"))
	view.size=Vector2i(1280,800) if not opts.has("--fullhd") else Vector2i(1920,1080)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.own_world_3d=true
	root.add_child(view)
	game.lab=true
	view.add_child(game)
	var preset:=0 if quick else (1 if opts.has("--standard") else 2)
	for i in 3:
		if int(game.panel.quality)==preset:break
		game.command("quality")
	_check(int(game.panel.quality)==preset,"selected render preset")
	await _snap("title",25)
	_check(game.panel.screen=="title","title")
	_check(game.is_built,"main world built")
	_key(KEY_ENTER)
	_check(game.panel.screen=="play","title enter")
	game._resume({})
	await _snap("start",15)
	_key(KEY_H)
	_check(game.panel.no_hud,"toggle HUD")
	await _snap("market")
	await _measure("market")
	if opts.has("--profile"):
		await _profile()
	else:
		await _regression()
	var record:=FileAccess.open(path+("eco/" if quick else "sim/")+"timing.json",FileAccess.WRITE)
	record.store_string(JSON.stringify(measurements,"  "))
	record.close()
	print("full scene checks ",count, " failed ",errors)
	view.queue_free()
	await process_frame
	await process_frame
	quit(1 if errors>0 else 0)

func _profile()->void:
	game.market.set_process(false)
	var faces:Array[Node3D]=[]
	var people:Array[Node3D]=[]
	for n in game.find_children("*","MeshInstance3D",true,false):
		if n.name=="Head":faces.append(n)
		elif n.name=="Coat":people.append(n.get_parent())
	print("resident bodies ",people.size()," heads ",faces.size())
	for f in faces:f.visible=false
	await _measure("without heads",32)
	for actor in people:actor.visible=false
	await _measure("without people",32)
	game.weather.key.shadow_enabled=false
	await _measure("without people or sun shadows",32)
	game.weather.env.ssil_enabled=false
	game.weather.env.ssr_enabled=false
	game.weather.env.ssao_enabled=false
	game.weather.env.volumetric_fog_enabled=false
	await _measure("without forward effects",32)
	game.weather.flakes.visible=false
	game.city.visible=false
	await _measure("street objects alone",32)
	game.city.visible=true
	game.market.visible=false
	await _measure("city alone",32)

func _regression()->void:
	_key(KEY_H)
	_key(KEY_M)
	_check(game.panel.screen=="map","open map")
	await _snap("map",4)
	_key(KEY_RIGHT)
	_check(game.panel.page==1,"map album")
	_key(KEY_M)
	_key(KEY_R)
	_check(game.panel.screen=="play" and not paused,"unassigned key keeps walking")
	_key(KEY_ESCAPE)
	await _snap("pause",4)
	_check(game.panel.screen=="pause","escape pauses")
	var preset_before:=game.panel.quality
	for i in 3:
		game.command("quality")
		_check(int(game.panel.quality)==(int(preset_before)+2*(i+1))%3,"quality cycle")
		_check(game.weather.env.ssil_enabled==(int(game.panel.quality)==2),"local indirect light follows quality")
		_check(game.player.eyes.attributes!=null if int(game.panel.quality)==2 else game.player.eyes.attributes==null,"lens follows quality")
	game.command("back")
	_check(game.panel.screen=="play","return")
	game.player.warp(Vector3(9.404,0.,113.55),-.96,.109)
	_key(KEY_H)
	await _snap("counter",16)
	game.player.warp(Vector3(10.151,0.,113.76),-.938,.005)
	await _snap("soup",9)
	game.player.warp(Vector3(10.19,0.,113.325),-.857,.452)
	await _snap("wood",9)
	game.player.warp(Vector3(10.447,0.,112.617),-1.37,-.103)
	await _snap("cook",12)
	_key(KEY_H)
	_key(KEY_E)
	_check(game.panel.screen=="talk" and game.talking=="noodle","cook dialogue")
	await _snap("conversation",3)
	var coins:=game.life.pocket()
	_key(KEY_1)
	_check(game.panel.screen=="play","confirmed choice")
	_check(game.life.pocket()!=coins,"transaction")
	_key(KEY_F5)
	_check(game.panel.can_load,"hand save")
	var point:=game.player.position
	var saved:=game.life.pocket()
	game.life.advance(61.)
	game.player.warp(Vector3(19.,30.,31.))
	_key(KEY_F9)
	game.panel.tip_time=0.
	_check(game.life.pocket()==saved and point.distance_to(game.player.position)<.12,"restore inventory and player")
	await _settle(6)
	_check(game.player.is_on_floor(),"floor after resume")
	game.panel.no_hud=true
	for id:String in game.POST:
		var spot:Vector3=game.POST[id]+Vector3(0.,0.,1.518)
		game.player.warp(spot,0,0)
		game.interact()
		_check(game.talking==id and game.panel.screen=="talk" and game.panel.line.length()>0,"dialogue "+id)
		game.command("back")
	game.player.warp(Vector3(3.214,0.,107.59),.746,-.07)
	await _snap("repair")
	game.player.warp(Vector3(6.281,0.,93.534),.378,.046)
	await _snap("shuttle")
	game.player.warp(Vector3(.0,0.,128.609),PI,0.)
	await _settle()
	_key(KEY_E)
	_check(game.pending=="south","call south lift")
	game._ride(.421)
	game._ride(.49)
	_check(game.player.position.y< -8.,"station reached")
	await _snap("station",17)
	_check(game.weather.underground and not game.weather.flakes.visible,"station shelter")
	_check(game.player.is_on_floor(),"station floor")
	game.player.warp(Vector3(0.,-9.,34.601),.0,.0)
	_key(KEY_E)
	_check(game.pending=="north","call north lift")
	game._ride(.52)
	game._ride(.52)
	_check(game.player.position.y>29.9,"upper district")
	await _snap("upper",15)
	_check(game.player.is_on_floor(),"upper street floor")
	game.player.warp(Vector3(-16.8,30.,35.2),PI,-.02)
	await _snap("growers",15)
	game.player.warp(Vector3(2.672,30.,27.29),.097,.52)
	await _snap("tower",17)
	game.player.warp(Vector3(91.14,0.,17.311),-.7,.079)
	await _snap("east")
	game.player.warp(Vector3(-87.85,0.,20.),.603,.023)
	await _snap("yard")
	game.player.warp(Vector3(-4.7,14.77,71.24),-.236,.103)
	await _snap("bridge",13)
	game.player.warp(Game.START,.086,.105)
	await _settle(10)
	game.command("home")
	_check(game.panel.screen=="title" and game.panel.have_save,"return title")
	await _settle(4)
	_click("start")
	_check(game.started,"mouse resume")
	game.command("new")
	game.command("back")
	_check(game.started and game.panel.screen=="play","cancel fresh session")
	game.command("new")
	game.command("confirm")
	_check(game.panel.screen=="play" and game.life.pocket()==coins,"new game")
	_key(KEY_SPACE)
	await physics_frame
	await physics_frame
	_check(game.player.velocity.y>0.,"jump")
	game.player.warp(Vector3(4.,-14.,42.))
	await physics_frame
	await physics_frame
	_check(game.player.position.distance_to(Game.START)<1.,"recover from void")
	_key(KEY_H)
	await _measure("market after travel",28)
