extends Node
const NewIntro=preload("res://intro/CrickItIntro.tscn")
var checks=0
var failures=0
var finish_count=0
func check(ok: bool, desc: String) -> void:
	checks+=1
	if ok: print("PASS: ",desc)
	else:
		failures+=1
		push_error("FAIL: "+desc)
func frames(count: int=4) -> void:
	for i in range(count): await get_tree().process_frame
func launch_boot() -> void:
	get_tree().change_scene_to_file("res://scenes/Boot.tscn")
	await frames()
func _ready() -> void:
	run_tests.call_deferred()
func run_tests() -> void:
	var previous=[Profile.show_intro,Profile.player_name,Profile.sound_enabled]
	# Keep this test runner alive while testing the real scene router.
	get_tree().current_scene=null
	Profile.show_intro=true
	Profile.player_name="Intro Test"
	Profile.sound_enabled=true
	GameAudio.apply_preferences()
	await launch_boot()
	var boot=get_tree().current_scene
	check(boot.scene_file_path=="res://scenes/Boot.tscn","startup enters real Boot scene")
	var intro=boot.get_child(0)
	intro.set_process(false)
	check(intro.scene_file_path=="res://intro/CrickItIntro.tscn","boot uses exact uploaded scene")
	check(is_equal_approx(intro.duration,8.5) and intro.HIT==3.25,"original timing retained")
	check(intro.audio.stream.resource_path=="res://intro/hit.wav" and intro.crowd.stream.resource_path=="res://intro/stadium.wav","original uploaded audio paths")
	check(intro.audio.bus=="Effects" and intro.crowd.bus=="Crowd","uploaded audio honors existing volume buses")
	check(GameAudio.context=="intro" and not GameAudio.active_loops.music and not GameAudio.active_loops.crowd,"old menu soundtrack suppressed during new intro")
	var logical_size=intro.get_viewport_rect().size
	check(intro.skip_hit(Vector2(1160,635)*logical_size/Vector2(1280,720)) and not intro.skip_hit(Vector2(640,360)*logical_size/Vector2(1280,720)),"touch skip matches drawn button")
	intro._process(3.26)
	check(intro.impact_played and not intro.finished,"helicopter shot impact fires during intro")
	intro._process(5.3)
	await frames()
	var main=get_tree().current_scene
	check(main.scene_file_path=="res://scenes/Main.tscn" and main.screen=="menu","automatic completion routes to main menu")
	check(GameAudio.context=="menu" and GameAudio.active_loops.music,"menu audio restored")
	main.show_settings()
	main.show_intro()
	intro=main.get_child(0)
	intro.set_process(false)
	check(intro.scene_file_path=="res://intro/CrickItIntro.tscn","settings replay also uses uploaded cutscene")
	var tap=InputEventScreenTouch.new()
	tap.pressed=true
	tap.position=Vector2(1160,635)*intro.get_viewport_rect().size/Vector2(1280,720)
	intro._input(tap)
	await frames()
	check(main.screen=="settings","touch skip returns replay to settings")
	await launch_boot()
	boot=get_tree().current_scene
	intro=boot.get_child(0)
	intro.set_process(false)
	var key=InputEventKey.new()
	key.keycode=KEY_ESCAPE
	key.pressed=true
	intro._input(key)
	await frames()
	check(get_tree().current_scene.screen=="menu","startup keyboard skip opens main menu")
	Profile.show_intro=false
	await launch_boot()
	check(get_tree().current_scene.scene_file_path=="res://scenes/Main.tscn","disabled intro bypasses cutscene")
	Profile.player_name=""
	Profile.show_intro=true
	Profile.sound_enabled=false
	GameAudio.apply_preferences()
	await launch_boot()
	boot=get_tree().current_scene
	intro=boot.get_child(0)
	intro.set_process(false)
	intro._process(3.26)
	check(not intro.audio.playing and not intro.crowd.playing,"muted profile does not play intro audio")
	boot._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames()
	check(get_tree().current_scene.screen=="login","first launch skip reaches login")
	check(not FileAccess.file_exists("res://scripts/intro.gd") and not FileAccess.file_exists("res://assets/intro/helicopter.png"),"old cinematic assets removed")
	Profile.show_intro=previous[0]
	Profile.player_name=previous[1]
	Profile.sound_enabled=previous[2]
	GameAudio.apply_preferences()
	print("INTRO REPLACEMENT: ",checks-failures,"/",checks," PASS")
	get_tree().quit(0 if failures==0 else 1)
