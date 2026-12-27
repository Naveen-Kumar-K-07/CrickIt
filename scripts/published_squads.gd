extends RefCounted
## Dated factual roster names, separate from fictional gameplay ratings.
const PATH = "res://data/current_squads.json"
static func snapshot() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var decoded = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return decoded if decoded is Dictionary else {}

static func team(code: String) -> Dictionary:
	return snapshot().get("teams",{}).get(code,{})
