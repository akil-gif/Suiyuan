extends RefCounted
## The outer road follows the wall. Each gate leads to a different working
## district. Coordinates in ward space are across the road, elevation, radius.
const Heritage=preload("res://heritage.gd")
const Kit=preload("res://kit.gd")
const Cast=preload("res://civil.gd")
const Fabric=preload("res://structures.gd")
const U:=Vector3.UP
const DARK:=Color("29343c")
const COLD:=Color("626f75")
const SNOW:=Color("c2cdd3")
const OXIDE:=Color("8c4230")
const DANGER:=Color("e5a44b")
const LAMP:=Color("ffd595")
const PORTS:=["南关","东闸","北口","西驿"]
const WARDS:=["南关车场","东渠冰厂","北口拆车场","西驿货栈"]
const SHOPS:=[
	["末班车候车室","南关旅店","红线缝补铺","小梁食堂"],
	["冰窖值班室","东渠鱼市","水泵房","盐灯社"],
	["旧件交易所","拆车工棚","废铁秤房","炉桥会"],
	["白岭货运","粮秣栈","灰轨车行","西驿客店"]]
const BANNERS:=[Color("8e3b2e"),Color("20666d"),Color("9a572f"),Color("40536b")]
var kit:Kit
var fabric:Fabric
var host:Node3D
var house:Callable
var rng:=RandomNumberGenerator.new()
var corners:Array[Dictionary]=[]

static func district(p:Vector3)->String:
	var q:=Vector2(p.x,p.z)
	if q.length()<148.5:return ""
	var a:=fposmod(atan2(p.x,p.z)+PI*.25,TAU)
	var i:=floori(a/(PI*.5))%4
	if minf(absf(p.x),absf(p.z))<39.:return WARDS[i]
	return ["南东风口","东堤晒场","西北盐场","西南棉站"][floori(fposmod(atan2(p.x,p.z),TAU)/(PI*.5))%4]

static func passage(k:Kit,slot:int,theta:float,width:float)->void:
	var b:=Basis(U,theta)
	var p:=b.z*150.
	var rot:=U*theta
	var beam:=5.66
	k.clad(p+U*9.41,Vector3(width+.24,7.36,4.61),COLD,Kit.Finish.SLAB,rot,true)
	k.box(p+U*13.151,Vector3(width+.43,.187,4.71),SNOW,rot)
	for s:float in [-1.,1.]:
		k.clad(p+b.x*s*4.202+U*2.863,Vector3(1.552,5.762,5.63),DARK,Kit.Finish.SLAB,rot,true)
		for face:float in [-1.,1.]:
			var pier:=p+b.x*s*4.202+b.z*face*2.852
			k.box(pier+U*2.981,Vector3(1.17,5.36,.122),COLD,rot)
			for j in 5:
				k.box(pier+U*(.497+j*.45)+b.z*face*.078,Vector3(1.05,.17,.056),DANGER if j%2 else DARK,Vector3(0.,theta,s*.179))
		for j in 4:
			k.box(p+b.z*s*2.512+U*(6.14+j*.421),Vector3(7.471,.309,.182),DARK,rot)
		k.box(p+b.z*s*2.632+U*8.982,Vector3(8.8,1.943,.271),BANNERS[slot],rot)
		k.sign_text(PORTS[slot]+"   /   "+("燧原城" if s>0 else WARDS[slot]),p+b.z*s*2.807+U*8.976,theta if s>0. else theta+PI,.842,LAMP)
		k.box(p+b.z*s*2.514+U*11.494,Vector3(8.92,.466,.192),LAMP,rot,false,1.295)
		for x in 4:
			k.box(p+b.z*s*2.691+b.x*(x-1.5)*2.138+U*11.494,Vector3(.13,.668,.125),DARK,rot)
		k.box(p+b.z*s*1.959+U*beam,Vector3(5.58,.057,.119),LAMP,rot,false,2.19)

