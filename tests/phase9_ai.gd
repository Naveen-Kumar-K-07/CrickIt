extends Node
const AI=preload("res://scripts/opponent_ai.gd")
const B=preload("res://scripts/batting_engine.gd")
const S=preload("res://scripts/squads.gd")
const R=preload("res://scripts/match_rules.gd")
const Published=preload("res://scripts/published_squads.gd")
var checks=0
var failures=0
func check(ok: bool,desc: String) -> void:
	checks+=1
	if ok: print("PASS: ",desc)
	else:
		failures+=1
		push_error("FAIL: "+desc)
func finish_ball(scene) -> void:
	scene._process(scene.delivery.arrival_at)
	scene._process(0.9)
func _ready() -> void:
	var data: Dictionary=Published.snapshot()
	check(data.get("teams",{}).size()==34,"all 34 squad snapshots load from bundled JSON")
	check(Published.team("CSK").players.has("Ruturaj Gaikwad"),"IPL reference includes reported post-auction name")
	check(Published.team("THU").players.has("Tom Andrews") and not Published.team("THU").players.has("Ryan Hadley"),"BBL confirmed replacement applied")
	check(Published.team("IND").players.has("Shreyas Iyer"),"published India T20I squad loaded")
	check(not Published.team("PBKS").players.has("Marco Jansen"),"reported retired IPL player excluded")
	var team_screen=load("res://scripts/team_screen.gd").new()
	add_child(team_screen)
	var before=team_screen.get_child_count()
	team_screen.show_published()
	check(team_screen.get_child_count()==before+1,"published roster reference overlay opens")
	team_screen.queue_free()
	var rng=RandomNumberGenerator.new()
	rng.seed=909
	for d in ["Easy","Medium","Hard","Expert"]:
		var w=AI.accuracy_window(d)
		check(AI.accuracy_result(1,0.5,d).length==1,"center hits requested length "+d)
		check(AI.accuracy_result(1,0.5-w-0.01,d).length==0,"early accuracy miss changes to full "+d)
		check(AI.accuracy_result(1,0.5+w+0.01,d).length==2,"late accuracy miss changes to short "+d)
		check(AI.accuracy_result(1,0.01,d).kind=="wide","wide edge "+d)
		check(AI.accuracy_result(1,0.99,d).kind=="no_ball","no-ball edge "+d)
	check(AI.accuracy_window("Easy")>AI.accuracy_window("Expert"),"difficulty narrows accuracy window")
	var p={"timing":75,"technique":75}
	var bowler={"skill":75,"pace":140}
	var averages=[]
	for d in ["Easy","Medium","Hard","Expert"]:
		rng.seed=12345
		var runs=0
		var outs=0
		for n in range(2000):
			var choice=AI.batting_decision(p,bowler,n%3,d,0.0,false,rng)
			var outcome=B.resolve(n%3,int(choice.shot),int(choice.zone))
			runs+=int(outcome.runs)
			outs+=int(outcome.wicket)
		averages.append(float(runs)/2000)
		print(d," simulation: ",runs," runs, ",outs," wickets / 2000 model deliveries")
	check(averages[0]<averages[1] and averages[1]<averages[2] and averages[2]<averages[3],"opponent gets stronger at each difficulty")
	var scene=load("res://scenes/MatchGraphics.tscn").instantiate()
	scene.selection={"league":"International","home":"IND","away":"AUS","playing_xi":S.roster("IND").slice(0,11),"opponent_xi":S.roster("AUS").slice(0,11),"settings":{"overs":1,"difficulty":"Medium","pitch":"Flat","time":"Evening","shot_assist":true},"toss":{"batting_first":"AUS"}}
	add_child(scene)
	scene.set_process(false)
	scene.rng.seed=123
	check(not scene.batting and not scene.call_picker.visible and scene.aim_panel.visible,"normal bowling screen shows accuracy not test selector")
	scene.preview_shot(1)
	check(scene.aim_active and not scene.preview_active and scene.next_button.text=="RELEASE","length arms release meter")
	scene.toggle_pause()
	scene._process(0.5)
	check(scene.aim_elapsed==0.0,"pause freezes accuracy meter")
	scene.toggle_pause()
	scene._process(0.01)
	scene.start_preview()
	check(scene.preview_active and scene.delivery_kind=="wide","early release is wide")
	finish_ball(scene)
	check(scene.score.runs==1 and scene.score.balls==0 and scene.result.kind=="wide","wide updates extras and legal balls correctly")
	scene.preview_shot(1)
	scene._process(0.725)
	scene.start_preview()
	check(scene.delivery_kind=="no_ball","far edge releases no-ball")
	finish_ball(scene)
	check(scene.score.free_hit and scene.score.balls==0,"accuracy no-ball enables free hit")
	scene.preview_shot(1)
	scene._process(0.3625)
	scene.start_preview()
	check(scene.delivery_kind=="legal" and scene.length_index==1,"center release hits good length")
	finish_ball(scene)
	check(scene.score.balls==1 and not scene.score.free_hit and not scene.result.wicket,"legal free hit consumed and wicket suppressed")
	for n in range(5):
		scene.preview_shot(n%3)
		scene._process(0.3625)
		scene.start_preview()
		finish_ball(scene)
	check(scene.match_state.stage==R.Stage.BREAK,"real AI innings completes")
	scene.start_preview()
	check(scene.batting and not scene.aim_panel.visible and scene.bowler_picker.disabled,"batting innings uses AI bowler, hides accuracy UI")
	scene.start_preview()
	check(scene.preview_active and scene.delivery_plan.has("accuracy"),"opponent chooses length and accuracy automatically")
	scene._process(scene.delivery.arrival_at-0.04)
	scene.preview_shot(scene.length_index)
	finish_ball(scene)
	check(scene.score.history.size()==1 and scene.last_delivery.plan.has("intended"),"AI delivery and human batting resolved once")
	print("PHASE 9 AI: ",checks-failures,"/",checks," PASS")
	get_tree().quit(0 if failures==0 else 1)
