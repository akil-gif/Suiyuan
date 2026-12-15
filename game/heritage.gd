extends RefCounted
## Registered Blender shells are aligned at the pedestrian entrance (+Z).
## Each mesh keeps its rest pose for hinges, destructive changes and reload.
const Kit=preload("res://kit.gd")
const Shop=preload("res://workshop.gd")
const Fabric=preload("res://structures.gd")
const UP:=Vector3.UP
const NORTH:="H0_300_-3960"
const RIBS:=[-6.389,-4.715,-.924,.924,4.715,6.389]
const LANES:={"Canteen":-4.396,"Fish":-4.396,"Pump":4.071,"Dorm":-4.396}
const BLOCKS:={
	"Canteen":["小梁食堂",3.371,Vector3(-2.668,1.785,.264),.621,Kit.Finish.BRICK],
	"Fish":["东渠鱼市",3.694,Vector3(.021,4.64,.318),.846,Kit.Finish.TIN],
	"Pump":["旧泵房",4.698,Vector3(-1.08,3.593,.361),.673,Kit.Finish.SLAB],
	"Dorm":["织工宿舍",6.061,Vector3(1.977,2.06,.168),.296,Kit.Finish.PLASTER],
	"SouthClock":["南关车场",6.64,Vector3(.0,3.475,.301),.665,Kit.Finish.PLASTER],
	"ColdHouse":["东渠冰厂",5.31,Vector3(.259,4.13,.32),.774,Kit.Finish.TIN],
	"Salvage":["北口拆车",5.06,Vector3(0,3.774,.492),.633,Kit.Finish.TIN],
	"WestInn":["西驿客店",9.04,Vector3(4.911,5.294,2.612),.93,Kit.Finish.BRICK],
	"Bath":["大众浴池",6.23,Vector3(0,3.633,.916),.714,Kit.Finish.BRICK],
	"CarHome":["补胎",5.94,Vector3(-5.633,2.781,2.178),.692,Kit.Finish.TIN],
	"Seed":["种子库",6.51,Vector3(0.,3.32,.448),.624,Kit.Finish.BRICK],
	"Clinic":["夜班诊所",6.51,Vector3(0.,3.32,.448),.614,Kit.Finish.PLASTER]}
const WHITE:=Color("f9e2ad")
const INK:=Color("291f1e")
const BLUE:=Color("37505a")
const STOOL:=Color("805735")

static func mount(k:Kit,address:Dictionary,name_:String,p:Vector3,yaw:float,limit:float)->MeshInstance3D:
	var mesh:=Shop.place(k.host,"Block_"+name_,p,limit)
	mesh.rotation.y=yaw
	if not address.is_empty():
		address.models.append([mesh,mesh.transform])
	return mesh

static func attach(k:Kit,wall:Dictionary,asset:String,p:Vector3,yaw:float,stretch:float=1.)->void:
	var unit:=Shop.place(k.host,"Yard_"+asset,p,63.)
	unit.scale.x=stretch
	unit.rotation.y=yaw
	wall.models.append([unit,unit.transform])

static func light(k:Kit,house:Dictionary,p:Vector3,color:Color,strength:float,radius:float,gloss:float=.174)->void:
	var lamp:=OmniLight3D.new()
	lamp.position=p
	lamp.light_energy=strength
	lamp.light_color=color
	lamp.omni_range=radius
	lamp.light_size=.184
	lamp.light_specular=gloss
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=22.7
	lamp.distance_fade_length=8.
	k.host.add_child(lamp)
	if not house.is_empty():house.cap.labels.append(lamp)

static func solid(k:Kit,p:Vector3,yaw:float,size:Vector3,rake:float=0.)->void:
	var volume:=BoxShape3D.new()
	volume.size=size
	k._collide(p,Vector3(0,yaw,rake),volume)

static func print_sign(k:Kit,s:String,p:Vector3,yaw:float,height:float,c:Color)->void:
	var lab:=k.sign_text(s,p,yaw,height,c)
	lab.font=preload("res://lettering.gd").brush()
	lab.line_spacing=-6.
	lab.shaded=true
	lab.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS

