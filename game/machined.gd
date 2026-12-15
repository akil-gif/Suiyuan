extends "res://forms.gd"
## Work in metres in the vehicle's moving frame. Profile coordinates are
## (axial position, radius) so a wheel can share one mesh on either side.
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const V:=Vector3.ZERO
const RUBBER:=Color("252526")
const TAR:=Color("151718")
const SEAL:=Color("373535")
const OIL:=Color("423e37")
const ALLOY:=Color("999382")
const IRON:=Color("646159")
const RUST:=Color("80462b")
const BOLT:=Color("b3ab92")
const WHITEN:=Color("c2c6c7")
const PAINT:=Color("b35c24")
const GREASE:=Color("524538")
enum { ENAMEL, TIRE, METAL, CLOTH, WOOD, SNOW, PAPER, BRAKE, LENS, FLASH, LEAF, CAST, TWINE, LEATHER, MUD, CHIPPED, FROST, MATTE }

func skin(c:Color,m:int,seed:float=.0)->void:
	pigment=c
	tag=Vector2(m,seed)

func solid(p:Vector3,size:Vector3,c:Color,m:int=METAL,r:float=.0,rot:Vector3=V,seed:float=.0)->void:
	skin(c,m,seed)
	box(p,size,r,rot)

func tube(a:Vector3,b:Vector3,r:float,c:Color,m:int=METAL,n:int=10)->void:
	skin(c,m)
	line(a,b,r,r,n)

func bend(path:PackedVector3Array,r:float,c:Color,m:int=METAL,n:int=8)->void:
	skin(c,m)
	stem(path,r,r,n)

func cast_profile(center:Vector3,axis:Vector3,section:Array,c:Color,m:int=METAL,n:int=34,delta:float=.0)->void:
	skin(c,m,delta)
	var t:=axis.cross(U if absf(axis.y)<.984 else X).normalized()
	var side:=axis.cross(t)
	var offset:=points.size()
	for j in section.size():
		var row:Vector2=section[j]
		var derivative:Vector2=(section[mini(j+1,section.size()-1)] as Vector2)-(section[maxi(0,j-1)] as Vector2)
		for i in n+1:
			var a:=TAU*i/n
			var d:=t*cos(a)+side*sin(a)
			var normal:=(d*derivative.x-axis*derivative.y).normalized()
			point(center+axis*row.x+d*row.y,normal,Vector2(float(i)/n,float(j)/(section.size()-1)))
	grid(offset,section.size()-1,n,true)

func loop(center:Vector3,axis:Vector3,r:float,wire:float,c:Color,m:int=METAL,n:int=32)->void:
	var t:=axis.cross(U if absf(axis.y)<.984 else X).normalized()
	var radial:=axis.cross(t)
	var path:=PackedVector3Array()
	for j in n+1:
		var a:=TAU*float(j)/n
		path.append(center+(t*cos(a)+radial*sin(a))*r)
	bend(path,wire,c,m,6)

func screw(p:Vector3,axis:Vector3,r:float,c:Color=ALLOY)->void:
	cast_profile(p,axis,[Vector2(-.002,r*.91),Vector2(r*.65,r),Vector2(r*.81,r*.81),Vector2(r*.827,.0001)],c,METAL,6)

# Formed steel fender with returned edges, a rolled lip and grime caught
# on the inner flange. The clearance is measured from the rotating tread.
func arch(axle:Vector3,r:float,w:float,start:float,end:float,c:Color,m:int=ENAMEL)->void:
	var rim:=[Vector2(-.5,-.023),Vector2(-.521,-.008),Vector2(-.478,.005),Vector2(-.324,.011),
		Vector2(.0,.015),Vector2(.324,.011),Vector2(.478,.005),Vector2(.521,-.008),Vector2(.5,-.023)]
	skin(c,m)
	var base:=points.size()
	var left:=PackedVector3Array()
	var right:=PackedVector3Array()
	for j in 33:
		var a:=lerpf(start,end,j/32.)
		var d:=Vector3(0.,sin(a),cos(a))
		for i in rim.size():
			var profile:Vector2=rim[i]
			var v:=axle+X*w*profile.x+d*(r+profile.y)
			var delta:Vector2=(rim[mini(i+1,8)] as Vector2)-(rim[maxi(0,i-1)] as Vector2)
			var norm:=(d*delta.x*w-X*delta.y).normalized()
			point(v,norm,Vector2(float(i)/8.,float(j)/32.))
			if i==0:left.append(v)
			elif i==8:right.append(v)
	grid(base,32,8,true)
	for path:PackedVector3Array in [left,right]:
		bend(path,.007,IRON)
		if w<.21:
			for k in [6,14,23]:
				var side:=signf(path[k].x-axle.x)
				screw(path[k],X*side,.009)

