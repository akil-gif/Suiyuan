extends SceneTree
func _initialize()->void:
	root.visible=false
	call_deferred("_test")
func _test()->void:
	var v:=SubViewport.new()
	v.own_world_3d=true
	v.size=Vector2i(1280,760)
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var game:=preload("res://main.gd").new()
	game.lab=true
	v.add_child(game)
	game._resume({})
	# Capture from a survey tripod. Otherwise the main physics tick applies
	# gravity and pushes the eye sideways when it is over the dining bench.
	game.set_physics_process(false)
	game.market.driving=false
	if "hd" in OS.get_cmdline_user_args():v.size=Vector2i(1920,1080)
	var options:=OS.get_cmdline_user_args()
	var quality:=0 if "eco" in options else (1 if "std" in options else 2)
	for i in 3:
		if int(game.panel.quality)==quality:break
		game.command("quality")
	game.panel.no_hud=true
	var folder:=ProjectSettings.globalize_path("res://../tests/areas/")
	DirAccess.make_dir_recursive_absolute(folder)
	var shots:Dictionary={
		"northhall":[Vector3(-.23,30,-12.93),Vector3(.0,32.61,-26.44)],
		"guards":[Vector3(1.24,30,-30.16),Vector3(-1.541,31.34,-27.65)],
		"patrol":[Vector3(-1.87,30,-24.84),Vector3(-1.216,31.36,-27.66)],
		"gate":[Vector3(1.951,0.,135.273),Vector3(-1.,5.143,151.)],
		"depot":[Vector3(-.317,0.,157.693),Vector3(-2.631,2.63,178.47)],
		"ice":[Vector3(174.,0.,3.081),Vector3(186.,3.45,-4.127)],
		"scrap":[Vector3(1.643,0.,-171.),Vector3(-1.49,3.61,-185.)],
		"express":[Vector3(-190.,0.,4.17),Vector3(-181.,2.823,-12.61)],
		"shift":[Vector3(1.19,0.,167.161),Vector3(2.494,1.33,171.243)],
		"southern":[Vector3(-1.23,0.,161.446),Vector3(-6.21,1.735,169.838)],
		"spools":[Vector3(10.353,0.,116.477),Vector3(11.223,.872,116.032)],
		 "streetA":[Vector3(9.074,0,116.386),Vector3(9.074,1.61,116.386)+Vector3(-sin(.118),tan(.148),-cos(.118))*48.],
		"streetB":[Vector3(8.896,0,116.075),Vector3(8.896,1.61,116.075)+Vector3(-sin(.106),tan(.138),-cos(.106))*48.],
		"streetC":[Vector3(8.985,0,115.979),Vector3(8.985,1.61,115.979)+Vector3(-sin(.139),tan(.126),-cos(.139))*48.],
		"intro":[game.START,game.START-Vector3(sin(game.START_YAW),-tan(game.START_PITCH),cos(game.START_YAW))*64.+Vector3.UP*1.62],
		"vista":[Vector3(9.771,0.,117.178),Vector3(5.17,7.61,55.54)],
		"exit":[Vector3(8.631,0.,110.792),Vector3(-.517,6.66,56.341)],
		"turn":[Vector3(6.174,0.,99.874),Vector3(7.617,3.86,119.43)],
		"dusk":[Vector3(8.9,0.,115.56),Vector3(7.146,6.17,56.)],
		"under":[Vector3(-11.348,0,114.73),Vector3(-7,9,95)],
		"wall":[Vector3(7,0,81),Vector3(0,19,54)],
		"frontage":[Vector3(5.8,0,100.52),Vector3(14.4,5.11,93.)],
		"court":[Vector3(4.8,0,117.2),Vector3(6.51,.28,114.6)],
		"verge":[Vector3(7.836,0.,117.886),Vector3(9.982,.25,116.24)],
		"rut":[Vector3(6.573,0.,115.97),Vector3(6.68,.03,113.75)],
		"drain":[Vector3(8.977,0.,113.54),Vector3(10.18,.22,115.83)],
		"eaves":[Vector3(8.45,0.,115.636),Vector3(10.149,2.827,113.954)],
		"drift":[Vector3(8.872,0.,108.307),Vector3(9.943,.341,105.849)],
		"blizzard":[game.START,game.START-Vector3(sin(game.START_YAW),-tan(game.START_PITCH),cos(game.START_YAW))*64.+Vector3.UP*1.62],
		"stones":[Vector3(9.38,0,113),Vector3(10.58,.2,111.93)],
		"upper":[Vector3(12.,30.,34.),Vector3(4.,31.,19.)],
		"bridge":[Vector3(-8.,13.,94.),Vector3(0,23,54)],
		"busdoor":[Vector3(.13,0.,87.67),Vector3(2.41,1.362,86.788)],
		"driver":[Vector3(5.351,0.,89.351),Vector3(4.393,1.754,87.829)],
		"sidebus":[Vector3(-1.41,0.,87.39),Vector3(3.43,1.44,85.94)],
		"frontbus":[Vector3(3.91,0.,91.61),Vector3(3.78,1.494,87.)],
		"coach":[Vector3(6.17,0.,91.85),Vector3(3.6,1.48,87.98)],
		"engine":[Vector3(8.79,0.,108.12),Vector3(6.82,.94,110.8)],
		"tyres":[Vector3(4.651,0.,111.5),Vector3(6.594,.658,111.31)],
		"counter":[Vector3(8.137,0.,116.4),Vector3(9.651,1.75,111.791)],
		"cargo":[Vector3(7.42,0.,114.6),Vector3(6.733,1.04,111.07)],
		"bus":[Vector3(7.389,0.,92.45),Vector3(3.442,1.42,85.93)],
		"repair":[Vector3(2.53,0.,106.85),Vector3(.62,1.48,105.)],
		"road":[Vector3(4.77,0.,117.2),Vector3(6.86,1.14,110.734)],
		"range":[Vector3(12.46,30.,47.15),Vector3(74.,37.2,108.62)],
		"farm":[Vector3(16.96,30.,34.5),Vector3(17.,31.64,42.13)],
		"leaf":[Vector3(17.1,30.,41.88),Vector3(23.55,31.19,44.08)],
		"crops":[Vector3(-19.92,30.,42.29),Vector3(-20.7,30.93,44.59)],
		"garden":[Vector3(20.73,30.,42.37),Vector3(20.43,31.57,44.86)],
		"rail":[Vector3(-89.94,0.,18.26),Vector3(-92.,1.58,10.53)],
		"east":[Vector3(89.7,0.,13.81),Vector3(94.36,1.49,15.19)],
		"hall":[Vector3(.021,-9.,68.24),Vector3(-1.54,-7.64,54.6)],
		"store":[Vector3(93.,0.,14.26),Vector3(91.,2.39,24.65)],
		"stock":[Vector3(10.119,0.,112.997),Vector3(11.086,1.211,112.07)],
		"seat":[Vector3(9.673,0.,112.093),Vector3(10.901,1.123,111.16)],
		"shingle":[Vector3(2.663,0.,112.228),Vector3(1.479,2.134,110.596)],
		"shop":[Vector3(9.27,0.,114.05),Vector3(11.49,1.789,112.28)],
		"cook":[Vector3(10.126,0.,112.812),Vector3(11.686,1.43,112.252)],
		"service":[Vector3(10.05,0.,113.618),Vector3(11.579,1.46,112.137)],
		"steam":[Vector3(10.02,0.,113.275),Vector3(11.26,1.38,112.06)],
		"portrait":[Vector3(10.392,0.,112.926),Vector3(11.618,1.577,112.266)],
		"life":[Vector3(8.39,0.,116.58),Vector3(3.,7.6,55.2)],
		"busy":[Vector3(5.81,0.,102.55),Vector3(9.,1.72,91.47)]}
	for addr:String in game.city.structures.sites:
		var site:Dictionary=game.city.structures.sites[addr]
		if not site.has("asset"):continue
		var key:String=site.asset
		var b:=Basis(Vector3.UP,site.yaw)
		var front:Vector3=site.floor+b.z*site.depth*.5
		var near:=key in ["Clinic","Seed"]
		var cam:=Vector3(-6.758,0,13.413)
		if key=="SouthClock":cam=Vector3(-8.096,0.,12.43)
		if key=="Salvage":cam=Vector3(6.383,0.,12.657)
		if key=="Canteen":
			cam=Vector3(-4.87,.0,10.592)
			shots["steamer"]=[front+b*Vector3(1.49,.0,4.18),front+b*Vector3(3.511,1.3,1.181)]
			shots["dining"]=[front+b*Vector3(-4.01573,.00945,-1.10826),front+b*Vector3(.02295,1.27515,-4.52199)]
			shots["dresser"]=[front+b*Vector3(-1.459,.0,-5.699),front+b*Vector3(-2.327,1.369,-7.939)]
			shots["grasp"]=[front+b*Vector3(-2.092,.0,-1.731),front+b*Vector3(-1.078,1.067,-2.106)]
			shots["cradle"]=[front+b*Vector3(-.152,.0,-1.663),front+b*Vector3(-1.184,1.023,-2.112)]
			shots["supper"]=[front+b*Vector3(-3.076,.0,-1.486),front+b*Vector3(-1.117,1.051,-1.733)]
			shots["redawning"]=[front+b*Vector3(-1.347,.0,4.374),front+b*Vector3(.479,2.334,1.158)]
		if key=="Dorm":cam=Vector3(-8.168,.0,11.77)
		if key=="Pump":cam=Vector3(-6.609,.0,11.593)
		if key=="Fish":cam=Vector3(-5.35,.0,10.696)
		if key=="WestInn":
			cam=Vector3(5.126,0.,14.502)
			shots["innBench"]=[front+b*Vector3(4.65,0.,4.168),front+b*Vector3(3.416,1.011,1.937)]
			shots["innShed"]=[front+b*Vector3(-2.198,0.,6.513),front+b*Vector3(-4.981,1.293,2.687)]
			shots["innTea"]=[front+b*Vector3(3.806,0.,2.994),front+b*Vector3(3.38,.693,1.912)]
		if key=="ColdHouse":cam=Vector3(-7.846,0.,13.982)
		if key=="Bath":cam=Vector3(6.93,0.,13.)
		if near:cam=Vector3(4.66,0.,8.741)
		shots[key]=[front+b*cam,front+b*Vector3(-.32,3.47 if not key=="WestInn" else 4.213,.675)]
		if key=="Canteen":shots[key][1]=front+b*Vector3(-.121,2.317,.223)
		if key=="Fish":shots[key][1]=front+b*Vector3(.138,2.676,.11)
		shots[key+"Close"]=[front+b*Vector3(-1.09,0.,6.13),front+b*Vector3(.253,2.65,0.)]
		shots[key+"Side"]=[front+b*Vector3(6.979,0.,9.427),front+b*Vector3(.328,3.076,.742)]
		shots[key+"Window"]=[front+b*Vector3(1.611,0.,3.569),front+b*Vector3(3.382,1.536,.0)]
		shots[key+"In"]=[front+b*Vector3(.966,0.,-1.241),front+b*Vector3(-1.242,1.219,-6.267)]
	shots["northwalk"]=[Vector3(.437,30.,-13.403),Vector3(.038,33.891,-25.054)]
	shots["upstairs"]=[Vector3(-3.044,30.,-27.83),Vector3(.428,34.288,-35.207)]
	shots["window"]=[Vector3(-.318,30.,-32.182),Vector3(-1.244,31.752,-35.15)]
	shots["rib"]=[Vector3(-2.513,30.,-24.496),Vector3(.044,34.573,-19.022)]
	shots["stair"]=[Vector3(-3.23,33.1,-31.009),Vector3(-2.12,34.743,-35.138)]
	shots["skyglass"]=[Vector3(.32,30.,-18.6),Vector3(.171,41.,-28.875)]
	shots["shadows"]=[Vector3(-3.958,30.,-32.128),Vector3(-2.126,35.,-35.0)]
	shots["flats"]=[Vector3(2.33,30.,26.113),Vector3(16.792,36.947,18.78)]
	shots["heat"]=[Vector3(3.792,0.,114.062),Vector3(-.079,1.182,112.278)]
	shots["dial"]=[Vector3(1.321,0.,113.193),Vector3(.307,1.683,112.782)]
	shots["pipe"]=[Vector3(1.692,0.,111.811),Vector3(.008,1.156,112.365)]
	shots["frontage"]=[Vector3(12.081,0.,107.763),Vector3(14.173,1.466,108.274)]
	shots["backlane"]=[Vector3(21.70,0.,106.738),Vector3(21.068,1.673,108.58)]
	shots["loft"]=[Vector3(-2.542,30.,-36.238),Vector3(.072,31.325,-42.201)]
	shots["sideboard"]=[Vector3(-2.278,30.,-40.519),Vector3(-2.821,30.816,-43.264)]
	shots["parlour"]=[Vector3(15.044,.0,107.35),Vector3(19.97,1.146,109.077)]
	shots["hut"]=[Vector3(-2.335,0.,103.786),Vector3(-4.269,1.109,100.943)]
	shots["northsash"]=[Vector3(-2.655,30.,-32.533),Vector3(-.946,31.66,-35.21)]
	shots["sash"]=[Vector3(-1.27,30.,-33.514),Vector3(-1.204,31.718,-35.244)]
	shots["flat"]=[Vector3(-3.2246,30.,-36.0113),Vector3(-.5022,31.5043,-41.3544)]
	shots["quilt"]=[Vector3(1.526,30.,-38.714),Vector3(3.312,30.763,-40.894)]
	shots["tea"]=[Vector3(-.194,30.,-37.505),Vector3(.216,30.928,-39.071)]
	shots["desk"]=[Vector3(-3.124,30.,-41.47),Vector3(-3.338,31.179,-43.017)]
	shots["hearth"]=[Vector3(3.41,30.,-42.103),Vector3(-1.96,31.267,-37.226)]
	shots["roofline"]=[Vector3(1.83,30.,-44.96),Vector3(.447,32.773,-56.442)]
	shots["return"]=[Vector3(15.677,0.,-70.488),Vector3(9.57,17.231,-97.642)]
	for id:String in shots:
		if not OS.get_cmdline_user_args().is_empty() and id not in OS.get_cmdline_user_args():continue
		var spot:Vector3=shots[id][0]
		game.market.vehicles[1].cabin.pose(0.,0.,1.,0.,1. if id=="busdoor" else 0.,0.,0.)
		var eye_height:float={"heat":1.239,"dial":1.883,"pipe":1.317,"grasp":1.389,"cradle":1.431,"supper":1.425,"upstairs":1.594,"rib":1.718}.get(id,1.61)
		var dir:Vector3=(shots[id][1]-spot-Vector3.UP*eye_height).normalized()
		if id in ["flat","tea","quilt","desk"]:
			eye_height={"flat":1.7049,"tea":1.363,"quilt":1.177,"desk":1.358}[id]
			dir=(shots[id][1]-spot-Vector3.UP*eye_height).normalized()
		game.player.warp(spot,atan2(-dir.x,-dir.z),asin(dir.y))
		game.player.position=spot
		game.player.eyes.position.y=eye_height
		game.player.eyes.fov=58.
		if id.ends_with("Window"):game.player.eyes.fov=45.
		if id=="life":game.player.eyes.fov=64.
		if id in ["streetA","streetB","streetC","intro"]:
			game.player.eyes.fov={"streetA":54.,"streetB":58.,"streetC":61.,"intro":58.}[id]
		if id=="WestInn":game.player.eyes.fov=49.51
		if id in ["Canteen","Fish","Pump","Dorm","steamer","dining","redawning"]:
			game.player.eyes.fov={"Canteen":39.788,"Fish":43.3,"Pump":47.7,"Dorm":43.21,"steamer":31.4,"dining":56.31811,"redawning":41.11}[id]
		if id=="innBench" or id=="innTea":game.player.eyes.fov=39.
		if id=="blizzard":
			game.life.cold=1.
			game.weather.flakes.intensity=1.
		if id=="dresser":game.player.eyes.fov=43.41
		if id=="supper":game.player.eyes.fov=39.82
		if id in ["heat","dial","pipe"]:game.player.eyes.fov={"heat":37.8,"dial":20.94,"pipe":30.7}[id]
		if id in ["grasp","cradle","upstairs","window","rib","stair","skyglass","shadows"]:
			game.player.eyes.fov={"grasp":26.,"cradle":27.4,"upstairs":45.92,"window":46.13,"rib":51.14}.get(id,53.1)
		if id=="portrait":game.player.eyes.fov=18.
		if id in ["flat","tea","quilt","desk"]:game.player.eyes.fov={"flat":52.77103,"tea":39.44,"quilt":43.83,"desk":41.07}[id]
		if id=="steam":game.player.eyes.fov=37.
		game.weather.tick=0.
		game.weather.focus(game.player.eyes,1.,true)
		for step in 15:await process_frame
		await RenderingServer.frame_post_draw
		var pic:=v.get_texture().get_image()
		pic.save_png(folder+id+".png")
		print(id," at ",game.player.position)
	v.queue_free()
	await process_frame
	await process_frame
	quit()
