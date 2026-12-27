extends Node2D
## Short, nonblocking visual celebration. Does not influence the ball or scores.
var elapsed=0.0
var active=false
var accent=Color("ffcf65")
var particles: Array=[]
var kind=""
const DURATION=0.78

func trigger(outcome: Dictionary) -> void:
	kind=""
	if bool(outcome.get("wicket",false)): kind="wicket"
	elif int(outcome.get("runs",0))>=4: kind="boundary"
	if kind.is_empty():
		active=false
		queue_redraw()
		return
	accent=Color("ff6f62") if kind=="wicket" else Color("ffcf65")
	particles.clear()
	for i in range(20):
		var angle=TAU*float(i)/20.0
		particles.append(Vector2.from_angle(angle)*(72.0+float(i%4)*17.0))
	elapsed=0.0
	active=true
	queue_redraw()

func advance(delta: float) -> void:
	if not active: return
	elapsed=minf(DURATION,elapsed+maxf(0.0,delta))
	active=elapsed<DURATION
	queue_redraw()

func _draw() -> void:
	if not active: return
	var p=elapsed/DURATION
	var center=Vector2(640,293)
	var fade=1.0-p
	var ring=accent
	ring.a=fade*0.65
	draw_arc(center,36.0+p*114.0,0,TAU,48,ring,3.0,true)
	for i in range(particles.size()):
		var color=accent
		color.a=fade*0.85
		var point=center+particles[i]*(0.4+p*1.6)+Vector2(0,p*p*38.0)
		draw_line(point,point-particles[i].normalized()*8.0,color,3.0,true)
