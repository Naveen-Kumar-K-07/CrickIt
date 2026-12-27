extends Node
const B = preload("res://scripts/batting_engine.gd")
const Score = preload("res://scripts/batting_score.gd")
const Squads = preload("res://scripts/squads.gd")
var failures=0
var checks=0

func check(ok: bool,description: String) -> void:
	checks+=1
	if ok:
		print("PASS: ",description)
	else:
		failures+=1
		push_error("FAIL: "+description)

func _ready() -> void:
	var expected_penalties=[[0,1,-1],[1,0,1],[2,1,0]]
	var runs=[0,1,2,4,6]
	for length in range(3):
		for shot in range(3):
			for raw in range(5):
				var penalty: int=expected_penalties[length][shot]
				var expected=0 if penalty<0 else maxi(0,raw-penalty)
				var result=B.resolve(length,shot,raw)
				check(result.final_zone==expected and result.runs==runs[expected] and result.wicket==(expected==0) and result.penalty==penalty,"length %d shot %d raw %d yields zone %d" % [length,shot,raw,expected])
	for difficulty in B.WINDOWS:
		var w: Array=B.WINDOWS[difficulty]
		var samples=[float(w[0])+0.05,(w[0]+w[1])/2.0,(w[1]+w[2])/2.0,(w[2]+w[3])/2.0,w[3]/2.0]
		for n in range(5):
			check(B.timing_zone(samples[n],difficulty)==n,"%s timing zone %d" % [difficulty,n])
		for n in range(4):
			check(B.timing_zone(w[n],difficulty)==n+1,"%s exact boundary %d" % [difficulty,n])
	check(B.timing_zone(0.07,"Easy")==4 and B.timing_zone(0.07,"Expert")<4,"expert perfect window smaller")
	check(B.timing_zone(-0.01,"Easy")==0 and B.timing_zone(NAN,"Easy")==0,"late or invalid timing is poor")
	check(B.resolve(2,-1,4).wicket,"no shot results in wicket")
	var s=Score.new()
	s.setup(Squads.roster("IND").slice(0,11),2)
	var single=B.resolve(0,0,1)
	var two=B.resolve(1,1,2)
	var four=B.resolve(1,1,3)
	var six=B.resolve(2,2,4)
	var wicket=B.resolve(0,2,4)
	check(s.apply(single) and s.striker==1 and s.non_striker==0,"single rotates strike")
	check(s.apply(two) and s.striker==1,"two keeps strike")
	check(s.apply(four) and s.stats[1].fours==1 and s.stats[1].runs==6,"four updates individual statistics")
	check(s.apply(six) and s.stats[1].sixes==1 and s.runs==13,"six updates individual and team runs")
	check(s.apply(wicket) and s.striker==2 and s.wickets==1 and s.stats[1].out,"wicket introduces next batter")
	check(s.apply(single) and s.striker==2 and s.non_striker==0 and s.overs_text()=="1.0","single on sixth ball swaps twice")
	check(s.last_over.size()==6,"six legal deliveries recorded")
	s.apply(two)
	check(s.last_over.size()==1,"new over starts fresh ball history")
	for i in range(5):
		s.apply(two)
	check(s.completed and s.balls==12 and s.overs_text()=="2.0","configured overs terminate innings")
	check(not s.apply(six) and s.balls==12,"cannot score beyond innings limit")
	s.setup(Squads.roster("IND").slice(0,11),20)
	for i in range(10):
		s.apply(wicket)
	check(s.wickets==10 and s.completed and s.balls==10,"all out after tenth wicket")
	check(not s.apply(wicket),"cannot dismiss eleventh player")
	print("PHASE 7 BATTING RULES: ",checks-failures,"/",checks," PASS")
	get_tree().quit(0 if failures==0 else 1)
