extends Node3D

const Constants = preload("res://scripts/constants.gd")

@onready var world_generator = $WorldGenerator
@onready var npc_manager = $NPCManager
@onready var day_night_cycle = $DayNightCycle
@onready var player = $Player
@onready var ui_manager = $UIManager

var game_initialized = false

func _ready():
	print("=== DICTATORSHIP CITY ===")
	print("Загрузка игры...")
	
	if GameState.load_game():
		print("Сохранение загружено")
		load_from_save()
	else:
		print("Новая игра")
		start_new_game()
	
	game_initialized = true
	
	if QuestSystem:
		QuestSystem.add_quest("intro")

func start_new_game():
	if world_generator:
		world_generator.generate_world(GameState.world_seed)
	
	if npc_manager:
		npc_manager.spawn_npcs(world_generator)
	
	if player:
		player.position = Vector3(0, 2, 0)
	
	print("Игра инициализирована")

func load_from_save():
	if world_generator:
		world_generator.generate_world(GameState.world_seed)
	
	if npc_manager:
		npc_manager.spawn_npcs(world_generator)
	
	if player:
		player.position = GameState.player_position
	
	print("Загрузка завершена")

func _process(_delta):
	if not game_initialized:
		return
	
	update_ui()

func update_ui():
	if ui_manager and day_night_cycle:
		ui_manager.update_weather(day_night_cycle.get_current_weather())
