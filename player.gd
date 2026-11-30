extends CharacterBody2D

signal died

const NOTE_DURATION: float = 1.0
const STAFF_HOLD_TIME: float = 0.5
const STAFF_FADE_TIME: = 0.3
const NOTE_SPACING: = 20.0
const STAFF_LINE_SPACING: float = 8.0
const STAFF_BOTTOM_LINE_Y: float = 0.0
const DIRECTIONAL_ECHO = preload("res://Scenes/directional_echo.tscn")

const ECHO_BOLT_MELODY: Array[String] = ["C", "D"]

@export var speed: float = 180.0
@export var aim_hold_time: float = 1.0
@export var aim_smoothness: float = 7.0
@export var max_health: int = 5
@export var full_heart_texture: Texture2D
@export var broken_heart_texture: Texture2D
@export var invulnerability_duration: float = 1.0
@export var auto_aim_range: float = 250.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var heart_container: HBoxContainer = $HealthUI/HeartContainer

var is_hurt: bool = false
var is_invulnerable: bool = false
var invulnerability_timer: float = 0.0
var blink_timer: float = 0.0
var current_health: int = 5
var played_notes: Array[String] = []
var staff_notes: Array[Sprite2D] = []
var staff_idle_timer: float = 0.0
var aim_direction: Vector2 = Vector2.DOWN
var aim_timer: float = 0.0
var mouse_aiming: bool = false
var facing_direction: Vector2 = Vector2.DOWN
var is_playing: bool = false
var last_note_time: float = -10.0
var current_note: String = ""

func _ready() -> void:
	add_to_group("player")
	current_health = max_health
	update_health_ui()

func _physics_process(delta: float) -> void:
	var direction = Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)
	
	if Time.get_ticks_msec() / 1000.0 - last_note_time > NOTE_DURATION:
		is_playing = false
	
	
	var elapsed = Time.get_ticks_msec() / 1000.0 - last_note_time
	if elapsed > NOTE_DURATION:
		is_playing = false
	
	var staff = $MusicOverlay/MusicStaff
	
	staff.position = global_position + Vector2(-5, -35)
	
	if is_playing:
		staff_idle_timer = 0.0
		staff.visible = true
		staff.modulate.a = 1.0
	else:
		staff_idle_timer += delta
		if staff_idle_timer <= STAFF_HOLD_TIME:
			staff.visible = true
			staff.modulate.a = 1.0
		elif staff_idle_timer <= STAFF_HOLD_TIME + STAFF_FADE_TIME:
			staff.visible = true
			var fade_progress = (
				staff_idle_timer - STAFF_HOLD_TIME 
			) / STAFF_FADE_TIME
			staff.modulate.a = 1.0 - fade_progress
		else:
			staff.visible = false
			staff.modulate.a = 1.0
			clear_staff_notes()
	
	
	velocity = direction * speed
	move_and_slide()
	update_aim(delta)
	
	if direction != Vector2.ZERO:
		if abs(direction.x) > abs(direction.y):
			facing_direction = Vector2.RIGHT if direction.x > 0 else Vector2.LEFT
		else:
			facing_direction = Vector2.DOWN if direction.y > 0 else Vector2.UP
	update_animation(direction)
	
	if is_invulnerable:
		invulnerability_timer -= delta
		blink_timer += delta
		
		$AnimatedSprite2D.modulate.a = 0.35 if int(blink_timer * 10) % 2 == 0 else 1.0
		
		if invulnerability_timer <= 0.0:
			is_invulnerable = false
			$AnimatedSprite2D.modulate.a = 1.0


func update_animation(direction: Vector2) -> void:
	if is_hurt:
		return
	
	var animation_name: String
	
	if direction == Vector2.ZERO:
		if is_playing:
			animation_name = "FluteIdle"
		else:
			animation_name = "Idle"
	
	elif is_playing:
		if facing_direction == Vector2.DOWN:
			animation_name = "FluteWalkDown"
		elif facing_direction == Vector2.UP:
			animation_name = "FluteWalkUp"
		elif facing_direction == Vector2.RIGHT:
			animation_name = "FluteWalkRight"
		else:
			animation_name = "FluteWalkLeft"
	
	else:
		if facing_direction == Vector2.DOWN:
			animation_name = "WalkDown"
		elif facing_direction == Vector2.UP:
			animation_name = "WalkUp"
		elif facing_direction == Vector2.RIGHT:
			animation_name = "WalkRight"
		else:
			animation_name = "WalkLeft"
	
	animated_sprite.play(animation_name)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	
	if event.is_action_pressed("note_c") :
		play_flute_note("C")
	elif event.is_action_pressed("note_d"):
		play_flute_note("D")
	elif event.is_action_pressed("note_e"):
		play_flute_note("E")
	elif event.is_action_pressed("note_g"):
		play_flute_note("G")