func build(h:Node3D,k:Kit,system:Fabric,construct:Callable)->void:
	host=h
	kit=k
	fabric=system
	house=construct
	rng.seed=195127
	# Real glazed arcade and two independent shop houses.
	for side:float in [-1.,1.]:
		var origin:=Vector3(10.44*side,30.,-21.13)
		var direction:=-PI*.5*side
		var hall:=Heritage.build(kit,fabric,origin,direction,"Seed" if side<0 else "Clinic")
		corners.append({"id":hall.id,"p":origin+Basis(U,direction).z*8.61,"yaw":direction,"area":4,"title":hall.title})
	Heritage.arcade(kit)
	for i in 4:
		var theta:=PI*.5*i
		var b:=Basis(U,theta)
		for j in 4:
			var sign_:float=-1. if j%2==0 else 1.
			var z:float=167.85 if j<2 else 197.33
			var p:=b*Vector3(sign_*(11.57+.65*((i+j)%2)),0,z)
			var yaw:=theta-sign_*PI*.5
			if j==[0,0,1,3][i]:
				var custom:String=["SouthClock","ColdHouse","Salvage","WestInn"][i]
				p=b*Vector3(sign_*(14.68 if i==0 else 14.19),0,z)
				var hall:=Heritage.build(kit,fabric,p,yaw,custom)
				corners.append({"id":hall.id,"p":p+Basis(U,yaw).z*(9.832 if i==0 else 9.01),"yaw":yaw,"area":i,"title":hall.title})
				continue
			if j==[3,1,2,0][i]:
				var trade:String=["Canteen","Fish","Pump","Dorm"][i]
				p=b*Vector3(sign_*14.141,0,z)
				var venue:=Heritage.build(kit,fabric,p,yaw,trade)
				corners.append({"id":venue.id,"p":p+Basis(U,yaw)*Vector3(-3.317 if trade=="Canteen" else .0,0.,9.316),"yaw":yaw,"area":i,"title":venue.title})
				continue
			var floors:int=[[1,3,1,2],[2,1,2,3],[2,1,1,2],[2,3,2,2]][i][j]
			var place:Dictionary=house.call(p,yaw,11.86-.27*(j%3),8.43+.42*(i%3),floors,false)
			_shopfront(place,SHOPS[i][j],i)
			_roofline(place,i,j)
			kit.part={}
		_landmark(i,b,theta)
		for side:float in [-1.,1.]:
			var p:=b*Vector3(30.85*side,0,163.89)
			var place:Dictionary=house.call(p,theta,14.07,8.733,1+(i+int(side)+1)%2,false)
			_shopfront(place,["保温材料","东渠冷库","旧泵房","过夜仓"][i],i)
			kit.part={}
			# Wind screens and piled cargo occupy the corners of the route.
			for j in 5:
				var loc:=b*Vector3(side*(19.7+j*3.63),0.,193.+rng.randf_range(-2.,3.))
				if i==0 and side>0.:loc+=b.x*9.794-b.z*2.183
				_crates(loc,theta+side*.048,j+i)
		var a:=theta+PI*.25
		var mid:=Basis(U,a)
		for j in 3:
			var p:=mid*Vector3((j-1)*15.683,0,164.3+rng.randf_range(-1.,1.))
			var post:Dictionary=house.call(p,a,11.415,7.53,1+j%2,false)
			_shopfront(post,[["工棚","南线浴池","风塔值守"],["船坞","晒网房","压冰站"],["盐场","北线饭店","旧机仓"],["纺锭房","棉站","织工宿舍"]][i][j],i)
			kit.part={}
		_substation(mid,a,i)
	_edge()

