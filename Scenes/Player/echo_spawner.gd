extends Node2D

const ECHO_WAVE = preload("res://Scenes/echo_wave.tscn")

func create_echo() -> void:
	var echo = ECHO_WAVE.instantiate()
	
	get_tree().current_scene.add_child(echo)
	echo.global_position = global_position
