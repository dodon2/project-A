extends CanvasLayer

const Constants = preload("res://scripts/constants.gd")

@onready var health_label = $HUD/StatsPanel/HealthLabel
@onready var hunger_label = $HUD/StatsPanel/HungerLabel
@onready var fatigue_label = $HUD/StatsPanel/FatigueLabel
@onready var money_label = $HUD/StatsPanel/MoneyLabel
@onready var time_label = $HUD/InfoPanel/TimeLabel
@onready var day_label = $HUD/InfoPanel/DayLabel
@onready var weather_label = $HUD/InfoPanel/WeatherLabel
@onready var wanted_panel = $HUD/WantedPanel
@onready var wanted_label = $HUD/WantedPanel/WantedLabel

@onready var dialogue_panel = $DialoguePanel
@onready var dialogue_npc_label = $DialoguePanel/NPCLabel
@onready var dialogue_text_label = $DialoguePanel/TextLabel
@onready var dialogue_choices_container = $DialoguePanel/ChoicesContainer

@onready var pause_menu = $PauseMenu
@onready var game_over_screen = $GameOverScreen

var current_dialogue_index = 0
var current_dialogue_data = {}

func _ready():
	if GameState:
		GameState.health_changed.connect(_on_health_changed)
		GameState.hunger_changed.connect(_on_hunger_changed)
		GameState.fatigue_changed.connect(_on_fatigue_changed)
		GameState.money_changed.connect(_on_money_changed)
		GameState.time_changed.connect(_on_time_changed)
		GameState.day_changed.connect(_on_day_changed)
		GameState.wanted_level_changed.connect(_on_wanted_level_changed)
		GameState.game_over.connect(_on_game_over)
	
	if DialogueSystem:
		DialogueSystem.dialogue_started.connect(_on_dialogue_started)
		DialogueSystem.dialogue_ended.connect(_on_dialogue_ended)
	
	dialogue_panel.visible = false
	wanted_panel.visible = false
	pause_menu.visible = false
	game_over_screen.visible = false
	
	update_all_ui()

func _process(_delta):
	if Input.is_action_just_pressed("pause"):
		toggle_pause_menu()

func update_all_ui():
	if GameState:
		_on_health_changed(GameState.health)
		_on_hunger_changed(GameState.hunger)
		_on_fatigue_changed(GameState.fatigue)
		_on_money_changed(GameState.money)
		_on_time_changed(GameState.current_hour, GameState.current_minute)
		_on_day_changed(GameState.current_day)

func _on_health_changed(value):
	if health_label:
		health_label.text = "❤️ %d/100" % int(value)

func _on_hunger_changed(value):
	if hunger_label:
		hunger_label.text = "🍗 %d/100" % int(value)

func _on_fatigue_changed(value):
	if fatigue_label:
		fatigue_label.text = "⚡ %d/100" % int(value)

func _on_money_changed(value):
	if money_label:
		money_label.text = "💵 %d" % value

func _on_time_changed(hour, minute):
	if time_label:
		time_label.text = "%02d:%02d" % [hour, minute]

func _on_day_changed(day):
	if day_label:
		day_label.text = "День %d" % day

func _on_wanted_level_changed(level):
	if wanted_panel and wanted_label:
		match level:
			Constants.WantedLevel.NONE:
				wanted_panel.visible = false
			Constants.WantedLevel.ATTENTION:
				wanted_panel.visible = true
				wanted_label.text = "⚠️ ВНИМАНИЕ - Патрули усилены"
			Constants.WantedLevel.WANTED:
				wanted_panel.visible = true
				wanted_label.text = "⚠️ РОЗЫСК - Тебя активно ищут!"
			Constants.WantedLevel.DANGEROUS:
				wanted_panel.visible = true
				wanted_label.text = "⚠️ ОПАСНЫЙ ПРЕСТУПНИК!"

func _on_game_over():
	if game_over_screen:
		game_over_screen.visible = true
		get_tree().paused = true

func _on_dialogue_started(npc_name, dialogue_data):
	current_dialogue_data = dialogue_data
	current_dialogue_index = 0
	
	if dialogue_panel:
		dialogue_panel.visible = true
		show_dialogue()

func _on_dialogue_ended():
	if dialogue_panel:
		dialogue_panel.visible = false
	current_dialogue_data = {}
	current_dialogue_index = 0

func show_dialogue():
	if not current_dialogue_data.has("lines") or not current_dialogue_data.has("choices"):
		return
	
	if dialogue_npc_label:
		dialogue_npc_label.text = current_dialogue_data["npc"]
	
	if current_dialogue_index < current_dialogue_data["lines"].size():
		var line = current_dialogue_data["lines"][current_dialogue_index]
		if dialogue_text_label:
			dialogue_text_label.text = line["text"]
		
		current_dialogue_index += 1
		
		if current_dialogue_index >= current_dialogue_data["lines"].size():
			show_choices()

func show_choices():
	if not dialogue_choices_container:
		return
	
	for child in dialogue_choices_container.get_children():
		child.queue_free()
	
	if not current_dialogue_data.has("choices"):
		return
	
	for choice in current_dialogue_data["choices"]:
		var button = Button.new()
		button.text = choice["text"]
		button.pressed.connect(_on_choice_selected.bind(choice["id"]))
		dialogue_choices_container.add_child(button)

func _on_choice_selected(choice_id: String):
	if DialogueSystem:
		DialogueSystem.make_choice(choice_id)

func toggle_pause_menu():
	if pause_menu:
		pause_menu.visible = not pause_menu.visible
		get_tree().paused = pause_menu.visible

func update_weather(weather_text: String):
	if weather_label:
		weather_label.text = weather_text
