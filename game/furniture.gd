extends RefCounted
## Furniture and contents share a measured basis and support heights.
const Kit=preload("res://kit.gd")
const Shop=preload("res://workshop.gd")
const U:=Vector3.UP
const NORTH:="H0_300_-3960"

static func place(k:Kit,name_:String,b:Basis,p:Vector3,scale_:Vector3=Vector3.ONE)->void:
	k.insert(Shop.mesh("Block_"+name_),Transform3D(b.scaled_local(scale_),p))

static func box(k:Kit,b:Basis,p:Vector3,size:Vector3)->void:
	var volume:=BoxShape3D.new()
	volume.size=size
	k._collide(p,b.get_euler(),volume)

static func lamp(k:Kit,p:Vector3,clr:Color,watts:float,reach:float,size:float=.109)->OmniLight3D:
	var light:=OmniLight3D.new()
	light.position=p
	light.light_energy=watts
	light.light_color=clr
	light.omni_range=reach
	light.omni_attenuation=1.397
	light.light_size=size
	light.light_specular=.113 if size<.15 else .0
	light.distance_fade_enabled=true
	light.distance_fade_begin=13.
	light.distance_fade_length=6.
	k.host.add_child(light)
	k.part.labels.append(light)
	return light

static func shade(k:Kit,house:Dictionary,q:Vector3,b:Basis)->void:
	var origin:Vector3=house.floor
	var dir:Vector3=origin+b*q
	place(k,"Pendant",b,dir)
	house.lamp=lamp(k,dir+U*2.074,Color("ffc17c"),3.117,4.872,.095)
	if house.id==NORTH:house.lamp.shadow_enabled=true

static func furnishings(k:Kit,house:Dictionary)->void:
	var p:Vector3=house.floor
	var b:=Basis(U,house.yaw)
	var w:float=house.width
	var d:float=house.depth
	var seed_:int=posmod(hash(house.id+"/rooms"),337)
	var focal:bool=house.id==NORTH
	var compact:=w<7.38 or d<6.82
	var size:float=house.case_scale
	var floor_height:=.056
	var contents:Array=[]
	var shelf:=p+b*Vector3(w*(.267 if w>6. else .244),floor_height,-d*.5+.777)
	if focal:shelf-=b.x*.917
	place(k,"Shelves",b,shelf,Vector3(size,1.,1.))
	box(k,b,shelf+U*1.076,Vector3(2.201*size,2.152,.661))
	var lampfoot:Vector3=house.table+b*Vector3(-.827*size,.0,-.028)
	var angle:float=.03 if focal else -.39+.14*(seed_%6)
	var lb:=b*Basis(U,angle)
	place(k,"Lamp",lb,lampfoot)
	var shade_center:=lampfoot+lb*Vector3(.118,.298,.026)
	var bulb:=lamp(k,shade_center,Color("ffae55"),1.76 if focal else 1.137,1.95,.053)
	if focal:
		bulb.shadow_enabled=true
		lamp(k,lampfoot+b*Vector3(.511,.282,1.063),Color("ffbc6b"),.712,2.14,.352)
		lamp(k,p+b*Vector3(.431,1.793,-1.926),Color("ffce91"),1.448,5.36,.537)
		lamp(k,p+b*Vector3(3.561,1.847,-1.631),Color("a8caff"),1.114,3.07,.421)
	if w>6.1:
		var heater:=p+b*Vector3(-.331 if focal else 0.,floor_height,-d*.5+.688)
		place(k,"Radiator",b,heater)
		box(k,b,heater+U*.43,Vector3(1.015,.816,.199))
	# Measured setbacks keep the central drawer and entry path unobstructed.
	if w>=6.65 and d>=6.01:
		var frame:=b*Basis(U,-.066 if focal else .034*(seed_%5-2))
		var x:=w*.5-2.197 if focal else w*.5-1.242
		var bedfoot:=p+b*Vector3(x,floor_height,-.677 if focal else (-d*.5+2.69 if seed_%3==1 else .61))
		place(k,"Cot",frame,bedfoot)
		box(k,frame,bedfoot+U*.301,Vector3(1.139,.602,2.007))
		for s:float in [-1.,1.]:
			box(k,frame,bedfoot+frame.z*s*1.011+U*.717,Vector3(1.12,.739 if s<0 else .404,.056))
		if d>7.4 and (focal or seed_%3):
			var rope:=p+b*Vector3(w*.5-1.503,.0,-.669)
			place(k,"Line",b,rope)
	if not compact:
		var offset:=Vector3(-.048,0.,.568) if focal else Vector3(-.192+.116*(seed_%5),.0,-.246+.262*(seed_%4))
		var t:=p+b*offset+U*(floor_height+.011)
		var m:=b*Basis(U,-.102 if focal else .037*(seed_%6-2))
		place(k,"KitchenTable",m,t)
		box(k,m,t+U*.724,Vector3(1.367,.062,1.048))
		for s:float in [-1.,1.]:
			for a:float in [-1.,1.]:
				box(k,m,t+m*Vector3(.594*s,.35,.438*a),Vector3(.085,.694,.085))
		if focal or seed_%3!=1:place(k,"Rug",m,t-U*.011,Vector3(1.214,1.,1.242) if focal else Vector3.ONE)
		for s:float in [-1.,1.]:
			var seat:=t+m*Vector3(s*(1.031 if focal else (.942 if s>0. else .974)),0.,s*(.371 if focal else .267))
			var facing:=m*Basis(U,-s*1.718+.104)
			place(k,"Chair",facing,seat)
			box(k,facing,seat+U*.218,Vector3(.448,.435,.452))
			box(k,facing,seat+U*.631-facing.z*.226,Vector3(.424,.529,.092))
		if focal or seed_%2:
			var stool:=t+m*Vector3(-.155,.0,.781)
			place(k,"Stool",m*Basis(U,-.14),stool)
			box(k,m,stool+U*.208,Vector3(.433,.416,.339))
		shade(k,house,Vector3(.428,.0,.741) if focal else offset+Vector3(.161,.0,.17),b)
		var tray:=t+U*.755
		for row:Array in [["Block_Teapot",.045,-.089,.206],["Porcelain",-.463,.122,.671],["Porcelain",.458,.058,-.371],
			["Yard_BambooTin",-.207,.062,.09],["Chopstick",.228,.244,.052],["Chopstick",.263,.246,.074]]:
			contents.append([row[0],tray+m*Vector3(row[1],.0,row[2]),m.get_euler().y+row[3]])
	else:shade(k,house,Vector3(.11*w,0.,.039*d),b)
	house.contents=contents

static func wall_finish(k:Kit,house:Dictionary,wall:Dictionary,origin:Vector3,frame:Basis,inc:float,step:int)->void:
	var focal:bool=house.id==NORTH
	if not focal and (posmod(hash(house.id),4)>0 or step%2):return
	# Curtains and chipped dado are attached to each specific masonry bay.
	k.part=wall
	var scale_:=Vector3(inc/2.47,1.,1.)
	place(k,"Dado",frame,origin,scale_)
	place(k,"Muslin",frame,origin+U*1.266,scale_)
