extends RefCounted
const Kit=preload("res://kit.gd")
const Steel=Color("495461")
const Gray=Color("7b7f81")
const Shade=Color("283238")
const Plum=Color("703c31")
const Ice=Color("a4b3b8")
const Lamp=Color("ffac54")
const U=Vector3.UP
const Y=Vector3(0,0,PI/2.)
const Z=Vector3(PI/2.,0,0)
const T=preload("res://market_detail.gd")

var kit:Kit
var host:Node3D
var rng:=RandomNumberGenerator.new()
var vapor:=ShaderMaterial.new()

func build(node:Node3D,k:Kit)->void:
	host=node
	kit=k
	rng.seed=1538902
	# The steam rises into the sky rather than sitting on a painted backdrop.
	var cloud:=FastNoiseLite.new()
	cloud.seed=7229
	cloud.frequency=.025
	cloud.fractal_octaves=6
	cloud.domain_warp_enabled=true
	var image:=cloud.get_seamless_image(256,256)
	image.generate_mipmaps()
	vapor.shader=preload("res://wisps.gdshader")
	vapor.set_shader_parameter("turbulence",ImageTexture.create_from_image(image))
	_stack()
	_gate()
	for signx:float in [-1,1]:
		for j in 2:
			var step:=10 if (j==1)==(signx==1) else 8
			var q:=Vector3((15.7+j*10.15)*signx,30.,18.8-j*4.9)
			_claim(q)
			_windows(q,.12*signx,8.2,7.3,step)
			_roof(q+U*step*3.,signx)
	# Infilled, narrower elevator wings are staggered along the back ring.
	for j in 17:
		var theta:float=(j+.5)*TAU/17.
		var foot:=Vector3(39.6*sin(theta),30.,39.6*cos(theta))
		if foot.z>-10.5: continue
		var b:=Basis(U,theta)
		var floors:=rng.randi_range(12,19)
		var side:=1. if j%2==0 else -1.
		var row:=foot+b.x*side*1.24
		_claim(foot)
		# The stepped-back block used to start on the first floor inside the
		# lower building. Its hidden end wall cut through the new apartments.
		var sites:Dictionary=host.get("structures").sites
		var base:float=sites[kit.part.address].height+.26 if not kit.part.is_empty() else 3.11
		var high:=3.*floors+.11
		var center:=row+U*((high+base)*.5)
		var yaw:=U*theta
		kit.box(center,Vector3(7.24,high-base,6.84),Gray.lerp(Shade,rng.randf_range(.0,.37)),yaw)
		kit.box(row+U*(base+.087),Vector3(7.69,.174,7.428),Shade,yaw)
		for i in range(6,floors):
			var h:=row+U*(1.57+i*3.)
			for face: int in [0,1,2,3]:
				var rot:=theta+face*PI*.5
				var basis:=Basis(U,rot)
				var z:=3.42 if face%2==0 else 3.62
				var mid:=h+basis.z*z
				if i*3.+.39>=base:kit.box(mid-U*1.082,Vector3(7.19,.182,.21),Shade,U*rot)
				for m in 3:
					var lit:=rng.randf()>.37
					var color:=Color("d89859").lerp(Color("ffdeaf"),rng.randf()) if lit else Shade
					var energy:=rng.randf_range(.63,1.97) if lit else .045
					if i*3.+.845<base:continue
					var pane:=mid+basis.x*(m-1)*2.11
					kit.box(pane,Vector3(1.12,1.45,.124),color,U*rot,false,energy)
					if m==1:
						kit.box(pane+basis.z*.194,Vector3(.074,1.54,.181),Shade,U*rot)
		for s:float in [-1,1]:
			kit.box(center+b.x*s*3.42,Vector3(.687,high-base,7.31),Steel,yaw)
			kit.box(center+b.z*s*3.32+b.x*1.03,Vector3(.289,high-base,.58),Steel,yaw)
		var roof:=row+U*(high+.125)
		kit.box(roof,Vector3(7.83,.25,7.96),Ice,yaw)
		kit.box(roof+Vector3(-.977,.911,0.),Vector3(4.3,1.91,4.16),Shade,yaw)
		_roof(roof,side)
	_upper_housing()
	kit.part={}
	# Chimneys on the occupied service street.
	for p in [Vector3(13.85,11.7,96.31),Vector3(-1.9,5.82,103.7),Vector3(-19.,14.55,73.),Vector3(19.52,12.43,67.26)]:
		_vent(p,1.1,1.96,32)

