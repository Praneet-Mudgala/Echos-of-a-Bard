extends Control

func _ready() -> void:
	$CenterContainer/VBoxContainer/PlayButton.pressed.connect(_on_play_pressed)
	$CenterContainer/VBoxContainer/ControlsButton.pressed.connect(_on_controls_pressed)

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/Rooms/floor_generator.tscn")

func _on_controls_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/UI/ControlScreen.tscn")
