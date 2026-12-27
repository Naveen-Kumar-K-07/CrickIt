extends RefCounted
const Innings = preload("res://scripts/innings_rules.gd")
enum Stage { FIRST, BREAK, SECOND, FINISHED }
var stage: int=Stage.FIRST
var config: Dictionary={}
var innings: Array=[]
var current
var result: Dictionary={}
var first_code=""
var second_code=""

func setup(selection: Dictionary) -> void:
	config=selection.duplicate(true)
	first_code=str(config.toss.batting_first)
	second_code=str(config.away) if first_code==str(config.home) else str(config.home)
	stage=Stage.FIRST
	innings.clear()
	result.clear()
	make_innings(first_code,second_code,0)

func xi(code: String) -> Array:
	return config.playing_xi if code==str(config.home) else config.opponent_xi

func make_innings(bat_code: String,bowl_code: String,target: int) -> void:
	current=Innings.new()
	current.setup(xi(bat_code),xi(bowl_code),int(config.settings.overs),bat_code,bowl_code,target)
	innings.append(current)

func record(outcome: Dictionary,bowler_id: String,kind: String="legal") -> Dictionary:
	if stage not in [Stage.FIRST,Stage.SECOND]:
		return {}
	var entry: Dictionary=current.record(outcome,bowler_id,kind)
	if entry.is_empty(): return entry
	if current.completed:
		if stage==Stage.FIRST:
			stage=Stage.BREAK
		else:
			stage=Stage.FINISHED
			finish()
	return entry

func next_innings() -> bool:
	if stage!=Stage.BREAK:
		return false
	make_innings(second_code,first_code,int(innings[0].runs)+1)
	stage=Stage.SECOND
	return true

func finish() -> void:
	var first=innings[0]
	var second=innings[1]
	if second.runs>first.runs:
		var remaining: int=second.players.size()-1-second.wickets
		result={"winner":second_code,"type":"wickets","margin":remaining,"text":"%s won by %d wicket%s" % [second_code,remaining,"" if remaining==1 else "s"]}
	elif first.runs>second.runs:
		var margin: int=first.runs-second.runs
		result={"winner":first_code,"type":"runs","margin":margin,"text":"%s won by %d run%s" % [first_code,margin,"" if margin==1 else "s"]}
	else:
		result={"winner":"","type":"tie","margin":0,"text":"Match tied"}

func snapshot() -> Dictionary:
	var cards: Array=[]
	for i in innings: cards.append(i.snapshot())
	return {"stage":stage,"result":result.duplicate(true),"innings":cards}
