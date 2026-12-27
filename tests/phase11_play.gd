extends Node
const P=preload("res://scripts/practice_session.gd")
const Records=preload("res://scripts/practice_records.gd")
var checks=0
var failures=0
func check(ok: bool,desc: String) -> void:
	checks+=1
	if ok: print("PASS: ",desc)
	else:
		failures+=1
		push_error("FAIL: "+desc)

func _ready() -> void:
	var original=Profile.player_name
	Profile.player_name="phase11_test_"+str(Time.get_ticks_usec())
	var main=load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	main.show_practice_setup()
	check(main.screen=="practice_setup" and main.get_child(0).records.data.history.is_empty(),"practice menu loads new profile")
	var c=P.defaults()
	c.attempts=6
	c.drill="Short"
	c.speed="Fast pace • 145 km/h"
	main.start_practice(c)
	var f=main.get_child(0)
	f.set_process(false)
	check(f.batting and f.available_bowlers.size()==1 and f.available_bowlers[0].pace==145,"actual field configured for batting practice at selected speed")
	f.request_leave()
	check(f.leaving and f.paused,"unfinished exit asks for confirmation")
	for child in f.get_children():
		if child is ConfirmationDialog: child.canceled.emit()
	check(not f.leaving and not f.paused,"cancel resumes drill")
	f.start_preview()
	check(f.preview_active and f.delivery.length_index==2 and f.delivery.release_speed_kmh==145,"target short length released from match engine")
	f._process(f.delivery.arrival_at-0.04)
	f.preview_shot(2)
	f._process(0.1)
	f._process(0.9)
	check(f.session.runs==6 and f.session.entries.size()==1,"perfect back foot scores six in practice")
	f.show_scorecard()
	check(f.card_overlay!=null and f.next_button.disabled,"stats overlay pauses interactions")
	f.card_overlay.queue_free()
	f.card_overlay=null
	f.refresh_controls()
	for i in range(5):
		f.start_preview()
		f._process(f.delivery.arrival_at)
		f._process(0.9)
	check(f.session.complete and f.session.wickets==0 and f.selection_overlay==null and not f.field.broken_stumps,"misses do not lose wickets, show selection or terminate drill early")
	check(main.practice_records.data.history.size()==1,"finished drill auto-saves once")
	var loaded=Records.new()
	check(loaded.load_saved(main.practice_path()) and loaded.data.history.size()==1,"completed record persisted")
	f.start_preview()
	check(main.screen=="practice_results","results screen opens")
	main.get_child(0).start_requested.emit(c)
	f=main.get_child(0)
	f.set_process(false)
	check(f.session.entries.is_empty(),"retry starts new clean session")
	main.show_practice_setup()
	check(main.get_child(0).records.data.history.size()==1,"return setup displays persisted history")
	c.mode="Bowling"
	c.drill="Good"
	c.speed="Spin • 85 km/h"
	main.start_practice(c)
	f=main.get_child(0)
	f.set_process(false)
	check(f.selection_overlay==null and not f.bowler_picker.visible and f.field.practice_mode,"bowling practice starts without player selector")
	check(not f.batting and f.aim_panel.visible and f.session.target==1,"bowling drill uses requested target and accuracy meter")
	f.preview_shot(1)
	check(f.aim_active and not f.next_button.disabled,"length selection enables release")
	f._process(1.45/4.0)
	f.start_preview()
	check(f.delivery.release_speed_kmh==85 and f.delivery.length_index==1,"spinner uses selected pace with matching length")
	f._process(f.delivery.arrival_at)
	f._process(0.9)
	check(f.session.correct==1 and f.session.legal==1,"accurate green release hits target")
	for i in range(5):
		f.preview_shot(1)
		# Immediate release at far left creates a wide.
		f.start_preview()
		f._process(f.delivery.arrival_at)
		f._process(0.9)
	check(f.session.complete and f.session.entries.size()==6 and f.session.legal==1 and f.selection_overlay==null and f.session.wickets==0,"five wides count toward drill length")
	check(main.practice_records.data.history.size()==2,"bowling result stored separately")
	f.start_preview()
	check(main.screen=="practice_results","bowling results screen opens")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.practice_path()))
	Profile.player_name=original
	print("PHASE 11 PLAY: ",checks-failures,"/",checks," PASS")
	get_tree().quit(0 if failures==0 else 1)
