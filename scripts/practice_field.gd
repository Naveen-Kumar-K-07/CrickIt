extends "res://scripts/match_graphics.gd"
## Reuses match sprites, ball physics, timing windows and accuracy controls.
signal practice_completed(summary: Dictionary)
signal results_requested(summary: Dictionary)
const Practice=preload("res://scripts/practice_session.gd")
const Squads=preload("res://scripts/squads.gd")
var practice_config: Dictionary={}
var session=Practice.new()
var locked_ms=-1.0
var target_title: Label
var coach_title: Label
var last_coach=""
var leaving=false

func _ready() -> void:
	session.setup(practice_config,randi())
	var c=session.config
	var human=Squads.demo_roster("IND").slice(0,11)
	var cpu=Squads.demo_roster("AUS").slice(0,11)
	var bowling_xi: Array=cpu if c.mode=="Batting" else human
	# One synthetic training bowler at the selected speed; no match quotas.
	for p in bowling_xi:
		p.bowling="None"
		p.pace=0
	var p: Dictionary=bowling_xi[5]
	p.name="Training bowler"
	p.bowling="Spin" if int(Practice.SPEEDS[c.speed])<100 else "Pace"
	p.pace=Practice.SPEEDS[c.speed]
	p.skill=75
	selection={"mode":"PRACTICE","league":"International","home":"IND","away":"AUS","home_name":"Training XI","away_name":"Practice opponent","playing_xi":human,"opponent_xi":cpu,"settings":{"overs":6,"difficulty":c.difficulty,"pitch":c.pitch,"time":"Evening","stadium":"Practice ground","shot_assist":c.shot_assist},"toss":{"batting_first":"IND" if c.mode=="Batting" else "AUS"}}
	super._ready()
	non_striker.visible=false
	field.practice_mode=true
	bowler_picker.hide()
	bowler_picker.get_parent().hide()
	card_button.text="STATS"
	target_title=text_at(self,"",Vector2(480,239),20,Color("ffcf65"))
	coach_title=text_at(self,"",Vector2(480,329),16,Color("d2eef9"))
	# Coaching text occupies a single short line above the touch controls.
	status.text="Ready for your first delivery" if batting else "Choose the requested length and time RELEASE"
	refresh_score()
	refresh_controls()

func update_bowler_options() -> void:
	bowler_picker.clear()
	var p: Dictionary=available_bowlers[0]
	bowler_picker.add_item("%s • %d km/h" % [p.bowling,p.pace])
	bowler_picker.select(0)
	selected_bowler=0
	bowler_title.text="Training bowler"
	speed_title.text="%s • %d km/h" % [p.bowling,p.pace]

func refresh_score() -> void:
	var n=session.entries.size()
	score_title.text="PRACTICE   %d/%d" % [n,session.config.attempts]
	over_title.text=("Runs %d" if batting else "Runs conceded %d") % session.runs
	striker_title.text="Correct shots: %d" % session.correct if batting else "Target hits: %d" % session.correct
	non_striker_title.text="Perfect timing: %d" % session.perfect if batting else "Legal: %d  •  Landed: %d" % [session.legal,session.landings]
	chase_title.text="Best streak: %d" % session.best_streak
	mode_title.text=("%s DRILL • %s" % [str(session.config.mode).to_upper(),str(difficulty).to_upper()])
	var tokens=[]
	for e in session.entries.slice(maxi(0,n-6)):
		tokens.append("✓" if (e.correct and e.perfect if batting else e.correct) else "–")
	recent_title.text="LAST: "+"  ".join(PackedStringArray(tokens))
	if is_instance_valid(target_title):
		target_title.text="DRILL COMPLETE" if session.complete else ("Mixed lengths" if batting and session.config.drill=="Mixed" else "NEXT TARGET: "+Practice.LENGTHS[session.target])

func refresh_controls() -> void:
	var blocked=paused or preview_active or result_active or leaving or card_overlay!=null
	next_button.disabled=blocked or (not batting and not aim_active and not session.complete)
	var tap_mode=batting and not session.complete
	next_button.visible=not tap_mode
	continue_hint.visible=tap_mode and not blocked
	next_button.text="RESULTS" if session.complete else ("RELEASE" if aim_active else ("NEXT\nBALL" if batting else "SELECT\nLENGTH"))
	bowler_picker.disabled=true
	card_button.disabled=blocked or aim_active
	for b in buttons:
		b.disabled=blocked if not batting else (paused or leaving or card_overlay!=null or not preview_active or shot_index>=0 or result_active or not delivery.ball_in_flight())
		if session.complete or (not batting and aim_active): b.disabled=true

func start_preview() -> void:
	if paused or preview_active or result_active or leaving or card_overlay!=null: return
	if session.complete:
		results_requested.emit(session.summary())
	elif aim_active:
		release_aim()
	elif batting:
		start_delivery(session.target,{"kind":"legal"})

