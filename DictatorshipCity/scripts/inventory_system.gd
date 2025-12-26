extends Node

const Constants = preload("res://scripts/constants.gd")

signal inventory_changed()
signal item_added(item)
signal item_removed(item)
signal equipment_changed(slot, item)

enum ItemCategory { FOOD, WEAPON, TOOL, DOCUMENT, CLOTHING, MEDICINE, MISC }

var inventory: Array = []
var max_weight: float = 50.0
var current_weight: float = 0.0

var equipment: Dictionary = {
	"head": null,
	"torso": null,
	"legs": null,
	"feet": null,
	"outer": null,
	"main_hand": null,
	"off_hand": null
}

var item_database: Dictionary = {
	"bread": {
		"name": "Хлеб",
		"category": ItemCategory.FOOD,
		"weight": 0.3,
		"value": 10,
		"effects": {"hunger": 20},
		"description": "Серый хлеб из синтетических ингредиентов"
	},
	"soup": {
		"name": "Суп",
		"category": ItemCategory.FOOD,
		"weight": 0.5,
		"value": 20,
		"effects": {"hunger": 40},
		"description": "Водянистый суп с редкими кусочками овощей"
	},
	"coffee": {
		"name": "Кофе",
		"category": ItemCategory.FOOD,
		"weight": 0.3,
		"value": 15,
		"effects": {"hunger": 15, "fatigue_recovery": 20},
		"description": "Горький заменитель кофе"
	},
	"canned_food": {
		"name": "Консервы",
		"category": ItemCategory.FOOD,
		"weight": 0.8,
		"value": 35,
		"effects": {"hunger": 50},
		"description": "Дефицитные консервы. На черном рынке стоят дорого"
	},
	"water": {
		"name": "Вода",
		"category": ItemCategory.FOOD,
		"weight": 0.5,
		"value": 5,
		"effects": {"hunger": 5},
		"description": "Чистая вода. Редкость в этом городе"
	},
	"knife": {
		"name": "Нож",
		"category": ItemCategory.WEAPON,
		"weight": 0.4,
		"value": 50,
		"damage": 25,
		"description": "Заточенный кусок металла. Опасен вблизи"
	},
	"bat": {
		"name": "Бита",
		"category": ItemCategory.WEAPON,
		"weight": 0.8,
		"value": 30,
		"damage": 20,
		"description": "Деревянная бита. Надежное оружие"
	},
	"pipe": {
		"name": "Труба",
		"category": ItemCategory.WEAPON,
		"weight": 1.2,
		"value": 25,
		"damage": 30,
		"description": "Железная труба. Тяжелая и эффективная"
	},
	"brick": {
		"name": "Кирпич",
		"category": ItemCategory.WEAPON,
		"weight": 2.0,
		"value": 5,
		"damage": 35,
		"description": "Обычный кирпич. Одноразовое оружие"
	},
	"id_card": {
		"name": "Удостоверение личности",
		"category": ItemCategory.DOCUMENT,
		"weight": 0.05,
		"value": 0,
		"required": true,
		"description": "Документ, подтверждающий твою личность. Без него - арест"
	},
	"work_permit": {
		"name": "Разрешение на работу",
		"category": ItemCategory.DOCUMENT,
		"weight": 0.05,
		"value": 0,
		"required": false,
		"description": "Документ, разрешающий работу в определенном секторе"
	},
	"forged_papers": {
		"name": "Фальшивые документы",
		"category": ItemCategory.DOCUMENT,
		"weight": 0.05,
		"value": 200,
		"forged": true,
		"description": "Поддельные документы. Опасная вещь, если поймают"
	},
	"bandage": {
		"name": "Бинт",
		"category": ItemCategory.MEDICINE,
		"weight": 0.1,
		"value": 15,
		"effects": {"health": 10},
		"description": "Простой бинт для перевязки ран"
	},
	"medicine": {
		"name": "Лекарство",
		"category": ItemCategory.MEDICINE,
		"weight": 0.2,
		"value": 50,
		"effects": {"health": 30, "hunger": -10},
		"description": "Дефицитное лекарство. Помогает при серьезных ранениях"
	},
	"shovel": {
		"name": "Лопата",
		"category": ItemCategory.TOOL,
		"weight": 2.0,
		"value": 20,
		"tool_type": "digging",
		"description": "Прочная лопата. Может пригодиться для подкопа"
	},
	"pickaxe": {
		"name": "Кирка",
		"category": ItemCategory.TOOL,
		"weight": 3.0,
		"value": 30,
		"tool_type": "mining",
		"description": "Тяжелая кирка для горных работ"
	},
	"saw": {
		"name": "Пила",
		"category": ItemCategory.TOOL,
		"weight": 1.0,
		"value": 25,
		"tool_type": "cutting",
		"description": "Ручная пила. Может перепилить решетку"
	},
	"lockpick": {
		"name": "Отмычка",
		"category": ItemCategory.TOOL,
		"weight": 0.1,
		"value": 75,
		"tool_type": "lockpicking",
		"description": "Набор отмычек для взлома замков"
	},
	"worker_clothes": {
		"name": "Рабочая одежда",
		"category": ItemCategory.CLOTHING,
		"weight": 1.0,
		"value": 10,
		"slot": "torso",
		"armor": 2,
		"warmth": 5,
		"description": "Серая форма рабочего. Стандартная одежда большинства"
	},
	"patrol_uniform": {
		"name": "Форма патрульного",
		"category": ItemCategory.CLOTHING,
		"weight": 1.5,
		"value": 100,
		"slot": "outer",
		"armor": 10,
		"warmth": 10,
		"description": "Черная форма патруля. Дает уважение и страх"
	},
	"civilian_clothes": {
		"name": "Гражданская одежда",
		"category": ItemCategory.CLOTHING,
		"weight": 0.8,
		"value": 30,
		"slot": "torso",
		"armor": 3,
		"warmth": 8,
		"description": "Обычная одежда. Помогает не выделяться"
	},
	"winter_coat": {
		"name": "Зимнее пальто",
		"category": ItemCategory.CLOTHING,
		"weight": 2.0,
		"value": 50,
		"slot": "outer",
		"armor": 5,
		"warmth": 30,
		"description": "Тяжелое пальто. Необходимо зимой"
	},
	"hat": {
		"name": "Шапка",
		"category": ItemCategory.CLOTHING,
		"weight": 0.2,
		"value": 10,
		"slot": "head",
		"warmth": 8,
		"description": "Простая вязаная шапка"
	},
	"boots": {
		"name": "Ботинки",
		"category": ItemCategory.CLOTHING,
		"weight": 1.0,
		"value": 25,
		"slot": "feet",
		"armor": 5,
		"warmth": 10,
		"description": "Прочные ботинки. Прослужат долго"
	},
	"radio": {
		"name": "Радиоприемник",
		"category": ItemCategory.MISC,
		"weight": 0.5,
		"value": 80,
		"description": "Старый радиоприемник. Ловит запрещенные станции"
	},
	"photo_camera": {
		"name": "Фотоаппарат",
		"category": ItemCategory.MISC,
		"weight": 0.6,
		"value": 100,
		"description": "Старый фотоаппарат. Можно тайно фотографировать зверства"
	},
	"cigarettes": {
		"name": "Сигареты",
		"category": ItemCategory.MISC,
		"weight": 0.1,
		"value": 20,
		"description": "Сигареты. Валюта в тюрьме и на черном рынке"
	},
	"alcohol": {
		"name": "Самогон",
		"category": ItemCategory.MISC,
		"weight": 0.8,
		"value": 40,
		"description": "Самодельный алкоголь. Опасно пить, но хватает"
	}
}

