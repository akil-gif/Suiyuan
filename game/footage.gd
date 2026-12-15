extends SceneTree
## Reproducible in-engine capture from a moving camera. No concept art or
## rendered backgrounds are read by this script. Run with --fixed-fps 30.
const Game:=preload("res://main.gd")
var game:=Game.new()
var view:=SubViewport.new()
var marks:=PackedStringArray()
var frames:=0
var fov:=64.
var outdir:=""
var notes:=PackedStringArray()
var winter:=false
var tour:=false
var places:Dictionary={}
const CUTS:=[0,144,234,324,414,504,594,684,774,864]

func _locate()->void:
	for entry:Dictionary in game.city.structures.sites.values():
		if not entry.has("asset"):continue
		var axes:=Basis(Vector3.UP,entry.yaw)
		places[entry.asset]=Transform3D(axes,entry.floor+axes.z*entry.depth*.5)

func _around(building:String,eye:Vector3,aim:Vector3,focal:float)->void:
	var where:Transform3D=places[building]
	_shot(where*eye,where*aim,focal)

func _tour(frame:int)->void:
	var n:=CUTS.bsearch(frame,false)-1
	var u:=smoothstep(-.09,1.09,float(frame-CUTS[n])/float(CUTS[n+1]-CUTS[n]))
	var t:=frame/30.
	game.life.cold=.376+.093*sin(.27*t)
	match n:
		0:
			var eye:=(game.START+Vector3.UP*1.61).lerp(Vector3(8.231,1.528,114.262),u)
			_shot(eye,Vector3(1.85,9.74,55.).lerp(Vector3(6.394,3.133,79.34),u),58.)
		1:
			_shot(Vector3(8.83,1.653,115.41).lerp(Vector3(9.291,1.605,114.184),u),Vector3(11.404,1.697,112.255),48.)
		2:
			_shot(Vector3(10.005,1.605,113.262).lerp(Vector3(10.099,1.51,112.936),u),Vector3(11.281,1.347,112.136),39.)
		3:
			_around("SouthClock",Vector3(-8.41+2.76*u,1.59,12.71-.56*u),Vector3(-.32,3.47,.675),49.)
		4:
			_around("WestInn",Vector3(5.53-2.29*u,1.621,14.533-.67*u),Vector3(-.32,4.19,.675),48.)
		5:
			_around("Canteen",Vector3(-5.411+2.484*u,1.604,10.858-.87*u),Vector3(-.121,2.317,.223),39.788)
		6:
			_around("Canteen",Vector3(-4.016+.57*u,1.629,-1.108-.389*u),Vector3(.023,1.275,-4.522),56.318)
		7:
			_shot(Vector3(.437,31.61,-13.403-2.6*u),Vector3(.038,33.891,-25.054),54.)
		8:
			_shot(Vector3(8.169,1.593,114.825).lerp(Vector3(8.755,1.623,116.273),u),Vector3(3.7,3.56+6.17*u,55.04),58.)

func _initialize()->void:
	root.visible=false
	call_deferred("_shoot")

func _shot(eye:Vector3,focus:Vector3,angle:float=64.)->void:
	game.player.position=eye-Vector3.UP*1.61
	var gaze:=(focus-eye).normalized()
	game.player.rotation.y=atan2(-gaze.x,-gaze.z)
	game.player.eyes.rotation.x=asin(gaze.y)
	game.player.eyes.fov=angle

func _winter(t:float)->void:
	var truck:=game.market.vehicles[0]
	game.life.cold=.36+.58*smoothstep(3.,8.6,t)-.452*smoothstep(14.,18.,t)
	if t<5.:
		var u:=smoothstep(.0,5.8,t)
		var eye:=(game.START+Vector3.UP*1.61).lerp(Vector3(8.413,1.61,114.54),u)
		_shot(eye,Vector3(5.254,10.303,55.).lerp(Vector3(7.273,6.073,55.),u),58.)
	elif t<9.:
		var u:=smoothstep(4.9,9.62,t)
		_shot(Vector3(8.113,.912,118.697).lerp(Vector3(8.518,.573,116.324),u),Vector3(9.766,.188,116.193).lerp(Vector3(9.613,.343,114.145),u),53.)
	elif t<10.5:
		var u:=smoothstep(8.62,11.,t)
		_shot(Vector3(8.507,1.59,114.883).lerp(Vector3(9.41,1.598,114.213),u),Vector3(11.169,1.947,111.506).lerp(Vector3(11.427,1.687,112.242),u),56.)
	elif t<13.:
		var u:=smoothstep(10.27,13.37,t)
		_shot(Vector3(10.145,1.608,112.973).lerp(Vector3(10.027,1.621,112.385),u),Vector3(11.14,1.261,112.06),34.)
	elif t<18.:
		var u:=smoothstep(13.,18.,t)
		_shot(Vector3(7.893,1.041,114.51).lerp(Vector3(7.486,1.477,111.55),u),truck.position+Vector3(-.147,.89+1.467*u,0.),51.)
	else:
		var u:=smoothstep(18.,23.4,t)
		_shot(Vector3(7.775,1.57,101.923).lerp(Vector3(7.388,1.593,98.71),u),Vector3(4.714,1.783,86.117).lerp(Vector3(3.929,11.788,56.013),u),51.)