func _claim(foot:Vector3)->void:
	var key:="H%d_%d_%d"%[roundi(foot.x*100),roundi(foot.y*10),roundi(foot.z*100)]
	var sites:Dictionary=host.get("structures").sites
	kit.part=sites[key].cap if sites.has(key) else {}

func _windows(foot:Vector3,yaw:float,width:float,depth:float,floors:int)->void:
	var b:=Basis(U,yaw)
	for s:float in [-1.,1.]:
		var corner:=foot+b*Vector3(s*(width*.5-.46),0.,depth*.5+.223)
		kit.cyl(corner+U*1.5*floors,.086,3.*floors+.33,Shade)
		var lift:=foot+b.x*s*(width*.5+.28)+b.z*(.95*s)+U*floors*1.5
		kit.clad(lift,Vector3(.719,3.*floors+.43,2.29),Color("68605b"),Kit.Finish.TIN,U*yaw)
		for i in floors:
			var step:=corner+U*(i*3.+.42)
			kit.cyl(step,.153,.158,Plum)
			kit.box(step+b.x*(-.712*s),Vector3(2.05,.192,.496),Steel,U*yaw)
			if i%2==0:
				kit.box(step+U*1.35,Vector3(.311,.241,.264),Lamp,U*yaw,false,1.89)
			var sill:=foot+b*Vector3(2.48*s,i*3.+.86,depth*.5+.26)
			if rng.randf()>.5:
				kit.clad(sill,Vector3(.79,.48,.43),Color("908579"),Kit.Finish.TIN,U*yaw)
				kit.box(sill+U*.265,Vector3(.82,.062,.476),Ice,U*yaw)
	for j in floors:
		var off:=foot+b.z*(depth*.5+.13)+U*(j*3.+2.224)
		kit.box(off,Vector3(width-.39,.068,.113),Steel,U*yaw)
		for i in 3:
			var q:=off+b.x*(i-1)*(width-.82)/3.
			kit.box(q+b.x*.37-U*.46,Vector3(.054,1.35,.101),Shade,U*yaw)

func _roof(roof:Vector3,signx:float)->void:
	var h:=rng.randf_range(2.,5.3)
	var p:=roof+Vector3(signx*2.46,h*.5,-1.19)
	kit.cyl(p,.562,h,Gray,Vector3.ZERO,false,0.,16)
	for j in 4: kit.cyl(p+U*(h*(j/3.-.5)),.621,.117,Shade)
	kit.cyl(p+U*h*.5,.49,.237,Plum)
	if rng.randf()<.54:_vent(p+U*(h*.5+.1),1.91,4.76,43)
	for j in 2:
		var mast:=roof+Vector3(signx*(.64+j*1.12),0.,2.33)
		var length:=rng.randf_range(1.8,4.77)
		kit.cyl(mast+U*length*.5,.066,length,Shade)
		kit.cyl(mast+U*length,.145,.201,Color("cf532d"),Vector3.ZERO,false,2.46)
		for arm in 4:
			kit.box(mast+U*(length-.36-arm*.28),Vector3(.775+arm*.168,.052,.053),Gray)

func _stack()->void:
	_vent(Vector3(.0,77.3,.0),3.7,10.9,83)
	for s:float in [-1,1]:
		for i in 3:
			var p:=Vector3(s*(7.21-i*.57),48.+i*8.65,4.23-i*.724)
			kit.cyl(p+U*3.2,.249,7.67,Steel)
			kit.cyl(p+U*6.984,.359,.16,Ice)
			for j in 5:
				kit.cyl(p+U*(.33+j*1.393),.326,.153,Shade)
			if i==1:_vent(p+U*7.25,1.86,3.17,31)
		# Service ribs projecting from the two front buttresses.
		for i in 9:
			var z:=6.64-i*.204
			var p:=Vector3(s*(8.39-i*.46),40.47+i*4.387,z)
			kit.box(p,Vector3(2.073,.416,1.52),Steel,Vector3(0.,s*.41,0))
			kit.box(p+U*.26,Vector3(2.161,.122,1.563),Ice,Vector3(0.,s*.41,0))
			for j in 3:
				kit.box(p+Vector3(s*(j-1)*.512,.746,.53),Vector3(.084,.92,.081),Shade)
			kit.box(p+Vector3(.0,1.231,.537),Vector3(1.77,.068,.095),Gray)
			kit.box(p+Vector3(-s*.613,.105,.857),Vector3(.211,.171,.136),Lamp,Vector3.ZERO,false,2.71)
		# Welded insulated mains under the glazed roofs.
		for q in [Vector3(s*10.1,33.6,28.4),Vector3(s*20.,34.9,27.75)]:
			kit.cyl(q,.92,9.87,Gray,Y,false,.0,24)
			for j in 7: kit.cyl(q+Vector3((j-3)*1.577,0.,0.),1.01,.13,Steel,Y)
			kit.cyl(q+Vector3(s*4.5,-1.91,0.),.986,3.79,Steel)

