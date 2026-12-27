extends RefCounted
## Offline custom tournament; fixture IDs and seed make CPU simulation reproducible.
const Catalog = preload("res://scripts/teams.gd")
const Squads = preload("res://scripts/squads.gd")
const Match = preload("res://scripts/match_rules.gd")
const AI = preload("res://scripts/opponent_ai.gd")
const Batting = preload("res://scripts/batting_engine.gd")
const VERSION = 1
var data: Dictionary = {}

func create(selection: Dictionary, seed_value: int = 1) -> bool:
	var league = str(selection.get("league",""))
	if not Catalog.LEAGUES.has(league): return false
	var teams: Array = []
	for t in Catalog.LEAGUES[league]: teams.append(str(t[0]))
	if str(selection.home) not in teams or selection.playing_xi.size()!=11: return false
	data = {"version":VERSION,"league":league,"user_team":str(selection.home),"teams":teams,"settings":selection.settings.duplicate(true),"playing_xi":selection.playing_xi.duplicate(true),"captain":selection.get("captain",""),"keeper":selection.get("keeper",""),"seed":seed_value,"fixtures":[],"stage":"league","champion":"","qualifiers":[]}
	var rotation=teams.duplicate()
	var legs=2 if league in ["IPL","SA20"] else 1
	for leg in range(legs):
		rotation=teams.duplicate()
		for round_idx in range(teams.size()-1):
			for j in range(teams.size()/2):
				var a: String=rotation[j]
				var b: String=rotation[rotation.size()-1-j]
				if (round_idx+j+leg)%2==1:
					var temp=a
					a=b
					b=temp
				add_fixture(a,b,"league",leg*(teams.size()-1)+round_idx+1)
			rotation.insert(1,rotation.pop_back())
	return true

func add_fixture(a: String,b: String,stage: String,round_no: int) -> void:
	data.fixtures.append({"id":data.fixtures.size()+1,"home":a,"away":b,"stage":stage,"round":round_no,"result":{},"cards":[]})

func team_name(code: String) -> String:
	for t in Catalog.LEAGUES[data.league]:
		if t[0]==code: return str(t[1])
	return code

func next_fixture() -> Dictionary:
	for f in data.get("fixtures",[]):
		if f.result.is_empty(): return f
	return {}

func is_user_fixture(f: Dictionary) -> bool:
	return not f.is_empty() and data.user_team in [f.home,f.away]

func make_selection(f: Dictionary, user_oriented: bool = true) -> Dictionary:
	var home: String=f.home
	var away: String=f.away
	if user_oriented and away==data.user_team:
		home=f.away
		away=f.home
	var s={"mode":"TOURNAMENT","league":data.league,"home":home,"away":away,"home_name":team_name(home),"away_name":team_name(away),"settings":data.settings.duplicate(true),"fixture_id":int(f.id),"playing_xi":lineup(home),"opponent_xi":lineup(away),"captain":data.captain,"keeper":data.keeper}
	return s

func lineup(code: String) -> Array:
	return data.playing_xi.duplicate(true) if code==data.user_team else Squads.roster(code).slice(0,11)

func standings() -> Array:
	var rows={}
	for code in data.teams:
		rows[code]={"team":code,"p":0,"w":0,"l":0,"t":0,"pts":0,"rf":0,"ra":0,"bf":0,"ba":0,"nrr":0.0}
	for f in data.fixtures:
		if f.stage!="league" or f.result.is_empty(): continue
		var a: Dictionary=rows[f.home]
		var b: Dictionary=rows[f.away]
		a.p+=1
		b.p+=1
		if f.result.winner=="":
			a.t+=1
			b.t+=1
			a.pts+=1
			b.pts+=1
		else:
			var winner: Dictionary=rows[f.result.winner]
			var loser: Dictionary=b if f.result.winner==f.home else a
			winner.w+=1
			winner.pts+=2
			loser.l+=1
		for card in f.cards:
			var batting: Dictionary=rows[card.batting_code]
			var bowling: Dictionary=rows[card.bowling_code]
			var balls: int=int(data.settings.overs)*6 if int(card.wickets)>=10 else int(card.balls)
			batting.rf+=int(card.runs)
			batting.bf+=balls
			bowling.ra+=int(card.runs)
			bowling.ba+=balls
	var result: Array=rows.values()
	for r in result:
		r.nrr=(6.0*r.rf/r.bf if r.bf>0 else 0.0)-(6.0*r.ra/r.ba if r.ba>0 else 0.0)
	result.sort_custom(func(a,b):
		if a.pts!=b.pts: return a.pts>b.pts
		if not is_equal_approx(a.nrr,b.nrr): return a.nrr>b.nrr
		if a.w!=b.w: return a.w>b.w
		return str(a.team)<str(b.team))
	return result

func type_label(stage: String) -> String:
	return {"league":"League","q1":"Qualifier 1","eliminator":"Eliminator","q2":"Qualifier 2","semi1":"Semi-final 1","semi2":"Semi-final 2","final":"Final"}.get(stage,stage)

func submit(fixture_id: int, snapshot: Dictionary) -> bool:
	var f=next_fixture()
	if f.is_empty() or int(f.id)!=fixture_id or int(snapshot.get("stage",-1))!=Match.Stage.FINISHED: return false
	var cards: Array=snapshot.get("innings",[])
	var result: Dictionary=snapshot.get("result",{}).duplicate(true)
	if cards.size()!=2 or not result.has("winner"): return false
	if cards[0].batting_code==cards[1].batting_code or cards[0].batting_code not in [f.home,f.away] or cards[1].batting_code not in [f.home,f.away]: return false
	if result.winner not in ["",f.home,f.away] or not cards[0].completed or not cards[1].completed: return false
	# In knockout ties, advance the higher league seed (no Super Over engine).
	if result.winner=="" and f.stage!="league":
		var a_idx=data.qualifiers.find(f.home)
		var b_idx=data.qualifiers.find(f.away)
		result.winner=f.home if a_idx<b_idx else f.away
		result.text="Tied • %s advances on league seed" % result.winner
		result.type="seed_tiebreak"
	f.result=result
	f.cards=[]
	for card in cards:
		var compact: Dictionary=card.duplicate(true)
		compact.erase("history")
		f.cards.append(compact)
	advance_stage()
	return true

