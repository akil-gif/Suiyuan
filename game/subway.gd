extends Node3D
const Kit = preload("res://kit.gd")
const S := Color("555e63")
const EDGE := Color("30383e")
const CREME := Color("bdb79f")
const LAMP := Color("ffbe70")
const RUST := Color("b55937")
const MINT := Color("72b2ae")
const Y := -9.0
var k: Kit
var heat_lamps: Array[OmniLight3D] = []
var car := Node3D.new()
var t := 0.0

func build() -> void:
	k = Kit.new(self)
	_booth(Vector3(0,0,131),"南门站",0.)
	_booth(Vector3(-5.7,30,26),"温室站",PI)
	_booth(Vector3(0,Y,76),"南门站",0.)
	_booth(Vector3(0,Y,32),"温室站",PI)
	# Concours and platform in a service cavern below the elevated inner city.
	b(0,-0.2,54,22,0.4,55,S,true)
	b(0,6.6,54,22,0.6,55,EDGE,true)
	for z in [26.5,81.5]:
		b(0,3,z,22,7,0.4,S,true)
	for x in [-10.8,10.8]:
		b(x,3,54,0.4,7,55,EDGE,true)
	b(5.3,0.48,54,0.12,0.96,55,EDGE,true)
	b(5.28,1.08,54,0.19,0.16,55,CREME)
	for x in [4.5,-4.5]:
		b(x,0.01,54,0.12,0.02,54,LAMP)
	for x in [6.9,9.1]:
		b(x,0.08,54,0.12,0.16,54,EDGE)
	for i in 27:
		b(8,0.055,28+i*2,4.7,0.11,0.21,EDGE)
		b(-0.2,0.002,28+i*2,8.0,0.006,0.035,EDGE)
	for i in 9:
		var z := 30.+i*6.
		b(0,5.9,z,22,0.6,0.38,S)
		for x in [-5.3,5.4]:
			b(x,2.9,z,0.5,5.8,0.53,S,true)
			b(x,1.2,z,0.53,0.32,0.55,RUST)
		for x in [-3.6,3.6]:
			b(x,5.4,z,0.25,0.13,3.6,LAMP,false,2.5)
		b(-8.18,1.7,z,4.2,3.4,5.9,Color("586c73"),true)
		b(-6,1.55,z,0.25,2.9,1.23,EDGE)
		b(-5.84,1.55,z,0.14,2.74,1.04,RUST)
		b(-5.78,1.95,z,0.1,0.7,0.48,LAMP,false,0.9)
		b(-5.89,2,z+1.8,0.07,1.3,1.84,CREME,false,0.9 if i%4!=0 else 0.03)
		for offset in [-0.5,0,0.5]:
			b(-5.82,2,z+1.8+offset,0.06,1.4,0.044,S)
		k.sign_text("%02d" % (i+1),Vector3(-5.72,Y+2.55,z-1.1),PI/2,0.4,CREME)
		if i%2==0:
			_light(Vector3(0,Y+4.4,z),LAMP,2.05,10)
		if i%3==1:
			for x in [-3.5,3.5]:
				b(x,0.52,z,0.72,0.17,3.1,Color("956447"),true)
				for dz in [-1,1]:
					b(x,0.24,z+dz,0.55,0.5,0.22,EDGE)
	for x in [-1,0,1]:
		k.cyl(Vector3(x,Y+5.25,54),0.34,54,RUST if x==0 else S,Vector3(PI/2,0,0))
		for z in range(29,82,6):
			k.cyl(Vector3(x,Y+5.25,z),0.39,0.24,EDGE,Vector3(PI/2,0,0))
	for z in [41.,67.]:
		b(0,3.85,z,6.45,0.94,0.24,EDGE)
		for way in [-1,1]:
			var txt := "  南门     /     换乘站     /     温室  "
			k.sign_text(txt,Vector3(0,Y+3.85,z+0.135*way),0.0 if way==1 else PI,0.42,LAMP)
	b(-1.9,0.55,54,1.05,1.1,3.55,S,true)
	b(-1.9,1.14,54,1.2,0.15,3.68,CREME)
	b(-2.2,1.45,53.35,0.2,0.6,1.0,EDGE)
	b(-2.08,1.45,53.35,0.05,0.49,0.91,MINT,false,1.25)
	k.sign_text("值 班",Vector3(-1.35,Y+0.74,54),PI/2,0.35,LAMP)
	k.flush()
	add_child(car)
	var rolling := Kit.new(car)
	for dz in [-12,0,12]:
		rolling.box(Vector3(0,1.98,dz),Vector3(3.43,3.22,11.8),CREME)
		rolling.box(Vector3(0,1.15,dz),Vector3(3.51,0.5,11.84),RUST)
		rolling.box(Vector3(0,0.45,dz),Vector3(3.49,0.52,11.88),EDGE)
		rolling.box(Vector3(0,2.39,dz),Vector3(3.47,1.19,11.87),EDGE)
		for j in 7:
			rolling.box(Vector3(-1.76,2.39,dz-4.5+j*1.5),Vector3(0.06,1.0,1.25),LAMP,Vector3.ZERO,false,0.85)
		for offset in [-4,4]:
			rolling.box(Vector3(-1.78,1.9,dz+offset),Vector3(0.06,2.87,1.57),S)
			for s in [-1,1]:
				rolling.box(Vector3(-1.82,2.3,dz+offset+0.32*s),Vector3(0.06,1.,0.46),MINT,Vector3.ZERO,false,0.6)
	rolling.flush()
	car.position = Vector3(8,Y,106)

func update(dt: float, power: float, present: bool) -> void:
	t += dt
	for l in heat_lamps:
		l.light_energy = 1.1+power*1.4
	car.position.z = move_toward(car.position.z,54.0 if present else 106.0,dt*6.0)

func b(x: float,y: float,z: float,w: float,h: float,d: float,c: Color,solid: bool=false,e: float=0.) -> void:
	k.box(Vector3(x,Y+y,z),Vector3(w,h,d),c,Vector3.ZERO,solid,e)

func _booth(p: Vector3, title: String, yaw: float) -> void:
	var front := -1. if yaw==0 else 1.
	k.box(p+Vector3.UP*1.66,Vector3(4.4,3.32,2.55),S,Vector3.ZERO,true)
	k.box(p+Vector3.UP*3.47,Vector3(4.82,0.36,3.1),EDGE)
	k.box(p+Vector3.UP*3.72,Vector3(4.88,0.16,3.18),CREME)
	for dir in [-1,1]:
		k.box(p+Vector3(dir*0.56,1.25,1.31*front),Vector3(1.09,2.5,0.13),Color("899293"))
		k.box(p+Vector3(dir*1.36,1.26,1.34*front),Vector3(0.16,2.53,0.14),RUST)
		k.box(p+Vector3(dir*0.56,1.73,1.4*front),Vector3(0.64,0.66,0.07),Color("22343c"))
		k.box(p+Vector3(dir*1.72,2.02,1.4*front),Vector3(0.13,0.98,0.08),LAMP,Vector3.ZERO,false,2)
	k.box(p+Vector3(0,2.89,1.32*front),Vector3(4.1,0.72,0.12),EDGE)
	k.sign_text(title+"   /   升降梯",p+Vector3(0,2.89,1.4*front),yaw+PI,0.35,LAMP)
	_light(p+Vector3(0,2.9,2.2*front),LAMP,1.35,5)

func _light(p: Vector3,c: Color,power: float,radius: float) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = c
	l.light_energy = power
	l.omni_range = radius
	add_child(l)
	if p.y<0:
		heat_lamps.append(l)