func _direct(t:float)->void:
	if tour:
		_tour(roundi(t*30.))
		return
	if winter:
		_winter(t)
		return
	var cart:=game.market.vehicles[0]
	var coach:=game.market.vehicles[1]
	if t<4.1:
		var u:=smoothstep(.0,4.77,t)
		var eye:=(game.START+Vector3.UP*1.62).lerp(Vector3(8.502,1.613,115.373),u)
		_shot(eye,Vector3(5.276,10.27,55.4).lerp(Vector3(6.721,7.39,58.),u),58.)
	elif t<7.9:
		var u:=(t-4.1)/3.8
		var eye:=Vector3(9.064,1.599,114.56).lerp(Vector3(9.474,1.611,113.914),u)
		_shot(eye,Vector3(11.257,1.829,112.02),58.)
	elif t<11.8:
		var u:=(t-7.9)/3.9
		var eye:=Vector3(9.951,1.603,113.327).lerp(Vector3(10.137,1.565,112.876),u)
		_shot(eye,Vector3(11.241,1.355,112.161),37.)
	elif t<16.5:
		var u:=smoothstep(11.8,16.5,t)
		var eye:=Vector3(7.884,1.429,114.932).lerp(Vector3(8.192,1.544,114.207),u)
		_shot(eye,cart.position+Vector3(0.,1.062+u*.961,.0),55.)
	elif t<21.6:
		var u:=smoothstep(16.5,21.6,t)
		var eye:=Vector3(3.269,1.62,99.682).lerp(Vector3(3.482,1.646,98.187),u)
		_shot(eye,cart.position+Vector3(0.,1.083,.0),55.)
	elif t<25.5:
		var u:=smoothstep(21.6,25.5,t)
		_shot(Vector3(2.782,1.63,106.773).lerp(Vector3(2.397,1.617,104.62),u),Vector3(.603,1.48,105.),54.)
	elif t<29.9:
		var u:=smoothstep(25.5,29.9,t)
		_shot(Vector3(8.697,1.588,98.443-u*2.719),Vector3(4.723,1.44,85.4),50.)
	elif t<36.:
		var u:=smoothstep(29.9,36.,t)
		_shot(Vector3(7.581,1.526,98.664+u*3.058),coach.position+Vector3(.0,1.64,1.0),55.)
	elif t<40.:
		var u:=smoothstep(36.,40.,t)
		_shot(Vector3(-89.272,1.609,18.703).lerp(Vector3(-91.784,1.634,16.657),u),Vector3(-92.821,1.73,11.61),55.)
	elif t<44.:
		var u:=smoothstep(40.,44.,t)
		_shot(Vector3(17.163,31.627,41.739).lerp(Vector3(18.884,31.635,42.077),u),Vector3(22.,31.518,43.757),58.)
	elif t<48.:
		var u:=(t-44.)/4.
		_shot(Vector3(.41,-7.39,67.9-u*3.3),Vector3(-1.739,-7.369,53.928),58.)
	else:
		var u:=smoothstep(48.,52.,t)
		_shot(Vector3(8.518,1.604,116.832+u*.786),Vector3(2.781,5.794+u*6.,55.878),64.)

func _shoot()->void:
	var opts:=OS.get_cmdline_user_args()
	var draft:=opts.has("draft")
	winter=opts.has("snow")
	tour=opts.has("tour")
	var seconds:=36.
	if opts.has("long"):seconds=52.
	if opts.has("short"):seconds=22.
	if opts.has("quick"):seconds=11.8
	if winter:seconds=23.
	frames=roundi(seconds*30.)
	if tour:frames=CUTS.back()
	view.size=Vector2i(960,540) if draft else (Vector2i(1920,1080) if opts.has("1080") else Vector2i(1280,720))
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.own_world_3d=true
	root.add_child(view)
	game.lab=true
	view.add_child(game)
	game._resume({})
	game.player.set_physics_process(false)
	game.set_physics_process(false)
	game.market.set_process(false)
	for i in 3:
		if int(game.panel.quality)==2:break
		game.command("quality")
	game.panel.no_hud=true
	if tour:_locate()
	outdir=ProjectSettings.globalize_path("res://../tests/"+("draft/" if draft else ("winters/" if winter else ("cinema/" if opts.has("1080") else "take/"))))
	if tour:outdir=ProjectSettings.globalize_path("res://../tests/tour-draft/" if draft else "res://../tests/tour/")
	DirAccess.make_dir_recursive_absolute(outdir)
	_direct(.0)
	for j in 11:await process_frame
	for index in frames:
		var t:=index/30.
		_direct(t)
		if index in (CUTS if tour else ([150,270,315,390,540] if winter else [123,237,354,495,648,765,897,1080,1200,1320,1440])):
			game.weather.tick=0.
			game.weather.focus(game.player.eyes,1.,true)
			game.player.eyes.reset_physics_interpolation()
		game.market.advance_life(1./30.)
		if index%30==0:
			var cart:=game.market.vehicles[0]
			var bus:=game.market.vehicles[1]
			var entry:="%.1f s  cart z %.2f / %.2f m/s, bus z %.2f / %.2f m/s"%[t,cart.position.z,cart.speed,bus.position.z,bus.speed]
			print(entry)
			notes.append(entry)
		if draft and index%15!=0:
			if winter or tour:game.weather.flakes.fall(1./30.,game.life.cold,game.life.power)
			continue
		await process_frame
		await RenderingServer.frame_post_draw
		var image:=view.get_texture().get_image()
		if image.is_empty() or image.save_jpg(outdir+"frame_%05d.jpg"%index,.974)!=OK:
			push_error("Failed to write frame "+str(index))
			quit(2)
			return
	var diary:=FileAccess.open(outdir+"timings.txt",FileAccess.WRITE)
	diary.store_string("\n".join(notes))
	diary.close()
	print("Filmed ",frames," simulation frames")
	view.queue_free()
	await process_frame
	await process_frame
	quit()
