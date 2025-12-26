extends Node

const Constants = preload("res://scripts/constants.gd")

var shop_inventory: Dictionary = {
	"bread": {"name": "Хлеб", "cost": Constants.FOOD_BREAD_COST, "hunger": Constants.FOOD_BREAD_HUNGER},
	"soup": {"name": "Суп", "cost": Constants.FOOD_SOUP_COST, "hunger": Constants.FOOD_SOUP_HUNGER},
	"coffee": {"name": "Кофе", "cost": Constants.FOOD_COFFEE_COST, "hunger": Constants.FOOD_COFFEE_HUNGER}
}

var black_market_inventory: Dictionary = {
	"documents": {"name": "Фальшивые документы", "cost": 200, "effect": "reputation"},
	"weapon": {"name": "Оружие", "cost": 500, "effect": "weapon"},
	"medicine": {"name": "Лекарства", "cost": 100, "effect": "health"}
}

var job_locations: Dictionary = {}

func get_item_price(item_id: String, location: String = "shop") -> int:
	var base_price = 0
	
	if location == "shop" and shop_inventory.has(item_id):
		base_price = shop_inventory[item_id]["cost"]
	elif location == "black_market" and black_market_inventory.has(item_id):
		base_price = black_market_inventory[item_id]["cost"]
	
	var time_modifier = 1.0
	if GameState:
		var hour = GameState.current_hour
		if hour >= 22 or hour < 6:
			time_modifier = 1.5
	
	return int(base_price * time_modifier)

func can_afford(item_id: String, location: String = "shop") -> bool:
	if not GameState:
		return false
	
	var price = get_item_price(item_id, location)
	return GameState.money >= price

func purchase_item(item_id: String, location: String = "shop") -> bool:
	if not can_afford(item_id, location):
		return false
	
	var price = get_item_price(item_id, location)
	
	if GameState:
		GameState.money -= price
		GameState.money_changed.emit(GameState.money)
		
		if location == "shop" and shop_inventory.has(item_id):
			var item = shop_inventory[item_id]
			if item.has("hunger"):
				GameState.hunger = max(0, GameState.hunger - item["hunger"])
				GameState.hunger_changed.emit(GameState.hunger)
		
		return true
	
	return false

func get_job_payment(job_type: String, hours: float) -> int:
	match job_type:
		"factory":
			return int(Constants.JOB_FACTORY_PAY * hours)
		"black_market":
			return int(Constants.JOB_BLACK_MARKET_PAY * hours)
		"patrol":
			return Constants.JOB_PATROL_PAY
	return 0

func attempt_theft(building_type: Constants.BuildingType) -> Dictionary:
	var result = {
		"success": false,
		"caught": false,
		"reward": 0
	}
	
	var detection_chance = 0.3
	
	match building_type:
		Constants.BuildingType.SHOP:
			detection_chance = 0.3
			result["reward"] = randi_range(20, 50)
		Constants.BuildingType.RESIDENTIAL:
			detection_chance = 0.4
			result["reward"] = randi_range(30, 80)
		Constants.BuildingType.FACTORY:
			detection_chance = 0.5
			result["reward"] = randi_range(100, 200)
	
	if GameState and GameState.current_hour >= 22 or GameState.current_hour < 6:
		detection_chance *= 0.7
	
	var rand = randf()
	
	if rand > detection_chance:
		result["success"] = true
		if GameState:
			GameState.money += result["reward"]
			GameState.money_changed.emit(GameState.money)
	else:
		result["caught"] = true
		if GameState:
			GameState.set_wanted_level(Constants.WantedLevel.WANTED)
	
	return result
