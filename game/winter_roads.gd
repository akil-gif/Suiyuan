extends RefCounted
## World-aligned winter paving. Collision stays on a stable grade while
## snow collects on the verge. The road itself has only millimetres of relief.
const Kit:=preload("res://kit.gd")
const Tracks:=preload("res://snow_tracks.gd")
const Surface:=preload("res://city_ground.gdshader")
const SCALE:=5.
const MAP_SIZE:=2240
var street:ShaderMaterial
var deck:ShaderMaterial
var terrace:ShaderMaterial
var tracks:=Tracks.new()
var blockers:=0
var inner_blockers:=0

func _tile(host:Node3D,a:Vector2,b:Vector2,spacing:float)->void:
	var plane:=PlaneMesh.new()
	plane.size=b-a
	plane.subdivide_width=clampi(ceili(plane.size.x/spacing)-1,0,511)
	plane.subdivide_depth=clampi(ceili(plane.size.y/spacing)-1,0,1023)
	var field:=MeshInstance3D.new()
	field.mesh=plane
	field.material_override=street
	var center:=(a+b)*.5
	field.position=Vector3(center.x,0,center.y)
	field.extra_cull_margin=.58
	field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(field)

func prepare(host:Node3D)->void:
	var noise:=FastNoiseLite.new()
	noise.seed=88421
	noise.frequency=.046
	noise.fractal_octaves=5
	var map:=noise.get_seamless_image(256,256)
	map.generate_mipmaps()
	street=ShaderMaterial.new()
	street.shader=Surface
	street.set_shader_parameter("gravel",ImageTexture.create_from_image(map))
	Kit.bind_maps(street,"slush","asphalt_snow")
	Kit.bind_maps(street,"snow","snow_03")
	Kit.bind_maps(street,"asphalt","road_damaged")
	Kit.bind_maps(street,"drift","snow_05")
	Kit.bind_maps(street,"pavers","concrete_pavement_03")
	for scan:String in ["road_damaged","snow_05"]:
		street.set_shader_parameter("pits" if scan=="road_damaged" else "pack_height",Kit.texture(scan,"Displacement"))
	terrace=street.duplicate() as ShaderMaterial
	terrace.set_shader_parameter("zone",1)
	deck=street.duplicate() as ShaderMaterial
	deck.set_shader_parameter("zone",2)
	# Disjoint patches replace the overlapping snow sheet. Edge vertices
	# lie on the same datum, including at the change in mesh density.
	var xs:=[-160.,-117.,-71.,-22.,-3.,16.,35.,71.,117.,160.]
	var zs:=[-160.,-80.,-21.,39.,73.,130.,160.]
	for i in xs.size()-1:
		for j in zs.size()-1:
			var step:=1.01
			if j==4 and i==4:step=.09375
			elif j==4 and i in [3,5]:step=.21875
			elif j==2 and i in [1,7]:step=.22
			elif j>=3:step=.538
			_tile(host,Vector2(xs[i],zs[j]),Vector2(xs[i+1],zs[j+1]),step)
	for s:float in [-1.,1.]:
		for ring in 2:
			var ri:=160. if not ring else 220.
			var ro:=220. if not ring else 380.
			var step:=.69 if not ring else 64.
			var n:=minf(ri*s,ro*s)
			var f:=maxf(ri*s,ro*s)
			for i in 4:
				_tile(host,Vector2((i-2)*ro*.5,n),Vector2((i-1)*ro*.5,f),step)
				_tile(host,Vector2(n,(i-2)*ri*.5),Vector2(f,(i-1)*ri*.5),step)

func deck_quad(host:Node3D,p:Vector3,rot:Vector3,size:Vector2)->void:
	var part:=MeshInstance3D.new()
	var road:=PlaneMesh.new()
	road.size=size
	part.mesh=road
	part.position=p
	part.rotation=rot
	part.material_override=deck
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(part)

func _plot(map:Image,center:Vector2,right:Vector2,forward:Vector2)->void:
	var extent:=right.abs()+forward.abs()
	var start_y:=maxi(0,ceili(center.y-extent.y))
	var end_y:=mini(MAP_SIZE-1,floori(center.y+extent.y))
	var u:=right/right.length_squared()
	var v:=forward/forward.length_squared()
	for row in range(start_y,end_y+1):
		var local:=float(row)-center.y
		var lo:=-extent.x
		var hi:=extent.x
		if absf(u.x)>.00001:
			lo=maxf(lo,-local*u.y/u.x-1./absf(u.x))
			hi=minf(hi,-local*u.y/u.x+1./absf(u.x))
		if absf(v.x)>.00001:
			lo=maxf(lo,-local*v.y/v.x-1./absf(v.x))
			hi=minf(hi,-local*v.y/v.x+1./absf(v.x))
		var left:=maxi(0,ceili(center.x+lo))
		var count:=mini(MAP_SIZE-1,floori(center.x+hi))-left+1
		if count>0:map.fill_rect(Rect2i(left,row,count,1),Color.WHITE)

func _survey(host:Node3D,lower:Image,upper:Image)->void:
	for n:Node in host.find_children("*","CollisionShape3D",true,false):
		var collider:=n as CollisionShape3D
		if not collider.get_parent() is StaticBody3D or collider.get_parent() is AnimatableBody3D:continue
		var vol:=collider.shape as BoxShape3D
		if not vol or vol.size.y<.69 or minf(vol.size.x,vol.size.z)<.33:continue
		var tr:=collider.global_transform
		if tr.basis.y.y<.98:continue
		var base:=tr.origin.y-vol.size.y*.5
		if absf(base)>.32 and absf(base-30.)>.32:continue
		var pos:=Vector2(tr.origin.x,tr.origin.z)*SCALE+Vector2.ONE*(MAP_SIZE*.5-.5)
		var x:=Vector2(tr.basis.x.x,tr.basis.x.z)*vol.size.x*SCALE*.5
		var z:=Vector2(tr.basis.z.x,tr.basis.z.z)*vol.size.z*SCALE*.5
		_plot(upper if base>20. else lower,pos,x,z)
		if base>20.:inner_blockers+=1
		else:blockers+=1

func bind(city:Node3D,market:Node3D,player:CharacterBody3D)->void:
	var lower:=Image.create(MAP_SIZE,MAP_SIZE,false,Image.FORMAT_L8)
	var upper:=Image.create(MAP_SIZE,MAP_SIZE,false,Image.FORMAT_L8)
	_survey(city,lower,upper)
	_survey(market,lower,upper)
	lower.generate_mipmaps()
	upper.generate_mipmaps()
	street.set_shader_parameter("foundation",ImageTexture.create_from_image(lower))
	terrace.set_shader_parameter("foundation",ImageTexture.create_from_image(upper))
	tracks.bind(street,market.vehicles,market.paths.walkers)
	player.footstep.connect(func(_running:bool)->void:tracks.walk(player))

func update(market:Node3D,dt:float,cold:float)->void:
	street.set_shader_parameter("frost",cold)
	terrace.set_shader_parameter("frost",cold)
	deck.set_shader_parameter("frost",cold)
	tracks.update(dt,market)