static func build(k:Kit,f:Fabric,foot:Vector3,yaw:float,token:String)->Dictionary:
	var spec:Array=BLOCKS[token]
	var hall:=token in ["Clinic","Seed"]
	var half:=5. if hall else 6.2
	var d:=8.33 if hall else 8.8
	var top:float=spec[1]
	var b:=Basis(UP,yaw)
	var rot:=UP*yaw
	var p:=foot+b.z*(d*.5)
	var house:=f.begin(k,foot,yaw,half*2.,d,top)
	var dx:float=LANES.get(token,0.)
	var doorway:=p+b.x*dx
	house.title=spec[0]
	house.asset=token
	mount(k,house.cap,token,p,yaw,151.)
	for side in [1,2,3]:
		var a:float=yaw+side*PI*.5
		var axis:=Basis(UP,a)
		var offset:=d*.5 if side==2 else half
		var length:=half*2. if side==2 else d
		var n:=floori(length/2.56)
		var span:float=(length-.82)/n
		for j in n:
			var pos:=foot+axis.z*(offset+.003)+axis.x*(j-(n-1)*.5)*span
			f.bay(k,house,side,j,n,span,pos,a,spec[4],Color("81695b") if spec[4]==Kit.Finish.BRICK else Color("786f62"))
			if token in ["Canteen","WestInn","Dorm"]:
				attach(k,k.part,"Lining"+str(1 if j==0 else (2 if j==n-1 else 0)),pos,a,span/2.89)
	for s:float in [-1.,1.]:
		var width:=half-.83-dx*s
		var center:=p+b.x*(half-width*.5)*s
		var key:=str(house.id)+("/L" if s<0 else "/R")
		var panel:=f._new(key,house.id,"wall",center,yaw,width,4)
		house.walls.append(key)
		k.part=panel
		mount(k,panel,token+("_L" if s<0 else "_R"),p,yaw,104.)
		solid(k,center-b.z*.093+UP*1.492,yaw,Vector3(width,2.984,.561 if not hall else .646))
		if token=="Seed":
			solid(k,p+b*Vector3(s*2.65,1.403,.636),yaw,Vector3(3.374,2.782,1.048))
		if token in ["ColdHouse","Salvage","Bath"]:
			solid(k,center+b.z*.244+UP*1.117,yaw,Vector3(width,2.234,.38))
		if token in ["ColdHouse","Clinic","WestInn","CarHome","SouthClock"]:
			var span:float={"ColdHouse":1.311,"Clinic":2.186,"WestInn":2.323,"CarHome":2.61,"SouthClock":2.897}[token]
			var x:float={"ColdHouse":1.82,"Clinic":2.82,"WestInn":2.989,"CarHome":3.451,"SouthClock":2.51}[token]
			if (token!="SouthClock" or s>0.) and (token!="Clinic" or s<0.):
				solid(k,p+b*Vector3(s*x,.589,-.604),yaw,Vector3(span,1.178,.628))
	var key:=str(house.id)+"/entry"
	var leaf:=f._new(key,house.id,"door",doorway,yaw,1.55,2)
	f.count_doors+=1
	house.door=key
	house.walls.append(key)
	k.part=leaf
	mount(k,leaf,token+"_D",doorway,yaw,92.)
	solid(k,doorway+UP*1.166,yaw,Vector3(1.541,2.332,.154))
	f.cover(k,house)
	solid(k,doorway+UP*2.66,yaw,Vector3(1.688,.665,.34))
	solid(k,foot+UP*(2.966+top)*.5,yaw,Vector3(half*2.,top-2.966,d))
	var board:String={"Canteen":"食\n堂","Fish":"鱼市","Pump":"泵房","Dorm":"12"}.get(token,spec[0])
	if token=="WestInn":board="西\n驿\n客\n店"
	if token=="CarHome":board="补\n胎"
	print_sign(k,board,p+b*Vector3(spec[2]),yaw,spec[3],WHITE if token in ["Seed","CarHome","WestInn","Dorm"] else INK)
	if token=="Salvage":k.sign_text("07",p+b*Vector3(1.704,5.666,.213),yaw,1.703,Color("f2d3a7"))
	if token=="SouthClock":
		for i in 12:
			var a:=TAU*i/12.
			k.sign_text(str(12 if i==0 else i),p+b*Vector3(sin(a)*.598,5.298+.598*cos(a),.241),yaw,.204,INK)
	# Display and storage furniture is attached to the shell, the individual
	# belongings on top are physical bodies owned by the player's goods system.
	var desk:=p+b*Vector3(-2.14,0.,-d+1.085)
	if token=="Canteen":
		_plant(k,p,b,yaw)
		attach(k,house.cap,"Dining",p,yaw)
		var menu:=p+b*Vector3(-2.887,2.166,-8.308)
		print_sign(k,"今日供应",menu,yaw,.138,Color("ddd3bf"))
		for line in 3:
			print_sign(k,["酸菜粉条   三角","土豆炖菜   两角","白面馒头   五分"][line],menu-UP*(.244+.167*line),yaw,.082,Color("bdb6aa"))
	f.dresser(k,house,desk+UP*.025,1.084,0 if token=="Canteen" else -1)
	if token in LANES:
		_trades(k,house,token,p,yaw,b)
		k.part={}
		return house
	var fixtures:Dictionary={
		"Bath":[Vector3(0,2.428,1.13),2.219],
		"Clinic":[Vector3(0,2.283,.889),1.323],
		"Seed":[Vector3(0,2.284,.961),1.413],
		"SouthClock":[Vector3(-.732,3.639,1.676),1.09],
		"WestInn":[Vector3(.0,2.227,1.34),1.33],
		"CarHome":[Vector3(.063,2.454,1.307),1.81],
		"ColdHouse":[Vector3(-3.61,2.426,.979),1.881],
		"Salvage":[Vector3(-2.571,2.526,.92),1.75]}
	var shade:=Color("bce9e1") if token in ["ColdHouse","Clinic"] else Color("ffbe7b")
	for i in [-1.,1.]:
		light(k,house,p+b*Vector3(i*2.441,2.375,-3.635+i*1.74),shade,3.41,6.785)
	var at:Vector3=fixtures[token][0]
	light(k,house,p+b*at,shade,fixtures[token][1],5.24)
	if token in ["ColdHouse","Salvage"]:light(k,house,p+b*Vector3(-at.x,at.y,at.z),shade,1.47,4.33)
	for side:float in [-1.,1.]:
		var glow:=Color("ffe6b8") if token=="Seed" else shade
		light(k,house,p+b*Vector3(side*2.743,2.167,-1.312),glow,2.43 if token!="Seed" else 3.79,3.97)
		if token=="WestInn":
			light(k,house,p+b*Vector3(side*3.68,2.277,1.349),Color("ffd399"),1.292,4.661)
		if token=="Salvage":
			solid(k,p+b*Vector3(side*4.538,.664,-4.366),yaw,Vector3(1.209,1.324,1.933))
		if token=="Seed":
			solid(k,p+b*Vector3(side*3.112,.753,-3.17),yaw,Vector3(2.666,1.497,.795))
		if token=="Clinic":
			solid(k,p+b*Vector3(side*3.,.395,-3.71),yaw,Vector3(2.033,.79,.946))
		if token=="Bath":
			solid(k,p+b*Vector3(side*3.319,.949,-3.732),yaw,Vector3(3.52,1.901,.858))
	if token=="ColdHouse":solid(k,p+b*Vector3(3.845,.871,-3.2),yaw,Vector3(2.666,1.731,1.174))
	if token=="SouthClock":
		for s:float in [-1.,1.]:
			for z in [1.621,5.47]:solid(k,p+b*Vector3(s*5.768,1.886,z),yaw,Vector3(.297,3.799,.298))
			for j in 3:solid(k,p+b*Vector3(3.233*s,.45,-2.02-j*1.52),yaw,Vector3(2.65,.9,.563))
			solid(k,p+b*Vector3(s*3.696,.536,4.673),yaw,Vector3(3.91,1.076,.089))
			solid(k,p+b*Vector3(s*2.89,.536,2.336),yaw,Vector3(2.369,1.076,.089))
			light(k,house,p+b*Vector3(3.78*s,3.361,2.08),Color("ffd29c"),2.681,5.689)
		light(k,house,p+b*Vector3(0,5.8,1.121),WHITE,.88,4.178)
	elif token=="ColdHouse":
		solid(k,p+b*Vector3(-7.14,3.461,.43),yaw,Vector3(2.135,6.878,1.962))
		for s:float in [-1.,1.]:solid(k,p+b*Vector3(s*4.677,.562,1.031),yaw,Vector3(1.413,1.123,.987))
		solid(k,p+b*Vector3(-4.172,1.109,1.939),yaw,Vector3(2.449,2.21,.189))
	elif token=="Salvage":
		solid(k,p+b*Vector3(-4.482,.587,1.391),yaw,Vector3(2.269,1.161,1.336))
		solid(k,p+b*Vector3(4.389,.862,1.544),yaw,Vector3(3.276,1.714,1.311))
	elif token in ["WestInn","CarHome"]:
		var s:float=-1. if token=="WestInn" else 1.
		var z:=2.523 if s<0. else 2.432
		solid(k,p+b*Vector3(s*3.489,1.464,z),yaw,Vector3(5.377,.139,1.109),s*.576)
		solid(k,p+b*Vector3(s*3.489,1.962,z+.491),yaw,Vector3(5.374,1.014,.095),s*.576)
		solid(k,p+b*Vector3(.0,2.871,1.037),yaw,Vector3(12.456,.24,2.104))
		if s<0.:
			solid(k,p+b*Vector3(-5.063,1.056,2.082),yaw,Vector3(2.214,2.065,1.395))
			for row:Array in [
				[Vector3(-4.912,.763,2.791),Vector3(1.849,1.527,.653)],
				[Vector3(-6.713,.646,2.736),Vector3(1.727,1.291,1.26)],
				[Vector3(-3.476,.183,3.117),Vector3(.914,.363,.368)],
				[Vector3(3.841,.28,.911),Vector3(2.401,.542,.668)],
				[Vector3(3.363,.315,1.97),Vector3(1.328,.621,.648)],
				[Vector3(5.338,.509,2.153),Vector3(1.766,1.017,.377)],
				[Vector3(3.84,.406,-3.426),Vector3(2.209,.756,.881)],
				[Vector3(-4.308,.454,-4.11),Vector3(2.644,.875,.764)],
				[Vector3(4.741,.621,-7.776),Vector3(1.756,1.237,.691)],
				[Vector3(7.671,3.327,4.31),Vector3(.211,6.658,.247)]]:
				solid(k,p+b*Vector3(row[0]),yaw,row[1])
			for sz:float in [-.841,.84]:solid(k,p+b*Vector3(3.84,.249,-3.426+sz),yaw,Vector3(2.128,.433,.4))
			for x:float in [-5.953,-2.232,2.232,5.953]:solid(k,p+b*Vector3(x,1.409,1.687),yaw,Vector3(.218,2.81,.23))
			for i in 5:solid(k,p+b*Vector3(7.22,1.401,.872-2.261*i),yaw,Vector3(.181,2.814,.188))
			light(k,house,p+b*Vector3(7.562,5.274,5.217),Color("f0cd9b"),2.883,7.91)
			solid(k,p+b*Vector3(.0,5.893,1.037),yaw,Vector3(12.84,.214,2.104))
			solid(k,p+b*Vector3(.0,3.418,1.711),yaw,Vector3(11.942,.891,.088))
		else:solid(k,p+b*Vector3(-4.918,.699,2.557),yaw,Vector3(1.076,1.397,1.082))
	elif token in ["Bath","Clinic","Seed"]:
		for s:float in [-1.,1.]:
			var pos:=Vector3(s*3.81,.293,1.347) if not hall else Vector3(s*3.468,.276,1.763 if token=="Seed" else 1.079)
			solid(k,p+b*pos,yaw,Vector3(2.849 if not hall else 1.439,.529,.541))
	k.part={}
	return house

