extends RefCounted
# Carpentry, sheet repairs, lamp guards and fittings of the occupied street.
const Workshop=preload("res://workshop.gd")
const Kit = preload("res://kit.gd")
const RUST := Color("834932")
const SOOT := Color("382e27")
const COPPER := Color("aa6e3a")
const SNOW := Color("bccdd7")
const TIMBER := Color("ad754c")
const STEEL := Color("737372")
const PIPE := Color("595750")
const CABLE := Color("242020")
const X := Vector3(0,0,PI/2)
const Z := Vector3(PI/2,0,0)

static func rod(kit: Kit,a:Vector3,b:Vector3,r:float,c:Color,sides:int=7) -> void:
	var line:=b-a
	if line.length_squared()<.000001: return
	kit.cyl((a+b)*.5,r,line.length()+r*.37,c,Quaternion(Vector3.UP,line.normalized()).get_euler(),false,0.,sides)

static func lantern(kit: Kit,p: Vector3) -> void:
	rod(kit,Vector3(p.x,2.505,p.z),p+Vector3.UP*.098,.009,CABLE)
	kit.cyl(p+Vector3.UP*.116,.034,.106,SOOT,Vector3.ZERO,false,0.,16)
	for j in 4: kit.cyl(p+Vector3.UP*(.082+j*.013),.039,.004,COPPER)
	kit.cyl(p+Vector3.UP*.045,.139,.076,Color("685141"),Vector3.ZERO,false,.0,28,.044)
	kit.cyl(p+Vector3.UP*.001,.142,.01,SOOT,Vector3.ZERO,false,.0,28)
	kit.cyl(p+Vector3.UP*-.006,.127,.005,Color("bf8e54"),Vector3.ZERO,false,.29,24)
	kit.cyl(p-Vector3.UP*.076,.052,.126,Color("ffd695"),Vector3.ZERO,false,1.519,28,.04)
	kit.cyl(p-Vector3.UP*.148,.042,.021,Color("ffc478"),Vector3.ZERO,false,1.282,22,.051)
	for j in 5:
		var a:=TAU*j/5.
		var v:=Vector3(sin(a),0,cos(a))
		var end:=p+v*.077-Vector3.UP*.161
		rod(kit,p+.063*v-Vector3.UP*.008,end,.0033,COPPER,6)
		rod(kit,end,p+.043*v-Vector3.UP*.187,.0035,SOOT,6)
	for y:float in [.058,.148,.185]:
		var r:=.048 if y>.168 else .077
		for i in 14:
			var t:=TAU*i/14.
			var q:=TAU*(i+1)/14.
			rod(kit,p+Vector3(cos(t)*r,-y,sin(t)*r),p+Vector3(cos(q)*r,-y,sin(q)*r),.0036,COPPER,5)

static func bench(kit: Kit,side:int,z:float,kind:int) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=18437+kind*1549
	var x:=11.16*side
	# A recessed dark carcass supports four individual, swollen counter boards.
	if kind==3 and Workshop.has("HotSoup"):
		Workshop.place(kit.host,"HotSoup",Vector3.ZERO,52.)
		var collider:=BoxShape3D.new()
		collider.size=Vector3(.796,.997,4.677)
		kit._collide(Vector3(x,.4985,z),Vector3.ZERO,collider)
	else:
		kit.box(Vector3(x,.456,z),Vector3(.556,.912,4.51),SOOT,Vector3.ZERO,true)
		for j in 4:
			var length:=rng.randf_range(4.68,4.76)
			var y:=.952+rng.randf_range(-.0011,.0009)
			var xp:=x+side*(j-1.5)*.20
			kit.clad(Vector3(xp,y,z),Vector3(.197,.087,length),TIMBER.lightened(rng.randf()*.083),Kit.Finish.OAK)
			for edge: int in [-1,1]:
				for k in 2:
					kit.cyl(Vector3(xp+.054*(k*2-1),y+.044,z+edge*(length*.5-.058)),.007,.0028,STEEL)
		kit.clad(Vector3(10.761*side,.945,z),Vector3(.021,.077,4.677),TIMBER.darkened(.12),Kit.Finish.OAK)
		for j in 15:
			var front:=Vector3(side*rng.randf_range(10.848,10.863),.464,z+(j-7)*.298)
			kit.clad(front,Vector3(.044,.914,.294),TIMBER.darkened(rng.randf_range(.05,.37)),Kit.Finish.OAK,Vector3(0.,0.,rng.randf_range(-.014,.014)))
			for h in [.116,.823]:
				kit.cyl(Vector3(10.782*side,h,front.z+.039),.014,.011,STEEL,X,false,0.,7)
		for i in 2:
			kit.clad(Vector3(10.808*side,.116+i*.707,z),Vector3(.047,.081,4.53),PIPE,Kit.Finish.TIN)
		for edge: float in [-1.,1.]:
			kit.box(Vector3(10.776*side,.472,z+edge*2.204),Vector3(.02,.796,.056),RUST)
		var top:=BoxShape3D.new()
		top.size=Vector3(.798,.084,4.674)
		kit._collide(Vector3(x,.954,z),Vector3.ZERO,top)
	kit.part={}
	# Front and rear uprights carry the shelves and the angle brackets.
	for j in 3:
		var y:=.482+.572*j
		kit.clad(Vector3(side*13.32,y,z),Vector3(.94,.083,4.52),TIMBER.darkened(.08),Kit.Finish.OAK)
		for end:float in [-1.,1.]:
			rod(kit,Vector3(side*13.06,y-.036,z+end*2.14),Vector3(side*13.661,y-.337,z+end*2.14),.022,SOOT)
	for end:float in [-1.,1.]:
		kit.clad(Vector3(side*13.654,1.325,z+end*2.14),Vector3(.093,2.65,.097),TIMBER,Kit.Finish.OAK)
	if kind==3:
		kit.clad(Vector3(13.686,.773,z),Vector3(.046,1.52,4.54),Color("5f5550"),Kit.Finish.TIN)
		for k in 8:
			var h:=rng.randf_range(1.65,2.42)
			kit.clad(Vector3(13.702,h*.5,z+2.25-k*.241),Vector3(.063,h,.238),Color("7f5940"),Kit.Finish.OAK)
		for x1 in [12.54,13.01,13.49]:
			kit.clad(Vector3(x1,1.213,z+2.276),Vector3(.466,2.4,.045),Color("6d5140"),Kit.Finish.OAK)
		for end in [-1.,1.]:
			rod(kit,Vector3(12.514,2.195,112.+1.926*end),Vector3(12.514,3.092,112.+1.926*end),.016,SOOT)
		kit.clad(Vector3(11.153,1.009,111.521),Vector3(.51,.027,.267),Color("bd925e"),Kit.Finish.OAK,Vector3(0,.097,0))
		for j in 4:
			var a:=rng.randf_range(-.16,.18)
			if j<2:continue
			kit.cyl(Vector3(11.296,1.031,111.43+.032*j),.007,.197,Color("bba378"),Vector3(0,a,PI/2))
		# Horizontal rail with ticket clips and strips of paper.
		rod(kit,Vector3(12.74,2.512,110.23),Vector3(12.74,2.512,113.91),.012,RUST)
		for i in 8:
			var j:=110.32+i*.146
			var l:=rng.randf_range(.161,.285)
			kit.box(Vector3(12.727,2.501-l*.5,j),Vector3(.006,l,.109),Color("baaa8e"),Vector3(rng.randf_range(-.147,.07),.04,.13))
			kit.box(Vector3(12.698,2.513,j),Vector3(.027,.054,.027),PIPE)

