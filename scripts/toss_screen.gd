extends Control
signal back
signal confirmed(selection: Dictionary)
var selection: Dictionary = {}
var coin: Label
var status: Label
var controls: HBoxContainer
var busy = false
var won = false
var face = ""
var call = ""
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = TextureRect.new()
	bg.texture = preload("res://assets/stadium.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color("101e30ed")
	style.set_content_margin_all(28)
	style.border_color = Color("ff7900")
	style.border_width_top = 4
	panel.add_theme_stylebox_override("panel",style)
	center.add_child(panel)
	var root = VBoxContainer.new()
	root.custom_minimum_size.x = 650
	root.add_theme_constant_override("separation",18)
	panel.add_child(root)
	text(root,"CrickIt  /  MAKE YOUR CALL",32)
	text(root,selection.home_name+"  VS  "+selection.away_name,22)
	coin = text(root,"●",100)
	coin.add_theme_color_override("font_color",Color("ffc34d"))
	status = text(root,"Choose Heads or Tails",24)
	controls = HBoxContainer.new()
	root.add_child(controls)
	button("HEADS",flip.bind("Heads"))
	button("TAILS",flip.bind("Tails"))
	button("BACK",func(): back.emit())
func text(parent: Control,value: String,size: int) -> Label:
	var l = Label.new()
	l.text = value
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",size)
	parent.add_child(l)
	return l
func button(value: String,cb: Callable):
	var b = Button.new()
	b.text = value
	b.custom_minimum_size.y = 55
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",22)
	b.pressed.connect(cb)
	controls.add_child(b)
func clear_buttons():
	for c in controls.get_children():
		controls.remove_child(c)
		c.queue_free()
func flip(choice: String):
	if busy: return
	busy = true
	call = choice
	face = "Heads" if randi_range(0,1)==0 else "Tails"
	clear_buttons()
	status.text = "Coin in the air..."
	for i in range(8):
		var tween = create_tween()
		coin.pivot_offset = coin.size/2
		tween.tween_property(coin,"scale:x",0.05,0.07)
		await tween.finished
		coin.text = "H" if i%2==0 else "T"
		tween = create_tween()
		tween.tween_property(coin,"scale:x",1.0,0.07)
		await tween.finished
	coin.text = "H" if face=="Heads" else "T"
	won = face==choice
	if won:
		status.text = face+" — You won the toss!"
		button("BAT",finish.bind("Bat"))
		button("BOWL",finish.bind("Bowl"))
	else:
		var opponent_bats = randi_range(0,1)==0
		var decision = "Bowl" if opponent_bats else "Bat"
		status.text = face+" — Opponent won and chose to "+("bat" if opponent_bats else "bowl")
		button("CONTINUE",finish.bind(decision))
func finish(decision: String):
	var result = selection.duplicate(true)
	result["toss"] = {"call":call,"face":face,"winner":selection.home if won else selection.away,"user_decision":decision,"batting_first":selection.home if decision=="Bat" else selection.away}
	confirmed.emit(result)
