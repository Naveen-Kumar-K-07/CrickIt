extends Node
const D = preload("res://scripts/delivery_engine.gd")
var failures = 0
var checks = 0

func check(value: bool, description: String) -> void:
	checks += 1
	if value:
		print("PASS: ",description)
	else:
		failures += 1
		push_error("FAIL: "+description)

func _ready() -> void:
	var pace = {"bowling":"Pace","pace":145}
	var spin = {"bowling":"Spin","pace":85}
	var a = D.new()
	var b = D.new()
	check(a.start(1,pace,"Flat") and b.start(1,spin,"Flat"),"valid pace and spin accepted")
	check(a.flight_seconds()<b.flight_seconds(),"145 km/h delivery reaches batter faster than 85 km/h")
	var equal = D.new()
	equal.start(1,{"bowling":"Spin","pace":145},"Flat")
	check(is_equal_approx(a.flight_seconds(),equal.flight_seconds()),"at equal speed pace and spin flight is identical")
	check(is_equal_approx(a.post_speed_kmh,equal.post_speed_kmh),"same pitch and speed imply identical post-bounce speed")
	check(not a.start(0,pace,"Soft"),"cannot restart active delivery")
	var hard = D.new()
	hard.start(1,pace,"Hard")
	var soft = D.new()
	soft.start(1,pace,"Soft")
	check(hard.post_speed_kmh>soft.post_speed_kmh and hard.post_bounce_time<soft.post_bounce_time,"hard surface retains more speed than soft")
	check(is_equal_approx(hard.pre_bounce_time,soft.pre_bounce_time),"pitch does not affect speed before bounce")
	var rejected = D.new()
	check(not rejected.start(-1,pace,"Flat") and not rejected.start(3,pace,"Flat"),"invalid length rejected")
	check(not rejected.start(0,{"bowling":"None","pace":0},"Flat"),"non-bowler rejected")
	check(not rejected.start(0,{"bowling":"Pace","pace":0},"Flat"),"zero speed rejected")
	check(D.detect_length(50.0)==-1,"outside pitching zones detected")
	for pitch in D.PITCH_RETENTION:
		for length in range(3):
			for player in [pace,spin]:
				var sim = D.new()
				var events: Array = []
				sim.released.connect(func(): events.append("release"))
				sim.pitched.connect(func(actual: int, point: Vector2): events.append(["pitch",actual,point]))
				sim.arrived.connect(func(_result: Dictionary): events.append("arrival"))
				sim.start(length,player,pitch)
				sim.advance(sim.release_at*0.5)
				var hidden = not sim.ball_in_flight()
				sim.advance(sim.release_at-sim.elapsed+sim.pre_bounce_time*0.5)
				var before = sim.ball_in_flight() and not sim.bounce_emitted
				sim.advance(sim.pitch_at-sim.elapsed+sim.post_bounce_time*0.01)
				var landed = sim.bounce_emitted and sim.state==D.State.POST_BOUNCE
				sim.advance(sim.arrival_at+1.0)
				var endpoint = absf(sim.ball_position.x-D.CONTACT_X)<0.01
				var contact_y: float = [465.0,425.0,378.0][length]
				var correct_height = absf(sim.ball_position.y-contact_y)<0.01
				var valid_events = events.size()==3 and events[0]=="release" and events[1][0]=="pitch" and events[1][1]==length and events[1][2].is_equal_approx(sim.bounce_point) and events[2]=="arrival"
				check(hidden and before and landed and endpoint and correct_height and valid_events and sim.state==D.State.COMPLETE,"%s / length %d / %s: release, bounce, contact and ordered events" % [pitch,length,player.bowling])
				sim.advance(1.0)
				check(events.size()==3,"completed delivery emits no duplicate events")
	var burst = D.new()
	var burst_events: Array = []
	burst.released.connect(func(): burst_events.append("release"))
	burst.pitched.connect(func(_l: int,_p: Vector2): burst_events.append("pitch"))
	burst.arrived.connect(func(_data: Dictionary): burst_events.append("arrival"))
	burst.start(2,pace,"Flat")
	burst.advance(30.0)
	check(burst_events==["release","pitch","arrival"],"large frame delta maintains all events in sequence")
	check(burst.start(0,spin,"Dry"),"next delivery can start after completion")
	var initial_time = burst.elapsed
	burst.advance(-1.0)
	burst.advance(NAN)
	check(burst.elapsed==initial_time,"invalid time deltas ignored")
	var step = D.new()
	var coarse = D.new()
	step.start(1,pace,"Green")
	coarse.start(1,pace,"Green")
	for i in range(120):
		step.advance(1.0/120.0)
	coarse.advance(1.0)
	check(step.ball_position.distance_to(coarse.ball_position)<0.01 and step.state==coarse.state,"simulation independent of frame subdivision")
	print("PHASE 6 DELIVERY: ",checks-failures,"/",checks," PASS")
	get_tree().quit(0 if failures==0 else 1)
