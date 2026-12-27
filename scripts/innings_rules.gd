extends RefCounted
## Limited-overs scoring. The batting meter supplies a shot outcome; this
## model determines whether it is legal and what enters the scorecard.
var players: Array=[]
var bowling_players: Array=[]
var stats: Array=[]
var bowling_stats: Dictionary={}
var balls=0
var runs=0
var wickets=0
var striker=0
var non_striker=1
var next_batter=2
var replacement_slot=-1
var replacement_index=-1
var max_balls=6
var target=0
var extras={"wide":0,"no_ball":0}
var history: Array=[]
var last_over: Array=[]
var completed=false
var free_hit=false
var active_bowler=""
var previous_bowler=""
var max_overs_per_bowler=1
var quota_extra_slots=0
var base_quota=0
var batting_code=""
var bowling_code=""

func setup(xi: Array,opposition: Array,overs: int,bat_code: String,bowl_code: String,chase_target: int=0) -> void:
	players=xi.duplicate(true)
	bowling_players=opposition.duplicate(true)
	batting_code=bat_code
	bowling_code=bowl_code
	max_balls=maxi(1,overs)*6
	target=chase_target
	base_quota=int(maxi(1,overs)/5)
	quota_extra_slots=maxi(1,overs)%5
	max_overs_per_bowler=ceili(float(maxi(1,overs))/5.0)
	stats.clear()
	bowling_stats.clear()
	for p in players:
		stats.append({"name":str(p.name),"runs":0,"balls":0,"fours":0,"sixes":0,"out":false,"dismissal":""})
	for p in bowling_players:
		if str(p.get("bowling","None")) in ["Pace","Spin"] and float(p.get("pace",0))>0:
			bowling_stats[str(p.id)]={"name":str(p.name),"balls":0,"runs":0,"wickets":0,"wides":0,"no_balls":0,"maidens":0,"over_runs":0}
	balls=0
	runs=0
	wickets=0
	striker=0
	non_striker=1
	next_batter=2
	replacement_slot=-1
	replacement_index=-1
	extras={"wide":0,"no_ball":0}
	history.clear()
	last_over.clear()
	completed=players.size()<2 or bowling_stats.is_empty()
	free_hit=false
	active_bowler=""
	previous_bowler=""

func can_bowl(id: String) -> bool:
	if completed or not bowling_stats.has(id):
		return false
	if active_bowler!="":
		return active_bowler==id
	if id==previous_bowler:
		return false
	var already=int(bowling_stats[id].balls)
	if already>=max_overs_per_bowler*6:
		return false
	if quota_extra_slots>0 and already>=base_quota*6:
		var extras_used=0
		for other in bowling_stats:
			if other!=id and int(bowling_stats[other].balls)>base_quota*6:
				extras_used+=1
		if extras_used>=quota_extra_slots:
			return false
	return true

func record(outcome: Dictionary,bowler_id: String,kind: String="legal") -> Dictionary:
	if not can_bowl(bowler_id) or kind not in ["legal","wide","no_ball"]:
		return {}
	var bat_runs=int(outcome.get("runs",0))
	var wicket=bool(outcome.get("wicket",false))
	if bat_runs not in [0,1,2,4,6] or (wicket and bat_runs!=0):
		return {}
	var was_free_hit=free_hit
	if active_bowler=="":
		active_bowler=bowler_id
		last_over.clear()
		bowling_stats[bowler_id].over_runs=0
	var f: Dictionary=bowling_stats[bowler_id]
	var legal=kind=="legal"
	var extra=0 if legal else 1
	if kind=="wide":
		bat_runs=0
	if not legal or free_hit:
		wicket=false
	var entry=outcome.duplicate(true)
	entry["kind"]=kind
	entry["runs"]=bat_runs
	entry["extras"]=extra
	entry["total"]=bat_runs+extra
	entry["wicket"]=wicket
	entry["free_hit"]=was_free_hit
	entry["bowler_id"]=bowler_id
	entry["batter_index"]=striker
	entry["ball_number"]=balls+(1 if legal else 0)
	entry["delivery_number"]=history.size()+1
	if legal:
		balls+=1
		f.balls+=1
		stats[striker].balls+=1
		free_hit=false
	elif kind=="wide":
		extras.wide+=1
		f.wides+=1
		entry["reason"]="Wide • +1 extra"
	else:
		extras.no_ball+=1
		f.no_balls+=1
		free_hit=true
		entry["reason"]="No-ball • +1 extra • free hit next"
	runs+=bat_runs+extra
	f.runs+=bat_runs+extra
	f.over_runs+=bat_runs+extra
	if bat_runs>0:
		stats[striker].runs+=bat_runs
		if bat_runs==4: stats[striker].fours+=1
		if bat_runs==6: stats[striker].sixes+=1
	if wicket:
		wickets+=1
		f.wickets+=1
		stats[striker].out=true
		stats[striker].dismissal="b "+str(f.name)
		if next_batter<players.size():
			striker=next_batter
			replacement_index=next_batter
			next_batter+=1
	elif bat_runs%2==1:
		swap_ends()
	if legal and was_free_hit and bool(outcome.get("wicket",false)):
		entry["reason"]="Free hit • dismissal cancelled"
	if not wicket and bat_runs==0:
		entry["final_zone"]=-1
	var token="W" if wicket else str(bat_runs)
	if kind=="wide": token="Wd"
	if kind=="no_ball": token="Nb"+("+"+str(bat_runs) if bat_runs else "")
	entry["token"]=token
	last_over.append(token)
	history.append(entry.duplicate(true))
	completed=balls>=max_balls or wickets>=players.size()-1 or (target>0 and runs>=target)
	if legal and balls%6==0:
		if f.over_runs==0: f.maidens+=1
		previous_bowler=active_bowler
		active_bowler=""
		if not completed: swap_ends()
	if wicket and not completed:
		replacement_slot=0 if striker==replacement_index else 1
	return entry

func choose_next_batter(index: int) -> bool:
	if replacement_slot<0 or index<replacement_index or index>=players.size(): return false
	# Swap only unused players and their untouched scorecard rows.
	var old_player=players[replacement_index]
	var old_stats=stats[replacement_index]
	players[replacement_index]=players[index]
	stats[replacement_index]=stats[index]
	players[index]=old_player
	stats[index]=old_stats
	replacement_slot=-1
	return true

func swap_ends() -> void:
	var old=striker
	striker=non_striker
	non_striker=old

func overs_text() -> String:
	return "%d.%d" % [balls/6,balls%6]

func batter_text(index: int) -> String:
	if index<0 or index>=stats.size(): return "—"
	var s: Dictionary=stats[index]
	return "%s   %d (%d)" % [s.name,s.runs,s.balls]

func required_runs() -> int:
	return maxi(0,target-runs) if target>0 else 0

func remaining_balls() -> int:
	return maxi(0,max_balls-balls)

func required_rate() -> float:
	return float(required_runs())*6.0/remaining_balls() if remaining_balls()>0 else 0.0

func current_rate() -> float:
	return float(runs)*6.0/balls if balls>0 else 0.0

func snapshot() -> Dictionary:
	return {"batting_code":batting_code,"bowling_code":bowling_code,"runs":runs,"wickets":wickets,"balls":balls,"overs":overs_text(),"extras":extras.duplicate(true),"batters":stats.duplicate(true),"bowlers":bowling_stats.duplicate(true),"history":history.duplicate(true),"target":target,"free_hit":free_hit,"completed":completed}
