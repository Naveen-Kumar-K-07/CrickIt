extends RefCounted
## Independent drill scoring: no innings, quota, strike rotation or free-hit carryover.
const Batting = preload("res://scripts/batting_engine.gd")
const AI = preload("res://scripts/opponent_ai.gd")
const LENGTHS = ["FULL","GOOD","SHORT"]
const SPEEDS = {"Spin • 85 km/h":85,"Medium pace • 120 km/h":120,"Fast pace • 145 km/h":145}
const OPTIONS = {
	"mode":["Batting","Bowling"],
	"drill":["Mixed","Full","Good","Short"],
	"attempts":[6,12,24,36],
	"difficulty":["Easy","Medium","Hard","Expert"],
	"speed":["Spin • 85 km/h","Medium pace • 120 km/h","Fast pace • 145 km/h"],
	"pitch":["Hard","Flat","Green","Dry","Soft"],
	"shot_assist":[true,false]
}
var config: Dictionary={}
var entries: Array=[]
var target=0
var rng=RandomNumberGenerator.new()
var complete=false
var runs=0
var wickets=0
var correct=0
var perfect=0
var legal=0
var landings=0
var accuracy_total=0.0
var streak=0
var best_streak=0
var success_by_length=[0,0,0]
var attempts_by_length=[0,0,0]

static func defaults() -> Dictionary:
	return {"mode":"Batting","drill":"Mixed","attempts":12,"difficulty":"Medium","speed":"Medium pace • 120 km/h","pitch":"Flat","shot_assist":true}

static func validated(value: Dictionary) -> Dictionary:
	var c=defaults()
	for key in OPTIONS:
		if value.get(key,c[key]) in OPTIONS[key]:
			c[key]=value.get(key,c[key])
	return c

func setup(value: Dictionary, seed_value: int) -> void:
	config=validated(value)
	rng.seed=seed_value
	entries.clear()
	complete=false
	runs=0
	wickets=0
	correct=0
	perfect=0
	legal=0
	landings=0
	accuracy_total=0.0
	streak=0
	best_streak=0
	success_by_length=[0,0,0]
	attempts_by_length=[0,0,0]
	target=next_length()

func next_length() -> int:
	var fixed=["Full","Good","Short"].find(config.drill)
	return fixed if fixed>=0 else rng.randi_range(0,2)

func record_batting(length: int,shot: int,zone: int,remaining_ms: float) -> Dictionary:
	if complete or config.mode!="Batting" or length!=target or length<0 or length>2: return {}
	var o=Batting.resolve(length,shot,zone)
	# Training treats any would-be dismissal as a dot ball, never a wicket.
	if o.wicket:
		o.wicket=false
		o.reason="Missed shot • dot ball" if shot<0 else ("Wrong shot • dot ball" if shot!=length else "Poor timing • dot ball")
	var right=shot==length
	var timed=shot>=0 and int(o.raw_zone)==4
	o.kind="legal"
	o.total=o.runs
	o.target=target
	o.correct=right
	o.perfect=timed
	o.remaining_ms=remaining_ms if shot>=0 else -1.0
	o.coach="Use "+Batting.SHOT_NAMES[length]+" for "+LENGTHS[length].to_lower()+" length." if not right else ("Excellent timing." if timed else "Wait for the upper timing zones before striking.")
	runs+=int(o.runs)
	legal+=1
	correct+=int(right)
	perfect+=int(timed)
	add_entry(o,right and timed)
	return o

func record_bowling(intended: int,position: float,proposed: Dictionary) -> Dictionary:
	if complete or config.mode!="Bowling" or intended<0 or intended>2 or not is_finite(position): return {}
	var plan=AI.accuracy_result(intended,position,str(config.difficulty))
	var o=proposed.duplicate(true)
	o.wicket=false
	var is_legal=plan.kind=="legal"
	var release_good=absf(float(plan.accuracy)-0.5)<=AI.accuracy_window(str(config.difficulty))
	var lands=is_legal and int(plan.length)==target
	var success=lands and intended==target and release_good
	var accuracy=clampf(1.0-2.0*absf(float(plan.accuracy)-0.5),0.0,1.0)
	o.kind=plan.kind
	o.total=int(o.get("runs",0))+(0 if is_legal else 1)
	if plan.kind=="wide":
		o.runs=0
		o.total=1
		o.final_zone=-1
	if not is_legal:
		o.wicket=false
		if int(o.get("runs",0))==0: o.final_zone=-1
	o.target=target
	o.intended=intended
	o.length=plan.length
	o.correct=success
	o.perfect=release_good and is_legal
	o.accuracy=accuracy
	o.landed=lands
	o.coach="Target hit. Keep that release." if success else ("Choose "+LENGTHS[target].to_lower()+" length." if intended!=target else "Tap release nearer the green centre.")
	o.reason=str(plan.label)
	runs+=int(o.total)
	correct+=int(success)
	perfect+=int(o.perfect)
	legal+=int(is_legal)
	landings+=int(lands)
	accuracy_total+=accuracy
	add_entry(o,success)
	return o

func add_entry(entry: Dictionary,success: bool) -> void:
	var old_target=target
	entries.append(entry.duplicate(true))
	attempts_by_length[old_target]+=1
	success_by_length[old_target]+=int(success)
	streak=streak+1 if success else 0
	best_streak=maxi(best_streak,streak)
	complete=entries.size()>=int(config.attempts)
	if not complete: target=next_length()

func summary() -> Dictionary:
	var n=entries.size()
	return {"config":config.duplicate(true),"attempts":n,"complete":complete,"runs":runs,"wickets":wickets,"correct":correct,"perfect":perfect,"legal":legal,"landings":landings,"accuracy":roundi(100.0*accuracy_total/n) if n>0 else 0,"successes":int(success_by_length[0]+success_by_length[1]+success_by_length[2]),"best_streak":best_streak,"attempts_by_length":attempts_by_length.duplicate(),"success_by_length":success_by_length.duplicate(),"entries":entries.duplicate(true)}

static func record_key(c: Dictionary) -> String:
	return "%s|%s|%d|%s|%s|%s|%s" % [c.mode,c.drill,c.attempts,c.difficulty,c.speed,c.pitch,c.shot_assist]

static func best_metric(s: Dictionary) -> int:
	return int(s.runs) if s.config.mode=="Batting" else int(s.successes)