func _gate()->void:
	for s:float in [-1.,1.]:
		for y:float in [3.48,8.71,14.14,25.23]:
			var q:=Vector3(7.141*s,y,56.92)
			kit.box(q,Vector3(4.12,.168,1.641),Shade)
			kit.box(q+Vector3(0,.11,.33),Vector3(4.172,.095,1.09),Ice)
			for rail in [.512,.956]:
				kit.box(q+Vector3(0,rail,.84),Vector3(4.131,.056,.056),Gray)
			for n in 6:kit.box(q+Vector3((n-2.5)*.807,.484,.833),Vector3(.072,.954,.06),Gray)
			for k:float in [-1.,1.]:
				T.rod(kit,q+Vector3(k*1.437,-.08,.629),q+Vector3(k*1.437,-1.19,-.86),.078,Steel)
			kit.box(q+Vector3(-s*1.27,-.211,.67),Vector3(.667,.198,.12),Lamp,Vector3.ZERO,false,1.99)
		for j in 5:
			var x:=s*(5.417+j*.497)
			var prev:=Vector3(x,25.89,57.64)
			for k in 10:
				var t:float=(k+1)*.1
				var target:=Vector3(lerpf(x,16.7*s,t),lerpf(25.89,28.1,t)-sin(PI*t)*(2.7+j*.641),lerpf(57.64,53.26,t))
				T.rod(kit,prev,target,.028,Shade)
				prev=target
		for n in 5:
			var p:=Vector3(s*(10.65+1.68*n),29.21,52.7-n*.554)
			kit.box(p,Vector3(1.731,1.35,.59),Steel,Vector3(0,s*.31,0))
			kit.box(p+Vector3(0,.137,.344),Vector3(1.431,.46,.08),Lamp,Vector3(0,s*.31,0),false,1.53)
	for y:float in [1.21,4.48,7.75,11.02,14.29]:
		kit.clad(Vector3(0.,y,55.939),Vector3(8.12,2.81,.21),Color("464945"),Kit.Finish.TIN)
		kit.box(Vector3(0.,y-1.494,56.061),Vector3(8.22,.178,.38),Shade)
		for s:float in [-1,1]:
			for j in 6:
				kit.box(Vector3(s*2.11,y-.711+j*.254,56.151),Vector3(2.431,.137,.204),Shade)
			kit.box(Vector3(s*3.8,y+.712,56.087),Vector3(.184,.378,.28),Lamp,Vector3.ZERO,false,2.)
	for h in [17.352,29.756]:
		kit.box(Vector3(0,h,56.904),Vector3(10.42,.234,.821),Steel)
		kit.box(Vector3(0,h+.157,56.904),Vector3(10.48,.121,.83),Ice)
		if h<20.:continue # The lower landing feeds the elevated street.
		for i in 15:
			kit.box(Vector3((i-7)*.707,h+.62,57.27),Vector3(.057,1.02,.07),Gray)
		kit.box(Vector3(0,h+1.14,57.27),Vector3(10.13,.091,.052),Gray)
	_vent(Vector3(11.,16.1,54.7),1.11,3.91,42)
	_vent(Vector3(-12.8,31.45,49.22),1.34,3.84,52)

func _vent(p:Vector3,lo:float,hi:float,count:int)->void:
	var cloud:=CPUParticles3D.new()
	cloud.amount=count
	cloud.lifetime=6.84
	cloud.initial_velocity_min=.69*sqrt(lo)
	cloud.initial_velocity_max=1.31*sqrt(lo)
	cloud.direction=Vector3(-.19,1.,.1)
	cloud.spread=17.
	cloud.gravity=Vector3(-.366,.031,-.05)
	cloud.scale_amount_min=lo
	cloud.scale_amount_max=hi
	cloud.preprocess=5.8
	var g:=Gradient.new()
	g.colors=PackedColorArray([Color(1.,1.,1.,.71),Color.WHITE,Color(1.,1.,1.,.0)])
	g.offsets=PackedFloat32Array([.0,.29,1.])
	cloud.color_ramp=g
	var scale_curve:=Curve.new()
	scale_curve.add_point(Vector2(.0,.36))
	scale_curve.add_point(Vector2(.84,1.))
	cloud.scale_amount_curve=scale_curve
	var mesh:=QuadMesh.new()
	mesh.material=vapor
	mesh.size=Vector2.ONE
	cloud.mesh=mesh
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.position=p
	cloud.visibility_range_end=194.
	host.add_child(cloud)

