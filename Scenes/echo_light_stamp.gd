extends Node2D

@export var fade_duration: float = 1.3
@export var light_energy: float = 0.2
@export var light_radius: float = 45.0

@onready var stamp_light: PointLight2D = $StampLight

var fade_timer: float = 0.0

func _ready() -> void:
	stamp_light.energy = light_energy
	stamp_light.texture_scale = light_radius / 128.0



func _process(delta: float) -> void:
	fade_timer += delta
	var fade_amount = 1.0 - (fade_timer / fade_duration)
	stamp_light.energy = light_energy * fade_amount
	
	if fade_timer >= fade_duration:
		queue_free()
