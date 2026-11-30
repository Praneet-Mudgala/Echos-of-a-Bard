extends Node2D

@onready var darkness = $CanvasModulate

func _input(event):
	if event.is_action_pressed("toggle_darkness"):
		darkness.visible = not darkness.visible
