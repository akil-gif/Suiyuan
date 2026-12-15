extends "res://machined.gd"
## The delivery bed is carried by a welded frame. Slats are fitted between
## uprights, removable stakes keep the old wooden cases from sliding off.
const Gear:=preload("res://equipment.gd")
const OAK:=Color("bc8754")
const TAN:=Color("997552")
const HAWSER:=Color("997d58")
const REDOX:=Color("934a28")
const APRICOT:=Color("cd712f")
const ASH:=Color("725941")
const DECK:=Color("804026")
const GREEN:=Color("375548")
const RAIL:=Color("403d38")
var rng:=RandomNumberGenerator.new()

func build(host:Node3D)->void:
	rng.seed=86211
	_chassis()
	_sides()
	_seat()
	_cases()
	_sacks()
	for i in 2:_cord(.341+.47*i)
	var load:=attach(host,Gear.finish(),V,86.)
	load.name="Cargo bed and tied load"

func _chassis()->void:
	for s:float in [-1.,1.]:
		var x:=.293*s
		solid(Vector3(x,.443,.28),Vector3(.09,.112,1.796),RAIL,METAL,.012)
		solid(Vector3(.473*s,.552,.401),Vector3(.065,.06,1.57),RAIL,METAL,.006)
		for j in 4:
			var z:=j*.382-.097
			solid(Vector3(.436*s,.513,z),Vector3(.282,.092,.059),IRON,METAL,.008)
		for j in 4:
			var leaves:=PackedVector3Array()
			var length:=.36-.052*j
			for k in 8:
				var u:=2.*k/7.-1.
				leaves.append(Vector3(.368*s,.361+.089*u*u-.014*j,.62+u*length))
			bend(leaves,.015,GREASE)
		solid(Vector3(.354*s,.326,.623),Vector3(.119,.053,.15),IRON,METAL,.006)
		arch(Vector3(.521*s,.294,.62),.339,.238,.078,3.082,REDOX,CHIPPED)
		solid(Vector3(.531*s,.271,.968),Vector3(.235,.313,.024),TAR,TIRE,.009,Vector3(-.16,0.,.0))
		solid(Vector3(.531*s,.372,.977),Vector3(.224,.031,.031),IRON)
		for j in 3:
			screw(Vector3(.531*s+(j-1)*.076,.37,.993),Z,.0097)
		# Bent bumper ends and corner reflectors.
		bend(PackedVector3Array([Vector3(.0,.297,1.242),Vector3(s*.438,.297,1.242),
			Vector3(s*.561,.299,1.224),Vector3(s*.592,.312,1.159),Vector3(.592*s,.331,1.024)]),.034,IRON,CAST,12)
		tube(Vector3(s*.376,.297,1.233),Vector3(s*.334,.441,1.094),.021,OIL)
		solid(Vector3(s*.385,.447,1.136),Vector3(.368,.198,.101),RAIL,CAST,.018)
		solid(Vector3(s*.552,.576,1.211),Vector3(.094,.046,.028),Color("932112"),ENAMEL,.006)
		for j in 2:
			screw(Vector3(s*.259,.415+j*.082,1.207),Z,.008)
	tube(X*-.56+Vector3(0,.294,.62),X*.56+Vector3(0,.294,.62),.059,OIL)
	skin(IRON,CAST)
	orb(Vector3(0,.291,.62),Vector3(.129,.128,.186),9,16)
	tube(Vector3(0,.286,.58),Vector3(0,.446,-.361),.041,IRON,CAST)
	bend(PackedVector3Array([Vector3(.123,.416,-.34),Vector3(.231,.302,-.124),
		Vector3(.221,.241,.428),Vector3(.278,.216,.937),Vector3(.257,.243,1.211)]),.023,RAIL,CAST)
	loop(Vector3(.257,.243,1.21),Z,.024,.005,GREASE)
	for j in 7:
		solid(Vector3((j-3)*.163,.613,.482),Vector3(.162,.067,1.339),OAK.darkened(.13+rng.randf()*.21),WOOD,.003,V,rng.randf())
	for j in 5:
		solid(Vector3(0.,.556,-.175+.333*j),Vector3(1.177,.063,.053),REDOX,CHIPPED,.006)
	# A bank of strips behind the plate, visibly separate from the drop gate.
	solid(Vector3(.0,.478,1.198),Vector3(.633,.213,.069),GREASE,CAST,.012)
	solid(Vector3(.0,.473,1.247),Vector3(.386,.157,.042),Color("233b41"),ENAMEL,.009)
	for s:float in [-1.,1.]:
		screw(Vector3(s*.176,.477,1.271),Z,.0065)
		tube(Vector3(-.173,.477+s*.066,1.269),Vector3(.173,.477+s*.066,1.269),.0031,ALLOY)

