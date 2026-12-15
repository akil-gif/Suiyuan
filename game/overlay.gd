extends Control

# Plain drawn overlay, sized in reference pixels. Labels are information, never quest pins.
const Kit = preload("res://kit.gd")
const OCHRE := Color("ffc47b")
const CREAM := Color("f5f2e7")
const SILVER := Color("b8c5cc")
const DARK := Color("0d1822")
const GLASS := Color("08131eec")
var font := Kit.font()
var shade:GradientTexture2D
var photos: Dictionary = {}
var buttons: Dictionary = {}
var hover := ""
var screen := "title"
var place := ""
var action := ""
var subtitles:=""
var company:=""
var impact:=0.
var person := ""
var line := ""
var choices: Array = []
var temperature := ""
var pocket := ""
var time_text := ""
var have_save := false
var can_load := false
var muted := false
enum Quality { ECONOMY, STANDARD, CINEMA }
var quality:=Quality.CINEMA
var low:bool:
	get:return quality==Quality.ECONOMY
var no_hud := false
var point := Vector3.ZERO
var yaw := 0.0
var page := 0
var perf := ""
var w := 1440.
var h := 900.
var ratio := 1.
var tip := ""
var tip_time := 0.
var fade := 0.
var focused := false
signal pressed(id: String)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade=GradientTexture2D.new()
	shade.width=1024
	shade.height=8
	shade.fill_from=Vector2.ZERO
	shade.fill_to=Vector2(1.,0.)
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.,.12,.26,.46,.76,1.])
	var ink:=Color(.018,.04,.067)
	gradient.colors=PackedColorArray([Color(ink,.94),Color(ink,.78),Color(ink,.46),Color(ink,.13),Color(ink,.019),Color(ink,0.)])
	shade.gradient=gradient
	for pic in ["city","atlas","greenhouse","street"]:
		var img := Image.load_from_file("res://art/"+pic+".png")
		if img and not img.is_empty():
			img.generate_mipmaps()
			photos[pic] = ImageTexture.create_from_image(img)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	queue_redraw()

func select_screen(value: String) -> void:
	screen = value
	hover = ""
	buttons.clear()
	queue_redraw()

func flash(text: String, seconds: float=3.5) -> void:
	tip = text
	tip_time = seconds
	queue_redraw()

func pointer(pos: Vector2, click: bool) -> void:
	var found := ""
	for key: String in buttons:
		if (buttons[key] as Rect2).has_point(pos/ratio):
			found = key
			break
	if found!=hover:
		hover = found
		queue_redraw()
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover!="" else Input.CURSOR_ARROW)
	if click and found!="":
		pressed.emit(found)

func _label(t: String,x: float,y: float,sz: int=20,c: Color=CREAM,align: int=HORIZONTAL_ALIGNMENT_LEFT,width: float=-1) -> void:
	draw_string(font,Vector2(x,y),t,align,width,sz,c)

func _paragraph(t: String,x: float,y: float,sz: int,width: float,c: Color) -> void:
	draw_multiline_string(font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,width,sz,-1,c,TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND)

func _bg(x: float,y: float,sx: float,sy: float,c: Color) -> void:
	draw_rect(Rect2(x,y,sx,sy),c)

func _bar(x1: float,y1: float,x2: float,y2: float,c: Color,stroke: float=1.) -> void:
	draw_line(Vector2(x1,y1),Vector2(x2,y2),c,stroke,true)

func _button(id: String,t: String,x: float,y: float,dx: float,dy: float,accent: bool=false,sz: int=19) -> void:
	var r := Rect2(x,y,dx,dy)
	buttons[id] = r
	var over := hover==id
	draw_rect(r,(CREAM if over else OCHRE) if accent else (Color("425361") if over else Color("20303de8")))
	if not accent:
		draw_rect(r,Color("92adb74c"),false,1.)
	_label(t,x+1,y+dy/2+sz*.38,sz,DARK if accent else CREAM,HORIZONTAL_ALIGNMENT_CENTER,dx-2)

func _photo(id: String,r: Rect2,crop: bool) -> void:
	if not photos.has(id):
		draw_rect(r,DARK)
		return
	var tex: Texture2D = photos[id]
	var s := r.size / tex.get_size()
	var fact := maxf(s.x,s.y) if crop else minf(s.x,s.y)
	var sz := tex.get_size()*fact
	draw_texture_rect(tex,Rect2(r.get_center()-sz/2,sz),false)

