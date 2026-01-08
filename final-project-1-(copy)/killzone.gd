extends Area2D

@onready var timer: = $Timer
var triggered := false

func _on_body_entered(body: Node2D) -> void:
	if triggered:
		return

	if body.name != "Sonic":
		return

	triggered = true
	print("You Died...")

	monitoring = false
	timer.start()

func _on_timer_timeout() -> void:
	get_tree().change_scene_to_file(get_tree().current_scene.scene_file_path)