# Sawn plank with a slightly warped lip and chipped edges. Grain is tied to
# the long direction of the board, never to the world or the turning camera.
func _plank(p:Vector3,length:float,h:float,t:float,axis:Vector3,normal:Vector3,c:Color)->void:
	var seed:=rng.randf()
	var pale:=c.lightened(.081*rng.randf())
	var prev:=PackedVector3Array()
	var steps:=28
	for i in steps+1:
		var f:=float(i)/steps
		var u:=f-.5
		var v:=.0028*sin(f*8.727+seed*TAU)
		var center:=p+axis*length*u+normal*v
		var worn:=.0012+.0046*pow(rng.randf(),6.)
		var h1:=h*.5-worn+.0021*cos(f*9.+seed*22.)
		var h0:=-h*.5+.0026*rng.randf()
		var ring:=PackedVector3Array([center+normal*t*.5+U*(h0+worn),center+normal*t*.5+U*(h1-worn),
			center+normal*(t*.5-.0038)+U*h1,center-normal*t*.5+U*h1,center-normal*t*.5+U*h0,center+normal*(t*.5-.0037)+U*h0])
		if i>0:
			for j in 6:
				var k:=(j+1)%6
				var n:=(ring[j]-prev[j]).cross(ring[k]-ring[j]).normalized()
				if n.dot((ring[j]+ring[k])*.5-center)<0.:n=-n
				var start:=points.size()
				skin(pale if j in [1,2] else c,WOOD,seed)
				point(prev[j],n,Vector2(f-1./steps,.0))
				point(prev[k],n,Vector2(f-1./steps,1.))
				point(ring[j],n,Vector2(f,.0))
				point(ring[k],n,Vector2(f,1.))
				grid(start,1,1)
		prev=ring

