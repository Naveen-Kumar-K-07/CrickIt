extends RefCounted
const Session=preload("res://scripts/practice_session.gd")
var data={"version":1,"best":{},"history":[]}

func add(summary: Dictionary) -> bool:
	if not summary.get("complete",false): return false
	var key=Session.record_key(summary.config)
	var compact=summary.duplicate(true)
	compact.erase("entries")
	compact["date"]=Time.get_datetime_string_from_system()
	data.history.push_front(compact)
	if data.history.size()>30: data.history.resize(30)
	var best: Dictionary=data.best.get(key,{})
	var metric=Session.best_metric(compact)
	var improved=best.is_empty() or metric>Session.best_metric(best) or (metric==Session.best_metric(best) and int(compact.best_streak)>int(best.best_streak))
	if improved: data.best[key]=compact
	return improved

func best_for(config: Dictionary) -> Dictionary:
	return data.best.get(Session.record_key(config),{})

func save(path: String) -> Error:
	var cfg=ConfigFile.new()
	cfg.set_value("practice","data",data)
	var err=cfg.save(path+".tmp")
	if err!=OK: return err
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))

func load_saved(path: String) -> bool:
	var cfg=ConfigFile.new()
	if cfg.load(path)!=OK: return false
	var saved=cfg.get_value("practice","data",{})
	if not saved is Dictionary or int(saved.get("version",-1))!=1 or not saved.get("best") is Dictionary or not saved.get("history") is Array: return false
	data=saved
	return true