func wheel(r:float,w:float)->ArrayMesh:
	var tread:=[Vector2(-.501,.493),Vector2(-.534,.53),Vector2(-.552,.66),Vector2(-.54,.777),
		Vector2(-.509,.864),Vector2(-.464,.922),Vector2(-.369,.957),Vector2(-.229,.965),Vector2(-.099,.965),
		Vector2(.0,.969),Vector2(.099,.965),Vector2(.229,.965),Vector2(.369,.957),Vector2(.464,.922),
		Vector2(.509,.864),Vector2(.54,.777),Vector2(.552,.66),Vector2(.534,.53),Vector2(.501,.493)]
	var curve:Array=[]
	for sample:Vector2 in tread:curve.append(sample*Vector2(w,r))
	cast_profile(V,X,curve,RUBBER,TIRE,52,w)
	var chunky:=r>.35
	var repeats:=41 if chunky else 33
	var thickness:=r*.041
	for q:float in [-1.,1.]:
		for i in repeats:
			for band in 2:
				var outer:=band==0
				var z:=TAU*float(i+.245*q+.278*band)/repeats
				var d:=Vector3(.0,sin(z),cos(z))
				var width:=(.226 if outer else .184)*w
				var center:=(.341 if outer else .117)*q*w
				var light:=fposmod(sin(i*19.264+band*6.091+q)*141.142,1.)
				var angle:=Vector3(-z,0.,q*(.372 if outer else .665))
				var location:=d*(r*(.971 if outer else .983))+X*center
				solid(location,Vector3(width,TAU*r*.592/repeats,thickness),SEAL.lerp(RUBBER,light),TIRE,.0,angle)
				if outer and light>.537:
					var snow:=WHITEN.darkened(.17+.37*light)
					solid(location+d*thickness*.184+X*q*.316*width,Vector3(width*.612,r*.093,thickness*1.09),snow,MUD,.0,angle)
		for i in 3:
			var ridge:float=[.579,.786,.865][i]
			loop(X*q*w*[.547,.539,.511][i],X,r*ridge,.0027,SEAL,TIRE,44)
		var axis:=X*q
		var mount:=axis*w*.485
		var profile:=[Vector2(-.51,.107),Vector2(-.202,.55),Vector2(-.061,.565),Vector2(.012,.568),
			Vector2(.067,.549),Vector2(.078,.509),Vector2(.024,.483),Vector2(-.111,.466),
			Vector2(-.111,.405),Vector2(-.091,.376),Vector2(-.006,.326),Vector2(.027,.283),
			Vector2(.033,.204),Vector2(.031,.12),Vector2(.032,.002)]
		curve.clear()
		for v:Vector2 in profile:curve.append(v*Vector2(r*.61,r))
		cast_profile(mount,axis,curve,Color("817969") if chunky else Color("787366"),CAST,48,q)
		loop(mount+axis*r*.034,X,.54*r,.005,ALLOY,METAL,42)
		loop(mount+axis*r*.023,X,.21*r,.004,IRON,METAL,36)
		var holes:=8 if chunky else 6
		for i in holes:
			var a:=TAU*i/holes
			var d:=Vector3(0.,cos(a),sin(a))
			var cap:=mount+axis*.023*r+d*.267*r
			screw(cap,axis,r*.0385,BOLT)
			var hole:=mount-axis*.063*r+d*.425*r
			skin(TAR,TIRE)
			orb(hole,Vector3(.006,r*.052,r*.056),5,10)
			loop(hole+axis*.004,axis,.057*r,.0026,IRON,METAL,12)
		var hub:=mount+axis*r*.017
		cast_profile(hub,axis,[Vector2(.0,r*.173),Vector2(r*.09,r*.164),Vector2(r*.123,r*.136),Vector2(r*.128,.0001)],IRON,CAST,22)
		loop(hub+axis*r*.108,axis,.141*r,.0048,OIL,METAL,24)
		screw(hub+axis*r*.129,axis,r*.068)
		tube(mount+U*.498*r,mount+U*r*.47+axis*.028,.005,TAR,TIRE,6)
	return mesh()
