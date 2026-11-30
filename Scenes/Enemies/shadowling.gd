extends CharacterBody2D

enum State {
	IDLE,
	CHASE,
	ATTACK,
	HURT,
	DEAD
}

const HURT_DURATION: float = 0.3

@export var move_speed: float = 65.0
@export var attack_range: float = 36.0
@export var max_health: int = 2
@export var attack_damage: int = 1
@export var attack_windup: float = 0.35
@export var attack_cooldown: float = 1.2

@onready var detection_glow: PointLight2D = $DetectingGlow
@onready var navigation_agent: NavigationAgent2D = $NavigationAgent2D
@onready var health_bar: ProgressBar = $HealthBar
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection_area: Area2D = $DetectionArea

var glow_time: float = 0.0
var current_state: State = State.IDLE
var health: int
var target: Node2D = null
var attack_timer: float = 0.0
var hurt_timer: float = 0.0
var attack_has_hit: bool = false


func _ready() -> void:
	add_to_group("enemies")
	health_bar.visible = false
	health_bar.max_value = max_health
	health_bar.value = health
	
	health = max_health
	sprite.play("Idle")
	
	detection_area.body_entered.connect(_on_detection_area_body_entered)


func _process(delta):
	if current_state == State.CHASE or current_state == State.ATTACK or current_state == State.HURT:
		glow_time += delta
		detection_glow.energy = 0.7 + (sin(glow_time * 5.0) + 1.0) * 0.3
	else:
		detection_glow.energy = 0.0


func _physics_process(delta: float) -> void:
	match current_state:
		State.IDLE:
			velocity = Vector2.ZERO
			sprite.play("Idle")
		State.CHASE:
			chase_player()
		State.ATTACK:
			handle_attack(delta)
		State.HURT:
			handle_hurt(delta)
		State.DEAD:
			velocity = Vector2.ZERO
	move_and_slide()


func _on_detection_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		target = body
		current_state = State.CHASE


func chase_player() -> void:
	if not is_instance_valid(target):
		current_state = State.IDLE
		velocity = Vector2.ZERO
		return
	
	var distance = global_position.distance_to(target.global_position)
	
	if distance <= attack_range:
		current_state = State.ATTACK
		attack_timer = 0.0
		attack_has_hit = false
		sprite.play("Attack")
		velocity = Vector2.ZERO
		return
	
	navigation_agent.target_position = target.global_position
	
	if navigation_agent.is_navigation_finished():
		velocity = Vector2.ZERO
		return
	
	var next_position = navigation_agent.get_next_path_position()
	var direction = global_position.direction_to(next_position)
	
	velocity = direction * move_speed

func handle_attack(delta: float) -> void:
	velocity = Vector2.ZERO
	attack_timer += delta
	
	if not attack_has_hit and attack_timer >= attack_windup:
		attack_has_hit = true
		
		if is_instance_valid(target):
			var distance = global_position.distance_to(target.global_position)
			
			if distance <= attack_range + 8.0:
				if target.has_method("take_damage"):
					target.take_damage(attack_damage)
	if attack_timer >= attack_cooldown:
		attack_timer = 0.0
		current_state = State.CHASE if is_instance_valid(target) else State.IDLE


func handle_hurt(delta: float) -> void:
	velocity = Vector2.ZERO
	hurt_timer -= delta
	
	if hurt_timer <= 0.0:
		current_state = State.CHASE if is_instance_valid(target) else State.IDLE
		sprite.play("Idle")


func enemy_take_damage(amount: int) -> void:
	if current_state == State.DEAD:
		return
	
	health -= amount
	health_bar.value = health
	health_bar.visible = true
	
	if health <= 0:
		current_state = State.DEAD
		velocity = Vector2.ZERO
		queue_free()
		return
	
	current_state = State.HURT
	hurt_timer = HURT_DURATION
	sprite.play("Damage")