func update_aim(delta: float) -> void:
	var target_direction: Vector2 = facing_direction
	
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		aim_timer = aim_hold_time
	else:
		aim_timer = max(aim_timer - delta, 0.0)
	
	if aim_timer > 0.0:
		var mouse_position = get_global_mouse_position()
		var mouse_direction = mouse_position - global_position
		
		if mouse_direction.length_squared() > 0.001:
			target_direction = mouse_direction.normalized()
	else:
		var nearest_enemy: Node2D = null
		var nearest_distance_squared = auto_aim_range * auto_aim_range
		
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(enemy):
				continue
			
			var distance_squared = global_position.distance_squared_to(enemy.global_position)
			
			if distance_squared < nearest_distance_squared:
				nearest_distance_squared = distance_squared
				nearest_enemy = enemy
		if nearest_enemy != null:
			target_direction = global_position.direction_to(nearest_enemy.global_position)
	
	aim_direction = target_direction
	
	var target_angle = aim_direction.angle()
	
	$AimPivot.rotation = lerp_angle(
		$AimPivot.rotation,
		target_angle,
		1.0 - exp(-aim_smoothness * delta)
	)


func play_flute_note(note: String) -> void:
	is_playing = true
	last_note_time = Time.get_ticks_msec() / 1000.0
	
	match note:
		"C":
			$NoteC.play()
		"D":
			$NoteD.play()
		"E":
			$NoteE.play()
		"G":
			$NoteG.play()
	
	add_staff_note(note)
	staff_idle_timer = 0.0
	$EchoSpawner.create_echo()
	
	played_notes.append(note)
	check_melody()

func add_staff_note(note: String) -> void:
	var template: Sprite2D
	
	match note:
		"C":
			template = $MusicOverlay/MusicStaff/NoteC
		"D":
			template = $MusicOverlay/MusicStaff/NoteD
		"E":
			template = $MusicOverlay/MusicStaff/NoteE
		"G":
			template = $MusicOverlay/MusicStaff/NoteG
		_:
			return
	
	var new_note = template.duplicate() as Sprite2D
	$MusicOverlay/MusicStaff.add_child(new_note)
	
	new_note.visible = true
	
	var start_x = -12.0
	
	var note_y = STAFF_BOTTOM_LINE_Y
	
	match note:
		"C":
			note_y += STAFF_LINE_SPACING
		"D":
			note_y += STAFF_LINE_SPACING / 2.0
		"E":
			note_y = STAFF_BOTTOM_LINE_Y
		"G":
			note_y -= STAFF_LINE_SPACING
	
	new_note.position = Vector2(
		start_x + staff_notes.size() * NOTE_SPACING,
		note_y
	)
	
	staff_notes.append(new_note)

func clear_staff_notes() -> void:
	for note in staff_notes:
		note.queue_free()
	staff_notes.clear()

func check_melody() -> void:
	while played_notes.size() > ECHO_BOLT_MELODY.size():
		played_notes.pop_front()
	if played_notes == ECHO_BOLT_MELODY:
		cast_echo_bolt()
		played_notes.clear()

func cast_echo_bolt() -> void:
	spawn_directional_echo()

func spawn_directional_echo() -> void:
	var echo = DIRECTIONAL_ECHO.instantiate()
	get_tree().current_scene.add_child(echo)
	echo.global_position = global_position
	echo.direction = $AimPivot.global_transform.x.normalized()

func take_damage(amount: int) -> void:
	if is_invulnerable:
		return
	if current_health <= 0:
		return
	
	current_health -= amount
	current_health = max(current_health, 0)
	update_health_ui()
	
	print("Bard's health: ", current_health, "/", max_health)
	
	if current_health <= 0:
		die()
		return
	
	is_invulnerable = true
	invulnerability_timer = invulnerability_duration
	blink_timer = 0
	
	is_hurt = true
	$AnimatedSprite2D.play("Damage")

func die() -> void:
	died.emit()

func update_health_ui() -> void:
	for child in heart_container.get_children():
		child.queue_free()
	
	for i in range(max_health):
		var heart = TextureRect.new()
		heart.texture = full_heart_texture if i < current_health else broken_heart_texture
		heart.custom_minimum_size = Vector2(24, 24)
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		
		heart_container.add_child(heart)

func _on_animated_sprite_2d_animation_finished() -> void:
	if $AnimatedSprite2D.animation == "Damage":
		is_hurt = false
