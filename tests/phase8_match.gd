extends Node
const S=preload("res://scripts/squads.gd")
const R=preload("res://scripts/match_rules.gd")
var scene
var checks=0
var failures=0
func check(ok: bool,desc: String):
	checks+=1
	if ok: print("PASS: ",desc)
	else:
		failures+=1
		push_error("FAIL: "+desc)
func complete_delivery(length: int,shot: int,call: int=0):
	scene.call_picker.select(call)
	scene.start_delivery(length)
	scene._process(scene.delivery.arrival_at-0.04)
	if scene.batting and shot>=0:
		scene.preview_shot(shot)
	scene._process(scene.delivery.arrival_at)
	scene._process(0.9)
func _ready():
	scene=load("res://scenes/MatchGraphics.tscn").instantiate()
	scene.selection={"rules_test":true,"league":"International","home":"IND","away":"AUS","playing_xi":S.roster("IND").slice(0,11),"opponent_xi":S.roster("AUS").slice(0,11),"settings":{"overs":1,"difficulty":"Medium","pitch":"Flat","time":"Evening","shot_assist":true},"toss":{"batting_first":"IND"}}
	add_child(scene)
	scene.set_process(false)
	complete_delivery(0,2,2)
	check(scene.result.kind=="no_ball" and scene.score.runs==1 and scene.score.free_hit and scene.score.balls==0,"no-ball rule control credits extra")
	complete_delivery(0,2)
	check(not scene.result.wicket and scene.score.balls==1 and scene.field.active_score==-1,"free hit prevents automatic bowled dismissal")
	complete_delivery(1,1,1)
	check(scene.score.runs==2 and scene.score.balls==1,"wide rule control adds extra without counting ball")
	for j in range(5): complete_delivery(0,0)
	check(scene.match_state.stage==R.Stage.BREAK and scene.score.runs==32 and scene.next_button.text=="NEXT\nINNINGS","first innings completes with correct total")
	scene.start_preview()
	check(not scene.batting and scene.score.target==33 and scene.batting_code=="AUS","second innings swaps to bowling and sets target")
	check(scene.buttons[0].text=="FULL\nLENGTH" and scene.chase_title.text.contains("Target 33"),"bowling buttons and chase HUD update")
	check(scene.score.runs==0 and scene.score.history.is_empty(),"second innings starts fresh")
	for j in range(6): complete_delivery(j%3,-1)
	check(scene.match_state.stage==R.Stage.FINISHED and scene.match_state.result.winner=="IND","scripted opponent completes scored innings")
	check(scene.next_button.text=="RESULTS" and scene.score.balls==6,"results action after match finish")
	scene.start_preview()
	check(is_instance_valid(scene.card_overlay),"result opens full scorecard")
	check(scene.match_state.snapshot().innings.size()==2,"full scorecard has both innings")
	scene.card_overlay.queue_free()
	scene.card_overlay=null
	# New match: opponent bats first after toss, then the human chases.
	var reverse=load("res://scenes/MatchGraphics.tscn").instantiate()
	reverse.selection=scene.selection.duplicate(true)
	reverse.selection.toss.batting_first="AUS"
	add_child(reverse)
	reverse.set_process(false)
	scene.queue_free()
	scene=reverse
	check(not scene.batting and scene.batting_code=="AUS","bowl-first toss enters bowling innings")
	for j in range(6): complete_delivery(j%3,-1)
	check(scene.match_state.stage==R.Stage.BREAK,"bowl-first opponent innings ends")
	var target=int(scene.score.runs)+1
	scene.start_preview()
	check(scene.batting and scene.score.target==target and scene.buttons[0].text=="FRONT\nFOOT","bowl-first transitions to batting chase")
	while scene.match_state.stage==R.Stage.SECOND:
		complete_delivery(0,0)
	check(scene.match_state.stage==R.Stage.FINISHED and scene.match_state.result.winner=="IND","human completes chase after bowling first")
	print("PHASE 8 MATCH: ",checks-failures,"/",checks," PASS")
	get_tree().quit(0 if failures==0 else 1)
