extends Node2D
## Standalone landscape cinematic. Set next_scene in the Inspector to your menu.
signal intro_finished
@export_file("*.tscn") var next_scene: String = ""
@export var duration: float = 8.5
var clock: float = 0.0
var finished: bool = false
var impact_played: bool = false
var audio: AudioStreamPlayer
var crowd: AudioStreamPlayer
var font: Font = ThemeDB.fallback_font
const SWING_POSES = [preload("res://intro/swing_0.png"), preload("res://intro/swing_1.png"), preload("res://intro/swing_2.png"), preload("res://intro/swing_3.png"), preload("res://intro/swing_4.png"), preload("res://intro/swing_5.png"), preload("res://intro/swing_6.png"), preload("res://intro/swing_7.png"), preload("res://intro/swing_8.png")]
const HIT: float = 3.25
const GOLD = Color("ffce63")
const WHITE = Color("eaf5ff")

func _ready() -> void:
	GameAudio.set_context("intro")
	audio = AudioStreamPlayer.new()
	add_child(audio)
	audio.stream = preload("res://intro/hit.wav")
	audio.bus = "Effects"
	crowd = AudioStreamPlayer.new()
	add_child(crowd)
	crowd.stream = preload("res://intro/stadium.wav")
	crowd.bus = "Crowd"
	crowd.volume_db = -8.0
	if DisplayServer.get_name()!="headless" and Profile.sound_enabled and Profile.master_volume>0.0 and Profile.crowd_volume>0.0:
		pass # No stadium ambience in the minimal intro.

func _process(delta: float) -> void:
	if finished:
		return
	clock += delta
	if clock >= HIT and not impact_played:
		impact_played = true
		if DisplayServer.get_name()!="headless" and Profile.sound_enabled and Profile.master_volume>0.0 and Profile.effects_volume>0.0:
			audio.play()
	queue_redraw()
	if clock >= duration:
		finish()

func _input(event: InputEvent) -> void:
	if finished:
		return
	var skip_requested=false
	if event is InputEventScreenTouch and event.pressed:
		skip_requested=skip_hit(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		skip_requested=event.keycode in [KEY_ESCAPE,KEY_SPACE]
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		skip_requested=skip_hit(event.position)
	if skip_requested:
		get_viewport().set_input_as_handled()
		finish()

func skip_hit(point: Vector2) -> bool:
	var viewport_size=get_viewport_rect().size
	if viewport_size.x<=0.0 or viewport_size.y<=0.0: return false
	var logical=point*Vector2(1280,720)/viewport_size
	return Rect2(1085,615,156,43).has_point(logical)

func finish() -> void:
	if finished:
		return
	finished = true
	set_process(false)
	set_process_input(false)
	crowd.stop()
	audio.stop()
	GameAudio.set_context("menu")
	intro_finished.emit()
	if not next_scene.is_empty():
		get_tree().change_scene_to_file.call_deferred(next_scene)

func poly(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)

func limb(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	draw_line(a,b,Color("101b2b"),width+5.0,true)
	draw_line(a,b,color,width,true)
	draw_circle(a,width*0.5,color)
	draw_circle(b,width*0.5,color)

func _draw() -> void:
	var size_now: Vector2 = get_viewport_rect().size
	draw_set_transform(Vector2.ZERO, 0.0, size_now / Vector2(1280,720))
	# Plain black presentation; all character frames have transparent backgrounds.
	draw_rect(Rect2(0,0,1280,720), Color.BLACK)
	var pose: int = clampi(int((clock-1.0)*1.8),0,8)
	var sprite: Texture2D = SWING_POSES[pose]
	var fade: float = 1.0-smoothstep(5.7,6.1,clock)
	if fade > 0.0:
		draw_texture_rect(sprite,Rect2(360,55,560,560),false,Color(1,1,1,fade))
	# Title appears only after the swing has finished and the player fades out.
	if clock >= 6.1:
		var reveal: float = smoothstep(6.1,6.55,clock)
		var pop: float = 0.65+0.35*reveal+0.12*sin(PI*reveal)
		var title_size: int = int(144*pop)
		var title_text: String = "CrickIt"
		var width: float = font.get_string_size(title_text,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x
		draw_string(font,Vector2(640-width/2,400),title_text,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size,Color(1,0.83,0.42,reveal))
	draw_string(font,Vector2(1105,644),"SKIP  >>",HORIZONTAL_ALIGNMENT_LEFT,-1,22,WHITE)

func _exit_tree() -> void:
	if is_instance_valid(GameAudio) and GameAudio.context=="intro":
		GameAudio.set_context("menu")
