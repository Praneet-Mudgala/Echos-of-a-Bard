extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$CenterContainer/VBoxContainer/MenuButton.pressed.connect(_on_menu_pressed)
	$CenterContainer/VBoxContainer/RetryButton.pressed.connect(_on_retry_pressed)


func _on_retry_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/Rooms/floor_generator.tscn")

func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/UI/main_menu.tscn")
