extends Control
signal back
signal confirmed(selection: Dictionary)
const Squads = preload("res://scripts/squads.gd")
var selection: Dictionary
var roster: Array
var xi: Array = []
var captain: int = 0
var keeper: int = 4
var picked: int = 0
var status: String = ""
var body: VBoxContainer
var squad_scroll: ScrollContainer
var xi_scroll: ScrollContainer
var squad_offset: int = 0
var xi_offset: int = 0
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	roster = Squads.roster(selection["home"])
	for i in range(11):
		xi.append(i)
	if selection.has("playing_xi"):
		xi.clear()
		for player in selection.playing_xi:
			for i in range(roster.size()):
				if roster[i].id == player.id: xi.append(i)
		if xi.size()!=11:
			xi=range(11)
		for i in range(roster.size()):
			if roster[i].id == selection.get("captain", ""): captain = i
			if roster[i].id == selection.get("keeper", ""): keeper = i
	rebuild()
func label(parent: Control, value: String, size: int = 20, tint: Color = Color.WHITE) -> Label:
	var l = Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",tint)
	parent.add_child(l)
	return l
func button(parent: Control, value: String, cb: Callable) -> Button:
	var b = Button.new()
	b.text = value
	b.custom_minimum_size.y = 32
	b.add_theme_font_size_override("font_size",18)
	var s = StyleBoxFlat.new()
	s.bg_color = Color("243b50")
	s.border_width_bottom = 2
	s.border_color = Color("ff7900")
	b.add_theme_stylebox_override("normal",s)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b
func rebuild():
	if is_instance_valid(squad_scroll): squad_offset = squad_scroll.scroll_vertical
	if is_instance_valid(xi_scroll): xi_offset = xi_scroll.scroll_vertical
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var bg = ColorRect.new()
	bg.color = Color("0b1525")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,20)
	body = VBoxContainer.new()
	margin.add_child(body)
	label(body,"CrickIt / SQUAD SELECTION / "+selection["home_name"],30,Color("40e4e0"))
	label(body,"PUBLISHED SQUAD • game ratings and roles are simulated • UNK: role unclassified" if roster[0].get("published",false) else "DEMO SQUAD • fictional names and ratings",17,Color("ffb15b"))
	var row = HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(row)
	var left = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	label(left,"AVAILABLE SQUAD   |   TIMING / TECH / BOWL",19,Color("40e4e0"))
	var scroll = ScrollContainer.new()
	squad_scroll = scroll
	configure_scroll(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(scroll)
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_theme_constant_override("separation", 5)
	scroll.add_child(list)
	for i in range(roster.size()):
		var p: Dictionary = roster[i]
		var b = button(list,"%s  %s  %s   %d / %d / %d" % ["✓" if i in xi else "+",p.name,p.role,p.timing,p.technique,p.skill],toggle_player.bind(i))
		b.custom_minimum_size.y = 48
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.mouse_force_pass_scroll_events = true
		if i in xi: b.modulate = Color("9be4e3")
	var right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	label(right,"FINAL XI  (%d/11) • batting order" % xi.size(),20,Color("40e4e0"))
	var order_scroll = ScrollContainer.new()
	xi_scroll = order_scroll
	configure_scroll(order_scroll)
	order_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(order_scroll)
	var order = VBoxContainer.new()
	order.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order.mouse_filter = Control.MOUSE_FILTER_PASS
	order.add_theme_constant_override("separation", 5)
	order_scroll.add_child(order)
	for i in range(xi.size()):
		var id: int = xi[i]
		var b = button(order,"%02d  %s  %s%s" % [i+1,roster[id].name,"(C)" if id==captain else ""," (WK)" if id==keeper else ""],select_player.bind(id))
		b.custom_minimum_size.y = 48
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.mouse_force_pass_scroll_events = true
		if id == picked: b.modulate = Color("ffb15b")
	var tools = HBoxContainer.new()
	right.add_child(tools)
	button(tools,"UP",move.bind(-1))
	button(tools,"DOWN",move.bind(1))
	button(tools,"CAPTAIN",appoint_captain)
	button(tools,"KEEPER",appoint_keeper)
	var detail = HBoxContainer.new()
	body.add_child(detail)
	var portrait = TextureRect.new()
	portrait.texture = preload("res://assets/player.png")
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(75,75)
	detail.add_child(portrait)
	var p: Dictionary = roster[picked]
	label(detail,"Generic avatar | %s • %s • %s • %d km/h" % [p.name,p.role,p.bowling,p.pace],18)
	label(body,status,17,Color("ffb15b"))
	var footer = HBoxContainer.new()
	body.add_child(footer)
	button(footer,"BACK",func(): back.emit())
	var next = button(footer,"CONFIRM PLAYING XI",confirm)
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	call_deferred("restore_scroll", scroll, order_scroll)

func configure_scroll(scroll: ScrollContainer) -> void:
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	scroll.follow_focus = false
	scroll.scroll_deadzone = 12
	scroll.clip_contents = true
	scroll.custom_minimum_size = Vector2(0, 120)
	var bar = scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 16

func restore_scroll(available: ScrollContainer, final_xi: ScrollContainer) -> void:
	if not is_inside_tree(): return
	await get_tree().process_frame
	if not is_inside_tree(): return
	if is_instance_valid(available) and available == squad_scroll:
		available.scroll_vertical = squad_offset
	if is_instance_valid(final_xi) and final_xi == xi_scroll:
		final_xi.scroll_vertical = xi_offset
func toggle_player(i: int):
	if i in xi:
		select_player(i)
		return
	var pos = xi.find(picked)
	if pos < 0:
		status = "Select a Playing XI player first."
	else:
		var old = picked
		xi[pos] = i
		if captain == old: captain = i
		if keeper == old: keeper = i if roster[i].role == "WK" else -1
		picked = i
		status = "Player swapped. Check captain and keeper before confirming."
	rebuild()
func select_player(i: int):
	picked = i
	status = "Select a reserve to replace this player, or use UP / DOWN."
	rebuild()
func move(delta: int):
	var pos = xi.find(picked)
	if pos >= 0 and pos+delta >= 0 and pos+delta < xi.size():
		xi.remove_at(pos)
		xi.insert(pos+delta,picked)
	rebuild()
func appoint_captain():
	if picked in xi: captain = picked
	rebuild()
func appoint_keeper():
	if picked in xi and roster[picked].role == "WK":
		keeper = picked
		status = ""
	else: status = "Select a wicketkeeper from the final XI."
	rebuild()
func confirm():
	var bowlers = 0
	for i in xi:
		if roster[i].bowling != "None": bowlers += 1
	if xi.size()!=11 or captain not in xi or keeper not in xi or bowlers < 5:
		status = "Need 11 players, captain, wicketkeeper and at least 5 bowling options."
		rebuild()
		return
	var result = selection.duplicate(true)
	result["playing_xi"] = []
	for i in xi: result.playing_xi.append(roster[i].duplicate(true))
	result["captain"] = roster[captain].id
	result["keeper"] = roster[keeper].id
	result["opponent_xi"] = Squads.roster(selection["away"]).slice(0,11)
	confirmed.emit(result)