func _sides()->void:
	for s:float in [-1.,1.]:
		var outward:=X*s
		for j in 3:
			var y:=.668+.123*j
			var tone:=APRICOT.lerp(OAK,rng.randf()*.824).darkened(.065+.078*rng.randf())
			_plank(Vector3(.573*s,y,.49),1.363,.121,.044,Z,outward,tone)
			if s>0.:
				_plank(Vector3(.0,y,1.171),1.159,.12,.045,X,Z,APRICOT.darkened(rng.randf()*.17))
			else:
				solid(Vector3(0,y,-.182),Vector3(1.166,.116,.042),DECK,WOOD,.004,V,rng.randf())
		for y:float in [.603,1.003]:
			solid(Vector3(.592*s,y,.495),Vector3(.055,.043,1.441),REDOX,CHIPPED,.008)
			if s>0.:solid(Vector3(.0,y,1.194),Vector3(1.201,.046,.042),APRICOT,CHIPPED,.006)
		for j in 4:
			var z:=-.161+j*.444
			var foot:=Vector3(.604*s,.798,z)
			solid(foot,Vector3(.032,.452,.068),PAINT,CHIPPED,.005,V,j*.177)
			for k in 4:screw(foot+Vector3(.016*s,.122*k-.179,.0),outward,.0098)
			if j in [1,2]:
				bend(PackedVector3Array([foot-U*.087,foot+outward*.041-U*.096,foot+outward*.063-U*.068,foot+outward*.047-U*.045]),.008,IRON)
		var end:=Vector3(.527*s,.799,1.218)
		solid(end,Vector3(.073,.432,.03),REDOX,CHIPPED,.004)
		for k in 5:screw(end+Z*.02+U*(k*.088-.178),Z,.011)
		for x:float in [.368,.14]:
			solid(Vector3(s*x,.801,1.2),Vector3(.036,.381,.019),PAINT,CHIPPED,.004)
			for j in 3:
				screw(Vector3(s*x,.659+.127*j,1.213),Z,.0071)
		# Pivot pin, knuckle and lever catch are anchored to the steel band.
		var knot:=Vector3(s*.414,.606,1.222)
		for i in 3:
			var x:=(i-1)*.048
			tube(knot+X*(x-.021),knot+X*(x+.021),.0179,ALLOY if i==1 else RAIL,CAST,12)
		tube(knot-X*.084,knot+X*.084,.0093,IRON)
		solid(knot+U*.043,Vector3(.052,.087,.013),IRON,CAST,.005)
		var latch:=Vector3(.584*s,.934,1.214)
		solid(latch,Vector3(.083,.086,.041),RAIL,METAL,.009)
		tube(latch+U*.061,latch-U*.063,.012,BOLT)
		bend(PackedVector3Array([latch+U*.042,latch+U*.048+Z*.053,latch+Vector3(-s*.118,.047,.043),
			latch+Vector3(-s*.132,.039,.028)]),.0087,ALLOY)
		for k in 5:
			var h:=(k+1)/5.
			var point1:=Vector3(s*.586,.979,-.197+h*1.359)
			tube(point1,point1+U*.169,.013,IRON)
		var rim:=PackedVector3Array([Vector3(s*.586,.978,-.192),Vector3(s*.586,1.126,-.196),
			Vector3(s*.586,1.164,-.123),Vector3(s*.586,1.167,.546),Vector3(s*.586,1.157,1.114),Vector3(s*.586,1.118,1.16)])
		bend(rim,.0167,RAIL,CAST,12)
		for k in 12:
			var t:=rng.randf_range(.0,1.)
			var a:=Vector3(s*.583,1.178,-.12+t*1.205)
			skin(WHITEN,SNOW)
			orb(a,Vector3(.017,.011,.068*rng.randf()+.026),4,8,.079)
		var top:=Vector3(s*.437,1.023,1.179)
		for k in 13:
			skin(WHITEN.darkened(rng.randf()*.177),SNOW)
			orb(top-X*s*.027*k,Vector3(.036,rng.randf_range(.006,.017),.026),4,7,.132)