var clothing_conditions = {
	"new": {"durability": 100, "protection": 1.0, "name": "Новый"},
	"good": {"durability": 75, "protection": 0.9, "name": "Хороший"},
	"worn": {"durability": 50, "protection": 0.7, "name": "Поношенный"},
	"damaged": {"durability": 25, "protection": 0.5, "name": "Поврежденный"},
	"ruined": {"durability": 0, "protection": 0.2, "name": "Разрушенный"}
}

func _ready():
	pass

func add_item(item_id: String, count: int = 1) -> bool:
	if not item_database.has(item_id):
		return false
	
	var item_data = item_database[item_id]
	var item_weight = item_data["weight"] * count
	
	if current_weight + item_weight > max_weight:
		return false
	
	for i in range(count):
		var new_item = {
			"id": item_id,
			"count": 1,
			"condition": "new",
			"uses_remaining": -1
		}
		
		if item_data.has("uses"):
			new_item["uses_remaining"] = item_data["uses"]
		
		inventory.append(new_item)
	
	current_weight += item_weight
	inventory_changed.emit()
	item_added.emit({"id": item_id, "count": count})
	
	return true

func remove_item(item_id: String, count: int = 1) -> bool:
	var removed = 0
	
	for i in range(inventory.size() - 1, -1, -1):
		if removed >= count:
			break
		
		var item = inventory[i]
		if item["id"] == item_id:
			inventory.remove_at(i)
			removed += 1
	
	if removed > 0:
		var item_data = item_database[item_id]
		current_weight -= item_data["weight"] * removed
		current_weight = max(0, current_weight)
		inventory_changed.emit()
		item_removed.emit({"id": item_id, "count": removed})
		return true
	
	return false