func _shopfront(site:Dictionary,title:String,t:int)->void:
	fabric.cover(kit,site)
	var rot:=float(site.yaw)*U
	var b:=Basis(U,site.yaw)
	var p:Vector3=site.floor+b.z*(site.depth*.5)
	var w:float=site.width
	var face:Color=BANNERS[t]
	site.title=title
	kit.clad(p+U*3.139+b.z*.147,Vector3(w-.814,.879,.128),face,Kit.Finish.OAK,rot)
	kit.box(p+U*3.619+b.z*.212,Vector3(w-.699,.118,.438),SNOW,rot)
	kit.sign_text(title,p+U*3.131+b.z*.239,site.yaw,.58,LAMP)
	for s:float in [-1.,1.]:
		kit.box(p+b.x*s*(w*.5-.52)+U*3.141+b.z*.219,Vector3(.12,.991,.133),DARK,rot)
		var end:=p+b.x*s*(w*.5-.638)+b.z*1.862
		kit.cyl(end+U*1.233,.055,2.473,COLD)
		kit.cyl(end+U*.091,.11,.185,DARK)
		for j in 3:kit.cyl(end+U*(.47+j*.277),.061,.059,face)
	kit.clad(p+b.z*.942+U*2.579,Vector3(w-.41,.073,2.178),face,Kit.Finish.TIN,Vector3(.148,site.yaw,0))
	kit.box(p+b.z*1.956+U*2.39,Vector3(w-.38,.141,.117),DARK,rot)
	kit.box(p+b.z*1.966+U*2.494,Vector3(w-.336,.098,.222),SNOW,rot)
	for j in 7:
		var q:=p+b.x*(j-3)*(w-.726)/6.+b.z*1.962
		kit.box(q+U*2.225,Vector3(.067,.246,.093),DARK,rot)
		kit.cyl(q+U*2.099,.067,.128,LAMP,Vector3.ZERO,false,2.329,12)
		kit.cyl(q+U*2.153,.146,.063,IRON_DULL,Vector3.ZERO,false,0.,12,.043)
	var light:=OmniLight3D.new()
	light.light_color=Color("ffbc7d")
	light.light_energy=1.46
	light.omni_range=4.691
	light.light_size=.31
	light.distance_fade_enabled=true
	light.distance_fade_begin=15.
	light.distance_fade_length=7.
	light.position=p+b.z*1.876+U*1.985
	host.add_child(light)
	site.cap.labels.append(light)
	corners.append({"id":site.id,"p":p+b.z*3.11,"yaw":site.yaw,"area":t,"title":title})

const IRON_DULL:=Color("514842")
func _roofline(site:Dictionary,t:int,j:int)->void:
	var b:=Basis(U,site.yaw)
	var p:Vector3=site.floor+U*(site.height+.167)
	var side:float=1. if j%2 else -1.
	var angle:float=site.yaw
	if t==0 or t==3:
		for s:float in [-1.,1.]:
			var c:=p+b.x*2.91*s+U*.914
			var lean:=Vector3(0.,angle,-s*.241)
			kit.clad(c,Vector3(6.462,.226,site.depth+.733),BANNERS[t],Kit.Finish.TIN,lean)
			kit.box(c+U*.151,Vector3(6.481,.136,site.depth+.741),SNOW,lean)
			for k in 8:
				kit.box(c+b.z*(k-3.5)*1.193+U*.25,Vector3(6.418,.067,.06),COLD,lean)
			kit.box(p+b.z*s*(site.depth*.5+.181)+U*.865,Vector3(8.441,1.388,.166),DARK,U*angle)
			kit.box(p+b.z*s*(site.depth*.5+.288)+U*1.015,Vector3(5.383,.474,.102),LAMP,U*angle,false,.59)
	else:
		for i in 5:
			var q:=p+b.x*(i-2)*2.292+U*.726
			kit.clad(q,Vector3(2.453,.189,site.depth+.524),COLD,Kit.Finish.TIN,Vector3(0.,angle,-.443))
			kit.box(q+U*.166,Vector3(2.493,.128,site.depth+.527),SNOW,Vector3(0.,angle,-.443))
			kit.box(q-b.x*1.05-U*.073,Vector3(.08,1.08,site.depth+.31),Color("997e59"),U*angle,false,.512)
	for i in 3:
		var pole:=p+b*Vector3(side*3.788,0.,i*.736-2.69)
		kit.cyl(pole+U*1.847,.253,3.83,IRON_DULL,Vector3.ZERO,false,0.,16)
		kit.cyl(pole+U*3.67,.34,.147,BANNERS[t])
		kit.cyl(pole+U*3.934,.432,.183,COLD,Vector3.ZERO,false,0.,16,.085)

func _crates(p:Vector3,theta:float,index:int)->void:
	var b:=Basis(U,theta)
	var shade:Color=BANNERS[index%4]
	kit.clad(p+U*1.021,Vector3(2.864,2.034,5.799),shade,Kit.Finish.TIN,U*theta,true)
	for sign_:float in [-1.,1.]:
		for j in 2:
			var end:=p+b*Vector3(sign_*.71,1.027,(j*2-1)*2.929)
			kit.box(end,Vector3(1.342,1.912,.066),shade.darkened(.18),U*theta)
			kit.box(end+b.z*(j*2-1)*.055,Vector3(.071,1.858,.053),COLD,U*theta)
	kit.box(p+U*2.071,Vector3(2.939,.14,5.834),SNOW,U*theta)