func _seat()->void:
	# Narrow step-through chassis: the front tyre has room to turn, and the
	# step plates actually span the two members below the driver's boots.
	solid(Vector3(.0,.434,-.421),Vector3(.492,.348,.521),REDOX,CHIPPED,.038)
	solid(Vector3(.0,.301,-.652),Vector3(.701,.093,.563),RAIL,CAST,.021)
	for side:float in [-1.,1.]:
		var x:=side*.266
		var sideway:=X*side
		solid(Vector3(x,.315,-.75),Vector3(.217,.076,.381),IRON,CAST,.013)
		for j in 8:
			solid(Vector3(x,.351,-.908+.042*j),Vector3(.169,.017,.018),TAR,TIRE)
		solid(Vector3(side*.256,.478,-.419),Vector3(.034,.252,.374),APRICOT,CHIPPED,.017)
		for i in 6:
			solid(Vector3(side*.278,.454+i*.019,-.394),Vector3(.012,.008,.202),OIL,TIRE)
		for h:float in [.394,.564]:
			for z:float in [-.53,-.294]:
				screw(Vector3(side*.273,h,z),sideway,.0088)
		tube(Vector3(side*.23,.487,-.24),Vector3(side*.253,1.13,-.211),.016,ALLOY)
		bend(PackedVector3Array([Vector3(x,.337,-.847),Vector3(x,.428,-.919),
			Vector3(side*.116,.91,-.892),Vector3(side*.091,1.059,-.87)]),.018,IRON,CAST)
		for j in 2:
			tube(Vector3(side*.091,.301,-1.021),Vector3(side*.091,.642,-.962),.033,RAIL,TIRE)
			tube(Vector3(side*.091,.621,-.961),Vector3(side*.091,1.047,-.914),.021,ALLOY)
			var cable:=PackedVector3Array()
			for i in 77:
				cable.append(Vector3(side*.09+.038*cos(i*.724),.397+.00282*i,-1.004+.0005*i+.038*sin(i*.724)))
			if j==0:bend(cable,.0052,SEAL,TIRE,6)
		var handle:=Vector3(side*.336,1.117,-.973)
		tube(handle-X*.072,handle+X*.072,.026,RUBBER,TIRE,14)
		for k in 10:loop(handle+X*(k-4.5)*.013,X,.026,.002,SEAL,TIRE,10)
		bend(PackedVector3Array([handle,handle+Vector3(.013*side,.0,-.041),handle+Vector3(.082*side,-.023,-.035)]),.006,BOLT)
		var mirror:=Vector3(side*.435,1.358,-1.032)
		bend(PackedVector3Array([handle-.071*sideway,handle+Vector3(-.062*side,.091,.0),mirror-X*side*.034,mirror]),.0087,ALLOY)
		solid(mirror,Vector3(.144,.095,.037),RAIL,TIRE,.015,Vector3(.14,-side*.31,.02))
		solid(mirror+Vector3(-.006*side,.0,.021),Vector3(.127,.077,.012),Color("93a3aa"),METAL,.005,Vector3(.14,-side*.31,.02))
		bend(PackedVector3Array([handle-X*.074*side,Vector3(side*.207,.904,-.817),
			Vector3(side*.137,.587,-.829),Vector3(side*.256,.448,-.537)]),.006,TAR,TIRE)
		var small_light:=Vector3(side*.141,.91,-1.032)
		tube(small_light-X*side*.098,small_light,.014,IRON)
		solid(small_light,Vector3(.073,.058,.067),RAIL,TIRE,.014)
		solid(small_light-Z*.032,Vector3(.069,.051,.028),Color("e38c28"),FLASH,.013,V,side)
	solid(Vector3(0,.671,-.509),Vector3(.567,.155,.494),Color("63483b"),LEATHER,.067)
	solid(Vector3(0,.683,-.515),Vector3(.585,.074,.502),OIL,LEATHER,.034)
	solid(Vector3(.0,1.029,-.213),Vector3(.484,.298,.102),Color("594839"),LEATHER,.043,Vector3(.087,.0,.0))
	bend(PackedVector3Array([Vector3(-.393,1.119,-.973),Vector3(-.174,1.118,-.993),
		Vector3(-.088,1.059,-.972),Vector3(.088,1.059,-.972),Vector3(.174,1.118,-.993),Vector3(.393,1.119,-.973)]),.018,ALLOY)
	solid(Vector3(.0,1.051,-.943),Vector3(.239,.106,.151),TAR,TIRE,.032,Vector3(-.182,0.,0.))
	tube(Vector3(.0,.476,-.694),Vector3(.0,1.076,-.947),.043,IRON)
	arch(Vector3(0,.294,-1.021),.344,.178,.07,2.751,PAINT,CHIPPED)
	cast_profile(Vector3(.0,.923,-.949),-Z,[Vector2(-.012,.067),Vector2(.074,.108),Vector2(.14,.111),Vector2(.177,.105),Vector2(.18,.08)],PAINT,CHIPPED,36)
	loop(Vector3(0.,.923,-1.12),Z,.097,.011,ALLOY)
	cast_profile(Vector3(.0,.923,-1.114),-Z,[Vector2(-.005,.096),Vector2(.019,.086),Vector2(.036,.062),Vector2(.042,.001)],Color("ffe1a2"),LENS,32)
	for i in 7:
		var t:=(i-3)*.024
		var span:=sqrt(.087*.087-t*t)
		tube(Vector3(t,.923-span,-1.158),Vector3(t,.923+span,-1.158),.0026,GREASE,METAL,5)
	loop(Vector3(.0,.923,-1.16),Z,.087,.0051,IRON)
	for k in 4:
		var d:=Vector3(cos(k*PI*.5),sin(k*PI*.5),0.)
		tube(Vector3(.0,.923,-1.161)+d*.087,Vector3(.0,.923,-1.108)+d*.103,.0052,IRON)

