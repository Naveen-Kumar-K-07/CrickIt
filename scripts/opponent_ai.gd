extends RefCounted
## Gameplay tuning only. No real-world player statistics are implied.
const Batting = preload("res://scripts/batting_engine.gd")
const DIFFICULTIES = {"Easy":-0.12,"Medium":0.0,"Hard":0.12,"Expert":0.22}
static func level(difficulty: String) -> float:
	return float(DIFFICULTIES.get(difficulty,0.0))

static func batting_decision(player: Dictionary, bowler: Dictionary, length: int, difficulty: String, required_rate: float, free_hit: bool, random: RandomNumberGenerator) -> Dictionary:
	var timing = clampf(float(player.get("timing",70))/100.0,0.0,1.0)
	var technique = clampf(float(player.get("technique",70))/100.0,0.0,1.0)
	var bowling_skill = clampf(float(bowler.get("skill",70))/100.0,0.0,1.0)
	var speed = clampf((float(bowler.get("pace",110))-100.0)/60.0,-0.6,1.0)
	var aggression = clampf((required_rate-7.0)/15.0,0.0,0.45) + (0.16 if free_hit else 0.0)
	var correct_chance = clampf(0.50+technique*0.36+level(difficulty)-bowling_skill*0.08-aggression*0.12,0.25,0.98)
	var shot = length
	if random.randf()>correct_chance:
		shot = (length+random.randi_range(1,2))%3
	var quality = random.randfn(0.34+timing*0.50+level(difficulty)-bowling_skill*0.15-speed*0.09+aggression*0.13,0.21+aggression*0.12)
	var zone = clampi(floori(quality*5.0),0,4)
	# Convert chosen raw zone into a contact-relative timing that uses the same meter.
	var windows: Array = Batting.WINDOWS.get(difficulty,Batting.WINDOWS["Medium"])
	var low = 0.0 if zone==4 else float(windows[zone])
	var high = float(windows[0])+0.24 if zone==0 else float(windows[zone-1])
	return {"shot":shot,"zone":zone,"remaining":lerpf(low,high,0.5)}

static func choose_bowler(players: Array, innings, random: RandomNumberGenerator) -> int:
	var best = -1
	var best_value = -INF
	for i in range(players.size()):
		var p: Dictionary = players[i]
		if not innings.can_bowl(str(p.id)):
			continue
		var stats: Dictionary = innings.bowling_stats[str(p.id)]
		var value = float(p.get("skill",70)) - float(stats.balls)*0.65 + random.randf_range(0.0,9.0)
		if value>best_value:
			best_value=value
			best=i
	return best

static func bowling_decision(bowler: Dictionary, difficulty: String, history: Array, random: RandomNumberGenerator) -> Dictionary:
	var choices = [0,1,2]
	var intended: int = choices[random.randi_range(0,2)]
	if history.size()>=2 and int(history[-1].get("length",-1))==int(history[-2].get("length",-2)):
		if intended==int(history[-1].get("length",-1)):
			intended=(intended+random.randi_range(1,2))%3
	var skill = clampf(float(bowler.get("skill",70))/100.0,0.0,1.0)
	var spread = clampf(0.25-skill*0.12-level(difficulty)*0.24,0.055,0.36)
	var accuracy = clampf(random.randfn(0.5,spread),0.0,1.0)
	var result = accuracy_result(intended,accuracy,difficulty,false)
	result["accuracy"]=accuracy
	return result

static func accuracy_window(difficulty: String) -> float:
	return float({"Easy":0.24,"Medium":0.18,"Hard":0.13,"Expert":0.09}.get(difficulty,0.18))

static func accuracy_result(intended: int, position: float, difficulty: String, human: bool=true) -> Dictionary:
	var offset = clampf(position,0.0,1.0)-0.5
	var window = accuracy_window(difficulty) if human else 0.18
	var actual = intended
	var kind = "legal"
	var label = "ON TARGET"
	if offset <= -0.43:
		kind="wide"
		label="WIDE"
	elif offset >= 0.43:
		kind="no_ball"
		label="NO-BALL"
	elif absf(offset)>window:
		actual=clampi(intended+(1 if offset>0 else -1),0,2)
		label="LENGTH MISSED" if actual!=intended else "EDGE OF ZONE"
	return {"intended":intended,"length":actual,"kind":kind,"label":label,"accuracy":position}