func has_item(item_id: String, count: int = 1) -> bool:
	var total = get_item_count(item_id)
	return total >= count

func get_item_count(item_id: String) -> int:
	var count = 0
	for item in inventory:
		if item["id"] == item_id:
			count += item["count"]
	return count

func get_all_items() -> Array:
	var result = []
	for item in inventory:
		var data = item_database.get(item["id"], {}).duplicate()
		data["id"] = item["id"]
		data["condition"] = item["condition"]
		data["count"] = item["count"]
		result.append(data)
	return result

func get_item_info(item_id: String) -> Dictionary:
	return item_database.get(item_id, {})

func use_item(item_id: String) -> Dictionary:
	if not has_item(item_id):
		return {"success": false, "message": "Предмет не найден"}
	
	var item_data = item_database[item_id]
	var category = item_data["category"]
	
	match category:
		ItemCategory.FOOD:
			return consume_food(item_id, item_data)
		ItemCategory.MEDICINE:
			return use_medicine(item_id, item_data)
		_:
			return {"success": false, "message": "Этот предмет нельзя использовать"}

func consume_food(item_id: String, item_data: Dictionary) -> Dictionary:
	if not GameState:
		return {"success": false, "message": "Ошибка игры"}
	
	var effects = item_data.get("effects", {})
	
	if effects.has("hunger"):
		GameState.hunger = max(0, GameState.hunger - effects["hunger"])
		GameState.hunger_changed.emit(GameState.hunger)
	
	if effects.has("fatigue_recovery"):
		GameState.fatigue = max(0, GameState.fatigue - effects["fatigue_recovery"])
		GameState.fatigue_changed.emit(GameState.fatigue)
	
	remove_item(item_id, 1)
	
	return {
		"success": true,
		"message": "Съедено: " + item_data["name"],
		"effects_applied": effects
	}

func use_medicine(item_id: String, item_data: Dictionary) -> Dictionary:
	if not GameState:
		return {"success": false, "message": "Ошибка игры"}
	
	var effects = item_data.get("effects", {})
	
	if effects.has("health"):
		GameState.health = min(Constants.MAX_HEALTH, GameState.health + effects["health"])
		GameState.health_changed.emit(GameState.health)
	
	remove_item(item_id, 1)
	
	return {
		"success": true,
		"message": "Использовано: " + item_data["name"],
		"effects_applied": effects
	}

func equip_item(item_id: String) -> Dictionary:
	if not has_item(item_id):
		return {"success": false, "message": "Предмет не найден"}
	
	var item_data = item_database[item_id]
	
	if not item_data.has("slot"):
		return {"success": false, "message": "Этот предмет нельзя экипировать"}
	
	var slot = item_data["slot"]
	
	if equipment.has(slot):
		if equipment[slot] != null:
			unequip_item(slot)
	
	equipment[slot] = item_id
	equipment_changed.emit(slot, item_id)
	
	return {
		"success": true,
		"message": "Экипировано: " + item_data["name"] + " в слот " + slot
	}

func unequip_item(slot: String) -> Dictionary:
	if not equipment.has(slot) or equipment[slot] == null:
		return {"success": false, "message": "Слот пуст"}
	
	var item_id = equipment[slot]
	var item_data = item_database[item_id]
	
	equipment[slot] = null
	equipment_changed.emit(slot, null)
	
	return {
		"success": true,
		"message": "Снято: " + item_data["name"]
	}

func get_equipment() -> Dictionary:
	var result = {}
	for slot in equipment:
		if equipment[slot] != null:
			result[slot] = item_database[equipment[slot]]
		else:
			result[slot] = null
	return result

