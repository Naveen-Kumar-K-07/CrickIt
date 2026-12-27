extends Node

var failures = 0
func verify(ok: bool,description: String) -> void:
	if ok:
		print("PASS: ",description)
	else:
		push_error("FAIL: "+description)
		failures += 1

func _ready() -> void:
	var main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.show_menu()
	main.show_teams("QUICK MATCH")
	var team = main.get_child(0)
	team.change_league("BBL")
	verify(team.league=="BBL","league change")
	team.change_league("IPL")
	team.choose(2,true)
	team.confirm()
	await get_tree().process_frame
	verify(main.screen=="squad","team confirm -> squad")
	var squad = main.get_child(0)
	squad.select_player(1)
	squad.move(-1)
	squad.appoint_captain()
	squad.confirm()
	await get_tree().process_frame
	verify(main.screen=="match_settings","valid squad -> settings")
	verify(main.match_selection.playing_xi.size()==11,"11 selected players")
	verify(main.match_selection.playing_xi[0].id==main.match_selection.captain,"ordered XI and captain preserved")
	var settings = main.get_child(0)
	settings.change(2,"overs")
	settings.change(2,"time")
	settings.finish()
	await get_tree().process_frame
	verify(main.screen=="toss","settings -> toss")
	var toss = main.get_child(0)
	await toss.flip("Heads")
	verify(toss.face in ["Heads","Tails"],"animated toss returns legal face")
	toss.finish("Bat")
	await get_tree().process_frame
	verify(main.screen=="match_ready","toss -> match-ready")
	var selection = main.match_selection.duplicate(true)
	selection["rules_test"]=true
	main.show_field(selection)
	await get_tree().process_frame
	verify(main.screen=="field","match-ready -> field")
	var field = main.get_child(0)
	verify(field.batting,"batting mode matches toss")
	verify(field.batter.texture != null and field.bowler.texture != null and field.non_striker.texture != null and field.umpire.texture != null,"all four independently loaded sprites")
	verify(field.buttons.size()==3,"three shot buttons")
	verify(field.release_texture != field.run_texture and field.follow_texture != field.run_texture,"separate bowler animation textures loaded")
	var spinner_index = -1
	for i in range(field.available_bowlers.size()):
		if field.available_bowlers[i].bowling=="Spin":
			spinner_index = i
			break
	verify(spinner_index>=0,"spinner available in selected XI")
	field.select_bowler(spinner_index)
	field.start_preview()
	field.set_process(false)
	verify(field.delivery.bowling_type=="Spin" and field.bowler_picker.disabled,"chosen bowler applied and picker locked")
	field._process(field.delivery.run_up_seconds+0.02)
	verify(field.bowler.texture==field.release_texture and not field.field.ball_visible,"release pose before flight")
	field._process(field.delivery.pitch_at + field.delivery.post_bounce_time*0.2-field.delivery.elapsed)
	verify(field.field.active_length == field.length_index,"landing highlights only selected length")
	verify(field.field.active_score >=0 and field.field.active_score <=4,"meter active zone valid")
	field.preview_shot(0)
	verify(field.preview_active and field.shot_index==0,"shot locks visual timing preview without interrupting delivery")
	field.toggle_pause()
	var t = field.animation_time
	field._process(0.5)
	verify(field.animation_time==t,"pause stops preview")
	field.toggle_pause()
	field._process(field.delivery.arrival_at)
	verify(not field.preview_active and field.field.active_score == field.result.final_zone and field.score.balls==1,"delivery completes and final scoring zone is highlighted")
	field._process(1.0)
	verify(field.bowler_picker.disabled and field.last_delivery.actual_length==field.length_index,"bowler remains locked during over and final data stored")
	verify(field.bowler.texture==field.follow_texture,"follow-through pose after delivery")
	field.back.emit()
	await get_tree().process_frame
	verify(main.screen=="match_ready","field back navigation")
	selection.toss.batting_first = selection.away
	main.show_field(selection)
	await get_tree().process_frame
	field = main.get_child(0)
	verify(not field.batting and field.buttons[0].text=="FULL\nLENGTH","bowling mode length controls")
	field.preview_shot(2)
	verify(field.length_index==2 and field.preview_active,"bowling preview selects short length")
	main.show_menu()
	await get_tree().process_frame
	verify(main.screen=="menu","return to main menu")
	print("PHASE 5–8 INTEGRATION: ", "PASS" if failures==0 else "FAIL")
	get_tree().quit(0 if failures==0 else 1)
