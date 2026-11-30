extends Node2D

const LIGHT_STAMP = preload("res://Scenes/echo_light_stamp.tscn")
const LIGHT_RADIUS: float = 65.0
const BOUNCE_ENERGY_LOSS: float = 0.35

@export var light_stamp_interval: float = 0.06
@export var travel_speed: float = 220.0
@export var max_distance: float = 250.0
@export var max_bounces: int = 3
@export var wall_collision_mask: int = 1

@onready var echo_ray: RayCast2D = $EchoRay
@onready var echo_light: PointLight2D = $EchoLight

var light_stamp_timer: float = 0.0
var direction: Vector2 = Vector2.RIGHT
var distance_traveled: float = 0.0
var bounce_count: int = 0
var current_energy: float = 1.5

func _ready() -> void:
	echo_ray.collision_mask = wall_collision_mask
	echo_ray.enabled = true
	echo_light.energy = current_energy
	echo_light.texture_scale = LIGHT_RADIUS / 128.0

func _physics_process(delta: float) -> void:
	var step_distance = min(
		travel_speed * delta,
		max_distance - distance_traveled
	)
	if step_distance <= 0.0:
		queue_free()
		return
	
	light_stamp_timer += delta
	if light_stamp_timer >= light_stamp_interval:
		light_stamp_timer = 0.0
		create_light_stamp()
	
	var target = global_position + direction * step_distance
	echo_ray.target_position = echo_ray.to_local(target)
	
	echo_ray.force_raycast_update()
	
	if echo_ray.is_colliding():
		var collision_point = echo_ray.get_collision_point()
		var collision_normal = echo_ray.get_collision_normal()
		
		var collider = echo_ray.get_collider()
		if collider is Node2D and collider.has_method("enemy_take_damage"):
			collider.enemy_take_damage(1)
			queue_free()
			return
		
		distance_traveled += global_position.distance_to(collision_point)
		global_position = collision_point + collision_normal * 1.5
		direction = direction.bounce(collision_normal).normalized()
		bounce_count += 1
		current_energy *= 1.0 - BOUNCE_ENERGY_LOSS
		echo_light.energy = current_energy
		
		
		if bounce_count >= max_bounces:
			queue_free()
			return
	else:
		global_position = target
		distance_traveled += step_distance
	queue_redraw()
	


func _draw() -> void:
	draw_circle(
		Vector2.ZERO,
		10.0,
		Color(0.089, 0.287, 0.685, 1.0)
	)
	draw_circle(
		Vector2.ZERO,
		6.5,
		Color(0.587, 0.772, 0.983, 1.0)
	)

func create_light_stamp() -> void:
	var stamp = LIGHT_STAMP.instantiate()
	stamp.light_energy = current_energy
	stamp.light_radius = LIGHT_RADIUS
	
	get_tree().current_scene.add_child(stamp)
	stamp.global_position = global_position