static func _plant(k:Kit,p:Vector3,b:Basis,yaw:float)->void:
	# District supply stays in service when the individual canteen is down.
	var former:=k.part
	k.part={}
	var unit:=Shop.place(k.host,"Yard_Heating",p,92.)
	unit.rotation.y=yaw
	for i in 7:
		var loc:=Vector3(-5.774+13.614*(i/3.),.996,-12.177) if i<4 else Vector3(7.84,.996,-12.177+11.809*(i-3)/3.)
		solid(k,p+b*loc,yaw,Vector3(.512,1.993,.517))
	for at:Vector3 in [Vector3(7.781,3.575,-7.77),Vector3(-1.294,3.575,-11.706)]:
		light(k,{},p+b*at,Color("ffcd89"),1.617,5.617)
	k.part=former

static func _pool(k:Kit,site:Dictionary,p:Vector3)->void:
	var beam:=SpotLight3D.new()
	beam.position=p
	beam.rotation.x=-PI*.5
	beam.light_energy=4.971
	beam.light_color=Color("ffbb76")
	beam.light_specular=.527
	beam.spot_range=3.652
	beam.spot_angle=53.
	beam.spot_angle_attenuation=.863
	beam.shadow_enabled=true
	beam.shadow_bias=.034
	beam.shadow_normal_bias=.542
	beam.light_size=.119
	beam.distance_fade_enabled=true
	beam.distance_fade_begin=12.
	beam.distance_fade_length=5.5
	beam.distance_fade_shadow=8.
	k.host.add_child(beam)
	site.cap.labels.append(beam)

