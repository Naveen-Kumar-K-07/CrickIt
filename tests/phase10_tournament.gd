extends Node
const T=preload("res://scripts/tournament_engine.gd")
const S=preload("res://scripts/squads.gd")
const R=preload("res://scripts/match_rules.gd")
var checks=0
var errors=0
func check(ok: bool, message: String) -> void:
	checks+=1
	if ok: print("PASS: ",message)
	else:
		errors+=1
		push_error("FAIL: "+message)
func selection(league: String,team: String,overs: int=1) -> Dictionary:
	return {"league":league,"home":team,"playing_xi":S.roster(team).slice(0,11),"settings":{"overs":overs,"difficulty":"Medium","pitch":"Flat","time":"Day","stadium":"Mumbai","shot_assist":true},"captain":team+"1","keeper":team+"5"}
func _ready() -> void:
	for item in [["IPL","CSK",90,4],["BBL","SIX",28,4],["SA20","MICT",30,4],["International","IND",45,3]]:
		var t=T.new()
		check(t.create(selection(item[0],item[1]),78),"create "+item[0])
		check(t.data.fixtures.size()==item[2],"correct league fixtures "+item[0])
		var games={}
		var round_teams={}
		var user_games=0
		for f in t.data.fixtures:
			var pair=[f.home,f.away]
			pair.sort()
			var key="|".join(pair)
			games[key]=int(games.get(key,0))+1
			if not round_teams.has(f.round): round_teams[f.round]=[]
			round_teams[f.round].append(f.home)
			round_teams[f.round].append(f.away)
			if t.is_user_fixture(f): user_games+=1
		var valid=true
		for v in round_teams.values():
			if v.size()!=t.data.teams.size() or Array(v).size()!=Array(v).reduce(func(a,b): 
				if not b in a: a.append(b)
				return a,[]).size(): valid=false
		check(valid,"no team plays twice in a round "+item[0])
		var legs=2 if item[0] in ["IPL","SA20"] else 1
		check(games.size()==t.data.teams.size()*(t.data.teams.size()-1)/2 and games.values().all(func(n): return n==legs),"all pairs appear correct number of times "+item[0])
		check(user_games==(t.data.teams.size()-1)*legs,"user fixture count "+item[0])
		var guard=0
		while not t.next_fixture().is_empty() and guard<150:
			if not t.simulate_next(true): break
			guard+=1
		check(t.data.stage=="complete" and t.data.champion in t.data.teams,"complete tournament and champion "+item[0])
		check(guard==item[2]+item[3],"correct playoff count "+item[0])
		var table=t.standings()
		check(table.all(func(r): return r.p==(t.data.teams.size()-1)*legs),"playoffs excluded from league standings "+item[0])
		check(table.reduce(func(a,r): return a+r.pts,0)==item[2]*2,"points conservation "+item[0])
		check(not t.leaders(true).is_empty() and not t.leaders(false).is_empty(),"leaderboards populated "+item[0])
		var total_bat=t.leaders(true).reduce(func(a,r): return a+r.value,0)
		var total_wickets=t.leaders(false).reduce(func(a,r): return a+r.value,0)
		var actual_runs=0
		var actual_wickets=0
		for f in t.data.fixtures:
			for card in f.cards:
				actual_runs+=int(card.runs)-int(card.extras.wide)-int(card.extras.no_ball)
				actual_wickets+=int(card.wickets)
		check(total_bat==actual_runs and total_wickets==actual_wickets,"leaderboards reconcile with scorecards "+item[0])
	# Persistence and exact NRR using an all-out synthetic scorecard.
	var t=T.new()
	t.create(selection("SA20","MICT",2),123)
	var f=t.next_fixture()
	check(t.is_user_fixture(f),"first match belongs to user")
	check(not t.simulate_next(),"normal simulation won't skip user match")
	var one={"batting_code":f.home,"bowling_code":f.away,"runs":12,"wickets":10,"balls":10,"completed":true,"batters":[],"bowlers":{}}
	var two={"batting_code":f.away,"bowling_code":f.home,"runs":13,"wickets":0,"balls":6,"completed":true,"batters":[],"bowlers":{}}
	var snap={"stage":R.Stage.FINISHED,"innings":[one,two],"result":{"winner":f.away,"text":"Test result","type":"wickets","margin":10}}
	check(not t.submit(int(f.id)+1,snap),"reject incorrect fixture ID")
	check(t.submit(int(f.id),snap),"accept completed user scorecard")
	check(not t.submit(int(f.id),snap),"reject duplicate result")
	var rr: Array=t.standings()
	check(is_equal_approx(rr[0].nrr,7.0) and rr[0].pts==2,"NRR uses full 12-ball quota for all-out score")
	var save_path="user://phase10_test.cfg"
	check(t.save(save_path)==OK,"save tournament")
	var restored=T.new()
	check(restored.load_saved(save_path) and restored.data==t.data,"load save roundtrip")
	check(t.simulate_next() and restored.simulate_next() and t.data==restored.data,"seeded CPU replay after resume")
	check(t.save(save_path)==OK,"overwrite saved progress")
	check(restored.load_saved(save_path) and restored.data==t.data,"overwritten progress restores")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	# A knockout tie advances higher league seed; league ties award one each.
	var tie=T.new()
	tie.create(selection("International","IND"),99)
	var tie_fixture: Dictionary=tie.next_fixture()
	var c1={"batting_code":tie_fixture.home,"bowling_code":tie_fixture.away,"runs":15,"wickets":0,"balls":6,"completed":true,"batters":[],"bowlers":{}}
	var c2={"batting_code":tie_fixture.away,"bowling_code":tie_fixture.home,"runs":15,"wickets":0,"balls":6,"completed":true,"batters":[],"bowlers":{}}
	var tie_snap={"stage":R.Stage.FINISHED,"innings":[c1,c2],"result":{"winner":"","type":"tie","text":"Match tied","margin":0}}
	check(tie.submit(int(tie_fixture.id),tie_snap) and tie.standings()[0].pts==1 and tie.standings()[1].pts==1,"league tie splits points")
	while tie.data.stage=="league":
		if not tie.simulate_next(true): break
	var knockout: Dictionary=tie.next_fixture()
	check(knockout.stage=="semi1","international creates semifinals")
	c1.batting_code=knockout.home
	c1.bowling_code=knockout.away
	c2.batting_code=knockout.away
	c2.bowling_code=knockout.home
	check(tie.submit(int(knockout.id),tie_snap) and knockout.result.winner==tie.data.qualifiers[0],"knockout tie advances higher seed")
	var long_match=T.new()
	long_match.create(selection("International","IND",50),12)
	check(long_match.simulate_next(true),"CPU supports configured 50-over match")
	var gui=preload("res://scripts/tournament_screen.gd").new()
	gui.tournament=t
	add_child(gui)
	for tab in range(4):
		gui.change_tab(tab)
		check(gui.root.get_child_count()>0,"dashboard tab %d renders" % tab)
	gui.queue_free()
	print("PHASE 10 TOURNAMENT: ",checks-errors,"/",checks," PASS")
	get_tree().quit(0 if errors==0 else 1)