func _cabbage(c:Vector3,growth:float,hue:float)->void:
	var tone:=Color("747d4b").lerp(Color("a1a36a"),hue)
	var r:=growth*.071
	skin(tone,LEAF,hue)
	orb(c,Vector3(r*.95,r,r*.944),8,12,.062)
	for j in 6:
		var dir:=TAU*j/6.+hue*4.14
		var length:=rng.randf_range(1.37,2.37)
		var start:=points.size()
		skin(tone.darkened(.09+.19*rng.randf()),LEAF,hue)
		for row in 6:
			var t:=row/5.
			var a:=t*length-.834
			for i in 6:
				var u:=i/5.-.5
				var yaw:=dir+u*(1.31+.56*sin(t*PI))
				var d:=Vector3(cos(yaw)*cos(a),sin(a),sin(yaw)*cos(a))
				var rib:=.078*sin(4.9*yaw+2.261*t+j)+.046*cos(12.*yaw-1.533*t)
				point(c+d*r*(1.031+rib*t+.084*absf(u)),d,Vector2(u+.5,t))
		grid(start,5,5)
	# A few broken veins on the outer leaves.
	for k in 3:
		var verts:=PackedVector3Array()
		var a:=k*2.13+hue
		for j in 6:
			var t:=j*.369-.26
			verts.append(c+Vector3(cos(a)*cos(t),sin(t),sin(a)*cos(t))*r*1.06)
		skin(tone.lightened(.17),LEAF,hue)
		stem(verts,.0029,.0008,5)

func _cases()->void:
	# Lower crate, then a second low slatted case. It has its own bottom.
	for j in 2:
		var q:=Vector3(-.274,.648+.297*j,.679)
		var color:=TAN.darkened(.123) if j==0 else GREEN
		solid(q+U*.017,Vector3(.531,.034,.806),ASH,WOOD,.004)
		for side:float in [-1.,1.]:
			for end:float in [-1.,1.]:
				var post:=q+Vector3(.239*side,.156,.371*end)
				solid(post,Vector3(.038,.291,.043),color,WOOD,.003,V,rng.randf())
				solid(post+Z*.035*end,Vector3(.041,.278,.012),RAIL,METAL,.0)
				for k in 3:
					screw(post+Z*.043*end+U*(.099*k-.099),Z*end,.007)
			for k in 3:
				var base:=q+U*(.059+k*.097)
				solid(base+X*.258*side,Vector3(.019,.062,.803),color.lightened(.081*k),WOOD,.004,V,rng.randf())
				solid(base+Z*.394*side,Vector3(.502,.062,.021),color.darkened(.031*k),WOOD,.004,V,rng.randf())
			if j==1:
				var top:=q+Vector3(.0,.311,.397*side)
				solid(top,Vector3(.511,.028,.036),GREEN,CHIPPED,.006)
				for i in 5:
					solid(top+Vector3((i-2)*.11,-.124,.009*side),Vector3(.019,.21,.017),GREEN,CHIPPED,.003)
				tube(top-X*.12+U*.012,top+X*.042+U*.012,.0078,WHITEN,SNOW)
	solid(Vector3(-.268,1.102,.659),Vector3(.414,.121,.671),Color("485632"),LEAF,.046)
	for j in 4:
		for k in 3:
			var p:=Vector3(-.41+.138*k+rng.randf_range(-.013,.013),1.188+.025*rng.randf(),.406+.163*j+.033*(k%2))
			_cabbage(p,.91+.17*rng.randf(),rng.randf())
	# Low spares case in the protected end nearest the rider.
	solid(Vector3(-.275,.797,.04),Vector3(.495,.297,.364),TAN,WOOD,.007)
	solid(Vector3(-.275,.978,.04),Vector3(.522,.057,.394),GREASE,WOOD,.006)

