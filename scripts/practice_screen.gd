extends Control
signal back
signal start_requested(config: Dictionary)
const Session=preload("res://scripts/practice_session.gd")
var config: Dictionary={}
var records
var summary: Dictionary={}
var save_status=""
var root: VBoxContainer
var best_label: Label

func _ready() -> void:
	config=Session.validated(config)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	build()

func label_at(parent: Control, value: String, font_size: int=20, color: Color=Color.WHITE) -> Label:
	var l=Label.new()
	l.text=value
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func action(parent: Control, value: String, callback: Callable) -> Button:
	var b=Button.new()
	b.text=value
	b.custom_minimum_size.y=50
	b.add_theme_font_size_override("font_size",20)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var style=StyleBoxFlat.new()
	style.bg_color=Color("1d354a")
	style.border_color=Color("40e4e0")
	style.border_width_bottom=3
	style.set_corner_radius_all(7)
	b.add_theme_stylebox_override("normal",style)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func build() -> void:
	var bg=TextureRect.new()
	bg.texture=preload("res://assets/stadium.png")
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate=Color(0.27,0.35,0.45)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin=MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,26)
	root=VBoxContainer.new()
	root.add_theme_constant_override("separation",9)
	margin.add_child(root)
	label_at(root,"CrickIt  /  "+("PRACTICE" if summary.is_empty() else "DRILL RESULTS"),32,Color("40e4e0"))
	if summary.is_empty(): build_setup()
	else: build_result()

func build_setup() -> void:
	var row=HBoxContainer.new()
	row.add_theme_constant_override("separation",28)
	row.size_flags_vertical=Control.SIZE_EXPAND_FILL
	root.add_child(row)
	var left=VBoxContainer.new()
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation",7)
	row.add_child(left)
	var keys=["mode","drill","attempts","difficulty","speed","pitch","shot_assist"]
	var names=["TRAINING MODE","LENGTH DRILL","DELIVERIES","DIFFICULTY","BOWLER SPEED","PITCH","SHOT ASSIST"]
	for i in range(keys.size()):
		var key: String=keys[i]
		var field_row=HBoxContainer.new()
		left.add_child(field_row)
		var l=label_at(field_row,names[i],17,Color("c3d6e7"))
		l.custom_minimum_size.x=170
		var picker=OptionButton.new()
		picker.custom_minimum_size=Vector2(300,44)
		picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		picker.add_theme_font_size_override("font_size",20)
		for value in Session.OPTIONS[key]:
			picker.add_item(("On" if value else "Off") if key=="shot_assist" else str(value))
		picker.select(Session.OPTIONS[key].find(config[key]))
		field_row.add_child(picker)
		picker.item_selected.connect(change.bind(key))
	best_label=label_at(left,"",18,Color("ffcf65"))
	refresh_best()
	var right=VBoxContainer.new()
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(right)
	label_at(right,"HOW TO PRACTICE",22,Color("40e4e0"))
	var tip=label_at(right,"Batting: choose the matching shot and hit the upper timing zones.\n\nBowling: select the requested length and release in the green centre.\n\nEvery attempt counts, even a miss, wide or no-ball. No wickets or player changes in practice.",20)
	tip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size.x=420
	label_at(right,"RECENT COMPLETED DRILLS",20,Color("40e4e0"))
	var scroll=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	right.add_child(scroll)
	var history=VBoxContainer.new()
	history.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(history)
	if records.data.history.is_empty():
		label_at(history,"No completed drills yet.",18,Color("b5c8dc"))
	else:
		for s in records.data.history:
			var c: Dictionary=s.config
			label_at(history,"%s • %s • %s  |  %d %s" % [c.mode,c.drill,c.difficulty,Session.best_metric(s),"runs" if c.mode=="Batting" else "target hits"],18)
	var footer=HBoxContainer.new()
	root.add_child(footer)
	action(footer,"MAIN MENU",func(): back.emit())
	action(footer,"START PRACTICE",func(): start_requested.emit(config.duplicate(true)))

func change(index: int,key: String) -> void:
	config[key]=Session.OPTIONS[key][index]
	refresh_best()

func refresh_best() -> void:
	var best: Dictionary=records.best_for(config)
	best_label.text="Personal best: —" if best.is_empty() else "Personal best: %d %s • streak %d" % [Session.best_metric(best),"runs" if config.mode=="Batting" else "target hits",best.best_streak]

func build_result() -> void:
	var batting: bool=summary.config.mode=="Batting"
	var n=summary.attempts
	label_at(root,"%s • %s • %s • %d deliveries" % [summary.config.mode,summary.config.drill,summary.config.difficulty,n],22)
	label_at(root,"%d RUNS" % summary.runs if batting else "%d / %d TARGET HITS" % [summary.successes,n],38,Color("ffcf65"))
	var stats=HBoxContainer.new()
	root.add_child(stats)
	var values=[["Correct shots",summary.correct],["Perfect timing",summary.perfect],["Best streak",summary.best_streak]] if batting else [["Legal deliveries",summary.legal],["Target landings",summary.landings],["Release accuracy",str(summary.accuracy)+"%"],["Best streak",summary.best_streak]]
	for v in values:
		var col=VBoxContainer.new()
		col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		stats.add_child(col)
		label_at(col,str(v[0]),17,Color("c3d6e7"))
		label_at(col,str(v[1]),30,Color.WHITE)
	var section=HBoxContainer.new()
	section.size_flags_vertical=Control.SIZE_EXPAND_FILL
	root.add_child(section)
	var drill=VBoxContainer.new()
	drill.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	section.add_child(drill)
	label_at(drill,"LENGTH BREAKDOWN",22,Color("40e4e0"))
	for i in range(3):
		var count=int(summary.attempts_by_length[i])
		var hits=int(summary.success_by_length[i])
		label_at(drill,"%s    %d / %d" % [Session.LENGTHS[i],hits,count],19)
		var bar=ProgressBar.new()
		bar.max_value=maxi(count,1)
		bar.value=hits
		bar.show_percentage=false
		bar.custom_minimum_size.y=17
		drill.add_child(bar)
	label_at(drill,"Success = matching shot + perfect timing" if batting else "Success = accurate release and requested length",16,Color("c3d6e7"))
	var right=VBoxContainer.new()
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	section.add_child(right)
	label_at(right,"DELIVERY REVIEW",22,Color("40e4e0"))
	var scroll=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	right.add_child(scroll)
	var list=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for i in range(summary.entries.size()):
		var e: Dictionary=summary.entries[i]
		label_at(list,"%02d  •  %s  •  %s" % [i+1,Session.LENGTHS[e.target],str(e.reason)],18,Color("ffcf65") if e.correct else Color.WHITE)
	label_at(root,save_status,18,Color("40e4e0"))
	var footer=HBoxContainer.new()
	root.add_child(footer)
	action(footer,"PRACTICE SETUP",func(): back.emit())
	action(footer,"RETRY DRILL",func(): start_requested.emit(config.duplicate(true)))