static func _trades(k:Kit,site:Dictionary,token:String,p:Vector3,yaw:float,b:Basis)->void:
	var shape:Array=[]
	var lights:Array=[]
	var warm:=Color("ffba73")
	var led:=Color("bee0eb")
	for s:float in [-1.,1.]:
		for i in 5:shape.append([s*5.818,.024,-.821-1.823*i,.184,2.723,.173])
		if token=="Canteen":continue
		light(k,site,p+b*Vector3(2.986*s,2.3,-5.77),led if token=="Pump" else warm,3.042,6.217)
		light(k,site,p+b*Vector3(2.941*s,2.297,-1.349),led if token=="Fish" else warm,2.814,5.178)
	match token:
		"Canteen":
			shape.append_array([[-.301,.018,1.231,2.542,.78,.681],[-.33,.017,.567,2.416,.459,.37],
				[-.33,.017,1.893,2.416,.459,.37],[3.587,.015,1.933,3.266,.948,.922],
				[-2.228,.02,2.72,.09,2.296,.086],[5.86,.02,2.72,.09,2.296,.086],
				[-2.981,.014,1.084,.945,.454,.417],[5.511,.014,1.084,.413,.454,.417],
				[-6.456,.02,2.621,1.764,.98,.389]])
			for lamp:Vector3 in [Vector3(-.562,2.213,-1.504),Vector3(-.562,2.271,-5.067),
					Vector3(2.961,2.217,-4.991),Vector3(2.961,2.428,-3.604),Vector3(2.961,2.279,-1.433)]:
				light(k,site,p+b*(lamp-Vector3.UP*.251),Color("ffb369"),.311,3.187)
				_pool(k,site,p+b*(lamp-Vector3.UP*.097))
			for x:float in [-.562,2.961]:
				for z:float in [-1.647,-4.88]:
					shape.append([x,.023,z,2.423,.753,.846])
					for dd:float in [-.818,.803]:shape.append([x,.037,z+dd,2.243,.433,.381])
			for x:float in [-4.335,-1.445,1.445,4.335]:
				light(k,site,p+b*Vector3(x,1.91,-8.116),Color("87bbf6"),1.032,3.986)
			for z:float in [-1.74,-4.4,-7.06]:
				light(k,site,p+b*Vector3(5.576,1.933,z),Color("8bbbf7"),1.045,3.692)
			lights=[[-1.719,1.979,2.23,1.441],[3.911,1.98,2.23,1.832]]
		"Fish":
			for x:float in [-3.14,.215,5.836]:shape.append([x,.01,2.96,.173,2.685,.161])
			for x:float in [-1.466,3.897]:shape.append([x,.012,2.117,2.432,.737,.959])
			shape.append_array([[3.126,.047,-3.267,3.239,.99,1.237],[-1.023,.041,-3.661,2.342,.527,.527]])
			lights=[[-4.397,2.131,1.151,1.64],[-.562,2.131,1.151,1.382],[4.841,2.121,1.151,1.975]]
		"Pump":
			shape.append_array([[-1.761,.037,2.494,7.451,1.319,.522],[1.802,1.281,1.372,.542,.803,2.27]])
			for x:float in [-3.061,.156]:shape.append([x+.322,.037,-2.954,2.311,1.771,1.399])
			lights=[[4.071,2.352,.574,2.168]]
		"Dorm":
			for x:float in [-3.61,-.314,2.807,5.981]:shape.append([x,.016,1.527,.168,2.932,.168])
			for s:float in [-1.,1.]:shape.append([-4.391+s*1.071,.015,1.427,.144,2.819,.175])
			shape.append_array([[-1.88,.016,.996,2.288,1.623,.634],[1.538,.011,1.078,2.064,.581,.691],
				[4.182,.012,1.929,1.781,1.,.376],[3.683,.036,-2.993,2.17,.757,.853],[3.634,.037,-3.916,1.939,.437,.442]])
			for x:float in [-2.499,-.188]:shape.append([x,.043,-3.28,1.817,.67,1.287])
			lights=[[-4.397,2.241,1.077,1.643]]
	for row:Array in shape:
		solid(k,p+b*Vector3(row[0],row[1]+row[4]*.5,row[2]),yaw,Vector3(row[3],row[4],row[5]))
	for row:Array in lights:light(k,site,p+b*Vector3(row[0],row[1],row[2]),warm,row[3],5.652)

