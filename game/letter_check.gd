extends SceneTree
## Check real alpha from the GPU, not only that a font file exists.
const Game=preload("res://main.gd")
const Board=preload("res://signboard.gd")
var failures:=0
var unique:Dictionary={}
func _initialize()->void:
	root.visible=false
	call_deferred("_audit")
func check(ok:bool,label:String)->void:
	if not ok:
		push_error(label)
		failures+=1
func alpha(im:Image,rect:Rect2i)->int:
	var count:=0
	for y in range(maxi(0,rect.position.y),mini(im.get_height(),rect.end.y),4):
		for x in range(maxi(0,rect.position.x),mini(im.get_width(),rect.end.x),4):
			if im.get_pixel(x,y).a>.42:count+=1
	return count
func glyphs(t:String,f:Font)->void:
	for c:String in t:
		if c.strip_edges().is_empty():continue
		unique[c]=true
		var found:=f.has_char(c.unicode_at(0))
		for extra in f.fallbacks:
			if extra.has_char(c.unicode_at(0)):found=true
		check(found,"Missing glyph "+c+" in "+t)
func _audit()->void:
	var v:=SubViewport.new()
	v.size=Vector2i(960,540)
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	v.own_world_3d=true
	root.add_child(v)
	var game:=Game.new()
	game.lab=true
	v.add_child(game)
	game._resume({})
	game.market.driving=false
	for i in 8:await process_frame
	await RenderingServer.frame_post_draw
	var total:=0
	var signs:=0
	var seals:=0
	for title:Label3D in game.find_children("*","Label3D",true,false):
		glyphs(title.text,title.font)
		if not title.text.strip_edges().is_empty():total+=1
	for target:SubViewport in game.find_children("*","SubViewport",true,false):
		var owner:=target.get_parent()
		if not owner is Board and target.name!="JarInk":continue
		var im:=target.get_texture().get_image()
		check(im!=null and not im.is_empty(),"No atlas "+str(target.get_path()))
		if not im or im.is_empty():continue
		var after:=0
		for child:Label in target.find_children("*","Label",true,false):
			glyphs(child.text,child.get_theme_font("font"))
			var rect:=Rect2i(child.position,child.size)
			if owner is Board:
				var side:=roundi(minf(target.size.x,target.size.y)*.68)
				rect=Rect2i(Vector2i(child.position+child.pivot_offset)-Vector2i(side,side)/2,Vector2i(side,side))
			var amount:=alpha(im,rect)
			check(amount>32,"Empty printed area "+child.text)
			after+=amount
			if target.name=="JarInk":seals+=1
		if owner is Board:
			signs+=1
			print("Board ",owner.inscription," samples ",after)
		else:print("Seal coverage ",seals," samples ",after)
	check(signs==9 and seals==12 and total>12,"Unexpected world text count")
	print("Lettering ",signs," signs ",seals," seals ",total," spatial labels ",unique.size()," distinct characters. Failures ",failures)
	v.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures else 0)
