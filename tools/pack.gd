extends SceneTree
## Raw surface blocks, armature tracks and authored mesh streams are read
## directly by the game. No imported editor cache or workstation paths.
var archive:=PCKPacker.new()
var files:=0
var bytes:=0
const OMIT=["market_preview.gd","footage.gd","resident_motion.gdshaderinc"]
func add_entry(p:String)->void:
	var source:="res://"+p
	var issue:=archive.add_file(source,ProjectSettings.globalize_path(source))
	if issue!=OK:
		printerr("Unable to pack ",source," ",error_string(issue))
		quit(3)
		return
	files+=1
	bytes+=FileAccess.open(source,FileAccess.READ).get_length()

func collect(folder:String)->void:
	for sub:String in DirAccess.get_directories_at("res://"+folder):
		if sub.begins_with("."):continue
		if folder.is_empty() and sub not in ["motion","art","textures","models","fonts","voices"]:continue
		collect(folder+sub+"/")
	for name:String in DirAccess.get_files_at("res://"+folder):
		if name.begins_with(".") or name in OMIT:continue
		if folder.is_empty():
			if name not in ["project.godot","main.tscn","services.json","terraces.json"] and name.get_extension() not in ["gd","gdshader","gdshaderinc"]:continue
			if name.ends_with("_check.gd") or name.ends_with("_test.gd") or name.begins_with("test_"):continue
		elif name.get_extension().to_lower() not in ["jpg","png","webp","bin","syb","syd","bcn","pose","json","ttf","ogg"]:continue
		if folder=="textures/" and name.ends_with(".jpg") and FileAccess.file_exists("res://textures/surfaces/"+name.get_basename()+".bcn"):continue
		add_entry(folder+name)

func _initialize()->void:
	var target:=ProjectSettings.globalize_path("res://../play/Suiyuan.next.pck")
	var issue:=archive.pck_start(target)
	if issue!=OK:
		printerr(error_string(issue))
		quit(2)
		return
	var globals:=ConfigFile.new()
	globals.set_value("","list",ProjectSettings.get_global_class_list())
	var cache:=ProjectSettings.globalize_path("res://../tests/globals.cfg")
	if globals.save(cache)!=OK or archive.add_file("res://.godot/global_script_class_cache.cfg",cache)!=OK:
		quit(3)
		return
	collect("")
	issue=archive.flush()
	print("Pack ",files," files, %.1f MiB. "%(bytes/1048576.),error_string(issue))
	quit(0 if issue==OK and files>160 else 3)
