extends Node
const Squads=preload("res://scripts/squads.gd")
const B=preload("res://scripts/batting_engine.gd")
var failures=0
var checks=0
var scene
func check(ok: bool,description: String) -> void:
	checks+=1
	if ok:
		print("PASS: ",description)
	else:
		failures+=1
		push_error("FAIL: "+description)

func delivery(length: int,shot: int,remaining: float) -> void:
	scene.start_delivery(length)
	scene._process(scene.delivery.arrival_at-remaining)
	if shot>=0:
		scene.preview_shot(shot)
	scene._process(scene.delivery.arrival_at)
	scene._process(0.9)

func _ready() -> void:
	scene=load("res://scenes/MatchGraphics.tscn").instantiate()
	scene.selection={"rules_test":true,"league":"International","home":"IND","away":"AUS","playing_xi":Squads.roster("IND").slice(0,11),"opponent_xi":Squads.roster("AUS").slice(0,11),"settings":{"overs":2,"difficulty":"Medium","pitch":"Flat","time":"Evening","shot_assist":true},"toss":{"batting_first":"IND"}}
	add_child(scene)
	scene.set_process(false)
	check(scene.shot_textures.size()==3,"three batting pose textures")
	check(scene.shot_textures[0]!=scene.stance_texture and scene.shot_textures[1]!=scene.stance_texture and scene.shot_textures[2]!=scene.stance_texture and scene.miss_texture!=scene.stance_texture,"independent shot and miss sprites loaded")
	scene.start_delivery(0)
	scene.preview_shot(0)
	check(scene.shot_index==-1,"shots rejected during run-up")
	scene._process(scene.delivery.arrival_at-0.04)
	check(scene.field.active_score==4,"visible meter enters perfect zone before contact")
	scene.preview_shot(0)
	scene.preview_shot(2)
	check(scene.shot_index==0 and scene.shot_zone==4,"first shot locks input and timing")
	check(scene.batter.texture==scene.shot_textures[0],"correct front-foot animation pose")
	scene._process(scene.delivery.arrival_at)
	check(scene.result.runs==6 and scene.score.runs==6 and scene.field.active_score==4,"perfect front foot scores six and highlights 6")
	scene.start_delivery(0)
	check(scene.result_active and scene.score.balls==1,"cannot start next ball during result animation")
	scene.toggle_pause()
	scene._process(1.0)
	check(scene.result_active and scene.result_time==0,"pause freezes shot animation")
	scene.toggle_pause()
	scene._process(0.9)
	check(not scene.result_active and not scene.next_button.disabled,"next ball enabled after shot animation")
	delivery(2,0,0.04)
	check(scene.result.runs==2 and scene.result.penalty==2 and scene.field.active_score==2,"front foot against short ball loses two zones")
	delivery(0,2,0.04)
	check(scene.result.wicket and scene.result.penalty==-1 and scene.score.wickets==1 and scene.field.active_score==0,"back foot against full ball is automatically bowled")
	delivery(1,1,0.45)
	check(scene.result.runs==1 and scene.score.striker==1,"single rotates new batter strike")
	delivery(2,2,0.24)
	check(scene.result.runs==2 and scene.score.runs==11,"good timing scores two")
	delivery(1,1,0.13)
	check(scene.result.runs==4 and scene.score.runs==15 and scene.score.balls==6,"excellent timing scores four at over end")
	delivery(1,-1,0.20)
	check(scene.result.wicket and scene.score.wickets==2,"missed shot scores wicket")
	check(scene.score_title.text=="IND   15/2" and scene.over_title.text.begins_with("1.1"),"scoreboard tracks runs wickets and overs")
	check(scene.score.history.size()==7 and scene.score.last_over.size()==1,"one outcome recorded per legal ball")
	print("PHASE 7 PLAY: ",checks-failures,"/",checks," PASS")
	get_tree().quit(0 if failures==0 else 1)
