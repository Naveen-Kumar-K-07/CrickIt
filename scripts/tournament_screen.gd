extends Control
signal back
signal play_fixture(fixture_id: int)
signal simulate(all_to_user: bool)
signal simulate_user
var tournament
var save_message=""
var tab=0
var root: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rebuild()

func text_at(parent: Control, value: String, font_size: int=19, color: Color=Color.WHITE) -> Label:
	var l=Label.new()
	l.text=value
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func button(parent: Control,value: String,callback: Callable) -> Button:
	var b=Button.new()
	b.text=value
	b.custom_minimum_size.y=46
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",19)
	var normal=StyleBoxFlat.new()
	normal.bg_color=Color("1d354a")
	normal.border_color=Color("40e4e0")
	normal.border_width_bottom=2
	normal.set_corner_radius_all(6)
	b.add_theme_stylebox_override("normal",normal)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var bg=ColorRect.new()
	bg.color=Color("0a1728")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin=MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,24)
	root=VBoxContainer.new()
	root.add_theme_constant_override("separation",10)
	margin.add_child(root)
	var d: Dictionary=tournament.data
	text_at(root,"CrickIt  /  "+str(d.league).to_upper()+" TOURNAMENT",32,Color("40e4e0"))
	var played=0
	for f in d.fixtures:
		if not f.result.is_empty(): played+=1
	text_at(root,"%s  •  %s overs  •  %s  •  %d matches completed" % [tournament.team_name(d.user_team),d.settings.overs,str(d.stage).capitalize(),played],20)
	var next: Dictionary=tournament.next_fixture()
	if d.stage=="complete":
		text_at(root,"CHAMPION  •  "+tournament.team_name(d.champion),28,Color("ffc34d"))
	elif not next.is_empty():
		text_at(root,"NEXT  •  "+tournament.type_label(next.stage)+"  •  "+str(next.home)+" vs "+str(next.away),24,Color("ffc34d"))
	var tabs=HBoxContainer.new()
	root.add_child(tabs)
	for i in range(4):
		var b=button(tabs,["STANDINGS","FIXTURES","ORANGE CAP","PURPLE CAP"][i],change_tab.bind(i))
		if i==tab: b.modulate=Color("ffb15b")
	var scroll=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var list=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	match tab:
		0: draw_standings(list)
		1: draw_fixtures(list)
		2: draw_leaders(list,true)
		3: draw_leaders(list,false)
	text_at(root,save_message if not save_message.is_empty() else "Local tournament • published squads • custom fixtures",16,Color("b5c8dc"))
	var footer=HBoxContainer.new()
	root.add_child(footer)
	button(footer,"MAIN MENU",func(): back.emit())
	if not next.is_empty():
		if tournament.is_user_fixture(next):
			button(footer,"PLAY MATCH",func(): play_fixture.emit(int(next.id)))
			button(footer,"SIMULATE MY MATCH",func(): simulate_user.emit())
		else:
			button(footer,"SIMULATE NEXT",func(): simulate.emit(false))
			button(footer,"SIM TO MY MATCH",func(): simulate.emit(true))

func change_tab(index: int) -> void:
	tab=index
	rebuild()

func row(list: Control, values: Array, widths: Array, color: Color=Color.WHITE) -> void:
	var panel=PanelContainer.new()
	var style=StyleBoxFlat.new()
	style.bg_color=Color("182e43") if list.get_child_count()%2==0 else Color("122338")
	style.set_content_margin_all(5)
	panel.add_theme_stylebox_override("panel",style)
	list.add_child(panel)
	var h=HBoxContainer.new()
	panel.add_child(h)
	for i in range(values.size()):
		var l=text_at(h,str(values[i]),18,color)
		l.custom_minimum_size.x=widths[i]
		if i==1: l.size_flags_horizontal=Control.SIZE_EXPAND_FILL

func draw_standings(list: Control) -> void:
	row(list,["#","TEAM","P","W","L","T","PTS","NRR"],[45,250,55,55,55,55,75,130],Color("40e4e0"))
	var table: Array=tournament.standings()
	for i in range(table.size()):
		var t: Dictionary=table[i]
		var tint=Color("ffc34d") if t.team==tournament.data.user_team else Color.WHITE
		row(list,[i+1,tournament.team_name(t.team),t.p,t.w,t.l,t.t,t.pts,"%+.3f" % t.nrr],[45,250,55,55,55,55,75,130],tint)
	text_at(list,"Top four qualify • win 2 pts • tie 1 pt • NRR includes full quota for all-out innings",16,Color("b5c8dc"))
	if tournament.data.stage!="league":
		text_at(list,"Knockout ties: higher league seed advances.",16,Color("b5c8dc"))

func draw_fixtures(list: Control) -> void:
	row(list,["MATCH","TEAMS","RESULT"],[160,400,390],Color("40e4e0"))
	for f in tournament.data.fixtures:
		var title="Round %d" % f.round if f.stage=="league" else tournament.type_label(f.stage)
		var result="Upcoming" if f.result.is_empty() else str(f.result.text)
		if not f.cards.is_empty():
			var a: Dictionary=f.cards[0]
			var b: Dictionary=f.cards[1]
			result="%s %d/%d  •  %s %d/%d  |  %s" % [a.batting_code,a.runs,a.wickets,b.batting_code,b.runs,b.wickets,result]
		row(list,[title,str(f.home)+" vs "+str(f.away),result],[160,200,390],Color("ffc34d") if tournament.is_user_fixture(f) else Color.WHITE)

func draw_leaders(list: Control, batting: bool) -> void:
	row(list,["#","PLAYER","TEAM","RUNS" if batting else "WICKETS","SR" if batting else "ECON"],[55,400,130,120,120],Color("40e4e0"))
	var players: Array=tournament.leaders(batting)
	if players.is_empty():
		text_at(list,"No matches completed yet.",20,Color("b5c8dc"))
		return
	for i in range(mini(30,players.size())):
		var p: Dictionary=players[i]
		if p.value==0: break
		var rate=0.0 if p.balls==0 else (100.0*p.runs/p.balls if batting else 6.0*p.runs/p.balls)
		row(list,[i+1,p.name,p.team,p.value,"%.2f" % rate],[55,400,130,120,120],Color("ffc34d") if i==0 else Color.WHITE)