func _upper_housing()->void:
	# The extra floors stand on the four occupied corner blocks. They share
	# each block's destruction state. Their footprints stay inside the parapets.
	var weather:=RandomNumberGenerator.new()
	weather.seed=52919
	var lots:Dictionary=host.get("structures").sites
	for key:String in ["H3160_300_2386","H3809_300_1084","H-3809_300_1084","H-3160_300_2386"]:
		if not lots.has(key):continue
		var site:Dictionary=lots[key]
		kit.part=site.cap
		var east:bool=site.floor.x>0.
		var far:bool=absf(site.floor.x)>36.
		var side:=1. if east else -1.
		var yaw:float=site.yaw+PI
		var frame:=Basis(U,yaw)
		var foot:Vector3=site.floor+U*(site.height-.052)
		var floors:=(8 if east else 6) if far else (4 if east else 3)
		var core:Color=[Color("625953"),Color("6b6962"),Color("555b5f"),Color("675952")][int(east)+2*int(far)]
		kit.clad(foot+U*.371,Vector3(9.596,.883,7.714),Steel,Kit.Finish.TIN,U*yaw)
		for tier in 2:
			var first:=0 if tier==0 else floors-2
			var rows:=floors-2 if tier==0 else 2
			var width:=7.694 if tier==0 else (5.347 if far else 6.511)
			var depth:=5.94 if tier==0 else 5.387
			var at:=foot+U*(.73+first*2.91)+frame.x*(.641*side if tier else 0.)
			var roof:=at+U*(rows*2.91)
			kit.clad(at+U*(rows*1.455),Vector3(width,rows*2.91,depth),core,Kit.Finish.BRICK,U*yaw)
			kit.box(roof,Vector3(width+.441,.24,depth+.441),Shade,U*yaw)
			kit.box(roof+U*.162,Vector3(width+.395,.103,depth+.455),Ice,U*yaw)
			for face in 4:
				var tilt:=yaw+face*PI*.5
				var b:=Basis(U,tilt)
				var radius:=(depth if face%2==0 else width)*.5
				var w:=width if face%2==0 else depth
				var cols:=4 if w>7.1 else 3
				for i in rows:
					var mid:=at+U*(i*2.91+1.664)+b.z*(radius+.02)
					for j in cols:
						var pt:=mid+b.x*((j-(cols-1)*.5)*(w-.869)/cols)
						var active:=weather.randf()>.422
						var tone:=Color("eeab68").lerp(Color("ffdfb3"),weather.randf())
						if weather.randf()<.145:tone=Color("b7d5e6")
						kit.box(pt,Vector3(1.19,1.652,.129),Shade,U*tilt)
						kit.box(pt+b.z*.075,Vector3(.884,1.229,.044),tone if active else Color("34414a"),U*tilt,false,weather.randf_range(.472,2.468) if active else .034)
						kit.box(pt+b.z*.124,Vector3(.065,1.24,.063),Steel,U*tilt)
						kit.box(pt+b.z*.121-U*.774,Vector3(1.148,.099,.32),Gray,U*tilt)
					if (i+face)%3==0 and w>6.:
						var ledge:=mid-U*.994+b.z*.406+b.x*side*1.713
						kit.box(ledge,Vector3(3.166,.163,.891),Steel,U*tilt)
						kit.box(ledge+b.z*.372+U*.458,Vector3(3.009,.81,.109),Shade,U*tilt)
						kit.box(ledge+b.z*.372+U*.902,Vector3(3.19,.076,.179),Ice,U*tilt)
				kit.cyl(at+b.z*(radius+.12)+b.x*(w*.5-.127)+U*(rows*1.455),.093,rows*2.91,Plum)
			if tier:
				kit.clad(roof+U*.773,Vector3(3.23,1.419,2.39),Shade,Kit.Finish.TIN,U*yaw)
				kit.box(roof+U*1.576,Vector3(3.377,.142,2.577),Ice,U*yaw)
				for i in (3 if far else 1):
					var vent:=roof+frame.x*side*2.16+frame.z*(i-1)*.774
					var height:=weather.randf_range(1.34,3.71)
					kit.cyl(vent+U*height*.5,.149,height,Steel)
					kit.cyl(vent+U*height,.239,.182,Shade)
					if i==1 and far:_vent(vent+U*(height+.089),1.061,2.182,38)
	kit.part={}
