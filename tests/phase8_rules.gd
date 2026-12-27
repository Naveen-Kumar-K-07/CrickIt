extends Node
const R=preload("res://scripts/match_rules.gd")
const I=preload("res://scripts/innings_rules.gd")
const S=preload("res://scripts/squads.gd")
const B=preload("res://scripts/batting_engine.gd")
var checks=0
var failures=0
func check(ok: bool,desc: String):
	checks+=1
	if ok: print("PASS: ",desc)
	else:
		failures+=1
		push_error("FAIL: "+desc)
func config(overs: int=1) -> Dictionary:
	return {"home":"IND","away":"AUS","playing_xi":S.roster("IND").slice(0,11),"opponent_xi":S.roster("AUS").slice(0,11),"settings":{"overs":overs},"toss":{"batting_first":"IND"}}
func outcome(runs: int=0,wicket: bool=false) -> Dictionary:
	return {"runs":runs,"wicket":wicket,"final_zone":[0,1,2,4,6].find(runs),"reason":"Test"}
func bowler(inn) -> String:
	for id in inn.bowling_stats:
		if inn.can_bowl(id): return id
	return ""
func ball(match_value,runs: int=0,wicket: bool=false,kind: String="legal") -> Dictionary:
	return match_value.record(outcome(runs,wicket),bowler(match_value.current),kind)
func _ready():
	var m=R.new()
	m.setup(config(2))
	var a=m.current
	var id=bowler(a)
	var other=""
	for key in a.bowling_stats:
		if key!=id:
			other=key
			break
	check(a.can_bowl(id) and a.can_bowl(other),"eligible bowlers at start")
	var e=ball(m,6,false,"wide")
	check(e.total==1 and e.runs==0 and a.balls==0 and a.runs==1 and a.extras.wide==1,"wide adds one without legal ball or bat runs")
	check(a.stats[0].balls==0 and a.stats[0].runs==0,"wide does not count as faced delivery")
	check(not a.can_bowl(other) and a.can_bowl(id),"bowler locked even after illegal first ball")
	e=ball(m,4,false,"no_ball")
	check(e.total==5 and a.balls==0 and a.runs==6 and a.stats[0].runs==4 and a.free_hit,"no-ball plus bat runs and free hit")
	ball(m,0,false,"wide")
	check(a.free_hit and a.balls==0,"wide preserves free hit")
	ball(m,0,true,"no_ball")
	check(a.free_hit and a.wickets==0,"another no-ball preserves free hit and cancels dismissal")
	e=ball(m,0,true)
	check(not e.wicket and a.wickets==0 and not a.free_hit and a.balls==1 and e.final_zone==-1,"free hit cancels wicket and consumes legal ball")
	e=ball(m,0,true)
	check(e.wicket and a.wickets==1 and a.striker==2,"next normal legal ball dismisses batter")
	ball(m,1)
	check(a.striker==1 and a.non_striker==2,"single rotates strike")
	ball(m,2)
	ball(m,4)
	ball(m,1)
	check(a.balls==6 and a.striker==1 and a.previous_bowler==id and a.active_bowler=="","last-ball single swaps twice and over ends")
	check(not a.can_bowl(id) and a.can_bowl(other),"cannot bowl successive overs or exceed quota")
	check(a.bowling_stats[id].balls==6 and a.bowling_stats[id].wickets==1 and a.bowling_stats[id].wides==2 and a.bowling_stats[id].no_balls==2,"bowler legal balls and extras credited")
	check(a.runs==a.stats[0].runs+a.stats[1].runs+a.stats[2].runs+a.extras.wide+a.extras.no_ball,"team total reconciles bat runs and extras")
	for n in range(6): ball(m,0)
	check(m.stage==R.Stage.BREAK and a.completed and a.balls==12,"first innings ends at over limit")
	check(m.record(outcome(6),other).is_empty(),"no recording during innings break")
	check(m.next_innings() and m.stage==R.Stage.SECOND and m.current.target==a.runs+1,"second innings uses first total plus one")
	check(m.current.batting_code=="AUS" and m.current.bowling_code=="IND","roles switch")
	check(m.current.balls==0 and m.current.runs==0 and not m.current.free_hit,"new innings resets state")
	check(is_equal_approx(m.current.required_rate(),float(a.runs+1)/2.0),"required rate uses remaining legal balls")
	var first_total=int(a.runs)
	while m.stage==R.Stage.SECOND:
		ball(m,6)
	check(m.stage==R.Stage.FINISHED and m.result.winner=="AUS" and m.result.type=="wickets" and m.result.margin==10,"chase succeeds immediately and reports wickets")
	check(m.current.runs>first_total and m.current.balls<12,"chase can finish early")
	check(not m.next_innings() and ball(m,6).is_empty(),"match cannot progress beyond finish")
	var snap=m.snapshot()
	check(snap.innings.size()==2 and snap.result.winner=="AUS","two scorecards and result exported")
	var tie=R.new()
	tie.setup(config())
	for i in range(6): ball(tie,1)
	tie.next_innings()
	for i in range(6): ball(tie,1)
	check(tie.result.type=="tie" and tie.result.margin==0,"equal completed totals are a tie")
	var defense=R.new()
	defense.setup(config())
	for i in range(6): ball(defense,2)
	defense.next_innings()
	for i in range(6): ball(defense,1)
	check(defense.result.type=="runs" and defense.result.margin==6 and defense.result.winner=="IND","defending win uses run margin")
	var allout=R.new()
	allout.setup(config(20))
	for i in range(10): ball(allout,0,true)
	check(allout.stage==R.Stage.BREAK and allout.current.wickets==10 and allout.current.balls==10,"first innings ends all out")
	allout.next_innings()
	ball(allout,0,false,"wide")
	check(allout.stage==R.Stage.FINISHED and allout.current.balls==0 and allout.result.type=="wickets","winning wide ends chase even without a legal ball")
	var quota=R.new()
	quota.setup(config(7))
	var inn=quota.current
	for i in range(42):
		var selected=bowler(inn)
		if selected=="": break
		quota.record(outcome(),selected)
	var max_count=0
	var valid=true
	for key in inn.bowling_stats:
		var count=int(inn.bowling_stats[key].balls)
		if count>6: max_count+=1
		if count>12: valid=false
	check(inn.balls==42 and max_count<=2 and valid,"seven-over quota: at most two bowlers may bowl two overs")
	check(inn.bowling_stats.values().size()>=5,"eligible bowling squad")
	var one=R.new()
	one.setup(config(1))
	var invalid=one.record(outcome(3),bowler(one.current))
	check(invalid.is_empty() and one.current.history.is_empty(),"invalid outcome rejected atomically")
	check(one.record(outcome(), "not-a-bowler").is_empty(),"unknown bowler rejected")
	print("PHASE 8 RULES: ",checks-failures,"/",checks," PASS")
	get_tree().quit(0 if failures==0 else 1)
