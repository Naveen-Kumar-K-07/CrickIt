extends Control
signal back
signal confirmed(selection: Dictionary)
var selection: Dictionary = {}
var settings: Dictionary = {}
var preview: TextureRect
const OPTIONS = {"stadium":["Mumbai","Chennai","Bengaluru","London","Melbourne","Johannesburg","Dhaka","Galle"],"overs":[1,2,5,10,20,50],"difficulty":["Easy","Medium","Hard","Expert"],"pitch":["Hard","Flat","Green","Dry","Soft"],"time":["Day","Evening","Night"],"shot_assist":[true,false]}
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings = selection.get("settings", {"stadium":"Mumbai","overs":10,"difficulty":"Medium","pitch":"Hard","time":"Day","shot_assist":true}).duplicate(true)
	var bg = ColorRect.new()
	bg.color = Color("0b1525")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,24)
	var root = VBoxContainer.new()
	margin.add_child(root)
	title(root,"CrickIt  /  TOURNAMENT SETTINGS" if selection.get("mode","")=="TOURNAMENT" else "CrickIt  /  MATCH SETTINGS",32)
	title(root,selection.home_name+"  •  "+selection.league if selection.get("mode","")=="TOURNAMENT" else selection.home_name+"  VS  "+selection.away_name,22)
	var row = HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(row)
	var left = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	preview = TextureRect.new()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(preview)
	title(left,"Illustrative stadium preview",16)
	var right = VBoxContainer.new()
	right.custom_minimum_size.x = 440
	row.add_child(right)
	for key in OPTIONS:
		title(right,key.replace("_"," ").to_upper(),15)
		var picker = OptionButton.new()
		picker.custom_minimum_size.y = 30
		picker.add_theme_font_size_override("font_size",20)
		for value in OPTIONS[key]:
			picker.add_item(("On" if value else "Off") if key=="shot_assist" else str(value))
		picker.select(OPTIONS[key].find(settings[key]))
		picker.item_selected.connect(change.bind(key))
		right.add_child(picker)
	var footer = HBoxContainer.new()
	root.add_child(footer)
	button(footer,"BACK",func(): back.emit())
	button(footer,"CREATE TOURNAMENT" if selection.get("mode","")=="TOURNAMENT" else "CONTINUE TO TOSS",finish)
	refresh_preview()
func title(parent: Control, value: String, size: int):
	var l = Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color("40e4e0"))
	parent.add_child(l)
func button(parent: Control, value: String, cb: Callable):
	var b = Button.new()
	b.text = value
	b.custom_minimum_size = Vector2(200,48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",22)
	var s = StyleBoxFlat.new()
	s.bg_color = Color("d65b00")
	b.add_theme_stylebox_override("normal",s)
	b.pressed.connect(cb)
	parent.add_child(b)
func change(index: int,key: String):
	settings[key] = OPTIONS[key][index]
	refresh_preview()
func refresh_preview():
	preview.texture = preload("res://assets/stadium_day.png") if settings.time=="Day" else preload("res://assets/stadium.png")
	preview.modulate = Color("8799cf") if settings.time=="Night" else Color.WHITE
func finish():
	var result = selection.duplicate(true)
	result["settings"] = settings.duplicate(true)
	confirmed.emit(result)
