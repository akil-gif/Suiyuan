extends Node3D
## Neighbours remember favours and trouble. Conversations follow the people
## who are present, including partners on a walking shift.
const Lines:=preload("res://street_lines.gd")
const Actor:=preload("res://resident.gd")
const Market:=preload("res://market.gd")
const Life:=preload("res://life.gd")
const Walker:=preload("res://walker.gd")
const Patrol:=preload("res://patrol.gd")
const Goods:=preload("res://loose_goods.gd")
const Shop:=preload("res://workshop.gd")
const Fabric:=preload("res://structures.gd")
const Voices:=preload("res://voices.gd")
const U:=Vector3.UP
const LAST:="赵钱孙李周吴郑王冯陈褚卫蒋沈韩杨朱秦许何吕施张孔曹严华金魏陶姜谢邹柏水窦章云苏潘方任袁柳史唐邓梁田叶尚江彭宋冉林高徐黄马程罗郭董苗万关胡毕崔洪白莫伍石傅段穆"
const GIVEN:=[
	["东升","明河","川","长林","冬生","立群","庆","砚山","平安","宝","磊","成","彬","雪峰","新","放","海","明","自强","云平","小勇","林峰","清和","立冬","学文","松","文远","一江","雪松","志刚","小雷","北辰"],
	["燕","青枝","宁","云","晓萍","丽娟","小北","小南","慧","英","迎春","金凤","小雅","琼","安然","月","雨欣","春华","芳","静怡","笑笑","文","兰","棠","春梅","芸","凌","若兰","九妹","小茹","桂香","晴"]]
const FACTION_RIVAL:=[3,2,1,0,-1,-1]
var voice:=Voices.new()
var market:Market
var life:Life
var player:Walker
var watch:Patrol
var goods:Goods
var buildings:Fabric
var population:Array[Actor]=[]
var contacts:Dictionary={}
var walkers:Dictionary={}
var scores:=[0,0,0,0,0,0]
var player_group:=-1
var known:Dictionary={}
var lost:Dictionary={}
var beat:=0.
var mood_time:=0.
var story:=""
var region:=Vector3.ZERO
var eye_time:=.0
var partners:Array[Actor]=[]
var turns:Array=[]
var turn:=0
var break_time:=0.
var talks:=0
var zone_voices:=0
var rng:=RandomNumberGenerator.new()
var invited:Actor
var answers:Array[String]=[]
var nearby:Array[Actor]=[]
var hostiles:Array[Actor]=[]
var reserve:=1.
var indignation:=0.
var alarm:=0.
var injuries:=0
var report_count:=0
var player_hit:=0.
var pending_lines:Array[Array]=[]
signal remark(text:String)

func setup(m:Market,l:Life,w:Walker,roster:Patrol,items:Goods,houses:Fabric)->void:
	market=m
	player=w
	watch=roster
	goods=items
	life=l
	buildings=houses
	rng.seed=1484013
	add_child(voice)
	for trip in m.paths.walkers:walkers[trip.body]=trip
	for i in m.actors.size():
		var actor:=m.actors[i]
		var name_:String=""
		for post:String in m.posts:
			if m.posts[post]==actor:name_=post
		_enrol(actor,i,name_)
	for entry in roster.pairs:
		entry[0].card.friend=entry[1].card.id
		entry[1].card.friend=entry[0].card.id
	for duo in [[3,5],[4,5],[6,7]]:
		var x:=population[duo[0]]
		var y:=population[duo[1]]
		if x.global_position.distance_squared_to(y.global_position)<9.:
			x.card.friend=y.card.id
			y.card.friend=x.card.id
	for guest in watch.seated+market.counter_guests:
		if guest.has_meta("meal_key"):goods.serve(guest)
	houses.changed_wall.connect(damage)
	houses.collapsed.connect(_leave_benches)
	items.removed.connect(borrow)
	items.released.connect(return_item)