func preview_shot(index: int) -> void:
	if session.complete or leaving or card_overlay!=null: return
	if batting and not paused and preview_active and delivery.ball_in_flight() and shot_index<0:
		locked_ms=delivery.time_to_contact()*1000.0
	super.preview_shot(index)

func start_delivery(index: int, plan: Dictionary = {}) -> void:
	if session.complete or leaving or card_overlay!=null: return
	locked_ms=-1.0
	super.start_delivery(index,plan)

func on_arrival(data: Dictionary) -> void:
	last_delivery=data.duplicate(true)
	if batting:
		result=session.record_batting(int(data.actual_length),shot_index,shot_zone,locked_ms)
	else:
		if not ai_shot.is_empty() and shot_index<0:
			shot_index=int(ai_shot.shot)
			shot_zone=int(ai_shot.zone)
		var proposed=Batting.resolve(int(data.actual_length),shot_index,shot_zone)
		result=session.record_bowling(int(delivery_plan.get("intended",aim_length)),float(delivery_plan.get("accuracy",0.5)),proposed)
	if result.is_empty(): return
	last_delivery["outcome"]=result.duplicate(true)
	apply_outcome()
	if session.complete:
		practice_completed.emit(session.summary())

func apply_outcome() -> void:
	present_outcome()
	refresh_score()
	score_index=int(result.final_zone)
	if batting:
		result_title.text="DOT BALL" if result.runs==0 else "%d RUN%s" % [result.runs,"" if result.runs==1 else "S"]
		status.text="%s • %s" % [str(result.reason),str(result.coach)]
		last_coach="Contact: %.0f ms early • %s" % [result.remaining_ms,"correct shot" if result.correct else "wrong shot"] if float(result.remaining_ms)>=0 else "No shot selected"
	else:
		result_title.text="TARGET HIT" if result.correct else ("WIDE" if result.kind=="wide" else ("NO BALL" if result.kind=="no_ball" else "TARGET MISSED"))
		status.text=str(result.coach)
		last_coach="Release accuracy: %d%%  •  %s  •  %d runs conceded" % [roundi(float(result.accuracy)*100.0),str(result.kind).capitalize(),result.total]
	coach_title.text=last_coach
	result_title.add_theme_color_override("font_color",Color("ffcf65") if (result.correct if not batting else result.runs>0) else Color("ff665d"))
	set_batter_pose(miss_texture if result.wicket or int(result.runs)==0 or shot_index<0 else shot_textures[shot_index])
	strike_position=delivery.ball_position
	result_active=true
	result_time=0.0
	field.set_highlights(length_index,score_index)

func animate_result(delta: float) -> void:
	super.animate_result(delta)
	if not result_active:
		status.text="Drill complete • tap RESULTS" if session.complete else ("Ready for your next delivery" if batting else "Next target: "+Practice.LENGTHS[session.target])
		coach_title.text=last_coach
		refresh_controls()

func show_scorecard() -> void:
	if card_overlay!=null or leaving: return
	card_overlay=overlay_screen()
	card_overlay.z_index=101
	var layout=VBoxContainer.new()
	layout.position=Vector2(32,24)
	layout.size=Vector2(1216,672)
	card_overlay.add_child(layout)
	card_line(layout,"PRACTICE STATS",32,Color("ffcf65"))
	var scroll=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var content=VBoxContainer.new()
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	var s=session.summary()
	card_line(content,"%d / %d attempts • best streak %d" % [s.attempts,s.config.attempts,s.best_streak],24,Color.WHITE)
	for i in range(3):
		card_line(content,"%s:  %d / %d successful drills" % [Practice.LENGTHS[i],s.success_by_length[i],s.attempts_by_length[i]],20,Color("c3e7fa"))
	for i in range(s.entries.size()):
		var e: Dictionary=s.entries[i]
		card_line(content,"%02d   %s    %s    %s" % [i+1,Practice.LENGTHS[e.target],str(e.reason),str(e.coach)],18,Color.WHITE)
	var close=Button.new()
	close.text="CLOSE"
	close.custom_minimum_size.y=48
	layout.add_child(close)
	close.pressed.connect(close_scorecard)
	refresh_controls()

func request_leave() -> void:
	if leaving: return
	if session.complete:
		results_requested.emit(session.summary())
		return
	var was_paused=paused
	leaving=true
	paused=true
	refresh_controls()
	var dialog=ConfirmationDialog.new()
	dialog.title="Quit practice?"
	dialog.dialog_text="Unfinished drills are not saved. Return to practice setup?"
	dialog.ok_button_text="QUIT DRILL"
	dialog.cancel_button_text="KEEP PRACTICING"
	add_child(dialog)
	dialog.confirmed.connect(func():
		dialog.queue_free()
		back.emit())
	dialog.canceled.connect(func():
		dialog.queue_free()
		leaving=false
		paused=was_paused
		refresh_controls())
	dialog.popup_centered(Vector2i(650,200))
