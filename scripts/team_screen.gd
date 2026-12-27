extends Control
signal back
signal selected(selection: Dictionary)
const Catalog = preload("res://scripts/teams.gd")
const Published = preload("res://scripts/published_squads.gd")
const JERSEY = preload("res://assets/jersey.png")
var league = "IPL"
var lock_league = false
var home = 0
var away = 1
var mode = "QUICK MATCH"
var body: VBoxContainer
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rebuild()
func text_label(parent: Control, value: String, font_size: int, tint: Color = Color.WHITE) -> Label:
	var l = Label.new()
	l.text = value
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", tint)
	parent.add_child(l)
	return l
func button(parent: Control, value: String, callback: Callable) -> Button:
	var b = Button.new()
	b.text = value
	b.custom_minimum_size.y = 48
	b.add_theme_font_size_override("font_size", 22)
	var s = StyleBoxFlat.new()
	s.bg_color = Color("243b50")
	s.border_color = Color("ff7900")
	s.border_width_bottom = 3
	b.add_theme_stylebox_override("normal", s)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b
func rebuild():
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var bg = TextureRect.new()
	bg.texture = preload("res://assets/stadium.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade = ColorRect.new()
	shade.color = Color(0.025,0.06,0.12,0.86)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side, 24)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	margin.add_child(body)
	text_label(body, "CrickIt  /  " + mode + "  /  TEAM SELECTION", 32, Color("40e4e0"))
	var tabs = HBoxContainer.new()
	body.add_child(tabs)
	for key in ([league] if lock_league else Catalog.LEAGUES.keys()):
		var b = button(tabs, key, change_league.bind(key))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if key == league:
			b.modulate = Color("ffb15b")
	var row = HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(row)
	team_card(row, true)
	var center = VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(center)
	text_label(center, "CUP" if mode=="TOURNAMENT" else "VS", 58, Color("ff7900"))
	text_label(center, league, 24, Color("40e4e0"))
	text_label(center, "Gameplay ratings: simulated", 16)
	button(center,"PUBLISHED SQUADS",show_published)
	if mode=="TOURNAMENT":
		text_label(center,"All league teams participate",22)
	else:
		team_card(row, false)
	text_label(body, "Published squad names used in matches • dated snapshots, not live availability", 17, Color("b5c8dc"))
	var footer = HBoxContainer.new()
	body.add_child(footer)
	button(footer,"  BACK  ",func(): back.emit())
	var next = button(footer,"CONFIRM TEAMS",confirm)
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
func team_card(parent: Control, own: bool):
	var list: Array = Catalog.LEAGUES[league]
	var team: Array = list[home if own else away]
	var card = VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(card)
	text_label(card,"YOUR TEAM" if own else "OPPONENT",22,Color("40e4e0"))
	var shirt = TextureRect.new()
	shirt.texture = JERSEY
	shirt.modulate = Color(team[2])
	shirt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shirt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shirt.custom_minimum_size = Vector2(280,260)
	card.add_child(shirt)
	text_label(card,team[0],32)
	var picker = OptionButton.new()
	picker.custom_minimum_size = Vector2(330,48)
	picker.add_theme_font_size_override("font_size",19)
	for i in range(list.size()):
		picker.add_item(list[i][1])
		picker.set_item_disabled(i,mode!="TOURNAMENT" and i == (away if own else home))
	picker.select(home if own else away)
	card.add_child(picker)
	picker.item_selected.connect(choose.bind(own))
func choose(index: int, own: bool):
	if own:
		home = index
		if home==away: away=(home+1)%Catalog.LEAGUES[league].size()
	else:
		away = index
	rebuild()
func change_league(key: String):
	league = key
	home = 0
	away = 1
	rebuild()
func confirm():
	var list: Array = Catalog.LEAGUES[league]
	selected.emit({"league":league,"home":list[home][0],"away":list[away][0],"home_name":list[home][1],"away_name":list[away][1],"mode":mode})

func show_published() -> void:
	var overlay=ColorRect.new()
	overlay.color=Color("0b1525fa")
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root=VBoxContainer.new()
	root.position=Vector2(24,20)
	root.size=Vector2(1232,680)
	overlay.add_child(root)
	text_label(root,"PUBLISHED SQUADS • NAME REFERENCE",28,Color("40e4e0"))
	text_label(root,"Dated offline snapshots • not live matchday squads or playable ratings",18)
	var scroll=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var pair=HBoxContainer.new()
	pair.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(pair)
	for i in ([home] if mode=="TOURNAMENT" else [home,away]):
		var team: Array=Catalog.LEAGUES[league][i]
		var record=Published.team(str(team[0]))
		var col=VBoxContainer.new()
		col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		pair.add_child(col)
		text_label(col,str(team[1]),24,Color("ffcf65"))
		if record.is_empty():
			text_label(col,"Current squad verification pending",18)
			continue
		text_label(col,str(record.season)+" • "+str(record.published),16)
		text_label(col,"%d listed names" % record.players.size(),17)
		for name_value in record.players:
			text_label(col,str(name_value),19)
		var source=Button.new()
		source.text="OPEN SOURCE"
		source.pressed.connect(func(): OS.shell_open(str(record.source)))
		col.add_child(source)
	button(root,"CLOSE",func(): overlay.queue_free())
