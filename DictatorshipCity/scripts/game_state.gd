extends Node

signal health_changed(new_value)
signal hunger_changed(new_value)
signal fatigue_changed(new_value)
signal money_changed(new_value)
signal reputation_changed(faction, new_value)
signal wanted_level_changed(new_level)
signal day_changed(new_day)
signal time_changed(hour, minute)
signal path_chosen(path)
signal game_over()

const Constants = preload("res://scripts/constants.gd")

var health: float = Constants.STARTING_HEALTH
var hunger: float = Constants.STARTING_HUNGER
var fatigue: float = Constants.STARTING_FATIGUE
var money: int = Constants.STARTING_MONEY

var reputation_regime: int = 0
var reputation_resistance: int = 0

var wanted_level: Constants.WantedLevel = Constants.WantedLevel.NONE
var wanted_timer: float = 0.0

var current_day: int = 1
var current_hour: int = 8
var current_minute: int = 0
var game_time: float = 0.0

var chosen_path: Constants.Path = Constants.Path.NONE

var inventory: Array = []
var completed_quests: Array = []
var active_quests: Array = []

var world_seed: int = 0

var is_in_jail: bool = false
var jail_time_remaining: float = 0.0

var factory_hours_worked: int = 0

var met_regime_officer: bool = false
var met_resistance_leader: bool = false
var met_old_man: bool = false

var player_position: Vector3 = Vector3.ZERO

func _ready():
	world_seed = randi()
	seed(world_seed)

func _process(delta):
	if is_in_jail:
		jail_time_remaining -= delta
		if jail_time_remaining <= 0:
			release_from_jail()
		return
	
	update_game_time(delta)
	update_hunger(delta)
	update_health(delta)
	update_wanted_level(delta)

func update_game_time(delta):
	game_time += delta * Constants.GAME_TIME_MULTIPLIER
	
	var total_minutes = int(game_time)
	var new_hour = (8 + (total_minutes / 60)) % 24
	var new_minute = total_minutes % 60
	var new_day = 1 + (8 + (total_minutes / 60)) / 24
	
	if new_hour != current_hour or new_minute != current_minute:
		current_hour = new_hour
		current_minute = new_minute
		time_changed.emit(current_hour, current_minute)
	
	if new_day != current_day:
		current_day = new_day
		day_changed.emit(current_day)
		check_story_events()

func update_hunger(delta):
	hunger += Constants.HUNGER_DECAY_RATE * delta
	hunger = clamp(hunger, 0, Constants.MAX_HUNGER)
	hunger_changed.emit(hunger)

func update_health(delta):
	if hunger > 80:
		health -= Constants.HEALTH_DECAY_FROM_HUNGER * delta
		health = clamp(health, 0, Constants.MAX_HEALTH)
		health_changed.emit(health)
		
		if health <= 0:
			game_over.emit()

func update_wanted_level(delta):
	if wanted_level != Constants.WantedLevel.NONE:
		wanted_timer += delta
		if wanted_timer > 1200:
			wanted_level = Constants.WantedLevel.NONE
			wanted_level_changed.emit(wanted_level)

func eat_food(food_type: String):
	match food_type:
		"bread":
			if money >= Constants.FOOD_BREAD_COST:
				money -= Constants.FOOD_BREAD_COST
				hunger = max(0, hunger - Constants.FOOD_BREAD_HUNGER)
				money_changed.emit(money)
				hunger_changed.emit(hunger)
				return true
		"soup":
			if money >= Constants.FOOD_SOUP_COST:
				money -= Constants.FOOD_SOUP_COST
				hunger = max(0, hunger - Constants.FOOD_SOUP_HUNGER)
				money_changed.emit(money)
				hunger_changed.emit(hunger)
				return true
		"coffee":
			if money >= Constants.FOOD_COFFEE_COST:
				money -= Constants.FOOD_COFFEE_COST
				hunger = max(0, hunger - Constants.FOOD_COFFEE_HUNGER)
				fatigue = max(0, fatigue - Constants.FOOD_COFFEE_FATIGUE)
				money_changed.emit(money)
				hunger_changed.emit(hunger)
				fatigue_changed.emit(fatigue)
				return true
	return false

func work_job(job_type: String, hours: float):
	match job_type:
		"factory":
			var pay = Constants.JOB_FACTORY_PAY * hours
			money += int(pay)
			fatigue = min(Constants.MAX_FATIGUE, fatigue + hours * 60 * Constants.FATIGUE_FROM_WORK)
			health = max(0, health - hours)
			factory_hours_worked += int(hours)
			money_changed.emit(money)
			fatigue_changed.emit(fatigue)
			health_changed.emit(health)
		"black_market":
			if reputation_regime < 20:
				var pay = Constants.JOB_BLACK_MARKET_PAY * hours
				money += int(pay)
				var detection_chance = randf()
				if detection_chance < 0.05 * hours:
					set_wanted_level(Constants.WantedLevel.WANTED)
				money_changed.emit(money)
		"patrol":
			if factory_hours_worked >= 5:
				var pay = Constants.JOB_PATROL_PAY
				money += pay
				change_reputation("regime", 10)
				money_changed.emit(money)

