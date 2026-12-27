extends RefCounted
## One independent, deterministic adjudicator. All timing thresholds refer
## to seconds remaining before the ball arrives at the batter.
const RUNS = [0,1,2,4,6]
const ZONE_NAMES = ["Poor","Okay","Good","Excellent","Perfect"]
const SHOT_NAMES = ["Front foot","Good length","Back foot"]
# The highest scoring interval is deliberately the narrowest.
const WINDOWS = {
	"Easy":[0.72,0.46,0.26,0.115],
	"Medium":[0.60,0.35,0.19,0.085],
	"Hard":[0.49,0.28,0.15,0.060],
	"Expert":[0.42,0.23,0.115,0.045]
}
# Delivery rows: Full, Good, Short; shot columns: Front, Good, Back.
# -1 is automatic bowled, otherwise a number of timing zones to deduct.
const PENALTIES = [[0,1,-1],[1,0,1],[2,1,0]]

static func timing_zone(seconds_remaining: float,difficulty: String) -> int:
	if not is_finite(seconds_remaining) or seconds_remaining < 0.0:
		return 0
	var windows: Array = WINDOWS.get(difficulty,WINDOWS["Medium"])
	for i in range(4):
		if seconds_remaining > float(windows[i]):
			return i
	return 4

static func resolve(length: int,shot: int,raw_zone: int) -> Dictionary:
	var raw = clampi(raw_zone,0,4)
	var result = {"length":length,"shot":shot,"raw_zone":raw,"final_zone":0,"runs":0,"wicket":true,"penalty":0,"reason":"Missed delivery"}
	if length<0 or length>2 or shot<0 or shot>2:
		return result
	var penalty: int = PENALTIES[length][shot]
	if penalty<0:
		result.reason = "Bowled • back foot against full length"
		result.penalty = -1
		return result
	var final = maxi(0,raw-penalty)
	result.final_zone = final
	result.runs = RUNS[final]
	result.wicket = final==0
	result.penalty = penalty
	if final==0:
		result.reason = "Poor timing" if penalty==0 else "Wrong shot • timing reduced to wicket"
	elif penalty>0:
		result.reason = "Wrong shot • −%d zone%s" % [penalty,"s" if penalty>1 else ""]
	else:
		result.reason = ZONE_NAMES[raw]+" timing"
	return result