func _draw() -> void:
	ratio = minf(size.x/1440.,size.y/900.)
	if ratio < 0.01:
		return
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*ratio)
	w = size.x / ratio
	h = size.y / ratio
	match screen:
		"title":
			draw_texture_rect(shade,Rect2(0.,0.,w,h),false)
			_bg(0,0,w,52,Color("09141c54"))
			_label("北境联合铁路     /     燧原站",60,34,17,CREAM)
			_label("01     ·     试玩版",w-230,34,17,CREAM,HORIZONTAL_ALIGNMENT_RIGHT,171)
			var y := (h-900)/2.
			_bg(85,y+209,40,4,OCHRE)
			_label("第一要塞     /     燧原城",85,y+255,24,OCHRE)
			_label("雪 线",74,y+417,146,CREAM)
			_label("山那边的末班车，还没有进站。",88,y+476,22,CREAM)
			_button("start","继续生活" if have_save else "进入燧原城",86,y+570,277,59,true,23)
			_button("album","城 市 档 案",86,y+641,277,52)
			if have_save:
				_button("new","重新开始",86,y+705,132,48)
				_button("exit","退出",231,y+705,132,48)
			else:
				_button("exit","退出",86,y+705,277,48)
			_label("ENTER     进入       /       ESC     退出",86,h-52,16,SILVER)
		"play":
			if not no_hud:
				_hud()
		"talk":
			_bg(0,0,w,h,Color("030b122b"))
			var x := w*.5 - 494.
			var y := h-333.
			_bg(x,y,988,286,GLASS)
			_bg(x,y,5,286,OCHRE)
			_label(person,x+36,y+52,27,OCHRE)
			_label(pocket,x+555,y+50,19,SILVER,HORIZONTAL_ALIGNMENT_RIGHT,392)
			_paragraph(line,x+36,y+102,22,918,CREAM)
			for i in choices.size():
				_button(str(i+1),"%d    %s" % [i+1,choices[i]],x+36+i*377,y+202,364,55,false,18)
			_button("back","离开  E",x+790,y+202,160,55)
		"pause","new":
			_bg(0,0,w,h,Color("050f19b8"))
			var x := (w-970)/2.
			var y := (h-574)/2.
			_bg(x,y,970,574,GLASS)
			_bg(x,y,970,4,OCHRE)
			if screen=="new":
				_label("另一场雪",x+61,y+114,42)
				_paragraph("新的一晚会重新安排车次、天气和居民的境遇。上一次的自动记录将由新生活替代，手动存档仍可用 F9 读取。",x+62,y+210,23,800,SILVER)
				_button("confirm","重新开始",x+60,y+442,272,60,true)
				_button("back","返回",x+350,y+442,200,60)
			else:
				_label("燧原城",x+54,y+85,39)
				_label(place+"     /     "+time_text,x+55,y+131,20,SILVER)
				_button("back","继续",x+54,y+177,288,52,true)
				_button("save","手动存档     F5",x+54,y+244,288,50)
				if can_load:
					_button("load","读取手动存档     F9",x+54,y+309,288,50)
				_button("home","保存并返回标题",x+54,y+388,288,50)
				_button("exit","保存并退出",x+54,y+453,288,50)
				_label("操作",x+444,y+88,24,OCHRE)
				var help := ["W A S D   移动        鼠标   环顾","Shift   快跑              空格   跳跃","E    交谈、开关门或搭乘升降梯","Q   拿起或放下        F   破拆","左键   徒手攻击       M   地图","H   提示和字幕        F11   全屏","F3   帧率                  Esc   暂停"]
				for i in help.size():
					_label(help[i],x+445,y+138+i*41,20,CREAM)
				_button("mute","声音    "+("关" if muted else "开"),x+444,y+409,210,49)
				_button("quality","画质    "+["流畅","标准","电影"][quality],x+669,y+409,210,49)
				_label("交谈或查看地图时，时间暂停。",x+444,y+510,17,SILVER)
		"album","map":
			_bg(0,0,w,h,Color("08121df9"))
			if screen=="map" and page==0:
				_plan()
			else:
				var n := page-1 if screen=="map" else page
				_photo(["atlas","street","greenhouse","city"][n],Rect2(18,76,w-36,h-156),false)
			_label("燧原城    /    "+("街区图" if screen=="map" else "城市档案"),44,49,22,CREAM)
			_button("back","返回     Esc",w-196,18,150,46)
			var tabs := ["要塞剖面","外城集市","内城温室","全城鸟瞰"]
			if screen=="album" or page!=0:
				_label("概念美术",w-341,47,18,SILVER)
			if screen=="map":
				tabs.push_front("我的位置")
			for i in tabs.size():
				_button("page"+str(i),tabs[i],w*.5+(i-tabs.size()*.5)*180,h-67,164,45,page==i)
	if fade>0.0:
		_bg(0,0,w,h,Color(.005,.009,.012,fade))
	if tip_time>0 and screen!="title" and (not no_hud or screen!="play"):
		var dx := maxf(204,font.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+56.)
		_bg((w-dx)/2,80,dx,51,GLASS)
		_label(tip,0,114,20,OCHRE,HORIZONTAL_ALIGNMENT_CENTER,w)

