extends Node2D

const ZONE_NAMES = ["FULL", "GOOD", "SHORT"]
const SCORE_NAMES = ["W", "1", "2", "4", "6"]
const ZONE_COLORS = [Color("54cf6d"), Color("f3d04a"), Color("ef8551")]
const SCORE_COLORS = [Color("e23e40"), Color("f19938"), Color("ecd647"), Color("8ac650"), Color("24b66f")]
const PITCH_Y = 510.0
const BOUNCE_X = [300.0, 458.0, 616.0]
var active_length: int = -1
var active_score: int = -1
var ball_position = Vector2(1020, 370)
var ball_visible = false
var assist = true
var broken_stumps = false
var practice_mode = false

func set_highlights(length_index: int, score_index: int) -> void:
	active_length = length_index
	active_score = score_index
	queue_redraw()

func _draw() -> void:
	var font = ThemeDB.fallback_font
	# Near-batter landing bands; independent of the background.
	for i in range(3):
		var x = BOUNCE_X[i]
		var points = PackedVector2Array([Vector2(x-70,PITCH_Y-22),Vector2(x+70,PITCH_Y-22),Vector2(x+80,PITCH_Y+7),Vector2(x-80,PITCH_Y+7)])
		var c: Color = ZONE_COLORS[i]
		c.a = 1.0 if i == active_length else 0.18
		draw_colored_polygon(points,c)
		if assist:
			var label: String = ZONE_NAMES[i]
			var extent = font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18)
			draw_string(font,Vector2(x-extent.x/2,PITCH_Y),label,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color(1,1,1,0.95 if i==active_length else 0.55))
	# Both sets of stumps are independent geometry.
	for x in [110.0, 835.0]:
		draw_line(Vector2(x-16,PITCH_Y+8),Vector2(x+40,PITCH_Y+8),Color("f8f3db"),2.0,true)
		for j in range(3):
			var tip = Vector2(x+j*6+(-17+j*16 if broken_stumps and x==110.0 else 0),PITCH_Y-55)
			draw_line(tip,Vector2(x+j*6,PITCH_Y+1),Color("b32930"),5,true)
			draw_line(tip+Vector2(-1,2),Vector2(x+j*6-1,PITCH_Y),Color("fcaa84"),1.3,true)
		if not broken_stumps or x!=110.0:
			draw_line(Vector2(x-2,PITCH_Y-56),Vector2(x+14,PITCH_Y-56),Color("f8e4bd"),4,true)
	# Curved meter, bottom W to top 6, all five segments separate.
	var center = Vector2(785,350)
	var radius = 462.0
	for i in range(5):
		var a = deg_to_rad(32.0-i*13.0)
		var b = a-deg_to_rad(12.0)
		var pts = PackedVector2Array()
		for j in range(19):
			var angle = lerpf(a,b,j/18.0)
			pts.append(center + Vector2.from_angle(angle)*(radius+25))
		for j in range(18,-1,-1):
			var angle = lerpf(a,b,j/18.0)
			pts.append(center + Vector2.from_angle(angle)*(radius-25))
		var c: Color = SCORE_COLORS[i]
		c.a = 1.0 if i == active_score else 0.23
		draw_colored_polygon(pts,c)
		pts.append(pts[0])
		draw_polyline(pts,Color(0.93,0.97,1,0.9 if i==active_score else 0.42),2.0,true)
		var mid = center + Vector2.from_angle((a+b)/2)*radius
		var s: String = "0" if practice_mode and i==0 else SCORE_NAMES[i]
		var extent = font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,30)
		draw_string(font,mid+Vector2(-extent.x/2,10),s,HORIZONTAL_ALIGNMENT_LEFT,-1,30,Color(1,1,1,0.95 if i==active_score else 0.65))
		if i == active_score:
			draw_colored_polygon(PackedVector2Array([mid+Vector2(-47,0),mid+Vector2(-64,-8),mid+Vector2(-64,8)]),Color.WHITE)
	if ball_visible:
		draw_circle(ball_position+Vector2(1,2),6,Color(0,0,0,0.5))
		draw_circle(ball_position,5.5,Color("c32d39"))
		draw_arc(ball_position,3.3,-2.1,1.2,12,Color("fff3db"),1.0,true)