func _enrol(a:Actor,i:int,post:String)->void:
	var f:=1 if a.identity in [1,3,4,7,9,11] else 0
	var surname:=LAST.substr(posmod(i*29+7,LAST.length()),1)
	var full:=surname+str(GIVEN[f][(i*17+int(i/3.))%32])
	var inc:=0
	while known.has(full):
		inc+=1
		full=surname+str(GIVEN[f][(i*13+inc)%32])
	var job:=""
	var group:=5
	var loc:=a.global_position
	if watch.areas.has(a):group=watch.areas[a]
	elif loc.y>24.:group=4
	elif loc.x< -57.:group=3
	elif loc.x>57.:group=1
	elif loc.z< -56.:group=2
	elif i%5!=0 and loc.y> -2.:group=[0,3,0,1,5,5,0,2,5,5][posmod(i*7,10)]
	if a.law:
		group=5
		job=str(a.get_meta("beat"))+"执法队"
	elif post!="":
		var parts:=lstrip_role(life.name_of(post))
		full=parts[0]
		job=parts[1]
		group=5 if post in ["noodle","repair","below"] else group
	elif a.has_meta("stall"):
		job=a.get_meta("stall")
	elif a.activity in ["drive","steer"]:job="司机"
	elif a.activity=="mend":job="缝衣匠"
	else:job=Lines.JOBS[group][(i*7+a.identity)%6]
	known[full]=true
	var temper:=rng.randi_range(0,7)
	var courage:=clampf(rng.randf()+(.24 if temper in [2,7] else -.11),.04,.98)
	var role:int=[0,1,2,3][posmod(a.identity*11+i*7+floori(a.expression.age*9.),4)]
	var standing:bool=not a.law and not walkers.has(a)
	for team in watch.teams:
		if a in team.members:standing=false
	a.card={"id":i,"full":full,"group":group,"job":job,"post":post,"temper":temper,"courage":courage,
		"friend":-1,"trust":0,"clashes":0,"visits":0,"incident":0.,"hurt":0.,"fear":0.,"nerve":0.,
		"cool":.0,"last":-1,"said":"","voice":Voices.CAST[role*2+f],"home":loc,"standing":standing,
		"open":post!="","state":"normal","favour":false,"paid":false,"last_topic":"","gift":"","cadence":rng.randf_range(.948,1.057)}
	if walkers.has(a):
		var t=walkers[a]
		a.card.initial_route=[t.at,t.offset,t.stop_at,t.waiting,t.stopped,a.position.x,a.position.z,a.rotation.y]
	a.gesture=temper
	a.voice_pitch=rng.randf_range(.95,1.066)-a.expression.age*.036
	if a.variant<4 and not a.work_lock:
		a.cadence=a.card.cadence
		if a.expression.age>.63:a.cadence*=.94
	if not a.law and group<5 and a.variant<4 and not a.work_lock:
		var pin:=Shop.place(a.socket("LeftArm"),"Band%d"%group,Vector3(.027,-.098,-.006),14.3)
		pin.rotation.z=.202
		if f==1:pin.scale=Vector3(.926,1.,.945)
	var vehicle:bool=a.activity in ["drive","steer"] or a.get_parent() is AnimatableBody3D
	if not vehicle:
		var block:=StaticBody3D.new()
		block.collision_layer=8
		block.collision_mask=0
		var volume:=CapsuleShape3D.new()
		var seated:=a.activity in ["dine","eat","supper","savour","bench","mend"]
		volume.height=1.24 if seated else 1.648
		volume.radius=.233 if seated else .246
		var shape:=CollisionShape3D.new()
		shape.shape=volume
		block.add_child(shape)
		block.set_meta("resident",i)
		block.position=loc+U*(volume.height*.5+.036)
		add_child(block)
		contacts[a]=block
		block.collision_layer=0
	population.append(a)

static func lstrip_role(title:String)->PackedStringArray:
	var fields:=title.split(" · ")
	if fields.size()==1:fields.append("街坊")
	return fields

func _refresh()->void:
	for a in nearby:
		if contacts.has(a) and (not a.is_visible_in_tree() or a.global_position.distance_squared_to(player.position)>242.):contacts[a].collision_layer=0
	nearby.clear()
	for a in population:
		if not contacts.has(a) or not a.is_visible_in_tree():continue
		if a.global_position.distance_squared_to(player.position)>242.:continue
		nearby.append(a)
		contacts[a].collision_layer=8

