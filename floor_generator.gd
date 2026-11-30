extends Node2D

const ROOM_SIZE := Vector2(480, 320)
const ROOM_GAP := 64.0
const ROOM_SPACING := ROOM_SIZE + Vector2(ROOM_GAP, ROOM_GAP)
const SANCTUARY_SCENE = preload("res://Scenes/Rooms/Sanctuary.tscn")
const REGULAR_ROOM_SCENE = preload("res://Scenes/Rooms/regular_room.tscn")
const BOSS_ROOM_SCENE = preload("res://Scenes/Rooms/boss_room.tscn")

@onready var dungeon_darkness: CanvasModulate = $DungeonDarkness

var player: CharacterBody2D
var current_room_position: Vector2i = Vector2i.ZERO
var generated_rooms: Dictionary = {}
var boss_room_position: Vector2i = Vector2i.ZERO

func _ready() -> void:
	generate_floor()

func generate_floor() -> void:
	var sanctuary_position := Vector2i.ZERO
	var sanctuary = add_room(sanctuary_position, SANCTUARY_SCENE)
	dungeon_darkness.color = Color.WHITE
	
	player = preload("res://Scenes/Player/player.tscn").instantiate()
	sanctuary.add_child(player)
	player.position = sanctuary.get_node("PlayerSpawn").position
	player.died.connect(_on_player_died)
	
	var room_count = randi_range(6, 8)
	var room_positions: Array[Vector2i] = [
		Vector2i.ZERO
	]
	var directions: Array[Vector2i] = [
		Vector2i.UP,
		Vector2i.DOWN,
		Vector2i.LEFT,
		Vector2i.RIGHT
	]
	var attempts := 0
	
	while room_positions.size() < room_count + 1 and attempts < 500:
		attempts += 1
		var existing_room = room_positions.pick_random()
		var direction = directions.pick_random()
		var new_position = existing_room + direction
		
		if room_positions.has(new_position):
			continue
		
		room_positions.append(new_position)
		
	for i in range(1, room_positions.size()):
		var room = add_room(room_positions[i], REGULAR_ROOM_SCENE)
		room.process_mode = Node.PROCESS_MODE_DISABLED
	
	var possible_boss_positions: Array[Vector2i] = []
	
	for room_position in room_positions:
		var connections := 0
		
		for direction in directions:
			if room_positions.has(room_position + direction):
				connections += 1
		if connections == 1:
			possible_boss_positions.append(room_position)
	
	var boss_parent: Vector2i = Vector2i.ZERO
	var available_directions: Array[Vector2i] = []
	var found_boss_parent := false
	
	if not possible_boss_positions.is_empty():
		possible_boss_positions.shuffle()
		
		for room_position in possible_boss_positions:
			var free_directions: Array[Vector2i] = []
			
			for direction in directions:
				var candidate = room_position + direction
				
				if not room_positions.has(candidate):
					free_directions.append(directions)
			if not free_directions.is_empty():
				boss_parent = room_position
				available_directions = free_directions
				found_boss_parent = true
				break
	
	if not found_boss_parent:
		for room_position in room_positions:
			var free_directions: Array[Vector2i] = []
			
			for direction in directions:
				var candidate = room_position + direction
				
				if not room_positions.has(candidate):
					free_directions.append(directions)
			if not free_directions.is_empty():
				boss_parent = room_position
				available_directions = free_directions
				found_boss_parent = true
				break
	
	if not found_boss_parent:
		push_error("Could not generate the Boss Room!")
		return
	
	var boss_direction = available_directions.pick_random()
	boss_room_position = boss_parent + boss_direction
	
	var boss_room = add_room(boss_room_position, BOSS_ROOM_SCENE)
	boss_room.process_mode = Node.PROCESS_MODE_DISABLED
	
	boss_room.get_node("VictoryTrigger").body_entered.connect(
		_on_victory_trigger_body_entered
	)


func _on_victory_trigger_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	
	get_tree().change_scene_to_file("res://Scenes/UI/victory_screen.tscn")


