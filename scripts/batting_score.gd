extends RefCounted
## Local batting challenge scoreboard. Phase 8 extends this into full matches.
var players: Array = []
var stats: Array = []
var balls = 0
var runs = 0
var wickets = 0
var striker = 0
var non_striker = 1
var next_batter = 2
var max_balls = 6
var history: Array = []
var last_over: Array = []
var completed = false

func setup(xi: Array,overs: int) -> void:
	players = xi.duplicate(true)
	stats.clear()
	for p in players:
		stats.append({"name":str(p.get("name","Player")),"runs":0,"balls":0,"fours":0,"sixes":0,"out":false})
	balls=0
	runs=0
	wickets=0
	striker=0
	non_striker=1
	next_batter=2
	max_balls=maxi(1,overs)*6
	history.clear()
	last_over.clear()
	completed=players.size()<2

func apply(result: Dictionary) -> bool:
	if completed:
		return false
	var r = int(result.get("runs",0))
	var wicket = bool(result.get("wicket",false))
	if r not in [0,1,2,4,6] or (wicket and r!=0) or (not wicket and r==0):
		return false
	if balls%6==0:
		last_over.clear()
	stats[striker].balls += 1
	balls += 1
	var entry = result.duplicate(true)
	entry["batter_index"] = striker
	entry["ball_number"] = balls
	history.append(entry)
	if wicket:
		wickets += 1
		stats[striker].out = true
		last_over.append("W")
		if next_batter<players.size():
			striker=next_batter
			next_batter+=1
	else:
		runs += r
		stats[striker].runs += r
		if r==4:
			stats[striker].fours+=1
		if r==6:
			stats[striker].sixes+=1
		last_over.append(str(r))
		if r%2==1:
			swap_ends()
	completed = balls>=max_balls or wickets>=players.size()-1
	if not completed and balls%6==0:
		swap_ends()
	return true

func swap_ends() -> void:
	var old = striker
	striker=non_striker
	non_striker=old

func overs_text() -> String:
	return "%d.%d" % [balls/6,balls%6]

func batter_text(index: int) -> String:
	if index<0 or index>=stats.size():
		return "—"
	var s: Dictionary = stats[index]
	return "%s   %d (%d)" % [s.name,s.runs,s.balls]
