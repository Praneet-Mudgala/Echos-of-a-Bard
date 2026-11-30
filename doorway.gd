extends Area2D

signal player_entered(direction: Vector2i)

@export var direction: Vector2i = Vector2i.ZERO

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_entered.emit(direction)
