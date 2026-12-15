extends Node3D
## Short, locally rendered speech takes. Spatial sound follows the current
## speaker, including during a walk. Captions and lip cues share its duration.
const CAST:=[66,12,89,31,74,48,98,27]
const Actor:=preload("res://resident.gd")
var track:=AudioStreamPlayer3D.new()
var speaking:Actor
var muted:=false
var loaded:=0
var caption:=""
var time_left:=0.
var scope:=""
var seen:Dictionary={}
var pitch:=1.
var total:=0.
var override_root:=""
var external:=false

func _ready()->void:
	name="StreetVoices"
	if override_root.is_empty():
		override_root=ProjectSettings.globalize_path("res://../play/voices/gemini").simplify_path() if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("voices/gemini")
	track.max_distance=12.781
	track.unit_size=2.74
	track.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	track.max_db=1.
	track.attenuation_filter_cutoff_hz=7604.
	track.attenuation_filter_db=-17.
	track.panning_strength=.857
	add_child(track)

static func source(voice:int,line:String)->String:
	return "res://voices/%d-%s.ogg"%[voice,line.md5_text().left(12)]

# A take consists of both files. During a publish, any incomplete pair falls
# back to the packaged recording. Check the bytes we actually decode.
func _take(src:String,line:String)->Dictionary:
	var key:=src.get_file().get_basename()
	var base:=override_root.path_join(key)
	if not FileAccess.file_exists(base+".json") or not FileAccess.file_exists(base+".ogg"):return {}
	var info:=FileAccess.open(base+".json",FileAccess.READ)
	if info==null or info.get_length()>65536:return {}
	var json:=JSON.new()
	if json.parse(info.get_as_text())!=OK or typeof(json.data)!=TYPE_DICTIONARY:return {}
	var meta:Dictionary=json.data
	if meta.get("id")!=key or meta.get("text")!=line or meta.get("hz")!=50:return {}
	if typeof(meta.get("seconds")) not in [TYPE_FLOAT,TYPE_INT] or typeof(meta.get("envelope"))!=TYPE_ARRAY:return {}
	var seconds:=float(meta.seconds)
	if not is_finite(seconds) or seconds<.19 or seconds>40.1 or absi(meta.envelope.size()-ceili(seconds*50.))>1:return {}
	var curve:=PackedByteArray()
	for x in meta.envelope:
		if typeof(x) not in [TYPE_FLOAT,TYPE_INT] or x<0 or x>255 or float(x)!=floorf(x):return {}
		curve.append(int(x))
	var take:=FileAccess.open(base+".ogg",FileAccess.READ)
	if take==null or take.get_length()>8388608 or take.get_length()<64:return {}
	var bytes:=take.get_buffer(take.get_length())
	var hash:=HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	var digest:=hash.finish().hex_encode()
	if digest!=meta.get("sha256") or bytes.slice(0,4).get_string_from_ascii()!="OggS":return {}
	var cache_key:=base+":"+digest
	var audio:AudioStreamOggVorbis=seen.get(cache_key)
	if audio==null:audio=AudioStreamOggVorbis.load_from_buffer(bytes)
	if audio==null or absf(audio.get_length()-seconds)>.044:return {}
	return {"key":cache_key,"audio":audio,"curve":curve}

func say(a:Actor,line:String,channel:String)->float:
	quiet()
	speaking=a
	caption=line
	scope=channel
	var src:=source(a.card.voice,line)
	var file:AudioStreamOggVorbis
	var take:=_take(src,line)
	external=not take.is_empty()
	if external:
		file=take.audio
	elif seen.has(src):
		file=seen[src]
	elif FileAccess.file_exists(src):
		file=AudioStreamOggVorbis.load_from_file(src)
	pitch=1. if external else a.voice_pitch
	total=0.
	track.stream=file
	if file:
		var cache_key:String=take.key if external else src
		seen.erase(cache_key)
		if seen.size()>=14:seen.erase(seen.keys()[0])
		seen[cache_key]=file
		total=file.get_length()/pitch
		track.pitch_scale=pitch
		loaded+=1
	a.talk(true,line,total)
	if external:a.expression.energy_curve=take.curve
	time_left=maxf(.989,total if file else a.expression.duration)
	_sync()
	if file and not muted and AudioServer.get_driver_name()!="Dummy":track.play()
	return time_left

func _sync()->void:
	if not speaking:return
	var a:=speaking
	var face:=a.armature.get_bone_global_pose(a.Rig.HEAD)
	track.global_position=a.global_transform*(face*Vector3(0.,.061,.051))
	if not track.global_position.is_finite():track.global_position=a.global_position+Vector3.UP*1.6
	track.volume_db=-80. if muted else (1.2 if scope=="alarm" else -1.7)

func tick(dt:float)->void:
	if speaking==null:return
	_sync()
	time_left-=dt
	if not speaking.is_visible_in_tree() or time_left<-.172:quiet()

func quiet()->void:
	external=false
	if speaking:
		speaking.talk(false)
		speaking=null
	if track.playing:track.stop()
	caption=""
	time_left=.0
	scope=""

func freeze(paused:bool)->void:
	track.stream_paused=paused
