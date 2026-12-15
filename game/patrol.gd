extends RefCounted
## Shared walking clock for wardens and the outlying delivery shifts.
## Landings, handovers, conversations and individual strides are in metres.
const Market:=preload("res://market.gd")
const Walker:=preload("res://walker.gd")
const Actor:=preload("res://resident.gd")
const Crowd:=preload("res://pedestrians.gd")
const Shop:=preload("res://workshop.gd")
const U:=Vector3.UP
var market:Market
var player:Walker
var teams:Array[Dictionary]=[]
var pairs:Array[Array]=[]
var patrols:Array[Actor]=[]
var areas:Dictionary={}
var civil:Array[Actor]=[]
var calls:=0
var active_event:Dictionary={}
var notices:Array[Actor]=[]
var query:=PhysicsShapeQueryParameters3D.new()
var tick:=0.
const NAMES:=["北廊","温室站","南门","东街","西货站","北厂","环街","南关","东闸","北口","西驿"]

func populate(m:Market,w:Walker,corners:Array[Dictionary])->void:
	market=m
	player=w
	var hull:=CapsuleShape3D.new()
	hull.radius=.255
	hull.height=1.654
	query.shape=hull
	query.collision_mask=3
	query.exclude=[player.get_rid()]
	_team(0,[[-1.77,-26.82],[-.21,-31.4],[1.94,-27.46],[1.97,-19.81],[1.44,-15.92],[-.53,-14.52],[-1.89,-17.26]],30.)
	_team(1,[[1.62,25.02],[3.26,28.69],[13.,30.16],[20.77,30.83],[20.86,32.57],[13.62,32.75],[4.711,31.46],[.131,28.05],[.18,20.71],[1.48,20.71]],30.)
	_team(2,[[7.69,121.8],[5.72,124.31],[4.541,126.27],[3.97,132.59],[2.22,141.62],[1.38,154.4],[-1.26,155.11],[-1.87,143.],[-3.277,133.69],[-3.373,128.],[-2.1,124.34],[6.61,121.72],[9.372,118.6],[9.22,114.92],[8.31,114.73]],0.)
	_team(3,[[98.4,14.381],[115.17,14.42],[119.87,11.37],[120.,9.16],[103.4,11.484],[92.84,11.517],[84.45,11.89],[83.433,15.72],[91.76,16.17]],.0)
	_team(4,[[-94.887,15.43],[-89.45,16.34],[-84.97,13.49],[-83.43,13.11],[-83.61,18.33],[-96.31,18.11],[-102.23,17.17],[-102.9,14.68]],.0)
	_team(5,[[2.57,-118.9],[2.1,-137.17],[1.48,-151.9],[-.426,-154.11],[-1.789,-151.35],[-2.53,-131.56],[-2.37,-100.33],[.569,-95.48],[2.673,-102.09]],.0)
	var loop:Array=[]
	for i in 192:loop.append([127.263*sin(i*TAU/192.+1.93),127.263*cos(i*TAU/192.+1.93)])
	_team(6,loop,.0)
	for i in 4:
		var b:=Basis(U,i*PI*.5)
		var route:Array=[]
		for pt:Vector2 in [Vector2(2.34,170.),Vector2(2.323,183.),Vector2(3.85,198.),Vector2(.32,204.),Vector2(-3.44,201.),Vector2(-2.91,180.),Vector2(-2.52,162.),Vector2(-1.55,155.),Vector2(1.57,155.8)]:
			var v:=b*Vector3(pt.x,0,pt.y)
			route.append([v.x,v.z])
		_team(7+i,route,.0)
	# Independent partners at street corners and cashiers under their awnings.
	for i in corners.size():
		var k:=corners[i]
		var b:=Basis(U,k.yaw)
		var inner:bool=k.p.y>15.
		var group:int=4 if inner else k.area
		var p:Vector3=k.p-b.z*(1.84 if inner else 1.41)
		var pair:Array=[]
		for j in (2 if i<2 or (i-2)%9 in [0,3,4,7] else 1):
			var loc:=p+b.x*(1.681-j*1.477)-b.z*(.275 if j==0 else -.323)
			var face:float=k.yaw+(-1.093 if not j else 1.732)
			var actor:=_hire(loc,face,group,(17*i+j*19)%71)
			actor.set_meta("stall",k.title)
			pair.append(actor)
		if pair.size()>1:pairs.append(pair)
	for info:Array in [[Vector3(-3.17,30.,20.11),4],[Vector3(19.89,30.,-6.16),4],
		[Vector3(-18.74,30.,-7.38),4],[Vector3(101.87,0,15.67),1],[Vector3(-100.4,0,10.42),3],
		[Vector3(-4.39,0,-131.57),2],[Vector3(4.68,0.,135.77),0],[Vector3(2.711,-9.,62.47),5]]:
		var p:Vector3=info[0]
		var a:=_hire(p,.98,info[1],civil.size())
		var b:=_hire(p+Vector3(1.31,.0,.42),-1.79,info[1],civil.size()+4)
		pairs.append([a,b])
	# Civilian couriers work the perimeter in both directions, with rest stops.
	for i in 8:
		var path:Array=[]
		for j in 128:
			var theta:=TAU*((j if i%2 else -j)/128.+i*.125+.0261)
			var r:=182.+(1.007 if i%2 else -.991)
			path.append([r*sin(theta),r*cos(theta)])
		var a:=_hire(Vector3(path[0][0],0.,path[0][1]),0.,floori(i/2.),53+i)
		a.occupy("carry" if i%3==0 else "cold",i%3==0)
		_route([a],Crowd.route(path),i+11,false)
	_shift()

