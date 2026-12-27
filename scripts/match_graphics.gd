extends Control
signal back
signal exit_to_menu
signal match_completed(snapshot: Dictionary)
const Catalog = preload("res://scripts/teams.gd")
const FieldView = preload("res://scripts/field_view.gd")
const Delivery = preload("res://scripts/delivery_engine.gd")
const Batting = preload("res://scripts/batting_engine.gd")
const Rules = preload("res://scripts/match_rules.gd")
const AI = preload("res://scripts/opponent_ai.gd")
var selection: Dictionary = {}
var field: Node2D
var batter: Sprite2D
var bowler: Sprite2D
var non_striker: Sprite2D
var umpire: Sprite2D
var status: Label
var buttons: Array[Button] = []
var animation_time = 0.0
var preview_active = false
var length_index = 0
var score_index = -1
var paused = false
var batting = true
var ball_start = Vector2(1030,375)
var ball_end = Vector2(182,444)
var bowler_home = Vector2(1050,510)
var batter_home = Vector2(178,510)
var rng = RandomNumberGenerator.new()
var delivery = Delivery.new()
var available_bowlers: Array = []
var selected_bowler: int = 0
var bowler_picker: OptionButton
var bowler_title: Label
var speed_title: Label
var speed_readout: Label
var shot_index: int = -1
var shot_timing: float = -1.0
var last_delivery: Dictionary = {}
var run_texture: Texture2D
var release_texture: Texture2D
var follow_texture: Texture2D
var bowler_height = 166.0
var bowler_origin = Vector2(1080,510)
var bowler_crease = Vector2(969,510)
var match_state = Rules.new()
var score
var batting_code = ""
var score_title: Label
var over_title: Label
var striker_title: Label
var non_striker_title: Label
var recent_title: Label
var result_title: Label
var next_button: Button
var continue_hint: Label
var stance_texture: Texture2D
var shot_textures: Array[Texture2D] = []
var miss_texture: Texture2D
var shot_zone: int = 0
var result: Dictionary = {}
var result_time = 0.0
var result_active = false
var strike_position = Vector2.ZERO
var difficulty = "Medium"
var bowler_stats: Dictionary = {}
var mode_title: Label
var chase_title: Label
var call_picker: OptionButton
var delivery_kind = "legal"
var card_overlay: Control
var card_button: Button
var pause_overlay: Control
var settings_overlay: Control
var result_menu_button: Button
var victory_overlay: Control
var exit_dialog: ConfirmationDialog
var rules_test = false
var aim_active = false
var aim_length = 0
var aim_elapsed = 0.0
var aim_position = 0.0
var aim_panel: Panel
var aim_track: Control
var aim_label: Label
var ai_shot: Dictionary = {}
var delivery_plan: Dictionary = {}
var presentation: Node2D

