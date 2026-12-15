extends SceneTree
## Run with the console editor using --headless --path game --script <absolute file path>.
## Keep channel order intact, including the blue normal component in custom shaders.
func _initialize()->void:
	var directory:=ProjectSettings.globalize_path("res://../tools/hd/")
	var storage:="res://textures/surfaces/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(storage))
	var files:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(directory+"index.json"))
	var count:=0
	for file:String in files:
		var source:=directory+file
		var target:=storage+file.get_basename()+".bcn"
		if not FileAccess.file_exists(source):continue
		if FileAccess.file_exists(target) and FileAccess.get_modified_time(target)>FileAccess.get_modified_time(source):continue
		if FileAccess.get_md5(source)!=files[file].md5:
			push_error(source+" checksum failed")
			quit(2)
			return
		var bitmap:=Image.load_from_file(source)
		if not bitmap:
			quit(3)
			return
		var gray:=file.ends_with("Rough.jpg") or file.ends_with("AO.jpg") or file.ends_with("Displacement.jpg")
		if gray:bitmap.convert(Image.FORMAT_L8)
		bitmap.generate_mipmaps(file.ends_with("nor_gl.jpg"))
		var ok:=bitmap.compress(Image.COMPRESS_BPTC,Image.COMPRESS_SOURCE_GENERIC,Image.COMPRESS_PROFILE_MAX_QUALITY) if not gray else OK
		if ok!=OK:
			push_error("Unable to compress "+file+" "+str(ok))
			quit(4)
			return
		var dest:=FileAccess.open(target,FileAccess.WRITE)
		dest.store_32(0x53595032)
		dest.store_32(bitmap.get_width())
		dest.store_32(bitmap.get_height())
		dest.store_32(bitmap.get_format())
		dest.store_32(bitmap.get_data_size())
		dest.store_buffer(bitmap.get_data())
		dest.close()
		count+=1
		print("%s   %d x %d   %d bytes" % [file,bitmap.get_width(),bitmap.get_height(),bitmap.get_data_size()])
	print(count," built")
	quit()