func add_room(room_position: Vector2i, room_scene: PackedScene) -> Node2D:
	var room = room_scene.instantiate()
	
	room.position = Vector2(
		room_position.x * ROOM_SPACING.x,
		room_position.y * ROOM_SPACING.y
	)
	
	add_child(room)
	generated_rooms[room_position] = room
	connect_room_doors(room, room_position)
	return room

func connect_room_doors(room: Node2D, room_position: Vector2i) -> void:
	var doors = room.get_node("Doors")
	
	for doorway in doors.get_children():
		if not doorway is Area2D:
			continue
		
		if doorway.has_signal("player_entered"):
			doorway.player_entered.connect(
				_on_doorway_entered.bind(room_position)
			)

func _on_doorway_entered(direction: Vector2i, source_position: Vector2i) -> void:
	var target_position = source_position + direction
	
	if target_position == boss_room_position:
		var remaining_enemies = get_tree().get_nodes_in_group("enemies").size()
		if remaining_enemies > 0:
			print("Defeat all enemies before entering the final room!")
			return
	
	if not generated_rooms.has(target_position):
		return
	
	var source_room = generated_rooms[source_position]
	var target_room = generated_rooms[target_position]
	
	var target_doors = target_room.get_node("Doors")
	var destination_door: Area2D = null
	
	for doorway in target_doors.get_children():
		if not doorway is Area2D:
			continue
		
		if doorway.direction == -direction:
			destination_door = doorway
			break
	if destination_door == null:
		return
	
	target_room.process_mode = Node.PROCESS_MODE_INHERIT
	player.reparent(target_room)
	player.global_position = destination_door.global_position - destination_door.direction * 40.0
	source_room.process_mode = Node.PROCESS_MODE_DISABLED
	current_room_position = target_position
	
	if target_position == Vector2i.ZERO:
		dungeon_darkness.color = Color.WHITE
	else:
		dungeon_darkness.color = Color.BLACK

func _on_player_died() -> void:
	get_tree().change_scene_to_file("res://Scenes/UI/death_screen.tscn")



#README

## Echos of a Bard
#This game was made in Godot Engine 4.7.2 using GDScript. It was created for Hack Club Terra Week 6, theme Fantasy.
#
#A dungeon crawler game where music is what keeps you alive.
#
#Echoes of a Bard is a top-down pixel art dungeon crawler where you play as a bard trapped in a mysterious, almost pitch black
#dungeon filled with dangerous creatures lurking in the shadows. Unlike most dungeon crawlers, in this game most of the world
#is covered in darkness. The bard has a small light around him, but other than that, you need to rely on music. You are able
#to produce light by playing notes on your flute, and can even make spells by playing specific melodies. You can cast echos with
#Echo Bolt to reveal your surroundings and defend yourself from what you cannot see. 
#Your goal is to explore the first floor of the dungeon and defeat every enemy, then find the Boss Room (currently empty, lucky
#for you...) to beat the gane. It's still a work in progress.
#
### Gameplay
#The dungeon is completely black except for the Sanctuary you spawn in. Each room has a few enemies inside, and doors
#have a faint glow so you can tell where to go. Your aim will auto target on the enemies. You have five lives, so be careful.
#
### Controls and Mechanics
#WASD - Move your character
#Arrow Keys - Play notes:
	#Up Arrow: C
	#Right Arrow: D
	#Down Arrow: E
	#Left Arrow: G
#Left Mouse Button - Manually aim
#
#Echo Bolt - Your only spell, conjured by playing C+D. It launches a burst of music where you are aiming that deals 1 heart of 
#damage and lighting up its path while bouncing around
#
### Goal
#Explore the procedurally generated dungeon floor and kill every enemy to gain access to the final room, which lets you win.
#
### Run in your browser!
#Press this link and the game will launch in your browser!: https://praneet-mudgala.github.io/Echos-of-a-Bard/
#
### Running it locally
#If you want to run the game locally or explore the code:
#1. Clone or download this repo
#2. Open Godot 4.7.2
#3. Import the project.godot file
#4. Press f5 to run the game or look around the code
