extends Node2D

@onready var echo_light: PointLight2D = $EchoLight

@export var max_radius: float = 75.0
@export var expansion_speed: float = 220.0
@export var fade_duration: float = 0.5

var radius: float = 0.0
var fade_timer: float = 0.0
var fading: bool = false

func _process(delta: float) -> void:
	if not fading:
		radius += expansion_speed * delta
		if radius >= max_radius:
			radius = max_radius
			fading = true
	else:
		fade_timer += delta
		if fade_timer >= fade_duration:
			queue_free()
			return
	
	echo_light.texture_scale = max(radius / 128.0, 0.01)
	
	if fading:
		var fade_amount = 1.0 - (fade_timer / fade_duration)
		echo_light.energy = 1.5 * fade_amount
	queue_redraw()


func _draw() -> void:
	var alpha = 1.0 
	if fading:
		alpha = 1.0 - (fade_timer / fade_duration)
	
	var wave_color = Color(0.314, 0.65, 0.838, alpha)
	
	draw_arc(
		Vector2.ZERO,
		radius,
		0.0,
		TAU,
		64,
		wave_color,
		2.0
	)