func _hud() -> void:
	if impact>.0:_bg(0.,0.,w,h,Color(.47,.17,.08,impact*.316))
	if subtitles!="":
		var width:=minf(w-158.,font.get_string_size(subtitles,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+68.)
		_bg((w-width)*.5,h-154.,width,53.,Color(.014,.024,.034,.714))
		_label(subtitles,0.,h-118.,23,CREAM,HORIZONTAL_ALIGNMENT_CENTER,w)
	if action!="":
		var dx := maxf(155.,font.get_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+50.)
		_bg((w-dx)/2,h*.72,dx,41,Color(.014,.024,.034,.713))
		_label(action,0,h*.72+28,19,OCHRE,HORIZONTAL_ALIGNMENT_CENTER,w)
	if perf!="":
		_bg(w-368,28,338,46,GLASS)
		_label(perf,w-350,59,17,OCHRE)

func _plan() -> void:
	var c := Vector2(w*.5-125,h*.5)
	var scale_by := (h-220.)/438.
	draw_circle(c,211.*scale_by,Color("172832"))
	draw_circle(c,211.*scale_by,Color("516572"),false,1.65,true)
	draw_circle(c,150*scale_by,Color("203340"))
	draw_circle(c,150*scale_by,Color("788b97"),false,7,true)
	for r in [80,125,182]:
		draw_circle(c,r*scale_by,Color("526575"),false,2,true)
	for i in 8:
		var d:=Vector2.DOWN.rotated(i*PI*.25)
		var cardinal:=i%2==0
		draw_line(c+d*(125. if cardinal else 167.)*scale_by,c+d*201.*scale_by,Color("67828c"),3,true)
		if cardinal:draw_circle(c+d*150.*scale_by,5,OCHRE)
	for dir: Vector2 in [Vector2.RIGHT,Vector2.LEFT]:
		draw_line(c+dir*54*scale_by,c+dir*116*scale_by,Color("886945"),12,true)
		draw_line(c+dir*54*scale_by,c+dir*116*scale_by,OCHRE,2,true)
	var bridge := PackedVector2Array()
	for v: Vector3 in preload("res://city.gd").SPANS:
		bridge.append(c+Vector2(v.x,v.z)*scale_by)
	draw_polyline(bridge,Color("886945"),12,true)
	draw_polyline(bridge,OCHRE,2,true)
	draw_circle(c,54*scale_by,Color("36505b"))
	draw_circle(c,54*scale_by,Color("9fb9c2"),false,4,true)
	var labels := {"北口拆车场":Vector2(0,-181),"南关车场":Vector2(0,182),"西驿货栈":Vector2(-182,0),"东渠冰厂":Vector2(182,0),"北廊":Vector2(0,-24),"北厂区":Vector2(0,-100),"西货站":Vector2(-94,14),"东街":Vector2(94,14),"热井塔":Vector2(0,0),"温室":Vector2(17,34),"机修":Vector2(-20,101),"面摊":Vector2(19,111),"南门":Vector2(0,141)}
	for name_text: String in labels:
		var p: Vector2 = c+labels[name_text]*scale_by
		_label(name_text,p.x-76,p.y+6,19,CREAM,HORIZONTAL_ALIGNMENT_CENTER,152)
	for pos: Vector2 in [Vector2(-5.7,26),Vector2(0,131)]:
		draw_rect(Rect2(c+pos*scale_by-Vector2(6,6),Vector2(12,12)),Color("75e3cf"))
	var x := w*.5+300.
	_label("北",c.x-12,c.y-211*scale_by-10,19,SILVER)
	_label(place,x,h/2-134,25,OCHRE)
	_label(time_text+"   "+temperature+"   "+pocket,x,h/2-89,19,SILVER)
	_label("上北下南" if company=="" else "所属    "+company,x,h/2-14,18,CREAM)
	_label("桥面     东、西、南三桥",x,h/2+32,18,OCHRE)
	_label("升降梯     南门站、温室站",x,h/2+74,18,Color("75e3cf"))
	_label("城外     沿环道可到四关",x,h/2+116,18,SILVER)
	if point.y< -3:
		_label("地下换乘站",x,h/2+152,20,CREAM)
		_bar(x,h/2+195,x+290,h/2+195,SILVER,3)
		draw_circle(Vector2(x+clampf((point.z-32.)/44.,0.,1.)*290,h/2+195),8,OCHRE)
		_label("温室站                        南门站",x,h/2+231,17,SILVER)
	else:
		var p := c+Vector2(point.x,point.z)*scale_by
		var forward := Vector2.UP.rotated(-yaw)
		draw_circle(p,13.,DARK)
		draw_colored_polygon(PackedVector2Array([p+forward*15,p+forward.rotated(2.42)*11,p-forward*3,p+forward.rotated(-2.42)*11]),OCHRE)
