extends Node
const PATH = "user://profile.cfg"
var player_name: String = ""
var sound_enabled: bool = true
var master_volume: float=0.8
var music_volume: float=0.65
var effects_volume: float=0.8
var crowd_volume: float=0.45
var show_intro: bool=true
func _ready() -> void:
	var cfg = ConfigFile.new()
	if cfg.load(PATH) == OK:
		player_name = str(cfg.get_value("profile", "name", ""))
		sound_enabled = bool(cfg.get_value("settings", "sound", true))
		master_volume=clampf(float(cfg.get_value("settings","master_volume",0.8)),0,1)
		music_volume=clampf(float(cfg.get_value("settings","music_volume",0.65)),0,1)
		effects_volume=clampf(float(cfg.get_value("settings","effects_volume",0.8)),0,1)
		crowd_volume=clampf(float(cfg.get_value("settings","crowd_volume",0.45)),0,1)
		show_intro=bool(cfg.get_value("settings","show_intro",true)) if int(cfg.get_value("settings","intro_revision",0)) >= 2 else true
func save_profile() -> Error:
	var cfg = ConfigFile.new()
	cfg.set_value("profile", "name", player_name)
	cfg.set_value("settings", "sound", sound_enabled)
	cfg.set_value("settings","master_volume",master_volume)
	cfg.set_value("settings","music_volume",music_volume)
	cfg.set_value("settings","effects_volume",effects_volume)
	cfg.set_value("settings","crowd_volume",crowd_volume)
	cfg.set_value("settings","show_intro",show_intro)
	cfg.set_value("settings","intro_revision",2)
	return cfg.save(PATH)