var seated:Array[Actor]=[]
# Each post is specified from the building entrance. Seat height follows
# the measured 432.5 mm contact plane of the seated animation.
func _shift()->void:
	if not market.structures:return
	var posts:Dictionary={
		"Canteen":[0,
			[3.08,.019,1.018,-.096,7,0,3,"tend","蒸笼师傅"],
			[-1.187,.038,-2.465,.019,2,6,5,"supper","下班的装卸工"],
			[-1.139,.038,-.844,PI,11,7,1,"savour","夜班缝工"],
			[2.363,.038,-2.465,-.11,8,7,6,"savour","歇脚客"],
			[1.124,.037,-4.635,1.973,3,1,0,"check","跑堂"]],
		"WestInn":[3,
			[3.978,.033,-4.264,-.081,0,1,1,"bench","车队领班"],
			[3.592,.033,-2.586,PI+.165,9,0,4,"bench","住店客"],
			[-4.026,.04,-4.95,.0,1,2,2,"clipboard","值夜掌柜"],
			[-1.036,.019,2.534,.874,10,2,5,"luggage","赶车的旅客"]],
		"SouthClock":[0,[-3.97,.018,3.754,1.933,8,2,4,"luggage","行李员"],
			[-2.675,.018,3.334,-1.169,3,1,6,"cold","候车乘客"],
			[3.406,.022,1.27,.065,9,0,1,"clipboard","站务员"]],
		"ColdHouse":[1,[3.278,.014,2.055,.974,6,3,7,"check","送冰工"]],
		"Salvage":[2,[3.626,.025,3.094,-2.687,8,2,0,"clipboard","旧件估价员"]],
		"Fish":[1,[-1.386,.014,1.034,-.036,1,0,2,"sort","鱼贩"],
			[3.728,.016,3.286,-2.848,5,1,4,"look","采买员"]],
		"Pump":[2,[-2.377,.041,-1.758,2.939,10,0,5,"check","泵站技师"]],
		"Dorm":[3,[3.592,.042,-3.916,.0,11,2,3,"bench","织工"]],
		"Clinic":[4,[-2.769,.01,-1.681,.134,7,1,6,"clipboard","诊所护士"]],
		"Seed":[4,[2.839,.01,-2.273,2.973,2,0,2,"sort","育苗工"]]}
	for site:Dictionary in market.structures.sites.values():
		if not posts.has(site.get("asset","")):continue
		var b:=Basis(U,site.yaw)
		var front:Vector3=site.floor+b.z*site.depth*.5
		var rows:Array=posts[site.asset]
		var crew:Array[Actor]=[]
		for j in range(1,rows.size()):
			var row:Array=rows[j]
			var at:=front+b*Vector3(row[0],row[1],row[2])
			var a:=market.person(at,Market.COATS[row[6]],site.yaw+row[3],row[4],row[5],row[7])
			a.set_meta("stall",row[8])
			a.set_meta("workplace",site.id)
			areas[a]=rows[0]
			crew.append(a)
			if row[7] in ["bench","supper","savour"]:
				a.scale.y=1.
				a.set_meta("seat_job",row[7])
				if row[7]!="bench":
					a.scale.x=1.
					a.set_meta("meal_key",str(site.id)+"/supper"+str(j))
				seated.append(a)
			else:civil.append(a)
		if site.asset=="Canteen":pairs.append([crew[1],crew[2]])
		elif site.asset in ["WestInn","SouthClock"]:pairs.append([crew[0],crew[1]])

