extends RefCounted
## A dated published squad drives both team selection and match simulations.
## Roles are gameplay mappings, and ratings/speeds are simulated values.
const Published = preload("res://scripts/published_squads.gd")
const ROLES_PATH = "res://data/playable_roles.json"
static var role_data: Dictionary = {}

static func roster(team: String) -> Array:
	var record = Published.team(team)
	if record.is_empty():
		return demo_roster(team)
	if role_data.is_empty():
		var decoded = JSON.parse_string(FileAccess.get_file_as_string(ROLES_PATH))
		if decoded is Dictionary:
			role_data = decoded
	var names: Array = []
	var defaults: Array = role_data.get("default_xi",{}).get(team,[])
	for value in defaults + record.players:
		if value in record.players and value not in names:
			names.append(value)
	var players: Array = []
	for name_value in names:
		var name_text = str(name_value)
		var mapped = str(role_data.get("roles",{}).get(name_text,"UNK"))
		var role = "AR" if mapped in ["AP","AS"] else ("BOWL" if mapped in ["P","S"] else mapped)
		var bowling = "Pace" if mapped in ["P","AP"] else ("Spin" if mapped in ["S","AS"] else "None")
		var rating_seed = absi(name_text.hash())
		players.append({"id":team+":"+name_text,"name":name_text,"role":role,"timing":55+rating_seed%36,"technique":58+int(rating_seed/37)%34,"skill":0 if bowling=="None" else 60+int(rating_seed/97)%32,"bowling":bowling,"pace":0 if bowling=="None" else (85 if bowling=="Spin" else 125+rating_seed%5*5),"published":true})
	return players

## Explicit fallback for a team without a published squad (not for supported leagues).
static func demo_roster(team: String) -> Array:
	var players: Array = []
	for i in range(15):
		var role = "BAT" if i < 4 else ("WK" if i == 4 or i == 11 else ("AR" if i < 7 or i == 12 else "BOWL"))
		var bowling = "None" if role in ["BAT", "WK"] else ("Spin" if i % 3 == 0 else "Pace")
		players.append({"id":team+str(i+1),"name":team+" Player %02d" % (i+1),"role":role,"timing":55+(i*7)%36,"technique":58+(i*11)%34,"skill":0 if bowling=="None" else 60+(i*9)%32,"bowling":bowling,"pace":0 if bowling=="None" else (85 if bowling=="Spin" else 125+i%5*5),"published":false})
	return players
