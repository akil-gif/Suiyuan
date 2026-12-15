extends RefCounted
## The same two locally packaged fonts serve world geometry and the interface.
static var book:FontFile
static var pen:FontFile

static func _load_font(stem:String)->FontFile:
	var f:=FontFile.new()
	f.data=FileAccess.get_file_as_bytes("res://fonts/"+stem+".ttf")
	f.generate_mipmaps=true
	f.hinting=TextServer.HINTING_LIGHT
	f.subpixel_positioning=TextServer.SUBPIXEL_POSITIONING_AUTO
	f.allow_system_fallback=false
	return f

static func text()->FontFile:
	if not book:book=_load_font("SuiyuanText")
	return book

static func brush()->FontFile:
	if not pen:
		pen=_load_font("SuiyuanBrush")
		pen.fallbacks=[text()]
	return pen
