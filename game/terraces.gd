extends RefCounted
## The south row is registered in world space, including the western shops.
## Every shop uses the same metres and origin as its Blender superstructure.
const Kit=preload("res://kit.gd")
const Fabric=preload("res://structures.gd")
const Heritage=preload("res://heritage.gd")
const UP:=Vector3.UP
const COATS:=[Color("75544b"),Color("867c69"),Color("5b6061"),Color("705150"),Color("595b54"),Color("837264")]
const FRONT:=[Kit.Finish.BRICK,Kit.Finish.PLASTER,Kit.Finish.SLAB,Kit.Finish.BRICK,Kit.Finish.TIN,Kit.Finish.PLASTER]

static func build(k:Kit,f:Fabric)->void:
	var rows:Array=JSON.parse_string(FileAccess.get_file_as_string("res://terraces.json"))
	for i in rows.size():
		var data:Array=rows[i]
		var w:=float(data[3])
		var d:=float(data[4])
		var h:=float(data[5])*3.12+.55
		var yaw:=-float(data[0])*PI*.5
		var axis:=Basis(UP,yaw)
		var p:=Vector3(data[1],0.,data[2])-axis.z*(d*.5)
		var site:=f.begin(k,p,yaw,w,d,h)
		site.lot=i
		Heritage.mount(k,site.cap,"Terrace%02d"%i,Vector3.ZERO,0.,172.)
		Heritage.mount(k,site.cap,"Trim%02d"%i,Vector3.ZERO,0.,69.)
		Fabric.box_shape(k,p+UP*(h+2.99)*.5,UP*yaw,Vector3(w,h-2.99,d))
		for side in [0,2]:
			var angle:float=yaw+side*PI*.5
			var face:=Basis(UP,angle)
			var center:=p+face.z*(d*.5+.016)
			var n:=3 if w>5. else 2
			var step:=(w-.82)/n
			for j in n:
				var pos:=center+face.x*(j-(n-1)*.5)*step
				f.bay(k,site,side,j,n,step,pos,angle,FRONT[i%6],COATS[i%6])
			if side==0:
				f.cover(k,site)
				var door:Vector3=f.sections[site.door].p
				var sign_at:=door+face.x*.931+UP*1.669+face.z*.031
				k.box(sign_at,Vector3(.229,.184,.033),Color("18384a"),UP*yaw)
				Heritage.print_sign(k,"%02d"%(i+1),sign_at+face.z*.018,angle,.119,Color("dfdac9"))
				k.box(door+UP*.033+face.z*.145,Vector3(1.721,.066,.404),Color("72695c"),UP*yaw)
		for edge:float in [-1.,1.]:
			var at:=p+axis.x*edge*(w*.5-.165)
			var key:String=site.id+("/1/0" if edge>0 else "/3/0")
			var panel:=f._new(key,site.id,"wall",at,yaw+PI*.5*edge,d-.66,4)
			site.walls.append(key)
			k.part=panel
			k.clad(at+UP*1.493,Vector3(.33,2.986,d-.654),COATS[i%6].darkened(.123),FRONT[i%6],UP*yaw,true)
		f.room(k,site,i%4)
		k.part={}
