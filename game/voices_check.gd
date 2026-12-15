extends SceneTree
## Run tools/voices/test_gemini.py first. Only synthetic test audio is loaded.
const Builder:=preload("res://market_people.gd")
const Voices:=preload("res://voices.gd")
const LINE:="锅里这点汤，够后边的人分吗？"
var faults:=0

func _initialize()->void:
	root.visible=false
	call_deferred("_run")

func require(p:bool,why:String)->void:
	if p:return
	printerr("FAIL ",why)
	faults+=1

func _run()->void:
	var person:=Builder.new().figure(Color("734849"),1,0.,.112,3)
	root.add_child(person)
	person.card={"voice":66}
	person.voice_pitch=.887
	var face:=person.expression
	var profile:=face.shape.duplicate()
	var speech:=Voices.new()
	root.add_child(speech)
	var path:=ProjectSettings.globalize_path("res://../tests/speech-fixture/").simplify_path()
	speech.override_root=path.path_join("take")
	var length:=speech.say(person,LINE,"talk")
	require(speech.external and speech.track.pitch_scale==1. and absf(length-1.94)<.05,"verified Ogg")
	require(face.energy_curve.size()>90,"amplitude envelope")
	var silence:=.0
	var voiced:=.0
	for i in 120:
		person.update_pose(1./60.,Vector3(.0,.0,1.4),1.96)
		speech.tick(1./60.)
		if i>=42 and i<61:silence=maxf(silence,face.mouth)
		elif i>=7 and i<27:voiced=maxf(voiced,face.mouth)
	require(silence<.023 and voiced>.38,"rests and syllables")
	speech.quiet()
	require(face.energy_curve.is_empty() and not person.speaking,"reset")
	for bad in ["empty","wrong","corrupt","bad_curve","short","partial","bad_type"]:
		speech.override_root=path.path_join(bad)
		speech.say(person,LINE,"talk")
		require(not speech.external and speech.total>0. and is_equal_approx(speech.pitch,person.voice_pitch) and face.energy_curve.is_empty(),"fallback "+bad)
	speech.override_root=path.path_join("take")
	speech.say(person,"有人替他们付过了。再添一瓢水。","talk")
	require(not speech.external and speech.total>0.,"no take for this voice")
	speech.say(person,LINE,"talk")
	require(speech.external and profile==face.shape,"hot switch, same identity")
	speech.quiet()
	speech.free()
	person.free()
	print("Offline voice integration. Active jaw ",voiced,", rest ",silence,", failures ",faults)
	quit(1 if faults else 0)
