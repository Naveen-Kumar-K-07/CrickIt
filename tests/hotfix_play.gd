extends Node
const S=preload("res://scripts/squads.gd")
const P=preload("res://scripts/published_squads.gd")
const C=preload("res://scripts/teams.gd")
const R=preload("res://scripts/match_rules.gd")
const T=preload("res://scripts/tournament_engine.gd")
var checks=0
var failures=0
func check(ok: bool,desc: String) -> void:
	checks+=1
	if ok: print("PASS: ",desc)
	else:
		failures+=1
		push_error("FAIL: "+desc)
func find_button(node: Node, caption: String) -> Button:
	if node is Button and node.text==caption: return node
	for child in node.get_children():
		var found=find_button(child,caption)
		if found!=null: return found
	return null
func has_label(node: Node, value: String) -> bool:
	if node is Label and node.text.contains(value): return true
	for child in node.get_children():
		if has_label(child,value): return true
	return false
func ball(f, shot: int) -> void:
	f.start_delivery(0)
	f._process(f.delivery.arrival_at-0.04)
	if f.batting: f.preview_shot(shot)
	f._process(f.delivery.arrival_at)
	f._process(0.9)
func _ready() -> void:
	for league in C.LEAGUES:
		for team in C.LEAGUES[league]:
			var code=str(team[0])
			var p=P.team(code)
			var roster=S.roster(code)
			var names=roster.map(func(player): return player.name)
			var ids=roster.map(func(player): return player.id)
			check(roster.size()==p.players.size() and names.all(func(n): return n in p.players) and names.all(func(n): return names.count(n)==1) and ids.all(func(id): return ids.count(id)==1),code+" all published squad names are unique and playable")
			var xi=roster.slice(0,11)
			var bowl=xi.filter(func(player): return player.bowling!="None")
			check(xi.size()==11 and xi[4].role=="WK" and bowl.size()>=5 and bowl.any(func(player): return player.bowling=="Spin") and bowl.any(func(player): return player.bowling=="Pace"),code+" balanced playable XI")
	var main=load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	main.show_menu()
	main.show_teams("QUICK MATCH")
	main.get_child(0).change_league("IPL")
	main.get_child(0).confirm()
	var squad=main.get_child(0)
	check(squad.roster[0].name=="Ruturaj Gaikwad" and squad.xi.size()==11 and find_button(squad,"01  Ruturaj Gaikwad  (C)")!=null,"actual names displayed on XI selection")
	squad.confirm()
	var settings=main.get_child(0)
	settings.change(0,"overs")
	settings.finish()
	main.get_child(0).finish("Bat")
	var selection=main.match_selection.duplicate(true)
	selection.rules_test=true
	selection.settings.overs=1
	main.show_field(selection)
	var f=main.get_child(0)
	f.set_process(false)
	check(f.striker_title.text.contains("Ruturaj Gaikwad") and f.available_bowlers[0].get("published",false),"match HUD and opponent bowler use published names")
	f.start_delivery(0)
	f._process(0.1)
	var time=f.animation_time
	f.toggle_pause()
	await get_tree().process_frame
	check(f.paused and f.pause_overlay.visible and f.pause_overlay.color.a==1.0 and f.pause_overlay.size==Vector2(1280,720),"opaque full-screen pause menu")
	check(find_button(f.pause_overlay,"RESUME")!=null and find_button(f.pause_overlay,"SCORECARD")!=null and find_button(f.pause_overlay,"SETTINGS")!=null and find_button(f.pause_overlay,"EXIT TO MAIN MENU")!=null,"all four pause actions reachable")
	f._process(0.5)
	check(f.animation_time==time and f.score.balls==0,"pause freezes delivery")
	find_button(f.pause_overlay,"SCORECARD").pressed.emit()
	check(is_instance_valid(f.card_overlay) and has_label(f.card_overlay,"Ruturaj Gaikwad") and f.paused,"paused scorecard uses real player name")
	find_button(f.card_overlay,"CLOSE").pressed.emit()
	check(f.card_overlay==null and f.paused,"scorecard closes back to pause")
	find_button(f.pause_overlay,"SETTINGS").pressed.emit()
	check(f.settings_overlay!=null and has_label(f.settings_overlay,"SETTINGS") and f.paused,"settings open in paused match")
	find_button(f.settings_overlay,"BACK TO PAUSE MENU").pressed.emit()
	check(f.settings_overlay==null and f.pause_overlay!=null and f.paused,"settings returns to pause")
	find_button(f.pause_overlay,"EXIT TO MAIN MENU").pressed.emit()
	check(is_instance_valid(f.exit_dialog),"unfinished exit prompts confirmation")
	f.exit_dialog.canceled.emit()
	find_button(f.pause_overlay,"RESUME").pressed.emit()
	check(not f.paused and f.pause_overlay==null and f.animation_time==time,"resume preserves same delivery")
	f._process(f.delivery.arrival_at-0.04-f.delivery.elapsed)
	f.preview_shot(0)
	f._process(f.delivery.arrival_at)
	f._process(0.9)
	for i in range(5): ball(f,0)
	check(f.match_state.stage==R.Stage.BREAK,"first innings completed")
	f.start_preview()
	for i in range(6):
		if f.match_state.stage==R.Stage.FINISHED: break
		ball(f,-1)
	check(f.match_state.stage==R.Stage.FINISHED and f.result_menu_button.visible,"completed result has visible main menu action")
	f.start_preview()
	check(f.card_overlay!=null and find_button(f.card_overlay,"EXIT TO MAIN MENU")!=null,"result scorecard contains main menu action")
	find_button(f.card_overlay,"EXIT TO MAIN MENU").pressed.emit()
	check(main.screen=="menu","result exit returns to main page")
	main.show_field(selection)
	f=main.get_child(0)
	f.toggle_pause()
	find_button(f.pause_overlay,"EXIT TO MAIN MENU").pressed.emit()
	f.exit_dialog.confirmed.emit()
	check(main.screen=="menu","unfinished exit returns to main page after confirmation")
	var t=T.new()
	var legacy=selection.duplicate(true)
	legacy.playing_xi=S.demo_roster(selection.home).slice(0,11)
	t.create(legacy,123)
	var path="user://hotfix_roster_test.cfg"
	t.save(path)
	var migrated=T.new()
	check(migrated.load_saved(path) and migrated.data.playing_xi[0].name=="Ruturaj Gaikwad" and migrated.data.keeper==migrated.data.playing_xi[4].id,"legacy saved tournament migrates future playing XI")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("HOTFIX: ",checks-failures,"/",checks," PASS")
	get_tree().quit(0 if failures==0 else 1)
