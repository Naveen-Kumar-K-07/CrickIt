extends Node
const P=preload("res://scripts/practice_session.gd")
const Records=preload("res://scripts/practice_records.gd")
const B=preload("res://scripts/batting_engine.gd")
var checks=0
var failures=0
func check(ok: bool,desc: String) -> void:
	checks+=1
	if ok: print("PASS: ",desc)
	else:
		failures+=1
		push_error("FAIL: "+desc)

func _ready() -> void:
	var session=P.new()
	var config=P.defaults()
	config.attempts=6
	config.drill="Full"
	session.setup(config,1)
	check(session.target==0,"fixed full-length drill")
	check(session.record_batting(2,2,4,40).is_empty(),"reject delivery that does not match target")
	var e=session.record_batting(0,0,4,40)
	check(e.runs==6 and e.correct and e.perfect,"perfect front foot produces six")
	e=session.record_batting(0,2,4,40)
	check(not e.wicket and e.runs==0 and not e.correct,"wrong back foot gives a dot ball without a wicket")
	e=session.record_batting(0,-1,0,-1)
	check(not e.wicket and e.runs==0 and e.remaining_ms==-1,"missed shot is a dot ball")
	for n in range(3): session.record_batting(0,0,4,40)
	var s=session.summary()
	check(s.complete and s.attempts==6 and s.runs==24 and s.wickets==0,"drill ends at fixed number of attempts without wickets")
	check(s.successes==4 and s.best_streak==3 and s.perfect==5,"shot quality, timing and streak measured separately")
	check(session.record_batting(0,0,4,40).is_empty(),"no extra attempts after completion")
	var records=Records.new()
	check(records.add(s),"first complete session establishes personal best")
	check(not records.add(s),"equal result not a personal best")
	var incomplete=s.duplicate(true)
	incomplete.complete=false
	check(not records.add(incomplete) and records.data.history.size()==2,"incomplete drills not saved")
	var different=config.duplicate(true)
	different.difficulty="Hard"
	check(records.best_for(different).is_empty(),"personal best isolated by settings")
	var path="user://phase11_records_test.cfg"
	check(records.save(path)==OK,"practice file saved")
	var loaded=Records.new()
	check(loaded.load_saved(path) and loaded.data==records.data,"practice records reload")
	check(records.save(path)==OK,"practice save can overwrite")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	config.mode="Bowling"
	config.drill="Good"
	session.setup(config,2)
	var proposed=B.resolve(1,1,0)
	e=session.record_bowling(1,0.5,proposed)
	check(e.correct and not e.wicket and e.accuracy==1.0,"accurate target delivery without a wicket")
	e=session.record_bowling(0,0.5,proposed)
	check(not e.correct and e.perfect and not e.landed,"accurate release on wrong target not counted")
	e=session.record_bowling(1,0.01,proposed)
	check(e.kind=="wide" and e.total==1 and not e.wicket,"wide costs attempt and cannot take wicket")
	e=session.record_bowling(1,0.99,proposed)
	check(e.kind=="no_ball" and e.total==1 and not e.wicket,"no-ball costs attempt and cannot take wicket")
	e=session.record_bowling(1,0.5,proposed)
	check(not e.wicket,"next legal attempt has no wicket scoring")
	e=session.record_bowling(1,0.5,proposed)
	s=session.summary()
	check(s.complete and s.attempts==6 and s.legal==4 and s.successes==3 and s.wickets==0,"bowling stats aggregate as independent attempts")
	check(s.accuracy==67 and s.best_streak==2,"release accuracy and streak")
	config.drill="Mixed"
	config.attempts=36
	session.setup(config,42)
	var targets=[]
	for n in range(36):
		targets.append(session.target)
		session.record_bowling(session.target,0.5,proposed)
	check(targets.has(0) and targets.has(1) and targets.has(2),"mixed target drill includes all lengths")
	check(session.summary().successes==36,"mixed drill all hits counted")
	print("PHASE 11 PRACTICE: ",checks-failures,"/",checks," PASS")
	get_tree().quit(0 if failures==0 else 1)