func _bag_pt(i:int,t:float,a:float)->Vector3:
	var z:=t*.544
	var scale:=pow(maxf(.0001,1.-pow(absf(t),5.)),.36)
	var x:=cos(a)
	var y:=sin(a)
	var pressure:=.0
	for tie:float in [.341,.811]:pressure+=exp(-pow((z+.531-tie)/.048,2.))
	var lobe:=.009*cos(z*46.1+x*2.7)+.008*sin(z*17.67-a*3.47)+.009*cos(z*25.8+y*2.3)
	var u:=.267*signf(x)*pow(absf(x),.72)
	var v:=.115*signf(y)*pow(absf(y),.61)
	var q:=Vector3(.279+.014*sin(z*4.+i),.749+.202*i,.531)
	return q+Vector3((u+x*(lobe-.024*pressure))*scale,(v+y*(lobe-.024*pressure))*scale+.013*cos(z*6.41+i),z)

func _sacks()->void:
	for i in 3:
		var tint:Color=[Color("746040"),Color("938267"),Color("b29e79")][i]
		skin(tint,CLOTH,.26*i)
		var first:=points.size()
		for j in 41:
			var t:=j*.05-1.
			for k in 33:
				var a:=k*TAU/32.
				var u:=_bag_pt(i,t+.01,a)-_bag_pt(i,t-.01,a)
				var v:=_bag_pt(i,t,a+.02)-_bag_pt(i,t,a-.02)
				point(_bag_pt(i,t,a),v.cross(u).normalized(),Vector2(float(k)/32.,j/40.))
		grid(first,40,32,true)
		var seam:=PackedVector3Array()
		for k in 29:seam.append(_bag_pt(i,float(k)/14.-1.,.04))
		bend(seam,.0051,HAWSER,TWINE,6)
		var knot:=_bag_pt(i,1.,.0)
		bend(PackedVector3Array([knot,knot+Vector3(.009,.014,.028),knot+Vector3(.023,.011,.036)]),.024,TAN,CLOTH)
		loop(knot+Z*.018,Z,.023,.0052,HAWSER,TWINE,12)
	# Snow gathers along the exposed folds, away from the straps.
	for j in 43:
		var t:=rng.randf_range(-.86,.89)
		var a:=rng.randf_range(.814,2.33)
		var q:=_bag_pt(2,t,a)
		if minf(absf(q.z-.341),absf(q.z-.811))<.055:continue
		skin(WHITEN.lightened(rng.randf()*.18),SNOW)
		orb(q,Vector3(rng.randf_range(.017,.077),.014,rng.randf_range(.021,.071)),5,8,.112)

func _cord(z:float)->void:
	var path:=PackedVector3Array([Vector3(-.633,.737,z),Vector3(-.631,1.161,z),Vector3(-.534,1.256,z),
		Vector3(-.423,1.274,z),Vector3(-.309,1.286,z),Vector3(-.158,1.275,z),Vector3(-.03,1.249,z),
		Vector3(.143,1.244,z),Vector3(.283,1.256,z),Vector3(.432,1.242,z),Vector3(.543,1.205,z),
		Vector3(.619,1.152,z),Vector3(.626,.748,z)])
	for strand in 3:
		var thread:=PackedVector3Array()
		var phase:=TAU*strand/3.
		for k in path.size()-1:
			var axis:=(path[k+1]-path[k]).normalized()
			var n:=Z.cross(axis)
			var steps:=ceili(path[k].distance_to(path[k+1])/.009)
			for j in steps:
				thread.append(path[k].lerp(path[k+1],float(j)/steps)+.006*(Z*sin(phase)+n*cos(phase)))
				phase+=1.331
		bend(thread,.0064,HAWSER.darkened(.11*strand),TWINE,5)
	for dir:float in [-1.,1.]:
		var pin:=Vector3(.622*dir,.747,z)
		tube(pin-X*.019*dir,pin+X*.027*dir,.012,IRON)
		loop(pin+X*.007*dir,X,.026,.0087,HAWSER,TWINE,12)
		bend(PackedVector3Array([pin,pin+Vector3(.026*dir,.065,.014),pin+Vector3(.028*dir,-.031,.049),
			pin+Vector3(.023*dir,-.087,.038)]),.0085,TAN,TWINE)
