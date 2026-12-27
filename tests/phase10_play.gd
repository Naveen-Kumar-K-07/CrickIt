extends Node
const R=preload("res://scripts/match_rules.gd")
const T=preload("res://scripts/tournament_engine.gd")
var checks=0
var failures=0
func check(ok: bool, msg: String) -> void:
	checks+=1
	if ok: print("PASS: ",msg)
	else:
		failures+=1
		push_error("FAIL: "+msg)
func _ready() -> void:
	var original_profile=Profile.player_name
	Profile.player_name="phase10_test_profile_"+str(Time.get_ticks_usec())
	var main=load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	main.show_tournament_menu()
	check(main.screen=="tournament_tab","new profile opens tournament tiles")
	main.open_league("SA20")
	check(main.screen=="teams","SA20 tile opens tournament setup")
	var team=main.get_child(0)
	team.change_league("SA20")
	team.confirm()
	check(main.screen=="squad","team selection enters squad")
	main.get_child(0).confirm()
	check(main.screen=="match_settings","squad enters tournament settings")
	var settings=main.get_child(0)
	settings.change(0,"overs")
	settings.finish()
	check(main.screen=="tournament" and main.tournament.data.fixtures.size()==30,"settings creates SA20 tournament dashboard")
	var fixture: Dictionary=main.tournament.next_fixture()
	check(main.tournament.is_user_fixture(fixture),"user team scheduled")
	main.play_tournament_fixture(int(fixture.id))
	check(main.screen=="toss" and main.match_selection.home==main.tournament.data.user_team,"fixture enters toss with user-oriented sides")
	main.get_child(0).finish("Bat")
	check(main.screen=="match_ready","toss enters match ready")
	main.show_field(main.match_selection)
	var field=main.get_child(0)
	field.set_process(false)
	check(field.batting,"tournament field uses actual selected lineup")
	field.request_leave()
	check(field.paused and main.screen=="field","unfinished return requires confirmation")
	# Cancel the confirmation, then complete the same live scene.
	for child in field.get_children():
		if child is ConfirmationDialog:
			child.canceled.emit()
	check(not field.paused,"cancel restores gameplay")
	for i in range(6):
		field.start_delivery(0)
		field._process(field.delivery.arrival_at-0.04)
		field.preview_shot(0)
		field._process(field.delivery.arrival_at)
		field._process(0.9)
	check(field.match_state.stage==R.Stage.BREAK and main.tournament.data.fixtures[0].result.is_empty(),"first innings cannot submit match")
	field.start_preview()
	for i in range(6):
		if field.match_state.stage==R.Stage.FINISHED: break
		field.start_delivery(i%3)
		field._process(field.delivery.arrival_at)
		field._process(0.9)
	check(field.match_state.stage==R.Stage.FINISHED,"live two innings complete")
	check(not main.tournament.data.fixtures[0].result.is_empty() and main.tournament.data.fixtures[0].cards.size()==2,"live field submits scorecards and result")
	var saved=T.new()
	check(saved.load_saved(main.tournament_path()) and saved.data==main.tournament.data,"field completion saved automatically")
	field.request_leave()
	check(main.screen=="tournament" and int(main.tournament.next_fixture().id)==2,"hub advances to next fixture")
	main.simulate_tournament(true)
	check(main.tournament.is_user_fixture(main.tournament.next_fixture()) or main.tournament.data.stage=="complete","sim-to-user reaches next user fixture")
	check(saved.load_saved(main.tournament_path()) and saved.data==main.tournament.data,"CPU results save automatically")
	main.show_menu()
	main.show_tournament_menu()
	main.open_league("SA20")
	check(main.screen=="tournament_menu","selected league detects existing save")
	main.show_tournament()
	check(main.screen=="tournament" and saved.data==main.tournament.data,"saved competition resumes")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.tournament_path()))
	Profile.player_name=original_profile
	print("PHASE 10 PLAY: ",checks-failures,"/",checks," PASS")
	get_tree().quit(0 if failures==0 else 1)
