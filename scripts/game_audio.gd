extends Node
## Audio routing is independent of cricket rules. All resources are optional
## at load time so audio-device failures never block gameplay.
const DIR="res://assets/audio/"
const TRACKS={"music":"theme.ogg","crowd":"crowd.ogg","click":"click.wav","bat":"bat.wav","bounce":"bounce.wav","stumps":"stumps.wav","cheer":"cheer.wav"}
var music: AudioStreamPlayer
var crowd: AudioStreamPlayer
var voices: Array[AudioStreamPlayer]=[]
var streams: Dictionary={}
var context="menu"
var field_owner: WeakRef
var field_paused=false
var played_events: Dictionary={}
var last_click=-1000
var active_loops={"music":false,"crowd":false}

func _ready() -> void:
	for name_value in ["Music","Effects","Crowd"]:
		if AudioServer.get_bus_index(name_value)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,name_value)
	for key in TRACKS:
		var path=DIR+str(TRACKS[key])
		if not ResourceLoader.exists(path): continue
		var stream=load(path) as AudioStream
		if stream!=null:
			if stream is AudioStreamOggVorbis and key in ["music","crowd"]: stream.loop=true
			streams[key]=stream
	music=make_player("Music")
	crowd=make_player("Crowd")
	for i in range(8): voices.append(make_player("Effects"))
	apply_preferences()
	get_tree().node_added.connect(on_node_added)

func make_player(bus_name: String) -> AudioStreamPlayer:
	var p=AudioStreamPlayer.new()
	p.bus=bus_name
	add_child(p)
	return p

func on_node_added(node: Node) -> void:
	if node is BaseButton:
		node.pressed.connect(ui_click)

func ui_click() -> void:
	var now=Time.get_ticks_msec()
	if now-last_click<45: return
	last_click=now
	play_effect("click",-10.0)

func apply_preferences() -> void:
	for name_value in ["Music","Effects","Crowd"]:
		var index=AudioServer.get_bus_index(name_value)
		if index<0: continue
		var volume=Profile.music_volume if name_value=="Music" else (Profile.effects_volume if name_value=="Effects" else Profile.crowd_volume)
		var factor=clampf(float(volume)*float(Profile.master_volume),0.0,1.0)
		AudioServer.set_bus_volume_db(index,linear_to_db(maxf(0.0001,factor)))
		AudioServer.set_bus_mute(index,not Profile.sound_enabled or factor<=0.0)
	refresh_context()

func set_context(value: String) -> void:
	context=value
	if value!="field":
		field_owner=null
		field_paused=false
	refresh_context()

func enter_field(owner: Node) -> void:
	field_owner=weakref(owner)
	field_paused=false
	context="field"
	refresh_context()

func leave_field(owner: Node) -> void:
	if field_owner!=null and field_owner.get_ref()==owner:
		set_context("menu")

func set_field_paused(owner: Node,value: bool) -> void:
	if field_owner==null or field_owner.get_ref()!=owner: return
	field_paused=value
	refresh_context()

func refresh_context() -> void:
	if not is_instance_valid(music) or not is_instance_valid(crowd): return
	if not Profile.sound_enabled:
		music.stop()
		crowd.stop()
		active_loops.music=false
		active_loops.crowd=false
		for v in voices: v.stop()
		return
	# The uploaded cinematic has its own audio; avoid overlapping menu music.
	set_loop(music,"music",context=="menu" and Profile.music_volume>0.0 and Profile.master_volume>0.0)
	set_loop(crowd,"crowd",context=="field" and not field_paused and Profile.crowd_volume>0.0 and Profile.master_volume>0.0)

func set_loop(p: AudioStreamPlayer,key: String,enabled: bool) -> void:
	active_loops[key]=enabled and streams.has(key)
	if DisplayServer.get_name()=="headless": return
	if not enabled or not streams.has(key):
		if p.playing: p.stop()
		return
	if p.playing and p.stream==streams[key]: return
	p.stream=streams[key]
	p.volume_db=-3.0 if key=="music" else -9.0
	p.play()

func play_effect(key: String, db: float=0.0) -> void:
	if not Profile.sound_enabled or Profile.master_volume<=0.0 or Profile.effects_volume<=0.0 or not streams.has(key): return
	played_events[key]=int(played_events.get(key,0))+1
	if DisplayServer.get_name()=="headless": return
	var player: AudioStreamPlayer
	for v in voices:
		if not v.playing:
			player=v
			break
	if player==null:
		player=voices[0]
		player.stop()
	player.stream=streams[key]
	player.volume_db=db
	player.play()

func delivery_feedback(result: Dictionary) -> void:
	var kind=str(result.get("kind","legal"))
	if kind=="wide": return
	if bool(result.get("wicket",false)):
		play_effect("stumps")
		play_effect("cheer",-9.0)
	elif int(result.get("runs",0))>0:
		play_effect("bat")
		if int(result.runs)>=4: play_effect("cheer",-5.0)


func stop_all() -> void:
	active_loops.music=false
	active_loops.crowd=false
	if is_instance_valid(music):
		music.stop()
		music.stream=null
	if is_instance_valid(crowd):
		crowd.stop()
		crowd.stream=null
	for v in voices:
		if is_instance_valid(v):
			v.stop()
			v.stream=null

func _exit_tree() -> void:
	stop_all()