static func projecting_bay(site:Dictionary,i:int,windows:int)->int:
	var index:=absi(hash(site.id))
	if i%2==0 or (i+index)%3==2:return -1
	var bay:=posmod(index+i*7,windows)
	if i==1 and bay==0:return -1
	return bay

static func flats(k:Kit,site:Dictionary,style:int,w:float,d:float,n:int)->void:
	var b:=Basis(UP,site.yaw)
	var center:Vector3=site.floor+b.z*d*.5
	var index:=absi(hash(site.id))
	var windows:=floori(w/2.42)
	var inc:=(w-.82)/windows
	var front:=center-b.x*(windows-1)*inc*.5
	if site.id==NORTH:
		mount(k,site.cap,"North",center,site.yaw,224.)
		light(k,site,center+b*Vector3(-3.705,2.362,.726),Color("ffc389"),1.341,3.65)
		for at:Vector3 in [Vector3(-3.363,5.126,-1.056),Vector3(-.893,5.126,-1.056),Vector3(.837,8.126,-1.056),Vector3(3.307,8.126,-1.056)]:
			light(k,site,center+b*at,Color("ffcd94"),.676,2.278,.002)
		print_sign(k,"北\n七",center+b*Vector3(-2.184,1.769,.264),site.yaw,.181,WHITE)
		return
	if style in [0,3,5]:mount(k,site.cap,"Stoop",front,site.yaw,37.)
	for floor_id in range(1,n):
		var segment:=projecting_bay(site,floor_id,windows)
		if segment<0:continue
		var origin:=center+b.x*(segment-.5*(windows-1))*inc+UP*(3.*floor_id+.483)
		mount(k,site.cap,"Bay"+str((index+floor_id)%4),origin,site.yaw,57.)
	var setback:bool=site.floor.z<=-10.5 and absf(Vector2(site.floor.x,site.floor.z).length()-39.6)<.04
	if index%3==0 and not setback:mount(k,site.cap,"Cistern",site.floor+UP*(site.height+.172)+b.x*(w*.208)+b.z*1.52,site.yaw,105.)

static func arcade(k:Kit)->void:
	var p:=Vector3(0,30.,-21.13)
	mount(k,{},"Promenade",p,.0,97.)
	for i in RIBS.size():
		var z:=p.z+float(RIBS[i])
		for s:float in [-1.,1.]:
			solid(k,Vector3(s*4.403,32.273,z),0.,Vector3(.216,4.546,.247))
			solid(k,Vector3(s*4.403,30.305,z),0.,Vector3(.367,.61,.394))
			if i==1 or i==4:light(k,{},Vector3(s*2.064506,34.568,z),Color("ffd3a1"),2.461,6.568,.054)
