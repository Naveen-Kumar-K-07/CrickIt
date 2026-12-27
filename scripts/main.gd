extends Control
const CYAN = Color("40e4e0")
const ORANGE = Color("ff7900")
var panel: VBoxContainer
var screen: String = ""
const Tournament = preload("res://scripts/tournament_engine.gd")
var tournament = Tournament.new()
var tournament_status = ""
var tournament_tab = 0
const PracticeRecords = preload("res://scripts/practice_records.gd")
var practice_records = PracticeRecords.new()
var practice_config: Dictionary={}
var practice_status=""
func practice_path() -> String:
	return "user://practice_"+Profile.player_name.sha256_text().substr(0,20)+".cfg"

func tournament_path() -> String:
	return "user://tournament_"+Profile.player_name.sha256_text().substr(0,20)+".cfg"

func _ready() -> void:
	if Profile.player_name.is_empty():
		show_login()
	else:
		show_menu()
func base(title_text: String, subtitle: String) -> void:
	GameAudio.set_context("menu")
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var bg = TextureRect.new()
	bg.texture = preload("res://assets/stadium.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 42)
	panel = VBoxContainer.new()
	panel.custom_minimum_size.x = 440
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_constant_override("separation", 12)
	margin.add_child(panel)
	label("CrickIt", 66, ORANGE)
	label("MASTER THE TIMING. RULE THE PITCH.", 18, CYAN)
	label(title_text, 32, Color.WHITE)
	label(subtitle, 18, Color("c3d6e7"))
	panel.modulate.a=0.55
	create_tween().tween_property(panel,"modulate:a",1.0,0.18)
func label(value: String, font_size: int, color: Color) -> Label:
	var item = Label.new()
	item.text = value
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	panel.add_child(item)
	return item
func style(color: Color) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = CYAN
	s.border_width_left = 4
	s.content_margin_left = 20
	s.content_margin_right = 20
	return s
func action(value: String, callback: Callable) -> Button:
	var b = Button.new()
	b.text = value
	b.custom_minimum_size = Vector2(440, 58)
	b.add_theme_font_size_override("font_size", 23)
	b.add_theme_stylebox_override("normal", style(Color("233b50e6")))
	b.add_theme_stylebox_override("hover", style(Color("ff9950")))
	b.add_theme_stylebox_override("pressed", style(ORANGE))
	b.pressed.connect(callback)
	panel.add_child(b)
	return b
func show_login() -> void:
	screen = "login"
	base("PLAYER PROFILE", "Create a local profile or play as guest.")
	var entry = LineEdit.new()
	entry.placeholder_text = "Enter player name"
	entry.max_length = 24
	entry.custom_minimum_size.y = 54
	entry.add_theme_font_size_override("font_size", 22)
	panel.add_child(entry)
	var status = label("Offline profile • no account required", 16, CYAN)
	action("CONTINUE", func():
		var name_text = entry.text.strip_edges()
		if name_text.is_empty():
			status.text = "Please enter a player name."
			return
		enter_profile(name_text, status))
	action("PLAY AS GUEST", func(): enter_profile("Guest", status))
func enter_profile(value: String, status: Label) -> void:
	Profile.player_name = value
	if Profile.save_profile() != OK:
		status.text = "Could not save profile. Try again."
		return
	show_menu()
func show_menu() -> void:
	show_home_tab("HOME")

func show_home_tab(active: String) -> void:
	screen = "menu" if active == "HOME" else ("settings" if active == "SETTINGS" else active.to_lower() + "_tab")
	base("", "")
	var margin = panel.get_parent()
	margin.remove_child(panel)
	panel.queue_free()
	panel = VBoxContainer.new()
	panel.add_theme_constant_override("separation", 12)
	margin.add_child(panel)
	var top = HBoxContainer.new()
	panel.add_child(top)
	var brand = Label.new()
	brand.text = "CrickIt"
	brand.add_theme_font_size_override("font_size", 44)
	brand.add_theme_color_override("font_color", ORANGE)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(brand)
	var profile_label = Label.new()
	profile_label.text = "PLAYER  /  " + Profile.player_name
	profile_label.add_theme_font_size_override("font_size", 22)
	top.add_child(profile_label)
	if active == "HOME":
		var quit_button = Button.new()
		quit_button.text = "EXIT"
		quit_button.custom_minimum_size = Vector2(120,48)
		quit_button.pressed.connect(confirm_game_exit)
		top.add_child(quit_button)
	var nav = HBoxContainer.new()
	panel.add_child(nav)
	for name_text in ["HOME","TOURNAMENT","PRACTICE","SETTINGS"]:
		var tab = Button.new()
		tab.text = name_text
		tab.custom_minimum_size.y = 56
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size",26)
		tab.add_theme_stylebox_override("normal",style(Color("176578") if name_text == active else Color("26394d")))
		tab.pressed.connect(show_home_tab.bind(name_text))
		nav.add_child(tab)
	if active == "SETTINGS":
		build_settings()
		return
	var grid = GridContainer.new()
	grid.columns = 2 if active == "TOURNAMENT" else 1
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",12)
	panel.add_child(grid)
	if active == "HOME":
		menu_tile(grid,"QUICK MATCH","",preload("res://assets/menu/quick.jpg"),func(): show_teams("QUICK MATCH"))
	elif active == "PRACTICE":
		menu_tile(grid,"PRACTICE MODE","Master batting and bowling",preload("res://assets/menu/practice.jpg"),show_practice_setup)
	else:
		for league_name in ["International","IPL","BBL","SA20"]:
			var art = load("res://assets/menu/league_" + league_name.to_lower() + ".jpg") as Texture2D
			menu_tile(grid,"International T20" if league_name == "International" else league_name,"",art,open_league.bind(league_name))

func menu_tile(parent: Control, heading: String, subtitle: String, art: Texture2D, callback: Callable) -> void:
	var tile = Button.new()
	tile.custom_minimum_size = Vector2(0,190)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tile.clip_contents = true
	parent.add_child(tile)
	var image = TextureRect.new()
	image.texture = art
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if subtitle.is_empty() else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade = ColorRect.new()
	shade.color = Color(0.02,0.06,0.12,0.12 if subtitle.is_empty() else 0.56)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var text = Label.new()
	text.text = heading if subtitle.is_empty() else heading + "\n" + subtitle
	text.add_theme_font_size_override("font_size",26)
	text.position = Vector2(22,22)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(text)
	tile.pressed.connect(callback)
	tile.mouse_entered.connect(func(): shade.color.a = 0.04 if subtitle.is_empty() else 0.32)
	tile.mouse_exited.connect(func(): shade.color.a = 0.12 if subtitle.is_empty() else 0.56)

func show_mode(mode: String, description: String) -> void:
	screen = "mode"
	base(mode, description)
	action("BACK TO MAIN MENU", show_menu)
func show_settings() -> void:
	show_home_tab("SETTINGS")

func build_settings() -> void:
	panel.add_theme_constant_override("separation",9)
	var status=label("Changes are saved locally",20,CYAN)
	var toggle=CheckButton.new()
	toggle.text="Sound enabled"
	toggle.add_theme_font_size_override("font_size",26)
	toggle.button_pressed=Profile.sound_enabled
	panel.add_child(toggle)
	toggle.toggled.connect(func(value: bool):
		Profile.sound_enabled=value
		GameAudio.apply_preferences()
		status.text="Preference saved" if Profile.save_profile()==OK else "Save failed")
	for key in ["master_volume","music_volume","effects_volume","crowd_volume"]:
		var row=HBoxContainer.new()
		panel.add_child(row)
		var l=Label.new()
		l.text=key.replace("_volume","").capitalize()
		l.custom_minimum_size.x=220
		l.add_theme_font_size_override("font_size",26)
		row.add_child(l)
		var slider=HSlider.new()
		slider.min_value=0.0
		slider.max_value=1.0
		slider.step=0.05
		slider.value=float(Profile.get(key))
		slider.custom_minimum_size=Vector2(250,42)
		slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(slider)
		var number=Label.new()
		number.text="%d%%" % roundi(slider.value*100)
		number.custom_minimum_size.x=90
		number.add_theme_font_size_override("font_size",26)
		row.add_child(number)
		slider.value_changed.connect(func(value: float):
			Profile.set(key,value)
			number.text="%d%%" % roundi(value*100)
			GameAudio.apply_preferences()
			status.text="Preference saved" if Profile.save_profile()==OK else "Save failed")
	var intro_toggle=CheckButton.new()
	intro_toggle.text="Play intro at startup"
	intro_toggle.add_theme_font_size_override("font_size",26)
	intro_toggle.button_pressed=Profile.show_intro
	panel.add_child(intro_toggle)
	intro_toggle.toggled.connect(func(value: bool):
		Profile.show_intro=value
		status.text="Preference saved" if Profile.save_profile()==OK else "Save failed")
	var footer=HBoxContainer.new()
	panel.add_child(footer)
	for pair in [["REPLAY INTRO",show_intro],["SWITCH PROFILE",show_login]]:
		var button=action(pair[0],pair[1])
		panel.remove_child(button)
		footer.add_child(button)
		button.custom_minimum_size=Vector2(0,60)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size",26)

func show_intro() -> void:
	screen="intro"
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var intro=preload("res://intro/CrickItIntro.tscn").instantiate()
	intro.intro_finished.connect(func(): show_settings.call_deferred())
	add_child(intro)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen=="intro" and get_child_count()>0:
			get_child(0).finish()
			return
		if (screen=="practice_field" or screen=="field") and get_child_count()>0:
			get_child(0).handle_back()
			return
		if screen != "menu" and not Profile.player_name.is_empty():
			show_menu()

var match_selection: Dictionary = {}
func show_teams(mode: String, league_name: String = "") -> void:
	screen = "teams"
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var selector = preload("res://scripts/team_screen.gd").new()
	selector.mode = mode
	if not league_name.is_empty():
		selector.league = league_name
		selector.lock_league = true
	selector.back.connect(show_tournament_menu if mode == "TOURNAMENT" else show_menu)
	selector.selected.connect(teams_confirmed)
	add_child(selector)
func teams_confirmed(selection: Dictionary) -> void:
	match_selection = selection.duplicate(true)
	screen = "squad"
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var squad = preload("res://scripts/squad_screen.gd").new()
	squad.selection = match_selection
	squad.back.connect(func(): show_teams(selection["mode"], selection["league"] if selection["mode"] == "TOURNAMENT" else ""))
	squad.confirmed.connect(squad_confirmed)
	add_child(squad)
func squad_confirmed(selection: Dictionary) -> void:
	match_selection = selection.duplicate(true)
	screen = "match_settings"
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var setup = preload("res://scripts/match_settings.gd").new()
	setup.selection = match_selection
	setup.back.connect(func(): teams_confirmed(match_selection))
	setup.confirmed.connect(start_tournament if selection.get("mode","")=="TOURNAMENT" else show_toss)
	add_child(setup)
func show_toss(selection: Dictionary) -> void:
	match_selection = selection.duplicate(true)
	screen = "toss"
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var toss = preload("res://scripts/toss_screen.gd").new()
	toss.selection = match_selection
	toss.back.connect(show_tournament if selection.has("fixture_id") else func(): squad_confirmed(match_selection))
	toss.confirmed.connect(match_ready)
	add_child(toss)
func match_ready(selection: Dictionary) -> void:
	match_selection = selection.duplicate(true)
	screen = "match_ready"
	base("MATCH READY", selection.home_name+" vs "+selection.away_name)
	label("%s | %s overs | %s" % [selection.settings.stadium,selection.settings.overs,selection.settings.difficulty],20,CYAN)
	label("Pitch: %s | %s" % [selection.settings.pitch,selection.settings.time],18,Color.WHITE)
	label("You will "+selection.toss.user_decision.to_lower()+" first",24,ORANGE)
	action("ENTER FIELD",func(): show_field(selection))
	action("TOURNAMENT HUB" if selection.has("fixture_id") else "MAIN MENU",show_tournament if selection.has("fixture_id") else show_menu)

func show_field(selection: Dictionary) -> void:
	screen = "field"
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var view = preload("res://scenes/MatchGraphics.tscn").instantiate()
	view.selection = selection.duplicate(true)
	view.exit_to_menu.connect(show_menu)
	if selection.has("fixture_id"):
		view.match_completed.connect(record_tournament_match.bind(int(selection.fixture_id)))
		view.back.connect(show_tournament)
	else:
		view.back.connect(func(): match_ready(selection))
	add_child(view)

func show_tournament_menu() -> void:
	show_home_tab("TOURNAMENT")

func open_league(league_name: String) -> void:
	tournament=Tournament.new()
	tournament_status=""
	if tournament.load_saved(tournament_path()):
		screen="tournament_menu"
		base(league_name.to_upper(), "A saved competition exists. Starting a new one replaces it after setup.")
		if str(tournament.data.league) == league_name:
			action("RESUME " + league_name.to_upper(),show_tournament)
		else:
			action("RESUME " + str(tournament.data.league).to_upper(),show_tournament)
		action("NEW " + league_name.to_upper(),func(): show_teams("TOURNAMENT",league_name))
		action("BACK",show_tournament_menu)
	else:
		show_teams("TOURNAMENT",league_name)

func start_tournament(selection: Dictionary) -> void:
	var fresh=Tournament.new()
	if not fresh.create(selection,randi()):
		show_mode("TOURNAMENT","Could not create tournament. Return and select a valid XI.")
		return
	tournament=fresh
	tournament_tab=0
	save_tournament()
	show_tournament()

func save_tournament() -> void:
	tournament_status="Tournament progress saved" if tournament.save(tournament_path())==OK else "Save failed • progress is only in memory"

func show_tournament() -> void:
	if tournament.data.is_empty():
		show_tournament_menu()
		return
	screen="tournament"
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var view=preload("res://scripts/tournament_screen.gd").new()
	view.tournament=tournament
	view.tab=tournament_tab
	view.save_message=tournament_status
	view.back.connect(show_menu)
	view.play_fixture.connect(play_tournament_fixture)
	view.simulate.connect(simulate_tournament)
	view.simulate_user.connect(simulate_user_match)
	add_child(view)

func remember_tournament_tab() -> void:
	if screen=="tournament" and get_child_count()>0:
		tournament_tab=get_child(0).tab

func play_tournament_fixture(fixture_id: int) -> void:
	remember_tournament_tab()
	var fixture=tournament.next_fixture()
	if fixture.is_empty() or int(fixture.id)!=fixture_id or not tournament.is_user_fixture(fixture):
		return
	show_toss(tournament.make_selection(fixture))

func simulate_tournament(all_to_user: bool) -> void:
	remember_tournament_tab()
	var count=0
	if all_to_user:
		count=tournament.simulate_until_user()
	elif tournament.simulate_next():
		count=1
	if count>0:
		save_tournament()
	else:
		tournament_status="No CPU match simulated."
	show_tournament()

func simulate_user_match() -> void:
	remember_tournament_tab()
	if tournament.is_user_fixture(tournament.next_fixture()) and tournament.simulate_next(true):
		save_tournament()
	else:
		tournament_status="Simulation could not finish the match."
	show_tournament()

func record_tournament_match(snapshot: Dictionary,fixture_id: int) -> void:
	if tournament.submit(fixture_id,snapshot):
		save_tournament()

func show_practice_setup() -> void:
	practice_records=PracticeRecords.new()
	practice_records.load_saved(practice_path())
	screen="practice_setup"
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var view=preload("res://scripts/practice_screen.gd").new()
	view.config=practice_config
	view.records=practice_records
	view.back.connect(show_home_tab.bind("PRACTICE"))
	view.start_requested.connect(start_practice)
	add_child(view)

func start_practice(config: Dictionary) -> void:
	practice_config=config.duplicate(true)
	practice_status=""
	screen="practice_field"
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var view=preload("res://scripts/practice_field.gd").new()
	view.practice_config=practice_config
	view.practice_completed.connect(save_practice_result)
	view.results_requested.connect(show_practice_results)
	view.exit_to_menu.connect(show_menu)
	view.back.connect(show_practice_setup)
	add_child(view)

func save_practice_result(summary: Dictionary) -> void:
	var improved=practice_records.add(summary)
	var saved=practice_records.save(practice_path())==OK
	practice_status=("NEW PERSONAL BEST • " if improved else "")+("Drill saved" if saved else "Save failed")

func show_practice_results(summary: Dictionary) -> void:
	screen="practice_results"
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var view=preload("res://scripts/practice_screen.gd").new()
	view.config=practice_config
	view.records=practice_records
	view.summary=summary
	view.save_status=practice_status
	view.back.connect(show_practice_setup)
	view.start_requested.connect(start_practice)
	add_child(view)

func confirm_game_exit() -> void:
	var dialog = ConfirmationDialog.new()
	dialog.title = "Exit CrickIt?"
	dialog.dialog_text = "Are you sure you want to exit the game?"
	dialog.ok_button_text = "EXIT"
	dialog.cancel_button_text = "CANCEL"
	add_child(dialog)
	dialog.confirmed.connect(func():
		Profile.save_profile()
		get_tree().quit())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(480,200))