func _landmark(t:int,b:Basis,theta:float)->void:
	var c:=Cast.new()
	var base:=b.z*181.996
	c.space(base,theta)
	var horizontal:=Vector3(.0,theta,PI*.5)
	if t==0 or t==2:
		# Different silhouettes of the freight hoist and the coach stop.
		var height:=7.14 if t==2 else 4.626
		for s:float in [-1.,1.]:
			for z:float in [-2.67,2.67]:
				var q:=Vector3(s*5.608,0,z)
				c.beam(q+U*height*.5,Vector3(.242,height,.333),OXIDE,Cast.PAINT,.033)
				c.beam(q+U*.325,Vector3(.523,.65,.602),COLD,Cast.STONE,.055)
				c.tube(q+U*(height-1.48),q+U*(height-.068)+Vector3.RIGHT*(-1.17*s),.096,DARK)
				var vol:=BoxShape3D.new()
				vol.size=Vector3(.468,height,.51)
				kit._collide(base+b*q+U*height*.5,U*theta,vol)
			c.beam(Vector3(0.,height,s*2.67),Vector3(11.79,.555,.341),BANNERS[t],Cast.PAINT,.032)
			c.beam(Vector3(0.,height+.29,s*2.67),Vector3(11.83,.103,.366),SNOW,Cast.SNOW,.021)
			for j in 7:
				c.beam(Vector3((j-3)*1.452,height,s*2.85),Vector3(1.28,.145,.049),DARK,Cast.PANEL,.012)
		if t==0:
			c.beam(U*4.93,Vector3(12.142,.136,6.712),COLD,Cast.PANEL,.032)
			c.beam(U*5.05,Vector3(12.182,.172,6.781),SNOW,Cast.SNOW,.042)
			for j in 7:
				c.beam(Vector3((j-3)*1.697,4.692,0),Vector3(.084,.267,6.46),DARK,Cast.CAST,.009)
		else:
			for q in 8:
				c.tube(Vector3((q-4)*1.374,height+.377,-2.653),Vector3((q-3)*1.374,height+.42,2.653),.074,DARK)
			c.beam(Vector3(1.81,height-.312,0.),Vector3(1.932,.536,6.107),DANGER,Cast.PAINT,.062)
			for j in 2:c.tube(Vector3(1.53+j*.596,height-.531,.0),Vector3(1.53+j*.596,3.234,.0),.024,DARK)
			c.beam(Vector3(1.837,3.211,.0),Vector3(.975,.338,.369),OXIDE,Cast.PAINT,.065)
	else:
		for sign_:float in [-1.,1.]:
			var center:=base+b.x*sign_*19.39
			for j in 2:
				var a:=center+b.z*(j*10.8-6.42)
				var tall:=6.411 if t==1 else 10.624
				kit.cyl(a+U*tall*.5,1.712,tall,COLD if t==1 else Color("7c6856"),Vector3.ZERO,true,0.,28)
				kit.cyl(a+U*(tall+.347),1.831,.716,SNOW,Vector3.ZERO,false,0.,28,.31)
				for k in 8:
					kit.cyl(a+U*(.268+tall*k/8.),1.767,.118,DARK if k!=5 else OXIDE,Vector3.ZERO,false,0.,28)
			kit.cyl(center-b.z*1.02+U*4.356,.269,11.56,DARK,Vector3(PI*.5,theta,0.))
			kit.cyl(base+b.x*sign_*12.5+U*4.356,.281,13.521,DARK,horizontal)
			kit.cyl(base+b.x*sign_*5.918+U*2.137,.286,4.316,COLD)
		c.beam(U*4.389,Vector3(12.04,.471,.694),BANNERS[t],Cast.OXIDE,.065)
	var light:=OmniLight3D.new()
	light.position=base+U*3.487
	light.light_color=Color("ffd3a4")
	light.light_energy=3.46
	light.omni_range=7.
	light.distance_fade_enabled=true
	light.distance_fade_begin=24.
	light.distance_fade_length=10.
	host.add_child(light)
	c.build(host,112.)
	for s:float in [-1.,1.]:
		var y:=4.607 if t==0 else (7.146 if t==2 else 4.38)
		var sign_p:=base+U*y+b.z*(2.976 if t%2==0 else .396)*s
		kit.box(sign_p,Vector3(4.978,.733,.149),DARK,U*theta)
		kit.sign_text(WARDS[t],sign_p+b.z*s*.084,theta if s>0 else theta+PI,.482,LAMP)
		kit.box(sign_p+U*.414,Vector3(5.178,.11,.293),SNOW,U*theta)
		var hang:=base+b.z*s*2.031+U*3.511
		var hook_y:float=[4.835,4.4,7.12,4.4][t]
		kit.box(base+b.z*s*1.023+U*hook_y,Vector3(1.48,.123,2.261),DARK,U*theta)
		for j:float in [-1.,1.]:
			kit.cyl(hang+b.x*j*.598+U*(hook_y-3.511)*.5,.026,hook_y-3.511,DARK)
		kit.box(hang+U*.081,Vector3(1.757,.135,.209),DARK,U*theta)
		kit.box(hang,Vector3(1.657,.072,.129),LAMP,U*theta,false,2.391)