var selection_overlay: ColorRect

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rng.randomize()
	GameAudio.enter_field(self)
	rules_test = bool(selection.get("rules_test",false))
	match_state.setup(selection)
	score=match_state.current
	batting = score.batting_code == selection.home
	var bg = TextureRect.new()
	bg.texture = load("res://assets/gameplay/side_stadium.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(1280,720)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	match selection.settings.time:
		"Day": bg.modulate = Color(1.10,1.10,1.10)
		"Night": bg.modulate = Color(0.58,0.72,0.95)
		_: bg.modulate = Color.WHITE
	field = FieldView.new()
	field.assist = selection.settings.shot_assist
	add_child(field)
	batting_code = selection.home if batting else selection.away
	var bowling_code: String = selection.away if batting else selection.home
	var bat_color = team_color(batting_code)
	var bowl_color = team_color(bowling_code)
	batter = make_player("Batter",0,batter_home,178,bat_color)
	non_striker = make_player("NonStriker",2,Vector2(790,506),148,bat_color)
	umpire = make_player("Umpire",3,Vector2(921,504),154,Color.WHITE)
	bowler = make_player("Bowler",1,bowler_home,166,bowl_color)
	var batting_xi: Array = selection.playing_xi if batting else selection.opponent_xi
	var bowling_xi: Array = selection.opponent_xi if batting else selection.playing_xi
	difficulty = str(selection.settings.difficulty)
	bowler_stats=score.bowling_stats
	stance_texture = batter.texture
	for path in ["front_foot","good_length","back_foot"]:
		var asset = "res://assets/gameplay/batter_%s.png" % path
		shot_textures.append(load(asset) if ResourceLoader.exists(asset) else stance_texture)
	miss_texture = load("res://assets/gameplay/batter_miss.png") if ResourceLoader.exists("res://assets/gameplay/batter_miss.png") else stance_texture
	for p in bowling_xi:
		if p.bowling in ["Pace","Spin"] and float(p.pace)>0:
			available_bowlers.append(p)
	run_texture = bowler.texture
	release_texture = load("res://assets/gameplay/bowler_release.png") if ResourceLoader.exists("res://assets/gameplay/bowler_release.png") else run_texture
	follow_texture = load("res://assets/gameplay/bowler_follow.png") if ResourceLoader.exists("res://assets/gameplay/bowler_follow.png") else run_texture
	delivery.pitched.connect(on_pitch)
	delivery.pitched.connect(func(_length: int,_point: Vector2): GameAudio.play_effect("bounce",-7.0))
	delivery.arrived.connect(on_arrival)
	var hud = panel_at(Rect2(20,18,420,86))
	score_title = text_at(hud,batting_code+"   0/0",Vector2(16,5),31,Color("ffcf65"))
	over_title = text_at(hud,"0.0 / %s overs   •   %s" % [selection.settings.overs,selection.league],Vector2(16,46),19,Color("c3e7fa"))
	var bat_hud = panel_at(Rect2(457,18,680,86))
	striker_title = text_at(bat_hud,"▶ "+str(batting_xi[0].name)+"   0 (0)",Vector2(14,7),21,Color.WHITE)
	non_striker_title = text_at(bat_hud,str(batting_xi[1].name)+"   0 (0)",Vector2(14,43),20,Color("c3e7fa"))
	bowler_title = text_at(bat_hud,"",Vector2(365,7),20,Color.WHITE)
	speed_title = text_at(bat_hud,"",Vector2(365,43),18,Color("c3e7fa"))
	for l in [striker_title,non_striker_title,bowler_title]:
		l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		l.size.x=335 if l!=bowler_title else 300
	var pause_button = round_button("Ⅱ",Vector2(1155,18),Vector2(65,65),Color("50bacc"))
	pause_button.pressed.connect(toggle_pause)
	var mode_panel = panel_at(Rect2(20,114,455,45))
	mode_title = text_at(mode_panel,("BATTING  •  "+difficulty.to_upper()) if batting else "BOWLING  •  "+difficulty.to_upper(),Vector2(10,7),20,Color("d2eef9"))
	var picker_panel = panel_at(Rect2(25,169,420,85))
	text_at(picker_panel,"BOWLER  •  "+str(selection.settings.pitch).to_upper()+" PITCH",Vector2(12,4),16,Color("c3e7fa"))
	bowler_picker = OptionButton.new()
	bowler_picker.position = Vector2(12,29)
	bowler_picker.size = Vector2(396,44)
	bowler_picker.add_theme_font_size_override("font_size",18)
	for p in available_bowlers:
		bowler_picker.add_item("%s  •  %s  %d km/h" % [p.name,p.bowling,p.pace])
	picker_panel.add_child(bowler_picker)
	bowler_picker.item_selected.connect(select_bowler)
	if available_bowlers.size()>0:
		bowler_picker.select(0)
		select_bowler(0)
	speed_readout = text_at(self,"",Vector2(480,122),20,Color("ffcf65"))
	chase_title = text_at(self,"",Vector2(480,166),20,Color("d2eef9"))
	card_button = Button.new()
	card_button.text = "SCORECARD"
	card_button.position=Vector2(480,200)
	card_button.size=Vector2(145,40)
	card_button.pressed.connect(show_scorecard)
	add_child(card_button)
	# Explicit calls for verifying extras before the Phase 9 accuracy/AI system.
	call_picker=OptionButton.new()
	call_picker.position=Vector2(25,264)
	call_picker.size=Vector2(240,40)
	call_picker.add_item("Legal delivery")
	call_picker.add_item("Wide (rules test)")
	call_picker.add_item("No-ball (rules test)")
	add_child(call_picker)
	call_picker.visible=rules_test
	aim_panel=panel_at(Rect2(25,262,420,91))
	aim_label=text_at(aim_panel,"Choose a bowling length",Vector2(12,5),18,Color.WHITE)
	aim_track=Control.new()
	aim_track.position=Vector2(12,38)
	aim_track.size=Vector2(396,30)
	aim_track.mouse_filter=Control.MOUSE_FILTER_IGNORE
	aim_track.draw.connect(draw_aim_track)
	aim_panel.add_child(aim_track)
	aim_panel.visible=not batting and not rules_test
	status = text_at(self,"Time the correct shot" if batting else "Select a length to bowl",Vector2(25,534),20,Color.WHITE)
	recent_title = text_at(self,"",Vector2(850,120),20,Color("d2eef9"))
	result_title = text_at(self,"",Vector2(480,272),40,Color("ffcf65"))
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.size.x = 320
	var labels = ["FRONT\nFOOT","GOOD\nLENGTH","BACK\nFOOT"] if batting else ["FULL\nLENGTH","GOOD\nLENGTH","SHORT\nLENGTH"]
	for i in range(3):
		var b = round_button(labels[i],Vector2(395+i*164,569),Vector2(126,126),Color("e6ba49") if i==1 else Color("38c2ea"))
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		b.pressed.connect(preview_shot.bind(i))
		buttons.append(b)
	next_button = round_button("NEXT\nBALL" if batting else "BOWL\nRANDOM",Vector2(25,580),Vector2(126,126),Color("ff973e"))
	next_button.pressed.connect(start_preview)
	continue_hint = text_at(self,"Tap to continue",Vector2(0,696),16,Color(1,1,1,0.72))
	continue_hint.size=Vector2(1280,24)
	continue_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	gui_input.connect(on_field_tap)
	var exit = round_button("HUB" if selection.has("fixture_id") else "BACK",Vector2(165,605),Vector2(93,93),Color("a2c7d9"))
	exit.pressed.connect(request_leave)
	result_menu_button=Button.new()
	result_menu_button.text="EXIT TO MAIN MENU"
	result_menu_button.position=Vector2(640,200)
	result_menu_button.size=Vector2(220,40)
	add_child(result_menu_button)
	result_menu_button.visible=false
	result_menu_button.pressed.connect(request_menu_exit)
	presentation=preload("res://scripts/match_presentation.gd").new()
	add_child(presentation)
	update_bowler_options()
	refresh_score()
	refresh_controls()
	if not batting and not rules_test: show_player_selection(false)

func team_color(code: String) -> Color:
	for t in Catalog.LEAGUES[selection.league]:
		if t[0] == code:
			return Color(t[2])
	return Color.WHITE

func make_player(node_name: String,index: int,feet: Vector2,height: float,tint: Color) -> Sprite2D:
	var sprite = Sprite2D.new()
	sprite.name = node_name
	sprite.texture = load("res://assets/gameplay/player_%d.png" % index)
	sprite.centered = false
	if sprite.texture:
		var tex_size = sprite.texture.get_size()
		var factor = height / tex_size.y
		sprite.scale = Vector2.ONE*factor
		sprite.offset = Vector2(-tex_size.x/2,-tex_size.y)
	sprite.position = feet
	# Tint neutral cloth with a shader; preserve dark equipment and skin tones.
	var material = ShaderMaterial.new()
	material.shader = preload("res://scripts/jersey_tint.gdshader")
	material.set_shader_parameter("team_color",tint)
	sprite.material = material
	add_child(sprite)
	return sprite

func panel_at(rect: Rect2) -> Panel:
	var p = Panel.new()
	p.position = rect.position
	p.size = rect.size
	var s = StyleBoxFlat.new()
	s.bg_color = Color("081625e9")
	s.set_corner_radius_all(11)
	s.border_width_bottom = 2
	s.border_color = Color("3684aa")
	p.add_theme_stylebox_override("panel",s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p

func text_at(parent: Node, value: String, pos: Vector2, font_size: int, tint: Color) -> Label:
	var l = Label.new()
	l.text = value
	l.position = pos
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",tint)
	l.add_theme_color_override("font_shadow_color",Color("14232d"))
	l.add_theme_constant_override("shadow_offset_y",2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func round_button(value: String,pos: Vector2,dimensions: Vector2,accent: Color) -> Button:
	var b = Button.new()
	b.text = value
	b.position = pos
	b.size = dimensions
	b.add_theme_font_size_override("font_size",20)
	for state in ["normal","hover","pressed","focus","disabled"]:
		var s = StyleBoxFlat.new()
		s.bg_color = Color("152a3cec") if state!="pressed" else accent.darkened(0.48)
		s.border_color = accent.darkened(0.55) if state=="disabled" else accent
		if state=="disabled":
			s.bg_color = Color("102131ba")
		s.set_border_width_all(4 if state=="normal" else 5)
		s.set_corner_radius_all(int(dimensions.y/2))
		s.shadow_color = Color(0,0,0,0.48)
		s.shadow_size = 5
		b.add_theme_stylebox_override(state,s)
	add_child(b)
	return b

func select_bowler(index: int) -> void:
	if preview_active or result_active or index<0 or index>=available_bowlers.size() or not score.can_bowl(str(available_bowlers[index].id)):
		return
	selected_bowler = index
	var p: Dictionary = available_bowlers[index]
	var figures: Dictionary = score.bowling_stats.get(str(p.id),{"runs":0,"wickets":0})
	bowler_title.text = "%s   %d–%d" % [p.name,figures.wickets,figures.runs]
	speed_title.text = "%s  •  %d km/h" % [p.bowling,p.pace]

func on_field_tap(event: InputEvent) -> void:
	if not is_instance_valid(continue_hint) or not continue_hint.visible:
		return
	if paused or card_overlay!=null or preview_active or result_active or aim_active or is_instance_valid(victory_overlay) or is_instance_valid(exit_dialog):
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		start_preview()
	elif event is InputEventScreenTouch and event.pressed:
		accept_event()
		start_preview()

func start_preview() -> void:
	if paused or card_overlay!=null or preview_active or result_active or is_instance_valid(selection_overlay): return
	if aim_active:
		release_aim()
		return
	if match_state.stage==Rules.Stage.BREAK:
		if match_state.next_innings():
			configure_innings()
		return
	if match_state.stage==Rules.Stage.FINISHED:
		show_scorecard()
		return
	if batting and not rules_test:
		if score.active_bowler=="":
			var index=AI.choose_bowler(available_bowlers,score,rng)
			if index>=0:
				bowler_picker.select(index)
				select_bowler(index)
		var plan=AI.bowling_decision(available_bowlers[selected_bowler],difficulty,score.history,rng)
		start_delivery(int(plan.length),plan)
	elif not batting and not rules_test:
		begin_aim(rng.randi_range(0,2))
	else:
		start_delivery(rng.randi_range(0,2))

func draw_aim_track() -> void:
	var w=aim_track.size.x
	var h=aim_track.size.y
	aim_track.draw_rect(Rect2(0,0,w,h),Color("a34b4c"))
	aim_track.draw_rect(Rect2(w*0.07,0,w*0.86,h),Color("e2a84b"))
	var window=AI.accuracy_window(difficulty)
	aim_track.draw_rect(Rect2(w*(0.5-window),0,w*window*2,h),Color("41b77b"))
	aim_track.draw_line(Vector2(w*0.5,0),Vector2(w*0.5,h),Color.WHITE,2)
	if aim_active:
		aim_track.draw_rect(Rect2(w*aim_position-3,-3,6,h+6),Color.WHITE)

func begin_aim(index: int) -> void:
	if paused or preview_active or result_active or score.completed or aim_active or batting or is_instance_valid(selection_overlay):
		return
	aim_length=index
	aim_elapsed=0.0
	aim_position=0.0
	aim_active=true
	aim_label.text=FieldView.ZONE_NAMES[index]+" • tap RELEASE in green"
	status.text="Time the bowling accuracy meter"
	aim_track.queue_redraw()
	refresh_controls()

func release_aim() -> void:
	if not aim_active or paused:
		return
	var plan=AI.accuracy_result(aim_length,aim_position,difficulty)
	aim_active=false
	aim_label.text=str(plan.label)+" • "+FieldView.ZONE_NAMES[int(plan.length)]
	aim_track.queue_redraw()
	start_delivery(int(plan.length),plan)

func start_delivery(index: int, plan: Dictionary = {}) -> void:
	if paused or preview_active or result_active or available_bowlers.is_empty() or score.completed or is_instance_valid(selection_overlay):
		return
	if not score.can_bowl(str(available_bowlers[selected_bowler].id)):
		return
	delivery_plan=plan.duplicate(true)
	delivery_kind=str(plan.get("kind","legal"))
	if rules_test:
		delivery_kind=["legal","wide","no_ball"][maxi(0,call_picker.selected)]
		call_picker.select(0)
	if not delivery.start(index,available_bowlers[selected_bowler],str(selection.settings.pitch)):
		return
	length_index = index
	ai_shot.clear()
	if not batting and not rules_test and delivery_kind!="wide":
		ai_shot=AI.batting_decision(score.players[score.striker],available_bowlers[selected_bowler],index,difficulty,score.required_rate(),score.free_hit,rng)
	animation_time = 0.0
	score_index = -1
	shot_index = -1
	shot_timing = -1.0
	shot_zone = 0
	result.clear()
	result_title.text = ""
	set_batter_pose(stance_texture)
	last_delivery.clear()
	preview_active = true
	bowler_picker.disabled = true
	field.ball_visible = false
	field.set_highlights(-1,-1)
	bowler.position = bowler_origin if delivery.bowling_type=="Pace" else bowler_origin.lerp(bowler_crease,0.52)
	set_bowler_pose(run_texture)
	speed_readout.text = "Release: %.0f km/h" % delivery.release_speed_kmh
	status.text = "Run-up in progress"
	refresh_controls()

func preview_shot(index: int) -> void:
	if paused or index<0 or index>2:
		return
	if not batting:
		if not preview_active and not result_active:
			if rules_test:
				start_delivery(index)
			else:
				begin_aim(index)
		return
	if not preview_active or not delivery.ball_in_flight() or shot_index >= 0:
		return
	# The active visible zone is captured once. Resolve after the real landing.
	shot_index = index
	shot_timing = delivery.flight_progress()
	shot_zone = Batting.timing_zone(delivery.time_to_contact(),difficulty)
	score_index = shot_zone
	field.set_highlights(field.active_length,shot_zone)
	set_batter_pose(shot_textures[index])
	status.text = "Shot locked • "+Batting.ZONE_NAMES[shot_zone]
	refresh_controls()

func toggle_pause() -> void:
	if is_instance_valid(selection_overlay): return
	if paused:
		if settings_overlay!=null or card_overlay!=null or is_instance_valid(exit_dialog):
			return
		resume_match()
	else:
		show_pause_menu()

func overlay_screen() -> ColorRect:
	var screen=ColorRect.new()
	screen.color=Color("0c192a")
	screen.z_index=100
	screen.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return screen

func menu_action(parent: Control, caption: String, callback: Callable, accent: bool=false) -> Button:
	var button=Button.new()
	button.text=caption
	button.custom_minimum_size=Vector2(420,62)
	button.add_theme_font_size_override("font_size",24)
	var box=StyleBoxFlat.new()
	box.bg_color=Color("146878") if accent else Color("21354b")
	box.corner_radius_top_left=10
	box.corner_radius_top_right=10
	box.corner_radius_bottom_left=10
	box.corner_radius_bottom_right=10
	button.add_theme_stylebox_override("normal",box)
	var hover=box.duplicate()
	hover.bg_color=Color("2c7790")
	button.add_theme_stylebox_override("hover",hover)
	button.add_theme_stylebox_override("pressed",hover)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func show_pause_menu() -> void:
	if pause_overlay!=null: return
	paused=true
	pause_overlay=overlay_screen()
	var layout=VBoxContainer.new()
	layout.position=Vector2(400,100)
	layout.size=Vector2(480,520)
	layout.add_theme_constant_override("separation",16)
	pause_overlay.add_child(layout)
	var heading=Label.new()
	heading.text="MATCH PAUSED" if selection.get("mode","")!="PRACTICE" else "PRACTICE PAUSED"
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",44)
	heading.add_theme_color_override("font_color",Color("ffcf65"))
	layout.add_child(heading)
	var detail=Label.new()
	detail.text=score_title.text+"   •   "+over_title.text
	detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	detail.add_theme_font_size_override("font_size",18)
	layout.add_child(detail)
	menu_action(layout,"RESUME",resume_match,true)
	menu_action(layout,"SCORECARD" if selection.get("mode","")!="PRACTICE" else "PRACTICE STATS",show_scorecard)
	menu_action(layout,"SETTINGS",show_pause_settings)
	menu_action(layout,"EXIT TO MAIN MENU",request_menu_exit)
	refresh_controls()
	GameAudio.set_field_paused(self,true)

func resume_match() -> void:
	if pause_overlay!=null:
		pause_overlay.queue_free()
		pause_overlay=null
	paused=false
	refresh_controls()
	GameAudio.set_field_paused(self,false)

func close_scorecard() -> void:
	if card_overlay!=null:
		card_overlay.queue_free()
		card_overlay=null
	refresh_controls()

func close_pause_settings() -> void:
	if settings_overlay!=null:
		settings_overlay.queue_free()
		settings_overlay=null
	refresh_controls()

func show_pause_settings() -> void:
	if settings_overlay!=null or not paused: return
	settings_overlay=overlay_screen()
	settings_overlay.z_index=102
	var layout=VBoxContainer.new()
	layout.position=Vector2(310,65)
	layout.size=Vector2(660,590)
	layout.add_theme_constant_override("separation",16)
	settings_overlay.add_child(layout)
	card_line(layout,"SETTINGS",36,Color("ffcf65"))
	var toggle=CheckButton.new()
	toggle.text="Sound enabled"
	toggle.custom_minimum_size.y=44
	toggle.button_pressed=Profile.sound_enabled
	layout.add_child(toggle)
	var saved=Label.new()
	saved.text="Changes are saved locally"
	toggle.toggled.connect(func(value: bool):
		Profile.sound_enabled=value
		GameAudio.apply_preferences()
		saved.text="Preference saved" if Profile.save_profile()==OK else "Save failed")
	for key in ["master_volume","music_volume","effects_volume","crowd_volume"]:
		var row=HBoxContainer.new()
		layout.add_child(row)
		var label=Label.new()
		label.text=key.replace("_volume","").capitalize()
		label.custom_minimum_size.x=150
		row.add_child(label)
		var slider=HSlider.new()
		slider.min_value=0.0
		slider.max_value=1.0
		slider.step=0.05
		slider.value=float(Profile.get(key))
		slider.custom_minimum_size=Vector2(380,44)
		slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(slider)
		var number=Label.new()
		number.text="%d%%" % roundi(slider.value*100)
		number.custom_minimum_size.x=65
		row.add_child(number)
		slider.value_changed.connect(func(value: float):
			Profile.set(key,value)
			number.text="%d%%" % roundi(value*100)
			GameAudio.apply_preferences()
			saved.text="Preference saved" if Profile.save_profile()==OK else "Save failed")
	layout.add_child(saved)
	menu_action(layout,"BACK TO PAUSE MENU",close_pause_settings,true)

func handle_back() -> void:
	if is_instance_valid(selection_overlay): return
	if is_instance_valid(exit_dialog):
		exit_dialog.hide()
		exit_dialog.canceled.emit()
	elif settings_overlay!=null:
		close_pause_settings()
	elif card_overlay!=null:
		close_scorecard()
	elif pause_overlay!=null:
		resume_match()
	else:
		show_pause_menu()

func request_menu_exit() -> void:
	if match_state.stage==Rules.Stage.FINISHED:
		exit_to_menu.emit()
		return
	if is_instance_valid(exit_dialog): return
	if pause_overlay==null: show_pause_menu()
	exit_dialog=ConfirmationDialog.new()
	exit_dialog.title="Exit to main menu?"
	exit_dialog.dialog_text="The unfinished match or drill will be lost. Completed tournament results remain saved."
	exit_dialog.ok_button_text="EXIT"
	exit_dialog.cancel_button_text="CANCEL"
	add_child(exit_dialog)
	exit_dialog.confirmed.connect(func():
		exit_dialog.queue_free()
		exit_dialog=null
		exit_to_menu.emit())
	exit_dialog.canceled.connect(func():
		exit_dialog.queue_free()
		exit_dialog=null)
	exit_dialog.popup_centered(Vector2i(650,220))

func on_pitch(actual_length: int, _point: Vector2) -> void:
	field.set_highlights(actual_length,score_index)
	speed_readout.text = "%.0f → %.0f km/h" % [delivery.release_speed_kmh,delivery.post_speed_kmh]
	if shot_index<0:
		status.text = FieldView.ZONE_NAMES[actual_length]+" length • ball pitched"

func on_arrival(data: Dictionary) -> void:
	last_delivery = data.duplicate(true)
	last_delivery["shot_index"] = shot_index
	last_delivery["shot_progress"] = shot_timing
	if not batting and rules_test:
		# Legacy deterministic fixture used only by regression tests.
		var cycle: Array=[3,2,1,4,2,0,3,1]
		shot_index=int(last_delivery.actual_length)
		shot_zone=int(cycle[score.history.size()%cycle.size()])
		if score.history.size()%7==5:
			shot_index=(shot_index+1)%3
	if not batting and not rules_test and not ai_shot.is_empty() and shot_index<0:
		shot_index=int(ai_shot.shot)
		shot_zone=int(ai_shot.zone)
	last_delivery["shot_index"]=shot_index
	last_delivery["shot_progress"]=shot_timing
	last_delivery["plan"]=delivery_plan.duplicate(true)
	var proposed: Dictionary=Batting.resolve(int(last_delivery.actual_length),shot_index,shot_zone)
	result=match_state.record(proposed,str(available_bowlers[selected_bowler].id),delivery_kind)
	if result.is_empty():
		status.text="Invalid delivery — choose an eligible bowler"
		return
	last_delivery["outcome"]=result.duplicate(true)
	apply_outcome()
	if match_state.stage==Rules.Stage.FINISHED:
		match_completed.emit(match_state.snapshot())

func set_bowler_pose(texture: Texture2D) -> void:
	if texture == null:
		return
	bowler.texture = texture
	var tex_size = texture.get_size()
	var pose_height = bowler_height*1.15 if texture==release_texture else bowler_height
	bowler.scale = Vector2.ONE*(pose_height/tex_size.y)
	bowler.offset = Vector2(-tex_size.x/2,-tex_size.y)

func set_batter_pose(texture: Texture2D) -> void:
	if texture==null:
		return
	batter.texture=texture
	var sz=texture.get_size()
	batter.scale=Vector2.ONE*(178.0/sz.y)
	batter.offset=Vector2(-sz.x/2,-sz.y)

func refresh_score() -> void:
	score_title.text = "%s   %d/%d" % [batting_code,score.runs,score.wickets]
	over_title.text = "%s / %s overs   •   %s" % [score.overs_text(),selection.settings.overs,selection.league]
	striker_title.text = "▶ "+score.batter_text(score.striker)
	non_striker_title.text = score.batter_text(score.non_striker)
	var recent: Array=score.last_over.slice(maxi(0,score.last_over.size()-6))
	recent_title.text = "OVER: "+("  ".join(PackedStringArray(recent)) if not recent.is_empty() else "—")
	var context = "1st innings" if match_state.innings.size()==1 else "Target %d • Need %d off %d" % [score.target,score.required_runs(),score.remaining_balls()]
	chase_title.text = context+(" • FREE HIT" if score.free_hit else "")
	if score.target>0 and score.remaining_balls()>0:
		chase_title.text += " • RRR %.2f" % score.required_rate()
	mode_title.text = ("BATTING  •  "+difficulty.to_upper()) if batting else "BOWLING  •  "+difficulty.to_upper()

func refresh_controls() -> void:
	var blocked = paused or preview_active or result_active or is_instance_valid(selection_overlay)
	next_button.disabled = blocked or card_overlay!=null
	var tap_mode = batting and match_state.stage!=Rules.Stage.BREAK and match_state.stage!=Rules.Stage.FINISHED
	next_button.visible = not tap_mode
	continue_hint.visible = tap_mode and not blocked and card_overlay==null and not score.completed
	result_menu_button.visible=match_state.stage==Rules.Stage.FINISHED and not result_active and not preview_active
	next_button.text = "RELEASE" if aim_active else ("NEXT\nINNINGS" if match_state.stage==Rules.Stage.BREAK else ("RESULTS" if match_state.stage==Rules.Stage.FINISHED else ("NEXT\nBALL" if batting else "BOWL\nRANDOM")))
	bowler_picker.disabled = blocked or aim_active or score.completed or score.active_bowler!="" or (batting and not rules_test)
	call_picker.disabled = blocked or score.completed
	card_button.disabled = blocked or aim_active or card_overlay!=null
	for b in buttons:
		b.disabled = is_instance_valid(selection_overlay) or paused or score.completed or (not batting and (blocked or aim_active)) or (batting and (not preview_active or shot_index>=0 or result_active or not delivery.ball_in_flight()))

func apply_outcome() -> void:
	present_outcome()
	var id = str(available_bowlers[selected_bowler].id)
	var fig: Dictionary = score.bowling_stats[id]
	bowler_title.text = "%s   %d–%d" % [available_bowlers[selected_bowler].name,fig.wickets,fig.runs]
	refresh_score()
	score_index = int(result.final_zone)
	if result.kind=="wide":
		result_title.text="WIDE +1"
	elif result.kind=="no_ball":
		result_title.text="NO BALL +%d" % result.total
	elif result.wicket:
		result_title.text="WICKET!"
	else:
		result_title.text="%d RUN%s" % [result.runs,"" if result.runs==1 else "S"]
	result_title.add_theme_color_override("font_color",Color("ff665d") if result.wicket else Color("ffcf65"))
	status.text = str(result.reason)
	set_batter_pose(miss_texture if result.wicket or int(result.runs)==0 or shot_index<0 else shot_textures[shot_index])
	strike_position = delivery.ball_position
	result_active=true
	result_time=0.0
	field.set_highlights(length_index,score_index)

func update_bowler_options() -> void:
	bowler_picker.clear()
	for i in range(available_bowlers.size()):
		var p: Dictionary=available_bowlers[i]
		var f: Dictionary=score.bowling_stats[str(p.id)]
		bowler_picker.add_item("%s • %d/%d ov • %d km/h" % [p.name,int(f.balls)/6,score.max_overs_per_bowler,p.pace])
		bowler_picker.set_item_disabled(i,not score.can_bowl(str(p.id)))
	if score.completed: return
	var index=selected_bowler
	if index>=available_bowlers.size() or not score.can_bowl(str(available_bowlers[index].id)):
		index=-1
		for i in range(available_bowlers.size()):
			if score.can_bowl(str(available_bowlers[i].id)):
				index=i
				break
	if index>=0:
		bowler_picker.select(index)
		select_bowler(index)
	else:
		status.text="No eligible bowler"

func configure_innings() -> void:
	score=match_state.current
	batting_code=score.batting_code
	batting=batting_code==str(selection.home)
	bowler_stats=score.bowling_stats
	for sprite in [batter,non_striker]:
		sprite.material.set_shader_parameter("team_color",team_color(batting_code))
	bowler.material.set_shader_parameter("team_color",team_color(score.bowling_code))
	available_bowlers.clear()
	for p in score.bowling_players:
		if score.bowling_stats.has(str(p.id)): available_bowlers.append(p)
	selected_bowler=0
	var labels=["FRONT\nFOOT","GOOD\nLENGTH","BACK\nFOOT"] if batting else ["FULL\nLENGTH","GOOD\nLENGTH","SHORT\nLENGTH"]
	for i in range(3): buttons[i].text=labels[i]
	call_picker.select(0)
	aim_active=false
	aim_panel.visible=not batting and not rules_test
	aim_label.text="Choose a bowling length"
	aim_track.queue_redraw()
	field.set_highlights(-1,-1)
	result_title.text=""
	result.clear()
	speed_readout.text=""
	status.text="Second innings • Target %d" % score.target
	update_bowler_options()
	refresh_score()
	refresh_controls()
	if not batting and not rules_test: show_player_selection(false)

func show_scorecard() -> void:
	if card_overlay!=null: return
	card_overlay=overlay_screen()
	card_overlay.z_index=101
	var layout=VBoxContainer.new()
	layout.position=Vector2(32,24)
	layout.size=Vector2(1216,672)
	card_overlay.add_child(layout)
	var header=HBoxContainer.new()
	layout.add_child(header)
	var title=Label.new()
	title.text=str(match_state.result.get("text","MATCH SCORECARD"))
	title.add_theme_font_size_override("font_size",30)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close=Button.new()
	close.text="CLOSE"
	close.custom_minimum_size=Vector2(140,48)
	header.add_child(close)
	close.pressed.connect(close_scorecard)
	if match_state.stage==Rules.Stage.FINISHED:
		var menu=Button.new()
		menu.text="EXIT TO MAIN MENU"
		menu.custom_minimum_size=Vector2(240,48)
		header.add_child(menu)
		menu.pressed.connect(request_menu_exit)
	var scroll=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var content=VBoxContainer.new()
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",8)
	scroll.add_child(content)
	for inn in match_state.innings:
		card_line(content,"%s   %d/%d   (%s overs)   •   Extras %d" % [inn.batting_code,inn.runs,inn.wickets,inn.overs_text(),inn.extras.wide+inn.extras.no_ball],26,Color("ffcf65"))
		scorecard_row(content,["BATTER","R","B","4s","6s","SR","DISMISSAL"],[290,70,70,70,70,100,350],true)
		for i in range(inn.stats.size()):
			var p: Dictionary=inn.stats[i]
			var sr=100.0*p.runs/p.balls if p.balls>0 else 0.0
			var note: String=p.dismissal if p.out else ("not out" if p.balls>0 or p.runs>0 or i in [inn.striker,inn.non_striker] else "did not bat")
			scorecard_row(content,[p.name,str(p.runs),str(p.balls),str(p.fours),str(p.sixes),"%.1f" % sr,note],[290,70,70,70,70,100,350],false)
		scorecard_row(content,["BOWLER","O","M","R","W","ECON","WD / NB"],[290,70,70,70,70,100,350],true)
		for id in inn.bowling_stats:
			var f: Dictionary=inn.bowling_stats[id]
			if f.balls==0 and f.runs==0: continue
			var economy=6.0*f.runs/f.balls if f.balls>0 else 0.0
			scorecard_row(content,[f.name,"%d.%d" % [int(f.balls)/6,int(f.balls)%6],str(f.maidens),str(f.runs),str(f.wickets),"%.2f" % economy,"%d / %d" % [f.wides,f.no_balls]],[290,70,70,70,70,100,350],false)
		card_line(content,"Wides %d  •  No-balls %d" % [inn.extras.wide,inn.extras.no_ball],18,Color("c3e7fa"))

func scorecard_row(parent: Control,values: Array,widths: Array,heading: bool) -> void:
	var row=HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	parent.add_child(row)
	for i in range(values.size()):
		var l=Label.new()
		l.text=str(values[i])
		l.custom_minimum_size=Vector2(widths[i],25)
		l.add_theme_font_size_override("font_size",18)
		l.add_theme_color_override("font_color",Color("70d8eb") if heading else Color.WHITE)
		if i>0 and i<6: l.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(l)

func card_line(parent: Control,value: String,size_px: int,color: Color) -> void:
	var l=Label.new()
	l.text=value
	l.add_theme_font_size_override("font_size",size_px)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)

func animate_result(delta: float) -> void:
	result_time += delta
	# Strike fly-away is a visual effect; adjudication is already finalized.
	var p=clampf(result_time/0.80,0.0,1.0)
	if result.kind=="wide":
		field.ball_visible=p<0.8
		field.ball_position=strike_position.lerp(Vector2(40,strike_position.y-24),p)
	elif bool(result.get("wicket",false)):
		field.ball_visible = p<0.35
		field.ball_position = strike_position.lerp(Vector2(110,FieldView.PITCH_Y-25),clampf(p/0.35,0,1))
		field.broken_stumps = true
	else:
		var r=int(result.runs)
		var end = Vector2(590.0+float(r)*110.0,455.0 if r<=2 else 190.0-25.0*float(r))
		field.ball_visible=p<1.0
		field.ball_position=strike_position.lerp(end,p)+Vector2(0,-sin(p*PI)*(15.0+float(r)*18.0))
	field.queue_redraw()
	if p>=1.0:
		result_active=false
		field.ball_visible=false
		field.broken_stumps=false
		field.queue_redraw()
		set_batter_pose(stance_texture)
		if match_state.stage==Rules.Stage.BREAK:
			status.text="Innings complete • Target %d • NEXT INNINGS" % (score.runs+1)
		elif match_state.stage==Rules.Stage.FINISHED:
			status.text=str(match_state.result.text)+" • RESULTS"
			show_victory_screen()
		else:
			status.text=str(result.reason)+("" if batting else " • CHOOSE LENGTH")
			if not batting: aim_label.text="Choose a bowling length"
			update_bowler_options()
			if not rules_test:
				if batting and result.get("wicket",false): show_player_selection(true)
				elif not batting and score.active_bowler=="": show_player_selection(false)
		refresh_controls()

func _process(delta: float) -> void:
	GameAudio.set_field_paused(self,paused or card_overlay!=null)
	if paused or card_overlay!=null:
		return
	if is_instance_valid(presentation): presentation.advance(delta)
	if result_active and not preview_active:
		animate_result(delta)
		return
	if aim_active:
		aim_elapsed+=delta
		var period=float({"Easy":1.8,"Medium":1.45,"Hard":1.15,"Expert":0.9}.get(difficulty,1.45))
		aim_position=1.0-absf(fmod(aim_elapsed/period*2.0,2.0)-1.0)
		aim_track.queue_redraw()
		return
	if not preview_active:
		return
	delivery.advance(delta)
	if not batting and not rules_test and not ai_shot.is_empty() and shot_index<0 and delivery.ball_in_flight() and delivery.time_to_contact()<=float(ai_shot.remaining):
		shot_index=int(ai_shot.shot)
		shot_zone=int(ai_shot.zone)
		shot_timing=delivery.flight_progress()
		set_batter_pose(shot_textures[shot_index])
	animation_time = delivery.elapsed
	var state = delivery.state
	if state == Delivery.State.RUN_UP:
		var p = clampf(delivery.elapsed/delivery.run_up_seconds,0.0,1.0)
		var origin = bowler_origin if delivery.bowling_type=="Pace" else bowler_origin.lerp(bowler_crease,0.52)
		bowler.position = origin.lerp(bowler_crease,p)+Vector2(0,-absf(sin(p*PI*4))*6)
		set_bowler_pose(run_texture)
	elif state == Delivery.State.RELEASE:
		bowler.position = bowler_crease
		set_bowler_pose(release_texture)
	else:
		var p = clampf((delivery.elapsed-delivery.release_at)/0.3,0.0,1.0)
		bowler.position = bowler_crease + Vector2(-30*p,0)
		set_bowler_pose(release_texture if p<0.24 else follow_texture)
	field.ball_visible = delivery.ball_in_flight()
	field.ball_position = delivery.ball_position
	if delivery.ball_in_flight():
		score_index = shot_zone if shot_index>=0 else Batting.timing_zone(delivery.time_to_contact(),difficulty)
	field.set_highlights(delivery.length_index if delivery.bounce_emitted else -1,score_index)
	if state == Delivery.State.COMPLETE:
		preview_active=false
		field.set_highlights(length_index,int(result.get("final_zone",-1)))
		field.ball_visible=not result.is_empty()
	refresh_controls()

func request_leave() -> void:
	if not selection.has("fixture_id") or match_state.stage==Rules.Stage.FINISHED:
		back.emit()
		return
	var was_paused=paused
	paused=true
	refresh_controls()
	var dialog=ConfirmationDialog.new()
	dialog.title="Return to tournament?"
	dialog.dialog_text="This unfinished match will restart. Previously completed tournament matches remain saved."
	dialog.ok_button_text="RETURN TO HUB"
	dialog.cancel_button_text="KEEP PLAYING"
	add_child(dialog)
	dialog.confirmed.connect(func():
		dialog.queue_free()
		back.emit())
	dialog.canceled.connect(func():
		dialog.queue_free()
		paused=was_paused
		refresh_controls())
	dialog.popup_centered(Vector2i(650,220))


func present_outcome() -> void:
	GameAudio.delivery_feedback(result)
	if is_instance_valid(presentation): presentation.trigger(result)

func _exit_tree() -> void:
	if is_instance_valid(GameAudio): GameAudio.leave_field(self)

func show_victory_screen() -> void:
	if is_instance_valid(victory_overlay): return
	victory_overlay = overlay_screen()
	victory_overlay.z_index = 95
	var winner = str(match_state.result.get("winner", ""))
	var winner_name = str(selection.get("home_name",winner)) if winner == str(selection.home) else str(selection.get("away_name",winner))
	if not winner.is_empty():
		var art = TextureRect.new()
		art.texture = preload("res://assets/menu/victory.jpg")
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		victory_overlay.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layout = VBoxContainer.new()
	layout.position = Vector2(42,80)
	layout.custom_minimum_size = Vector2(450,0)
	layout.add_theme_constant_override("separation",18)
	victory_overlay.add_child(layout)
	card_line(layout,"MATCH RESULT",25,Color("40e4e0"))
	card_line(layout,"MATCH TIED" if winner.is_empty() else winner_name.to_upper(),34,Color("ffcf65"))
	var margin_text = "Both teams finished level" if winner.is_empty() else "WON BY %d %s" % [int(match_state.result.margin),str(match_state.result.type).to_upper()]
	card_line(layout,margin_text,28,Color.WHITE)
	for inn in match_state.innings:
		card_line(layout,"%s   %d/%d  (%s overs)" % [inn.batting_code,inn.runs,inn.wickets,inn.overs_text()],22,Color.WHITE)
	menu_action(layout,"SCORECARD",show_scorecard)
	if selection.has("fixture_id"):
		menu_action(layout,"TOURNAMENT HUB",func(): back.emit())
	menu_action(layout,"EXIT TO MAIN MENU",request_menu_exit,true)

func show_player_selection(is_batter: bool) -> void:
	if selection.get("mode","")=="PRACTICE": return
	if score.completed or is_instance_valid(selection_overlay): return
	selection_overlay=overlay_screen()
	selection_overlay.z_index=110
	var layout=VBoxContainer.new()
	layout.position=Vector2(240,32)
	layout.size=Vector2(800,656)
	selection_overlay.add_child(layout)
	card_line(layout,"SELECT NEXT BATSMAN" if is_batter else "SELECT NEXT BOWLER",32,Color("ffcf65"))
	card_line(layout,"Choose an eligible player to continue",20,Color.WHITE)
	var scroll=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var list=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if is_batter:
		for i in range(score.replacement_index,score.players.size()):
			var p: Dictionary=score.players[i]
			menu_action(list,"%s • %s • Timing %s" % [p.name,p.role,p.timing],confirm_player_selection.bind(true,i))
	else:
		for i in range(available_bowlers.size()):
			var p: Dictionary=available_bowlers[i]
			var f: Dictionary=score.bowling_stats[str(p.id)]
			var b=menu_action(list,"%s • %s • %d.%d ov • %d/%d" % [p.name,p.bowling,int(f.balls)/6,int(f.balls)%6,f.runs,f.wickets],confirm_player_selection.bind(false,i))
			b.disabled=not score.can_bowl(str(p.id))
	refresh_controls()

func confirm_player_selection(is_batter: bool,index: int) -> void:
	if is_batter:
		if not score.choose_next_batter(index): return
	else:
		if not score.can_bowl(str(available_bowlers[index].id)): return
		bowler_picker.select(index)
		select_bowler(index)
	selection_overlay.queue_free()
	selection_overlay=null
	refresh_score()
	refresh_controls()