func _hire(at:Vector3,face:float,company:int,k:int)->Actor:
	var id:int=[10,1,3,0,9,11,8,5,2,6,7][k%11]
	var outfit:int=[0,2,1,3,0,1,3,2][(k+company)%8]
	var colour:Color=Market.COATS[(company+k)%Market.COATS.size()]
	colour=colour.lerp(Color("3e4b52"),.12+absf(sin(k*1.4))*.45)
	var task:String=["cold","look","wait","listen","check","answer","wait","listen"][k%8]
	var a:=market.person(at,colour,face,id,outfit,task)
	a.work_lock=false
	areas[a]=company
	civil.append(a)
	return a

func _team(n:int,coords:Array,y:float)->void:
	var path:=Crowd.route(coords,y,.21)
	var crew:Array=[]
	var shade:=Color("304454") if y>0 else Color("34434a")
	for j in 2:
		var distance:=j*1.748
		var p:=path.sample_baked(distance)
		var heading:=path.sample_baked(distance+.19)-p
		var id:int=[3,10,8,1,0,3,10,1,0,8,3][(n*2+j)%11]
		var a:=market.person(p,shade.lightened(j*.038),atan2(heading.x,heading.z),id,j*2,"look" if j else "listen")
		a.work_lock=false
		a.law=true
		a.gait="stride" if j==0 else "walk"
		a.set_meta("beat",NAMES[n])
		a.name="Watch_%02d_%d"%[n,j]
		a.scale.x=clampf(a.scale.x,.971,1.042)
		var socket:=a.socket("Chest")
		var mesh:=Shop.place(socket,"Watch0" if y>0 else "Watch1",Vector3.ZERO,44.)
		mesh.scale=Vector3(.926,1.,.951) if id in [1,3] else Vector3.ONE
		crew.append(a)
		patrols.append(a)
	pairs.append(crew)
	_route(crew,path,n,true)

func _route(members:Array,path:Curve3D,n:int,officers:bool)->void:
	teams.append({"members":members,"path":path,"beat":n,"police":officers,"dist":0.,"speed":0.,
		"stop":.0,"next":12.+(n%5)*4.3,"walked":0.,"pace":.931+.131*sin(n*.876)+(.154 if officers else .0),"returning":false})

func incident(p:Vector3,kind:String)->void:
	var choice:Dictionary={}
	var nearest:=INF
	for team:Dictionary in teams:
		if not team.police:continue
		var actor:Actor=team.members[0]
		var diff:=actor.global_position-p
		if absf(diff.y)>2.7:continue
		if diff.length_squared()<nearest:
			choice=team
			nearest=diff.length_squared()
	if choice.is_empty():return
	if not active_event.is_empty() and active_event.team!=choice:_return_to_route(active_event.team)
	var repeat:bool=not active_event.is_empty() and active_event.team==choice and active_event.p.distance_squared_to(p)<16.
	active_event={"team":choice,"p":p,"kind":kind,"until":tick+minf(62.,14.+sqrt(nearest)*.868),
		"arrived":bool(repeat and active_event.arrived)}
	choice.returning=false
	choice.stop=.0
	calls+=1

func _return_to_route(team:Dictionary)->void:
	team.dist=team.path.get_closest_offset(team.members[0].position)
	team.returning=true
	team.stop=.0
	team.speed=0.

func resolve()->void:
	if not active_event.is_empty():_return_to_route(active_event.team)
	active_event={}
	notices.clear()