func stage_fixture(stage: String) -> Dictionary:
	for f in data.fixtures:
		if f.stage==stage: return f
	return {}

func loser(f: Dictionary) -> String:
	return f.away if f.result.winner==f.home else f.home

func advance_stage() -> void:
	if not next_fixture().is_empty(): return
	if data.stage=="league":
		var table=standings()
		data.qualifiers=[]
		for i in range(4): data.qualifiers.append(table[i].team)
		var q: Array=data.qualifiers
		data.stage="playoffs"
		if data.league=="International":
			add_fixture(q[0],q[3],"semi1",0)
			add_fixture(q[1],q[2],"semi2",0)
		else:
			add_fixture(q[0],q[1],"q1",0)
			add_fixture(q[2],q[3],"eliminator",0)
	elif data.stage=="playoffs":
		if not stage_fixture("final").is_empty():
			data.champion=stage_fixture("final").result.winner
			data.stage="complete"
		elif data.league=="International":
			add_fixture(stage_fixture("semi1").result.winner,stage_fixture("semi2").result.winner,"final",0)
		elif stage_fixture("q2").is_empty():
			add_fixture(loser(stage_fixture("q1")),stage_fixture("eliminator").result.winner,"q2",0)
		else:
			add_fixture(stage_fixture("q1").result.winner,stage_fixture("q2").result.winner,"final",0)

func simulate_next(allow_user: bool = false) -> bool:
	var f=next_fixture()
	if f.is_empty() or (is_user_fixture(f) and not allow_user): return false
	var random=RandomNumberGenerator.new()
	random.seed=int(data.seed)+int(f.id)*104729
	var s=make_selection(f,false)
	s.toss={"batting_first":f.home if random.randi_range(0,1)==0 else f.away}
	var match_model=Match.new()
	match_model.setup(s)
	var guard=int(data.settings.overs)*6*2*10+100
	while match_model.stage!=Match.Stage.FINISHED and guard>0:
		guard-=1
		if match_model.stage==Match.Stage.BREAK:
			match_model.next_innings()
			continue
		var inn=match_model.current
		var bowl_idx=AI.choose_bowler(inn.bowling_players,inn,random)
		if bowl_idx<0: return false
		var bowler: Dictionary=inn.bowling_players[bowl_idx]
		var plan=AI.bowling_decision(bowler,"Medium",inn.history,random)
		var shot=AI.batting_decision(inn.players[inn.striker],bowler,int(plan.length),"Medium",inn.required_rate(),inn.free_hit,random)
		var outcome=Batting.resolve(int(plan.length),int(shot.shot),int(shot.zone))
		if match_model.record(outcome,str(bowler.id),str(plan.kind)).is_empty(): return false
	return submit(int(f.id),match_model.snapshot()) if match_model.stage==Match.Stage.FINISHED else false

func simulate_until_user() -> int:
	var count=0
	while not next_fixture().is_empty() and not is_user_fixture(next_fixture()):
		if not simulate_next(): break
		count+=1
	return count

func leaders(batting: bool) -> Array:
	var rows={}
	for f in data.fixtures:
		if f.result.is_empty(): continue
		for card in f.cards:
			var team: String=card.batting_code if batting else card.bowling_code
			var items: Array=card.batters if batting else card.bowlers.values()
			for p in items:
				var key=team+"|"+str(p.name)
				if not rows.has(key): rows[key]={"team":team,"name":p.name,"value":0,"balls":0,"runs":0}
				rows[key].value+=int(p.runs) if batting else int(p.wickets)
				rows[key].balls+=int(p.balls)
				rows[key].runs+=int(p.runs)
	var result: Array=rows.values()
	result.sort_custom(func(a,b):
		if a.value!=b.value: return a.value>b.value
		if a.runs!=b.runs and not batting: return a.runs<b.runs
		if a.balls!=b.balls: return a.balls<b.balls
		return str(a.name)<str(b.name))
	return result

func save(path: String) -> Error:
	if data.is_empty(): return ERR_INVALID_DATA
	var cfg=ConfigFile.new()
	cfg.set_value("tournament","data",data)
	var err=cfg.save(path+".tmp")
	if err!=OK: return err
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))

func load_saved(path: String) -> bool:
	var cfg=ConfigFile.new()
	if cfg.load(path)!=OK: return false
	var loaded=cfg.get_value("tournament","data",{})
	if not loaded is Dictionary or int(loaded.get("version",-1))!=VERSION: return false
	for key in ["league","user_team","settings","playing_xi","fixtures","stage","teams","seed","qualifiers","champion","captain","keeper"]:
		if not loaded.has(key): return false
	if not Catalog.LEAGUES.has(loaded.league) or loaded.user_team not in loaded.teams or loaded.playing_xi.size()!=11: return false
	data=loaded
	var all_legacy=true
	var legacy_names=Squads.demo_roster(str(data.user_team)).map(func(p): return p.name)
	for player in data.playing_xi:
		if player.name not in legacy_names:
			all_legacy=false
	if all_legacy:
		var real_xi=Squads.roster(str(data.user_team)).slice(0,11)
		if real_xi[0].get("published",false):
			data.playing_xi=real_xi
			data.captain=real_xi[0].id
			data.keeper=real_xi[4].id
	return true
