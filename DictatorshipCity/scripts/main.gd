extends Node3D

const Constants = preload("res://scripts/constants.gd")

@onready var world_generator = $WorldGenerator
@onready var npc_manager = $NPCManager
@onready var day_night_cycle = $DayNightCycle
@onready var player = $Player
@onready var ui_manager = $UIManager

var game_initialized: bool = false
var game_paused: bool = false

func _ready():
	print("=== DICTATORSHIP CITY ===")
	print("Загрузка глубокой системы симуляции...")
	
	if GameState.load_game():
		print("Сохранение загружено")
		load_from_save()
	else:
		print("Новая игра")
		start_new_game()
	
	game_initialized = true
	
	if QuestSystem:
		QuestSystem.add_quest("intro")
	
	connect_signals()
	
	print("Система инициализирована")

func connect_signals():
	if GameState:
		GameState.game_over.connect(_on_game_over)
		GameState.arrested.connect(_on_player_arrested)
		GameState.escaped_from_jail.connect(_on_escaped_from_jail)
		GameState.wanted_level_changed.connect(_on_wanted_level_changed)

func start_new_game():
	if world_generator:
		world_generator.generate_world(GameState.world_seed)
	
	if npc_manager:
		npc_manager.spawn_npcs(world_generator)
	
	if player:
		player.position = Vector3(0, 2, 0)
	
	initialize_systems()
	
	print("Игра инициализирована с глубокой системой")

func load_from_save():
	if world_generator:
		world_generator.generate_world(GameState.world_seed)
	
	if npc_manager:
		npc_manager.spawn_npcs(world_generator)
	
	if player:
		player.position = GameState.player_position
	
	initialize_systems()
	
	print("Загрузка завершена")

func initialize_systems():
	if PrisonSystem:
		pass
	
	if BuildingSystem:
		pass
	
	if CombatSystem:
		pass
	
	if RandomEvents:
		pass

func _process(_delta):
	if not game_initialized:
		return
	
	if Input.is_action_just_pressed("pause"):
		toggle_pause()
	
	update_ui()
	
	if GameState and GameState.is_in_jail:
		update_jail_ui()

func update_ui():
	if ui_manager and day_night_cycle:
		ui_manager.update_weather(day_night_cycle.get_current_weather())
	
	if RandomEvents:
		var active_events = RandomEvents.get_active_events()
		if active_events.size() > 0 and ui_manager:
			ui_manager.show_random_event(active_events[0])

func update_jail_ui():
	if ui_manager and PrisonSystem:
		var jail_status = PrisonSystem.get_jail_status()
		ui_manager.update_jail_status(jail_status)

func toggle_pause():
	game_paused = not game_paused
	get_tree().paused = game_paused
	
	if ui_manager:
		ui_manager.toggle_pause_menu()

func _on_game_over():
	if ui_manager:
		ui_manager.show_game_over()
	
	get_tree().paused = true

func _on_player_arrested(crime: String, sentence_hours: float):
	if ui_manager:
		ui_manager.show_arrest_screen(crime, sentence_hours)

func _on_escaped_from_jail():
	if ui_manager:
		ui_manager.show_message("ПОБЕГ!", "Ты сбежал из тюрьмы! Теперь ты в розыске!")

func _on_wanted_level_changed(level: Constants.WantedLevel):
	if ui_manager:
		ui_manager.update_wanted_level(level)
	
	if level == Constants.WantedLevel.DANGEROUS:
		if npc_manager:
			npc_manager.increase_patrol_aggression()

func get_game_state() -> Dictionary:
	return {
		"initialized": game_initialized,
		"paused": game_paused,
		"day": GameState.current_day if GameState else 1,
		"hour": GameState.current_hour if GameState else 8,
		"in_jail": GameState.is_in_jail if GameState else false
	}