func _substation(b:Basis,theta:float,index:int)->void:
	for j in 3:
		var p:=b*Vector3(17.*(j-1),0.,196.8)
		kit.clad(p+U*1.994,Vector3(4.532,3.97,4.25),COLD,Kit.Finish.SLAB,U*theta,true)
		kit.box(p+U*4.076,Vector3(4.996,.163,4.41),SNOW,U*theta)
		for s:float in [-1.,1.]:
			kit.cyl(p+b.x*s*1.184+U*7.21,.167,6.36,DARK)
			for k in 5:
				kit.cyl(p+b.x*s*1.184+U*(6.71+k*.402),.427,.17,BANNERS[index],Vector3.ZERO,false,0.,16,.223)
		var frame:=Cast.new()
		frame.space(p,theta)
		frame.beam(U*10.11,Vector3(3.68,.354,.237),OXIDE,Cast.PAINT,.022)
		if j<2:
			for s:float in [-1.,1.]:
				var last:=Vector3(s*.852,10.311,0.)
				for i in range(1,13):
					var x:=i/12.
					var point:=Vector3(17.*x+s*.852,10.311-1.396*sin(PI*x),0.)
					frame.tube(last,point,.026,DARK)
					last=point
		frame.build(host,92.)

func _edge()->void:
	for i in 160:
		var angle:=i*TAU/160.
		var b:=Basis(U,angle)
		var p:=b.z*211.6
		var h:=rng.randf_range(1.65,3.42)
		kit.clad(p+U*h*.5,Vector3(8.529,h,2.163),COLD,Kit.Finish.SLAB,U*angle,true)
		kit.box(p+U*(h+.167),Vector3(8.573,.441,2.557),SNOW,U*angle)
		kit.box(p+b.x*4.121+U*h*.539,Vector3(.39,h*1.081,2.872),DARK,U*angle)
		if i%2==0 and i%40!=0:
			kit.cyl(b.z*187.+U*.866,.068,1.75,OXIDE)
			kit.cyl(b.z*187.+U*1.73,.103,.143,LAMP,Vector3.ZERO,false,1.07)
		if i%4==1:
			kit.cyl(b.z*177.264+U*2.614,.086,5.32,DARK)
			kit.box(b.z*177.31+U*5.249,Vector3(.151,.161,1.521),IRON_DULL,U*angle)
			kit.box(b.z*177.836+U*5.169,Vector3(.271,.103,.531),LAMP,U*angle,false,1.728)
			var lamp:=OmniLight3D.new()
			lamp.position=b.z*177.78+U*4.97
			lamp.omni_range=8.51
			lamp.light_energy=4.1991
			lamp.light_color=Color("ffd2a2")
			lamp.distance_fade_enabled=true
			lamp.distance_fade_begin=21.
			lamp.distance_fade_length=10.
			host.add_child(lamp)