func _clear(p:Vector3)->bool:
	query.transform=Transform3D(Basis.IDENTITY,p+U*.913)
	return market.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func _navigate(a:Actor,dest:Vector3,dt:float,speed:float,near:bool)->float:
	var p:=a.position
	var v:=dest-p
	v.y=0.
	var distance:=v.length()
	if distance<.024 or a.social_stop:
		a.stride(.0,false)
		return distance
	var toward:=v/distance
	var desired:=toward
	if near:
		var diff:=p-player.global_position
		diff.y=0.
		if diff.length_squared()<1.045:
			desired=(toward+diff.normalized()*maxf(0.,1.115-diff.length())*2.742).normalized()
		for peer:Actor in market.actors:
			if peer==a or peer.global_position.distance_squared_to(p)>.74 or not peer.is_visible_in_tree():continue
			var delta:=p-peer.global_position
			delta.y=.0
			desired+=delta.normalized()*maxf(.0,.86-delta.length())*2.91
		desired=desired.normalized()
	var travel:=minf(speed*dt,distance)
	if not _clear(p+desired*maxf(.117,travel)):
		var passable:=false
		for yaw:float in [.57,-.57,.985,-.985,1.39,-1.39]:
			var side:=desired.rotated(U,yaw)
			if _clear(p+side*maxf(.132,travel)):
				desired=side
				passable=true
				break
		if not passable:
			a.stride(.0,false)
			return distance
	var angle:=atan2(desired.x,desired.z)
	var turn:=clampf(angle_difference(a.rotation.y,angle),-3.15*dt,3.15*dt)
	a.rotation.y+=turn
	var diff_angle:=absf(angle_difference(a.rotation.y,angle))
	travel*=1.-smoothstep(.59,2.29,diff_angle)
	a.position+=desired*travel
	a.stride(travel+.128*absf(turn),travel>dt*.07 or absf(turn)>dt*.61)
	return distance

func advance(dt:float)->void:
	tick+=dt
	if not active_event.is_empty() and tick>active_event.until:resolve()
	for team in teams:
		var path:Curve3D=team.path
		var lead:Actor=team.members[0]
		var report:bool=not active_event.is_empty() and active_event.team==team
		var close:=lead.global_position.distance_squared_to(player.global_position)<29.*29.
		var halted:bool=team.stop>.0
		for a:Actor in team.members:
			if a.social_stop:halted=true
		if team.stop>0.:team.stop=maxf(0.,team.stop-dt)
		var pace:float=1.942 if report else team.pace
		if report and active_event.arrived:halted=true
		team.speed=move_toward(team.speed,0. if halted else pace,dt*(3.217 if halted else 1.614))
		if not report and not team.returning:
			var error:=path.sample_baked(team.dist).distance_to(lead.position)
			var travel:float=team.speed*dt
			if error<1.037:
				team.dist=fposmod(team.dist+travel,path.get_baked_length())
				team.walked+=travel
			if team.walked>=team.next:
				team.stop=3.84+fmod(team.beat*2.18+team.walked,4.12)
				team.next=team.walked+26.+fmod(team.walked*.714,17.)
		for j in team.members.size():
			var a:Actor=team.members[j]
			var t:=fposmod(float(team.dist)+1.748*j,path.get_baked_length())
			var dest:=path.sample_baked(t)
			var speed:float=team.speed
			if report:
				var point:Vector3=active_event.p
				var towards:Vector3=a.position-point
				towards.y=0.
				if not active_event.arrived and towards.length()<3.55:
					active_event.arrived=true
					active_event.until=tick+9.23
					notices.append(a)
				if towards.length()>1.72:
					dest=point+towards.normalized().rotated(U,(j*2-1)*.434)*1.62
					speed=pace
				else:
					dest=a.position
					a.rotation.y=rotate_toward(a.rotation.y,atan2(-towards.x,-towards.z),dt*2.15)
					if not a.social_stop:a.glance=true
			elif not a.social_stop:
				a.glance=false
				if team.returning and a.position.distance_to(dest)<.421 and j==0:team.returning=false
			if team.returning:speed=pace
			if not halted and dest.distance_to(a.position)>.41:speed=maxf(speed,pace+.244)
			_navigate(a,dest,dt,speed,close)

func snapshot()->Array:
	var data:Array=[]
	for team:Dictionary in teams:
		var people:Array=[]
		for a:Actor in team.members:people.append([a.position.x,a.position.y,a.position.z,a.rotation.y])
		data.append([team.dist,team.stop,team.next,team.walked,people])
	return data

func restore(data:Array)->void:
	resolve()
	tick=0.
	for i in teams.size():
		var team:=teams[i]
		var found:bool=i<data.size() and data[i] is Array and data[i].size()==5
		team.dist=float(data[i][0]) if found else .0
		team.speed=0.
		team.stop=float(data[i][1]) if found else .0
		team.next=float(data[i][2]) if found else 12.+(i%5)*4.3
		team.walked=float(data[i][3]) if found else 0.
		team.returning=false
		for j in team.members.size():
			var a:Actor=team.members[j]
			if found and j<data[i][4].size():
				var v:Array=data[i][4][j]
				a.position=Vector3(v[0],v[1],v[2])
				a.rotation.y=v[3]
			else:
				a.position=team.path.sample_baked(j*1.748)
				a.rotation.y=a.home_yaw
			a.stride(0.,false)
			a.reset_physics_interpolation()
