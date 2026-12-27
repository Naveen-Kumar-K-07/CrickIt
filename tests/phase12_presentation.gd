extends Node
const Presentation=preload("res://scripts/match_presentation.gd")
var checks=0
var failures=0
var done_count=0
func check(ok: bool,desc: String) -> void:
	checks+=1
	if ok: print("PASS: ",desc)
	else:
		failures+=1
		push_error("FAIL: "+desc)
func _ready() -> void:
	var old=[Profile.sound_enabled,Profile.master_volume,Profile.music_volume,Profile.effects_volume,Profile.crowd_volume,Profile.show_intro]
	Profile.sound_enabled=true
	Profile.master_volume=0.8
	Profile.music_volume=0.5
	Profile.effects_volume=0.8
	Profile.crowd_volume=0.4
	GameAudio.apply_preferences()
	check(GameAudio.streams.size()==7,"seven generated/edited game sound resources loaded")
	check(GameAudio.streams.music is AudioStreamOggVorbis and GameAudio.streams.music.loop,"menu music loop enabled")
	check(GameAudio.streams.crowd is AudioStreamOggVorbis and GameAudio.streams.crowd.loop,"crowd ambience loop enabled")
	check(AudioServer.get_bus_index("Music")>=0 and AudioServer.get_bus_index("Effects")>=0 and AudioServer.get_bus_index("Crowd")>=0,"independent audio buses")
	check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")),linear_to_db(0.4)),"music volume combines with master")
	GameAudio.set_context("menu")
	check(GameAudio.active_loops.music and not GameAudio.active_loops.crowd,"menu music only")
	var owner=Node.new()
	add_child(owner)
	GameAudio.enter_field(owner)
	check(not GameAudio.active_loops.music and GameAudio.active_loops.crowd,"field switches to crowd")
	GameAudio.set_field_paused(owner,true)
	check(not GameAudio.active_loops.crowd,"paused field stops crowd")
	GameAudio.set_field_paused(owner,false)
	check(GameAudio.active_loops.crowd,"resume restores crowd")
	GameAudio.played_events.clear()
	GameAudio.delivery_feedback({"kind":"legal","runs":6,"wicket":false})
	check(GameAudio.played_events.get("bat",0)==1 and GameAudio.played_events.get("cheer",0)==1,"boundary triggers bat and cheer")
	GameAudio.delivery_feedback({"kind":"legal","runs":0,"wicket":true})
	check(GameAudio.played_events.get("stumps",0)==1,"wicket triggers stumps")
	GameAudio.delivery_feedback({"kind":"wide","runs":0,"wicket":false})
	check(GameAudio.played_events.get("bat",0)==1,"wide doesn't trigger bat")
	Profile.sound_enabled=false
	GameAudio.apply_preferences()
	check(not GameAudio.active_loops.crowd and AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")),"master mute stops loops and mutes effects")
	GameAudio.play_effect("bat")
	check(GameAudio.played_events.get("bat",0)==1,"muted effect not played")
	Profile.sound_enabled=true
	GameAudio.apply_preferences()
	GameAudio.leave_field(owner)
	check(GameAudio.context=="menu" and GameAudio.active_loops.music,"leaving field restores menu sound")
	var overlay=Presentation.new()
	add_child(overlay)
	overlay.trigger({"runs":4,"wicket":false})
	check(overlay.active and overlay.kind=="boundary","boundary visual starts")
	overlay.advance(0.4)
	check(overlay.active and overlay.elapsed>0,"visual progresses independently")
	overlay.advance(1.0)
	check(not overlay.active,"visual expires without blocking play")
	overlay.trigger({"runs":0,"wicket":true})
	check(overlay.active and overlay.kind=="wicket","wicket visual distinct")
	overlay.trigger({"runs":1,"wicket":false})
	check(not overlay.active,"ordinary shot has no celebration")
	var intro=preload("res://intro/CrickItIntro.tscn").instantiate()
	intro.intro_finished.connect(func(): done_count+=1)
	add_child(intro)
	intro.set_process(false)
	check(intro.audio.stream!=null and intro.crowd.stream!=null,"uploaded cutscene audio loaded")
	intro._process(3.3)
	check(intro.impact_played and not intro.finished,"intro hit event occurs before title")
	intro._process(2.3)
	check(intro.clock>=5.5 and not intro.finished,"title reveal interval reached")
	intro._process(3.0)
	intro.finish()
	check(done_count==1 and intro.finished,"intro auto-completes exactly once")
	intro.queue_free()
	var another=preload("res://intro/CrickItIntro.tscn").instantiate()
	another.intro_finished.connect(func(): done_count+=1)
	add_child(another)
	another.set_process(false)
	var key=InputEventKey.new()
	key.keycode=KEY_SPACE
	key.pressed=true
	another._input(key)
	check(done_count==2 and another.finished,"keyboard skip exits new opening immediately")
	another.queue_free()
	var main=load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	main.show_settings()
	check(main.screen=="settings","settings screen opens")
	var sliders=[]
	for row in main.panel.get_children():
		if row is HBoxContainer:
			for child in row.get_children():
				if child is HSlider: sliders.append(child)
	check(sliders.size()==4,"four real volume sliders created")
	main.show_intro()
	check(main.screen=="intro","settings can replay cinematic")
	main.get_child(0).finish()
	await get_tree().process_frame
	check(main.screen=="settings","replay returns to settings")
	check(ProjectSettings.get_setting("application/run/main_scene")=="res://scenes/Boot.tscn","boot scene configured")
	Profile.master_volume=0.35
	Profile.music_volume=0.2
	Profile.show_intro=false
	check(Profile.save_profile()==OK,"audio and opening preferences written")
	var fresh=load("res://scripts/profile.gd").new()
	add_child(fresh)
	check(is_equal_approx(fresh.master_volume,0.35) and is_equal_approx(fresh.music_volume,0.2) and not fresh.show_intro,"volume and intro preference reload")
	fresh.queue_free()
	Profile.sound_enabled=old[0]
	Profile.master_volume=old[1]
	Profile.music_volume=old[2]
	Profile.effects_volume=old[3]
	Profile.crowd_volume=old[4]
	Profile.show_intro=old[5]
	GameAudio.apply_preferences()
	Profile.save_profile()
	GameAudio.stop_all()
	await get_tree().create_timer(0.15).timeout
	print("PHASE 12 PRESENTATION: ",checks-failures,"/",checks," PASS")
	get_tree().quit(0 if failures==0 else 1)