func change_reputation(faction: String, amount: int):
	match faction:
		"regime":
			reputation_regime = clamp(reputation_regime + amount, Constants.MIN_REPUTATION, Constants.MAX_REPUTATION)
			reputation_changed.emit("regime", reputation_regime)
		"resistance":
			reputation_resistance = clamp(reputation_resistance + amount, Constants.MIN_REPUTATION, Constants.MAX_REPUTATION)
			reputation_changed.emit("resistance", reputation_resistance)

func set_wanted_level(level: Constants.WantedLevel):
	wanted_level = level
	wanted_timer = 0.0
	wanted_level_changed.emit(wanted_level)

func go_to_jail(time_hours: float):
	is_in_jail = true
	jail_time_remaining = time_hours * 3600 / Constants.GAME_TIME_MULTIPLIER
	change_reputation("regime", -20)

func release_from_jail():
	is_in_jail = false
	jail_time_remaining = 0.0
	wanted_level = Constants.WantedLevel.NONE

func choose_path(path: Constants.Path):
	chosen_path = path
	path_chosen.emit(path)

func check_story_events():
	if current_day == 5 and factory_hours_worked >= 5 and not met_regime_officer:
		QuestSystem.trigger_event("meet_regime_officer")
		met_regime_officer = true
	
	if current_day == 10 and reputation_regime < 30 and not met_resistance_leader:
		QuestSystem.trigger_event("meet_resistance_leader")
		met_resistance_leader = true

func sleep(hours: float):
	game_time += hours * 60
	health = min(Constants.MAX_HEALTH, health + 50)
	fatigue = 0
	hunger += hours * 2
	health_changed.emit(health)
	fatigue_changed.emit(fatigue)
	hunger_changed.emit(hunger)

func save_game():
	var save_data = {
		"health": health,
		"hunger": hunger,
		"fatigue": fatigue,
		"money": money,
		"reputation_regime": reputation_regime,
		"reputation_resistance": reputation_resistance,
		"current_day": current_day,
		"current_hour": current_hour,
		"current_minute": current_minute,
		"game_time": game_time,
		"chosen_path": chosen_path,
		"world_seed": world_seed,
		"factory_hours_worked": factory_hours_worked,
		"player_position": {"x": player_position.x, "y": player_position.y, "z": player_position.z},
		"inventory": inventory,
		"completed_quests": completed_quests,
		"active_quests": active_quests,
		"met_regime_officer": met_regime_officer,
		"met_resistance_leader": met_resistance_leader,
		"met_old_man": met_old_man
	}
	
	var save_file = FileAccess.open("user://savegame.save", FileAccess.WRITE)
	if save_file:
		save_file.store_var(save_data)
		save_file.close()
		return true
	return false

func load_game():
	if not FileAccess.file_exists("user://savegame.save"):
		return false
	
	var save_file = FileAccess.open("user://savegame.save", FileAccess.READ)
	if save_file:
		var save_data = save_file.get_var()
		save_file.close()
		
		health = save_data.get("health", Constants.STARTING_HEALTH)
		hunger = save_data.get("hunger", Constants.STARTING_HUNGER)
		fatigue = save_data.get("fatigue", Constants.STARTING_FATIGUE)
		money = save_data.get("money", Constants.STARTING_MONEY)
		reputation_regime = save_data.get("reputation_regime", 0)
		reputation_resistance = save_data.get("reputation_resistance", 0)
		current_day = save_data.get("current_day", 1)
		current_hour = save_data.get("current_hour", 8)
		current_minute = save_data.get("current_minute", 0)
		game_time = save_data.get("game_time", 0.0)
		chosen_path = save_data.get("chosen_path", Constants.Path.NONE)
		world_seed = save_data.get("world_seed", randi())
		factory_hours_worked = save_data.get("factory_hours_worked", 0)
		
		var pos = save_data.get("player_position", {"x": 0, "y": 0, "z": 0})
		player_position = Vector3(pos.x, pos.y, pos.z)
		
		inventory = save_data.get("inventory", [])
		completed_quests = save_data.get("completed_quests", [])
		active_quests = save_data.get("active_quests", [])
		met_regime_officer = save_data.get("met_regime_officer", false)
		met_resistance_leader = save_data.get("met_resistance_leader", false)
		met_old_man = save_data.get("met_old_man", false)
		
		seed(world_seed)
		
		return true
	return false
