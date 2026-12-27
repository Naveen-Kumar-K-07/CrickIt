extends Control
func _ready() -> void:
	if not Profile.show_intro:
		get_tree().call_deferred("change_scene_to_file","res://scenes/Main.tscn")
		return
	var intro=preload("res://intro/CrickItIntro.tscn").instantiate()
	intro.intro_finished.connect(func(): get_tree().call_deferred("change_scene_to_file","res://scenes/Main.tscn"))
	add_child(intro)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and get_child_count()>0:
		get_child(0).finish()