static func repair(kit:Kit,side:int,x:float,z:float,h:float,width:float,kind:int) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=int(z*215.)+side*271
	var face:=x-side*.027
	# Asymmetrical spandrels, ventilators, cold pipes and service ladders.
	var run:float=z+width*(.377 if kind%2 else -.37)
	kit.clad(Vector3(face,1.91,run),Vector3(.042,3.74,.62),Color("675d58"),Kit.Finish.TIN)
	for j in 3:
		var a:=Vector3(x-side*(.144+.043*j),.0,z-width*.433+j*.087)
		rod(kit,a,a+Vector3.UP*(h+.33),.012+.006*j,STEEL if j==1 else CABLE)
		for k in floori(h/1.7):
			kit.cyl(a+Vector3.UP*(.35+k*1.7),.036,.048,SOOT)
	if h>5.4:
		var p:=Vector3(x-side*.289,3.916,z+.46*width)
		kit.clad(p,Vector3(.49,.65,.794),Color("847d70"),Kit.Finish.TIN)
		kit.cyl(p-Vector3.RIGHT*.263*side,.243,.06,CABLE,X,false,.0,24)
		kit.cyl(p-Vector3.RIGHT*.298*side,.061,.054,STEEL,X)
		for j in 12:
			var a:=j*PI/6.
			rod(kit,p+Vector3(-.302*side,.23*cos(a),.23*sin(a)),p-Vector3.RIGHT*.302*side,.006,PIPE)
		kit.box(p+Vector3.UP*.348,Vector3(.566,.073,.837),SNOW)
		rod(kit,p+Vector3(0,-.154,-.271),p+Vector3(.18*side,-.471,-.77),.032,RUST)
		kit.clad(Vector3(face-side*.073,3.239,z),Vector3(.129,.316,width*.97),Color("7c776b"),Kit.Finish.TIN)
		# Weather covers over individual upper windows.
		for k: int in [-1,0,1]:
			if rng.randf()<.29: continue
			var q:=Vector3(x-side*.268,5.575,z+k*width*.305)
			kit.clad(q,Vector3(.644,.064,1.56),Color("554840"),Kit.Finish.TIN,Vector3(0,0,side*.19))
			kit.box(q+Vector3.UP*.051,Vector3(.62,.044,1.55),SNOW,Vector3(0,0,side*.19))
			for s in [-1,1]:
				rod(kit,q+Vector3(-side*.28,-.06,s*.694),q+Vector3(side*.173,-.39,s*.694),.016,RUST)
	if kind%3!=0:
		var height:=h+.46
		var base:=Vector3(x+.616*side,height,z-.82)
		kit.cyl(base,.316,1.314,PIPE)
		kit.cyl(base+Vector3.UP*.654,.339,.074,RUST)
		kit.cyl(base+Vector3.UP*.727,.36,.101,SNOW)
		for t in [-.27,.32]:
			kit.cyl(base+Vector3.UP*t,.338,.075,STEEL)
		rod(kit,base+Vector3.UP*.21,base+Vector3(-1.03*side,.21,0),.076,PIPE)
		rod(kit,base+Vector3(-1.03*side,.21,0),base+Vector3(-1.03*side,-1.252,0),.073,RUST)
		kit.cyl(base+Vector3(-1.03*side,.199,0),.102,.17,PIPE)
	var mast:=Vector3(x+.23*side,h,z+.618)
	kit.cyl(mast+Vector3.UP*.911,.024,2.18,STEEL)
	for i in 5:
		var a:=Vector3(.074*side,0.,1.)*(.48-.05*i)
		rod(kit,mast+Vector3.UP*(2.004-i*.173)-a,mast+Vector3.UP*(2.004-i*.173)+a,.012,STEEL,6)