func _sight(p:Vector3,q:Vector3)->bool:
	var ray:=PhysicsRayQueryParameters3D.create(p,q,3,[player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func target(reach:float=2.91,tight:bool=false)->Actor:
	var eye:=player.eyes.global_position
	var dir:=-player.eyes.global_basis.z
	var best:=INF
	var actor:Actor
	for a in population:
		var foot:=a.global_position
		var v:=foot-eye
		if not contacts.has(a) or v.length_squared()>reach*reach+3.9 or not a.is_visible_in_tree():continue
		var h:=1.318 if a.variant in [6,7] else 1.713*a.scale.y
		v.y+=clampf((v.dot(dir)+.62)*dir.y-v.y,.56,h)
		var distance:=v.length()
		if distance>reach or distance<.01:continue
		var depth:=v.dot(dir)
		if depth<.062:continue
		var miss:=(v-depth*dir).length()
		var limit:=.292+distance*(.054 if tight else .103)
		if miss>limit:continue
		var error:=miss*.91+distance*.12
		if error<best and _sight(eye,eye+v):
			actor=a
			best=error
	return actor

func _rest(a:Actor,value:bool,other:Actor=null)->void:
	a.partner=other if value else null
	a.glance=value
	a.listening=value
	a.social_stop=value
	if value and not a.work_lock and not walkers.has(a):a.stride(0.,false)
	if not value and not (voice.speaking==a and voice.scope=="reply"):a.talk(false)

func _pair_free(a:Actor)->bool:
	if not is_instance_valid(a) or not a.is_visible_in_tree() or not contacts.has(a):return false
	if beat<float(a.card.cool) or a.card.incident>beat:return false
	if a.global_position.distance_squared_to(player.position)>82. or absf(a.global_position.y-player.position.y)>1.11:return false
	if a in walkers and a.pacing and not walkers[a].waiting:return false
	return true

func _pair_candidates()->Array:
	var best:=[]
	var score:=INF
	for a in nearby:
		if not _pair_free(a):continue
		for b in nearby:
			if b==a or not _pair_free(b) or b.law!=a.law:continue
			var d:=a.global_position.distance_squared_to(b.global_position)
			if d<.331 or d>8.19 or absf(a.global_position.y-b.global_position.y)>.518:continue
			var preferred:bool=a.card.friend==b.card.id
			if a.law and not preferred:continue
			var dist:=a.global_position.distance_to(player.global_position)
			var cost:float=dist+.185*d+rng.randf()*.849-(1.96 if preferred else 0.)
			if cost>=score:continue
			if not _sight(a.global_position+U*1.458,b.global_position+U*1.458):continue
			if not _sight(player.eyes.global_position,a.global_position+U*1.433):continue
			best=[a,b]
			score=cost
	return best

func _subject(a:Actor,b:Actor)->Array:
	var pos:=a.global_position
	if mood_time>beat and pos.distance_squared_to(region)<453. and a.card.last_topic!=story:
		a.card.last_topic=story
		return Lines.TOPICAL[story]
	if a.law:
		var seq:=posmod(talks+int(a.card.id),3)
		return Lines.WATCH[seq if pos.y>12. else 3+seq]
	var news:Array[String]=[]
	if life.cold>.692:news.append("cold")
	if life.power<.361:news.append("outage")
	if life.reunited() and pos.x>51.:news.append("arrival")
	if life.shop_state().z and pos.z>80.:news.append("soup")
	if life.train_here() and (pos.y<0. or pos.x< -54.):news.append("train")
	if life.harvest_state()==Life.Crop.RIPE and pos.y>11.:news.append("harvest")
	if FACTION_RIVAL[a.card.group]==b.card.group:news.append("rivals")
	if a.card.trust>=2 and player_group==a.card.group:news.append("friend")
	if a.card.friend==b.card.id and not a.law and a.card.last_topic!="":news.append("allies")
	if not news.is_empty() and rng.randf()<.75:
		var topic:=news[rng.randi_range(0,news.size()-1)]
		if topic!=a.card.last_topic:
			a.card.last_topic=topic
			return Lines.TOPICAL[topic]
	if a.card.last_topic=="" or (rng.randf()<.36 and a.card.last_topic!="home"):
		a.card.last_topic="home"
		return Lines.DISTRICT[a.card.group]
	var pick:=posmod(talks+int(a.card.temper)+rng.randi_range(0,6),Lines.ORDINARY.size())
	if str(pick)==a.card.last_topic:pick=(pick+1)%Lines.ORDINARY.size()
	a.card.last_topic=str(pick)
	return Lines.ORDINARY[pick]

func chat(a:Actor,b:Actor)->bool:
	if not _pair_free(a) or not _pair_free(b) or a==b:return false
	_end_pair()
	turns=_subject(a,b)
	partners.assign([a,b])
	_rest(a,true,b)
	_rest(b,true,a)
	turn=0
	talks+=1
	_speaker()
	return true

func _speaker()->void:
	var idx:=turn%2
	var a:=partners[idx]
	var other:=partners[1-idx]
	var text_:String=turns[turn]
	a.listening=false
	other.listening=true
	a.gesture=(a.card.temper+turn)%3
	if a.law:a.gesture=2
	a.card.said=text_
	break_time=beat+voice.say(a,text_,"street")+rng.randf_range(.21,.499)
	turn+=1
	zone_voices+=1

func _end_pair()->void:
	if voice.scope=="street":voice.quiet()
	for a in partners:
		_rest(a,false)
		a.card.cool=beat+rng.randf_range(15.,29.)
	partners.clear()
	turns=[]
	turn=0
	break_time=beat+rng.randf_range(1.94,4.791)

var finishing:Actor

func _finish_line()->void:
	if finishing and finishing!=invited and not partners.has(finishing):_rest(finishing,false)
	finishing=null

func screen(where:String,post:String,mute:bool)->void:
	voice.muted=mute
	voice.freeze(where not in ["play","talk"])
	if where=="talk":
		_end_pair()
		if not post.begins_with("local/"):
			voice.quiet()
			invited=market.posts.get(post)
			if invited:_rest(invited,true)
	elif where=="play":
		if invited:
			if voice.scope=="direct":voice.quiet()
			if voice.speaking==invited and voice.scope=="reply":finishing=invited
			else:_rest(invited,false)
			invited.card.cool=beat+11.23
			invited=null
	elif where=="title":
		_finish_line()
		_end_pair()
		voice.quiet()
		if invited:_rest(invited,false)
		invited=null

func _say(a:Actor,line:String,channel:String="aside")->void:
	if not partners.is_empty():_end_pair()
	voice.say(a,line,channel)
	a.card.said=line
	a.card.cool=beat+voice.time_left+5.3
	break_time=beat+voice.time_left+2.71

func _sample(a:Actor,options:Array)->String:
	var i:=posmod(a.card.id+a.card.temper+a.card.visits+rng.randi_range(0,options.size()-1),options.size())
	if a.card.said==options[i]:i=(i+1)%options.size()
	return str(options[i])

func _attitude(a:Actor)->String:
	var c:=a.card
	if c.incident>beat or c.trust<=-2:return "wary"
	if a.law:return "duty"
	if player_group>=0 and FACTION_RIVAL[c.group]==player_group:return "rival"
	if scores[c.group]< -3:return "hostile"
	if c.trust>1 or scores[c.group]>=5:return "trusted"
	return "neutral"

func greeting(a:Actor)->Dictionary:
	_finish_line()
	_end_pair()
	if voice.scope!="":voice.quiet()
	invited=a
	_rest(a,true)
	var c:=a.card
	var relation:=_attitude(a)
	var bad:=relation in ["wary","rival","hostile"]
	var line:=""
	match relation:
		"duty":line=_sample(a,Lines.GUARD)
		"wary":line=_sample(a,Lines.WARY)
		"rival":line=_sample(a,Lines.STANDOFF)
		"hostile":line=_sample(a,Lines.HOSTILE)
		"trusted":line=_sample(a,Lines.REPEAT)
		_:line=_sample(a,Lines.STARTERS[c.temper] if c.visits<2 else Lines.REPEAT)
	var group:int=c.group
	var title:=str(c.full)+"  ·  "+str(c.job)
	if group<5 and not a.law:title+="  /  "+str(Lines.GROUPS[group])
	var opts:Array=[]
	answers.clear()
	if a.law:
		if alarm>0. or bad:
			opts.append("道歉，答应停手")
			answers.append("settle")
		else:
			opts.append("请他们去附近看看")
			answers.append("report")
	elif bad:
		opts.append("为之前的事道歉" if relation!="rival" else "我不想和你们起冲突")
		answers.append("sorry")
	elif group<5 and player_group!=group and scores[group]>=3 and c.trust>=1:
		opts.append("加入"+str(Lines.GROUPS[group]))
		answers.append("join")
	else:
		opts.append("最近有什么新鲜事？")
		answers.append("news")
	if goods.held!="" and not a.law:
		opts.append("把"+goods.label(goods.held)+"送给对方")
		answers.append("donate")
	elif a.law:
		opts.append("问问换班的事")
		answers.append("watch")
	elif c.visits>0 and not c.favour and not bad:
		opts.append("搭把手，帮忙搬货  ·  12 秒")
		answers.append("help")
	elif not bad:
		opts.append("聊聊你自己吧")
		answers.append("about")
	else:
		opts.append("今天就到这儿")
		answers.append("bye")
	c.visits+=1
	a.gesture=c.temper%3
	if a.law:a.gesture=2
	_say(a,line,"direct")
	return {"name":title,"text":line,"choices":opts}

func _record(topic:String,p:Vector3)->void:
	region=p
	story=topic
	mood_time=beat+87.

func _bond(a:Actor,amount:int)->void:
	var c:=a.card
	c.trust=clampi(c.trust+amount,-8,8)
	var g:int=c.group
	if not a.law:scores[g]=clampi(scores[g]+amount,-18,24)
	if c.friend>=0 and amount>0:
		var peer:=population[c.friend]
		if peer.global_position.distance_squared_to(a.global_position)<36.:peer.card.trust=mini(6,peer.card.trust+1)

func reply(option:int)->String:
	if not invited or option<0 or option>=answers.size():return ""
	var a:=invited
	var g:int=a.card.group
	var line:=""
	var msg:=""
	match answers[option]:
		"about":line=Lines.PERSON[a.card.temper]
		"news":
			line=_sample(a,Lines.GOSSIP[g])
			if not a.card.paid:
				a.card.paid=true
				_bond(a,1)
		"watch":line=Lines.WATCH[(3 if a.global_position.y<20. else 0)+a.card.id%3][1]
		"report":
			watch.incident(player.position,"report")
			report_count+=1
			line=_sample(a,Lines.REPORT)
		"settle":
			watch.resolve()
			alarm=0.
			a.card.trust=0
			for peer in nearby:
				peer.card.incident=0.
				peer.card.nerve=0.
			line=_sample(a,Lines.PEACE)
		"sorry":
			a.card.incident=0.
			a.card.nerve=0.
			if a.card.trust<0:_bond(a,1)
			line=_sample(a,Lines.TRUCE)
		"help":
			if not a.card.favour:
				a.card.favour=true
				_bond(a,2)
				life.advance(12.)
				_record("friend",a.global_position)
			line=_sample(a,Lines.THANKS)
		"donate":
			var gift:=goods.give()
			if gift!="":
				a.card.gift=gift
				_bond(a,3)
				_record("kind",a.global_position)
				lost.erase(gift)
			line=_sample(a,Lines.THANKS)
		"join":
			player_group=g
			_bond(a,2)
			var rival:int=FACTION_RIVAL[g]
			if rival>=0:scores[rival]-=2
			line=_sample(a,Lines.MEMBERSHIP)
			msg="加入了"+str(Lines.GROUPS[g])
		_:line=_sample(a,Lines.NO)
	_say(a,line,"reply")
	return msg

func _witness(p:Vector3,except:Actor=null)->Actor:
	var witness:Actor
	var best:=33.
	for a in population:
		var d:=a.global_position.distance_squared_to(p)
		if d>best or a==except or not contacts.has(a) or not a.is_visible_in_tree():continue
		if not _sight(a.global_position+U*1.44,p):continue
		best=d
		witness=a
	return witness

func _seat_activity(guest:Actor)->void:
	var site:String=guest.get_meta("workplace")
	var down:bool=site!="" and buildings.sections[site].wear>0
	var job:String=guest.get_meta("seat_job")
	if down:job="cold"
	elif goods.altered.has(guest.get_meta("meal_key","")):job="bench"
	if guest.activity!=job:guest.occupy(job)
	guest.position.y=buildings.sites[site].floor.y if down else guest.card.home.y
	var hull:CapsuleShape3D=contacts[guest].get_child(0).shape
	hull.height=1.648 if down else 1.24

func _leave_benches(address:String)->void:
	for guest in watch.seated+market.counter_guests:
		if guest.get_meta("workplace")==address:_seat_activity(guest)

func borrow(key:String,p:Vector3,_what:String)->void:
	for guest in watch.seated+market.counter_guests:
		if guest.get_meta("meal_key","")==key:
			_seat_activity(guest)
			break
	var a:=_witness(p)
	if not a:return
	lost[key]=a.card.id
	if a.card.trust<1:a.card.trust-=1
	_say(a,_sample(a,Lines.BORROW))

func return_item(key:String,p:Vector3)->void:
	if not lost.has(key):return
	var a:=population[int(lost[key])]
	if a.global_position.distance_squared_to(p)>28.:return
	lost.erase(key)
	if a.card.trust<0:a.card.trust+=1
	_say(a,_sample(a,Lines.RETURNED))

func _scare(a:Actor,kind:String,seconds:float)->void:
	a.card.incident=maxf(a.card.incident,beat+seconds)
	a.card.state=kind
	a.glance=kind!="away"
	a.card.fear=1. if kind=="away" else .611
	if not hostiles.has(a):hostiles.append(a)
	if not a.law and not walkers.has(a):a.social_stop=true

func _commotion(p:Vector3,victim:Actor,kind:String)->void:
	if partners.size()>0:_end_pair()
	alarm=minf(1.,alarm+.34)
	watch.incident(p,kind)
	_record(kind,p)
	var retort:Actor
	var to_safety:Actor
	for a in population:
		if a==victim or not contacts.has(a) or not a.is_visible_in_tree():continue
		var diff:=a.global_position-p
		if absf(diff.y)>2.1 or diff.length_squared()>70.:continue
		if not _sight(a.global_position+U*1.393,p+U*.986):continue
		var c:=a.card
		var friend:bool=victim and c.friend==victim.card.id
		var shared:bool=victim and c.group<5 and c.group==victim.card.group
		if a.law:
			a.glance=true
			continue
		if friend or shared:
			c.trust=maxi(-8,c.trust-1)
		if friend or c.courage>(.41 if shared else .831):
			_scare(a,"protect",rng.randf_range(3.84,6.784))
			if not retort or friend:retort=a
		else:
			_scare(a,"away",rng.randf_range(2.883,5.63))
			if not to_safety:to_safety=a
	if retort and victim:pending_lines.append([retort,_sample(retort,Lines.PROTECT)])
	elif to_safety:pending_lines.append([to_safety,_sample(to_safety,Lines.FEAR)])
	while pending_lines.size()>2:pending_lines.pop_front()

func damage(address:String)->void:
	var part:Dictionary=buildings.sections[address]
	var p:=player.global_position
	var a:=_witness(p+U*1.317)
	if a and (voice.scope!="alarm" or voice.time_left<.186):
		_bond(a,-1)
		var reactions:Array=[Lines.DAMAGE[0],Lines.DAMAGE[3],Lines.FEAR[2]] if part.kind=="glass" else Lines.DAMAGE
		_say(a,_sample(a,reactions),"alarm")
	if beat>indignation or alarm<=0.:
		_commotion(p,null,"damage")
		if part.kind=="glass":_record("glass",p)
		indignation=beat+2.04
	if part.kind=="bench" and part.wear>=part.limit:
		_record("damage",p)

func strike(a:Actor)->bool:
	if not a or not a.is_visible_in_tree() or not contacts.has(a):return false
	if a==invited:return false
	var c:=a.card
	if not _sight(player.eyes.global_position,a.global_position+U*1.224):return false
	if a.global_position.distance_to(player.position)>1.792:return false
	c.clashes+=1
	c.hurt=1.
	a.recoil=1.
	a.side=float(1 if (c.clashes+c.id)%2==0 else -1)
	a.expression.blink_clock=.021
	_bond(a,-3)
	_scare(a,"stand" if c.courage>.429 or a.law else "away",6.89)
	_commotion(a.global_position,a,"witness")
	_say(a,_sample(a,Lines.SHOUT),"alarm")
	return true

func _step(a:Actor,dir:Vector3,speed:float,dt:float)->void:
	if dir.length_squared()<.00001:return
	dir.y=0.
	var to:=dir.normalized()
	var yaw:=atan2(to.x,to.z)
	var turn:=clampf(angle_difference(a.rotation.y,yaw),-dt*3.86,dt*3.86)
	a.rotation.y+=turn
	var delta:=to*speed*dt
	var pos:=a.global_position+delta
	if not watch._clear(pos) or pos.distance_squared_to(player.position)<.694:delta=Vector3.ZERO
	for peer in nearby:
		if a!=peer and pos.distance_squared_to(peer.global_position)<.42:delta=Vector3.ZERO
	a.global_position+=delta
	a.stride(delta.length()+absf(turn)*.098,delta.length()>dt*.052 or absf(turn)>dt*.8)

func _respond(a:Actor,dt:float)->void:
	var c:=a.card
	var distance:=a.global_position.distance_to(player.position)
	var toward:=player.position-a.global_position
	var free:bool=c.standing and not a.work_lock and a.variant<4 and c.post==""
	c.hurt=move_toward(c.hurt,0.,dt*2.121)
	a.recoil=c.hurt*c.hurt
	if c.incident<=beat:
		a.brace=move_toward(a.brace,.0,dt*2.13)
		a.fear=move_toward(a.fear,.0,dt*.38)
		if not a in partners and not invited==a and not a==voice.speaking:
			a.social_stop=false
			a.glance=false
			var back:Vector3=c.home-a.global_position
			if free and back.length()>.183 and c.incident>beat-8.:
				_step(a,back,.845,dt)
				return
			if free:
				a.rotation.y=rotate_toward(a.rotation.y,a.home_yaw,dt*1.412)
				a.stride(0.,false)
		if a.brace<=.001 and a.fear<=.001:
			c.state="normal"
			hostiles.erase(a)
		return
	a.fear=lerpf(a.fear,c.fear,1.-exp(-dt*7.11))
	a.brace=move_toward(a.brace,.894 if distance<2.689 else .284,dt*2.317)
	if free:
		var shift:float=a.global_position.distance_to(c.home)
		var retreat:bool=c.state=="away"
		if retreat and distance<4.37 and shift<3.421:_step(a,-toward,1.226,dt)
		elif c.state=="protect" and distance>1.847 and shift<2.94:_step(a,toward,1.08,dt)
		else:
			a.rotation.y=rotate_toward(a.rotation.y,atan2(toward.x,toward.z),dt*2.641)
			a.stride(0.,false)
	# Defensive shoves are short-lived. No lethal states or hit-point farming.
	if c.state in ["stand","protect"] and not a.law and c.courage>.65 and distance<1.37 and c.hurt<.14:
		if beat>c.nerve and _sight(player.eyes.global_position,a.global_position+U*1.32):
			c.nerve=beat+3.414
			player_hit=.28
			injuries+=1
			reserve=maxf(.0,reserve-.37)
			var impulse:=toward.normalized()*.243
			impulse.y=0.
			player.move_and_collide(impulse)
			a.brace=1.

func captions()->String:
	var speaker:=voice.speaking
	if not speaker or voice.scope=="direct":return ""
	if not speaker.is_visible_in_tree() or speaker.global_position.distance_squared_to(player.position)>121.:return ""
	if voice.scope=="street" and not _sight(player.eyes.global_position,speaker.global_position+U*1.35):return ""
	return str(speaker.card.full)+"    "+voice.caption

func advance(dt:float)->void:
	beat+=dt
	reserve=minf(1.,reserve+dt*.185)
	alarm=move_toward(alarm,.0,.014*dt)
	player_hit=maxf(.0,player_hit-dt)
	voice.tick(dt)
	if finishing and (voice.speaking!=finishing or voice.scope!="reply"):_finish_line()
	eye_time-=dt
	if eye_time<=.0:
		_refresh()
		eye_time=.229
	for a in nearby:
		var block:StaticBody3D=contacts[a]
		if not a.is_visible_in_tree():
			block.collision_layer=0
			continue
		block.position=a.global_position+U*(.669 if a.activity in ["dine","eat","supper","savour","bench","mend"] else .871)
		if a.social_stop and not a.work_lock and not a in walkers and a.card.incident<=beat:
			var to:=a.partner.global_position if a.partner else player.position
			var delta:=to-a.global_position
			a.rotation.y=rotate_toward(a.rotation.y,atan2(delta.x,delta.z),dt*2.042)
		elif a.card.standing and not a.work_lock and a.card.incident<=beat and a.variant<4:
			a.rotation.y=rotate_toward(a.rotation.y,a.home_yaw,dt*1.026)
	for a:Actor in hostiles.duplicate():_respond(a,dt)
	if not watch.notices.is_empty():
		var officer:Actor=watch.notices.pop_front()
		if officer.global_position.distance_squared_to(player.position)<119. and not watch.active_event.is_empty():
			var kind:String=watch.active_event.kind
			_say(officer,_sample(officer,Lines.REPORT if kind=="report" else (Lines.WARNING.slice(3) if kind=="damage" else Lines.WARNING.slice(0,3))),"alarm")
			pending_lines.clear()
			for a in hostiles:a.card.incident=minf(a.card.incident,beat+1.381)
	if not voice.speaking and not pending_lines.is_empty():
		var nearby_line:Array=pending_lines.pop_front()
		if nearby_line[0].global_position.distance_to(player.position)<8.2:_say(nearby_line[0],nearby_line[1],"alarm")
	if partners.size()>0:
		if not partners[0].is_visible_in_tree() or not partners[1].is_visible_in_tree() or partners[0].global_position.distance_to(player.position)>10.6:
			_end_pair()
		elif beat>=break_time:
			if turn>=turns.size():_end_pair()
			else:_speaker()
	elif beat>=break_time and not voice.speaking and not invited:
		var choice:=_pair_candidates()
		if choice.size()==2:chat(choice[0],choice[1])
		else:break_time=beat+.472

func snapshot()->Dictionary:
	var records:Dictionary={}
	for a in population:
		var c:=a.card
		if c.trust or c.clashes or c.visits or c.incident>beat or c.last_topic!="" or c.gift!="":
			records[str(c.id)]=[c.trust,c.clashes,c.visits,c.favour,c.paid,c.last_topic,c.gift,maxf(.0,c.incident-beat),c.state]
	var route:Dictionary={}
	for a:Actor in walkers:
		var t=walkers[a]
		route[str(a.card.id)]=[t.at,t.offset,t.stop_at,t.waiting,t.stopped,a.position.x,a.position.z,a.rotation.y]
	var event_:={}
	if not watch.active_event.is_empty():
		var e:=watch.active_event
		event_={"at":[e.p.x,e.p.y,e.p.z],"kind":e.kind,"remaining":maxf(.0,e.until-watch.tick)}
	return {"scores":scores,"group":player_group,"records":records,"route":route,"borrowed":lost,"alarm":alarm,
		"event":event_,"reserve":reserve,"talks":talks,"story":story,"remaining":maxf(.0,mood_time-beat),"region":[region.x,region.y,region.z]}

func restore(state:Dictionary)->void:
	_finish_line()
	_end_pair()
	voice.quiet()
	if invited:_rest(invited,false)
	invited=null
	hostiles.clear()
	pending_lines.clear()
	answers.clear()
	beat=.0
	break_time=.974
	indignation=.0
	talks=int(state.get("talks",0))
	zone_voices=0
	eye_time=.0
	player_hit=.0
	alarm=state.get("alarm",.0)
	reserve=state.get("reserve",1.)
	story=state.get("story","")
	mood_time=state.get("remaining",.0)
	var xyz:Array=state.get("region",[.0,.0,.0])
	region=Vector3(xyz[0],xyz[1],xyz[2])
	player_group=int(state.get("group",-1))
	scores=state.get("scores",[0,0,0,0,0,0]).duplicate()
	lost=state.get("borrowed",{}).duplicate()
	for a in population:
		var c:=a.card
		var info:Array=state.get("records",{}).get(str(c.id),[0,0,0,false,false,"","",0.,"normal"])
		c.trust=int(info[0])
		c.clashes=int(info[1])
		c.visits=int(info[2])
		c.favour=info[3]
		c.paid=info[4]
		c.last_topic=info[5]
		c.gift=info[6]
		c.incident=info[7]
		c.state=info[8]
		c.cool=.0
		c.nerve=.0
		c.said=""
		c.hurt=.0
		c.fear=.0
		a.brace=.0
		a.recoil=.0
		a.fear=.0
		_rest(a,false)
		if c.standing and contacts.has(a):
			a.global_position=c.home
			a.rotation.y=a.home_yaw
			a.stride(.0,false)
			a.reset_physics_interpolation()
		if c.incident>0.:_scare(a,c.state,c.incident)
		if walkers.has(a):
			var t=walkers[a]
			var data:Array=state.get("route",{}).get(str(c.id),c.initial_route)
			t.at=data[0]
			t.offset=data[1]
			t.stop_at=data[2]
			t.waiting=data[3]
			t.stopped=data[4]
			a.position=Vector3(data[5],c.home.y,data[6])
			a.rotation.y=data[7]
			t.last_pos=a.position
			t.goal=a.position
			t.drive=Vector3.ZERO
			t.velocity=Vector3.ZERO
			a.reset_physics_interpolation()
	for guest in watch.seated+market.counter_guests:_seat_activity(guest)
	var event_:Dictionary=state.get("event",{})
	if event_.has("at"):
		var p:Array=event_.at
		watch.incident(Vector3(p[0],p[1],p[2]),event_.kind)
		if not watch.active_event.is_empty():watch.active_event.until=event_.remaining
	_refresh()
