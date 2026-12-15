extends Node3D
## First person hand actions are evaluated on the live view ray at contact
## time. All distance and visibility checks use world coordinates.
const Walker=preload("res://walker.gd")
const Social=preload("res://neighbours.gd")
const Fabric=preload("res://structures.gd")
const Shop=preload("res://workshop.gd")
const Goods=preload("res://loose_goods.gd")
var player:Walker
var social:Social
var structures:Fabric
var goods:Goods
var gesture:=.0
var hand:MeshInstance3D
var active:=false
var impact:=false
var wall_action:=false
var hits:=0
var breaches:=0
var pause:=0.
signal message(text:String)

func setup(w:Walker,n:Social,blocks:Fabric,objects:Goods)->void:
	player=w
	social=n
	structures=blocks
	goods=objects
	hand=Shop.place(self,"Glove",Vector3.ZERO,.0,false)
	hand.visible=false

func reset()->void:
	active=false
	impact=false
	gesture=.0
	pause=.0
	hand.visible=false

func trace(maximum:float=2.42)->Dictionary:
	var eye:=player.eyes.global_position
	var ray:=PhysicsRayQueryParameters3D.create(eye,eye-player.eyes.global_basis.z*maximum,11,[player.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():return {}
	var k:=structures.panel_at(hit)
	if k=="":return {}
	hit.part=structures.sections[k]
	return hit

func doorway()->bool:
	var hit:=trace()
	if hit.is_empty() or hit.part.kind not in ["door","drawer"]:return false
	if not structures.toggle(hit.part.key,player.position):
		message.emit(("抽屉里有物件挡着" if hit.part.open else "往后退一步，给抽屉留点空") if hit.part.kind=="drawer" else "往门边让一步")
	return true

func begin(wall:bool)->void:
	if active or pause>0. or player.vault.active:return
	if goods.held!="":
		message.emit("先把手上的东西放下")
		return
	if social.reserve<.172:
		message.emit("喘口气")
		pause=.288
		return
	if wall:
		var part:=trace(1.922)
		if part.is_empty() or part.part.kind=="drawer":return
	active=true
	impact=false
	wall_action=wall
	gesture=0.
	hand.visible=true
	advance(.0)

func _contact()->void:
	impact=true
	if not wall_action:
		var a:=social.target(1.754,true)
		if a and social.strike(a):
			hits+=1
			social.reserve=maxf(0.,social.reserve-.236)
			return
	var hit:=trace(1.922)
	if hit.is_empty():return
	if structures.strike(hit.part.key,hit.position,hit.normal):
		social.reserve=maxf(0.,social.reserve-.182)
		breaches+=1

func advance(dt:float)->void:
	pause=maxf(0.,pause-dt)
	if player.vault.active and goods.held=="":
		var u:=player.vault.clock
		hand.visible=u>.098 and u<.674 and goods.held==""
		if hand.visible:
			var t:=smoothstep(.098,.267,u)*(1.-smoothstep(.514,.674,u))
			var cuff:=player.eyes.global_transform*Transform3D(Basis.from_euler(Vector3(-.598,-.27,.35)),Vector3(.251,-.53,-.263))
			var sill:=player.vault.brace*Transform3D(Basis.from_euler(Vector3(-1.35,-.093,.113)),Vector3(.0,.069,.0))
			hand.global_transform=cuff.interpolate_with(sill,t)
		return
	if active:
		gesture+=dt
		if gesture>=.164 and not impact:_contact()
		if gesture>=.47:
			active=false
			pause=.09
			hand.visible=false
	if active:
		var punch:=smoothstep(.012,.167,gesture)*(1.-smoothstep(.178,.423,gesture))
		var arc:=sin(PI*clampf(gesture/.47,.0,1.))
		var palm:=Vector3(.238-.178*punch,-.367+.136*arc+.212*punch,-.294-.492*punch)
		var angle:=Vector3(-.539-.784*punch,-.312+.066*punch,.252+.365*arc)
		var eye:=player.eyes.global_transform
		var hit:=PhysicsRayQueryParameters3D.create(eye.origin,eye*palm,11,[player.get_rid()])
		var block:=get_world_3d().direct_space_state.intersect_ray(hit)
		if not block.is_empty():palm*=maxf(.29,(eye.origin.distance_to(block.position)-.061)/palm.length())
		hand.global_transform=eye*Transform3D(Basis.from_euler(angle),palm)
	elif goods.held!="":
		var piece:Dictionary=goods.objects[goods.held]
		var basis_:=player.eyes.global_basis*Basis.from_euler(Vector3(-.817,.289,.09))
		var delta:=Vector3(.031,-minf(.126,piece.size.y*.4+.043),.028)
		if piece.kind=="Chopstick":delta=Vector3(.021,-.026,.023)
		hand.global_transform=Transform3D(basis_,piece.body.position+player.eyes.global_basis*delta)
		hand.visible=true
	else:hand.visible=false