func get_total_armor() -> int:
	var total = 0
	for slot in ["torso", "outer", "legs", "feet"]:
		if equipment.has(slot) and equipment[slot] != null:
			var item_data = item_database[equipment[slot]]
			var condition_mod = 1.0
			var condition = "new"
			for inv_item in inventory:
				if inv_item["id"] == equipment[slot]:
					condition = inv_item["condition"]
					break
			
			if clothing_conditions.has(condition):
				condition_mod = clothing_conditions[condition]["protection"]
			
			total += int(item_data.get("armor", 0) * condition_mod)
	
	return total

func get_total_warmth() -> int:
	var total = 0
	for slot in ["head", "torso", "outer", "legs", "feet"]:
		if equipment.has(slot) and equipment[slot] != null:
			var item_data = item_database[equipment[slot]]
			var condition_mod = 1.0
			var condition = "new"
			for inv_item in inventory:
				if inv_item["id"] == equipment[slot]:
					condition = inv_item["condition"]
					break
			
			if clothing_conditions.has(condition):
				condition_mod = clothing_conditions[condition]["protection"]
			
			total += int(item_data.get("warmth", 0) * condition_mod)
	
	return total

func damage_clothing(damage: float) -> Array:
	var damaged = []
	
	for i in range(inventory.size()):
		var item = inventory[i]
		if item["category"] == ItemCategory.CLOTHING:
			var item_data = item_database[item["id"]]
			var condition = item["condition"]
			
			if clothing_conditions.has(condition):
				var condition_data = clothing_conditions[condition]
				var new_durability = condition_data["durability"] - damage
				
				var new_condition = condition
				for cond_name in clothing_conditions:
					if clothing_conditions[cond_name]["durability"] > new_durability:
						new_condition = cond_name
						break
				
				if new_condition != condition:
					item["condition"] = new_condition
					damaged.append(item_data["name"] + " теперь " + clothing_conditions[new_condition]["name"])
	
	if damaged.size() > 0:
		inventory_changed.emit()
	
	return damaged

func search_container(container_type: String) -> Dictionary:
	var search_results = {
		"found_items": [],
		"total_value": 0,
		"crime_comitted": false,
		"detection_chance": 0.0
	}
	
	var possible_items = []
	
	match container_type:
		"residential":
			possible_items = ["bread", "water", "canned_food", "cloth", "medicine"]
			search_results["crime_comitted"] = true
			search_results["detection_chance"] = 0.4
		"shop":
			possible_items = ["bread", "soup", "coffee", "canned_food"]
			search_results["crime_comitted"] = true
			search_results["detection_chance"] = 0.3
		"factory":
			possible_items = ["tool", "parts", "scrap_metal"]
			search_results["crime_comitted"] = true
			search_results["detection_chance"] = 0.5
		"street":
			possible_items = ["cigarettes", "alcohol", "small_money"]
			search_results["crime_comitted"] = false
			search_results["detection_chance"] = 0.1
		"trash":
			possible_items = ["bread", "scrap_metal", "bottle"]
			search_results["crime_comitted"] = false
			search_results["detection_chance"] = 0.0
	
	var items_found = randi_range(1, 4)
	for i in range(items_found):
		if possible_items.size() > 0:
			var item_id = possible_items[randi() % possible_items.size()]
			if item_database.has(item_id):
				var count = randi_range(1, 3)
				add_item(item_id, count)
				search_results["found_items"].append({"id": item_id, "count": count})
				search_results["total_value"] += item_database[item_id]["value"] * count
	
	return search_results

func drop_item(item_id: String, count: int = 1) -> Dictionary:
	if not has_item(item_id, count):
		return {"success": false, "message": "Недостаточно предметов"}
	
	remove_item(item_id, count)
	
	return {
		"success": true,
		"message": "Выброшено " + str(count) + " x " + item_database[item_id]["name"]
	}

func get_inventory_weight() -> Dictionary:
	return {
		"current": current_weight,
		"max": max_weight,
		"percentage": (current_weight / max_weight) * 100
	}

func get_items_by_category(category: ItemCategory) -> Array:
	var result = []
	for item in inventory:
		var data = item_database[item["id"]]
		if data.get("category") == category:
			result.append(item)
	return result

func transfer_item(item_id: String, count: int, target_inventory) -> bool:
	if not has_item(item_id, count):
		return false
	
	remove_item(item_id, count)
	
	if typeof(target_inventory) == TYPE_OBJECT:
		return target_inventory.add_item(item_id, count)
	
	return false
