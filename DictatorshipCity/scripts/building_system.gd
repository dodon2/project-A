extends Node

const Constants = preload("res://scripts/constants.gd")

signal building_entered(building_data)
signal building_exited(building_data)
signal door_opened(door_id)
signal door_closed(door_id)
signal container_searched(container_id, items_found)
signal wall_graffiti_found(graffiti_text)

enum BuildingCategory { RESIDENTIAL, COMMERCIAL, INDUSTRIAL, GOVERNMENT, MILITARY, PRISON, RELIGIOUS, UNDERGROUND }
enum InteriorRoom { BEDROOM, KITCHEN, BATHROOM, LIVING_ROOM, CORRIDOR, STORAGE, OFFICE, WORKSHOP }

var buildings: Dictionary = {}
var current_building: Dictionary = {}
var is_indoors: bool = false
var player_in_building: bool = false

var building_types: Dictionary = {
	Constants.BuildingType.RESIDENTIAL: {
		"category": BuildingCategory.RESIDENTIAL,
		"can_enter": true,
		"rooms": [InteriorRoom.BEDROOM, InteriorRoom.KITCHEN, InteriorRoom.BATHROOM, InteriorRoom.LIVING_ROOM],
		"containers": ["wardrobe", "cabinet", "fridge", "under_bed", "drawer"],
		"search_chance": 0.6,
		"loot_quality": "low"
	},
	Constants.BuildingType.SHOP: {
		"category": BuildingCategory.COMMERCIAL,
		"can_enter": true,
		"rooms": [InteriorRoom.CORRIDOR, InteriorRoom.STORAGE, InteriorRoom.OFFICE],
		"containers": ["shelf", "counter", "safe", "back_room"],
		"search_chance": 0.5,
		"loot_quality": "medium"
	},
	Constants.BuildingType.FACTORY: {
		"category": BuildingCategory.INDUSTRIAL,
		"can_enter": true,
		"rooms": [InteriorRoom.CORRIDOR, InteriorRoom.WORKSHOP, InteriorRoom.STORAGE, InteriorRoom.OFFICE],
		"containers": ["locker", "toolbox", "supply_crate", "machine_parts"],
		"search_chance": 0.7,
		"loot_quality": "medium",
		"dangerous": true
	},
	Constants.BuildingType.POLICE_STATION: {
		"category": BuildingCategory.GOVERNMENT,
		"can_enter": false,
		"rooms": [InteriorRoom.CORRIDOR, InteriorRoom.OFFICE, InteriorRoom.STORAGE],
		"containers": ["evidence_locker", "weapon_cabinet", "filing_cabinet"],
		"search_chance": 0.9,
		"loot_quality": "high",
		"dangerous": true,
		"illegal": true
	},
	Constants.BuildingType.UNDERGROUND: {
		"category": BuildingCategory.UNDERGROUND,
		"can_enter": true,
		"rooms": [InteriorRoom.CORRIDOR, InteriorRoom.STORAGE, InteriorRoom.LIVING_ROOM],
		"containers": ["crate", "barrel", "hiding_spot", "secret_compartment"],
		"search_chance": 0.8,
		"loot_quality": "high",
		"hidden_lore": true
	},
	Constants.BuildingType.RUIN: {
		"category": BuildingCategory.RESIDENTIAL,
		"can_enter": true,
		"rooms": [InteriorRoom.CORRIDOR, InteriorRoom.STORAGE],
		"containers": ["rubble", "collapsed_shelf", "buried_box"],
		"search_chance": 0.4,
		"loot_quality": "low",
		"dangerous": true,
		"hidden_lore": true
	}
}

var door_states: Dictionary = {}
var windows_open: Dictionary = {}

var graffiti_texts: Array = [
	"Свобода - это не слово. Это действие.",
	"Помни: 2157 год. День, когда мы проснемся.",
	"Режим лжет. За стенами - другой мир.",
	"Сопротивление живёт в каждом из нас.",
	"Не верь пропаганде. Правда под землей.",
	"Они боятся правды. Дай им её.",
	"Говорят, был мир ДО проекта.",
	"Наши деды помнят солнце.",
	"Казни не остановят нас.",
	"Утопия - это тюрьма без стен.",
	"Ты не один. Нас тысячи.",
	"Стены построены, чтобы мы забыли.",
	"Сопротивление знает выход.",
	"Не трогай надписи на стенах.",
	"Туннели ведут наружу."
]

func _ready():
	pass

func register_building(building_id: String, building_type: Constants.BuildingType, position: Vector3):
	var type_data = building_types.get(building_type, {})
	
	var building = {
		"id": building_id,
		"type": building_type,
		"position": position,
		"category": type_data.get("category", BuildingCategory.RESIDENTIAL),
		"can_enter": type_data.get("can_enter", false),
		"rooms": type_data.get("rooms", []),
		"containers": type_data.get("containers", []),
		"search_chance": type_data.get("search_chance", 0.5),
		"loot_quality": type_data.get("loot_quality", "low"),
		"dangerous": type_data.get("dangerous", false),
		"illegal": type_data.get("illegal", false),
		"hidden_lore": type_data.get("hidden_lore", false),
		"interiors_generated": false,
		"doors": [],
		"windows": [],
		"graffiti": [],
		"looted_containers": [],
		"is_locked": type_data.get("dangerous", false),
		"lock_difficulty": get_lock_difficulty(type_data),
		"owner": get_random_owner(building_type),
		"stories": generate_building_stories(building_type)
	}
	
	generate_building_interiors(building)
	generate_doors(building)
	generate_windows(building)
	generate_graffiti(building)
	
	buildings[building_id] = building

func get_lock_difficulty(type_data: Dictionary) -> int:
	if type_data.get("dangerous", false):
		return randi_range(70, 100)
	elif type_data.get("category") == BuildingCategory.GOVERNMENT:
		return randi_range(80, 100)
	elif type_data.get("category") == BuildingCategory.COMMERCIAL:
		return randi_range(40, 60)
	else:
		return randi_range(20, 40)

func get_random_owner(building_type: Constants.BuildingType) -> String:
	var names = [
		"Иванов", "Петров", "Сидоров", "Козлов", "Смирнов",
		"Михайлов", "Новиков", "Морозов", "Волков", "Соколов"
	]
	
	match building_type:
		Constants.BuildingType.SHOP:
			return names[randi() % names.size()] + " (магазин)"
		Constants.BuildingType.FACTORY:
			return "Государственный завод #" + str(randi_range(1, 50))
		Constants.BuildingType.POLICE_STATION:
			return "Режим"
		_:
			return names[randi() % names.size()]

func generate_building_stories(building_type: Constants.BuildingType) -> Array:
	var stories = []
	
	match building_type:
		Constants.BuildingType.RESIDENTIAL:
			stories = [
				"Семья, жившая здесь, исчезла три дня назад. Патруль забрал их ночью.",
				"Под полом нашли тайник с запрещенными книгами.",
				"Соседи шепчут, что в этой квартире водятся призраки прошлого.",
				"Здесь жил информатор режима. Его нашли мертвым неделю назад."
			]
		Constants.BuildingType.FACTORY:
			stories = [
				"На заводе произошел несчастный случай. Трое рабочих погибли.",
				"Говорят, в ночную смену происходят странные вещи.",
				"Один рабочий видел, как грузовики вывозят что-то в шахты.",
				"Инженеры пытались улучшить условия. Их уволили."
			]
		Constants.BuildingType.UNDERGROUND:
			stories = [
				"Подпольный штаб сопротивления. Берегись крыс.",
				"Здесь собирались заговорщики до ареста.",
				"Старый бункер времен войны. Полон скелетов.",
				"На стенах - карта выхода. Но она неточная."
			]
		Constants.BuildingType.POLICE_STATION:
			stories = [
				"В подвале слышны крики по ночам.",
				"Архивы полны дел на невиновных людей.",
				"Камеры пытки до сих пор используются.",
				"Один следователь сошел с ума от того, что делал."
			]
	
	return stories

func generate_building_interiors(building: Dictionary):
	if building["interiors_generated"]:
		return
	
	var room_count = randi_range(1, 4)
	var generated_rooms = []
	
	for i in range(room_count):
		var room_type = building["rooms"][randi() % building["rooms"].size()] if building["rooms"].size() > 0 else InteriorRoom.CORRIDOR
		
		var room = {
			"id": "room_" + str(i),
			"type": room_type,
			"containers": generate_room_containers(building["containers"]),
			"furniture": generate_room_furniture(room_type),
			"light_level": randf_range(0.3, 1.0),
			"locked": randf() < 0.2
		}
		generated_rooms.append(room)
	
	building["rooms"] = generated_rooms
	building["interiors_generated"] = true

func generate_room_containers(container_types: Array) -> Array:
	var room_containers = []
	var container_count = randi_range(2, 5)
	
	for i in range(container_count):
		if container_types.size() > 0:
			var container_type = container_types[randi() % container_types.size()]
			var container = {
				"id": "container_" + str(i),
				"type": container_type,
				"locked": randf() < 0.3,
				"lock_difficulty": randi_range(20, 60),
				"searched": false,
				"loot_table": get_container_loot(container_type)
			}
			room_containers.append(container)
	
	return room_containers

func get_container_loot(container_type: String) -> Array:
	var loot_tables = {
		"wardrobe": ["worker_clothes", "civilian_clothes", "hat", "boots"],
		"cabinet": ["documents", "tools", "medicine", "cigarettes"],
		"fridge": ["bread", "water", "soup"],
		"under_bed": ["hidden_money", "jewelry", "photo", "letter"],
		"drawer": ["small_money", "tools", "matches", "cigarettes"],
		"shelf": ["canned_food", "water", "medicine"],
		"counter": ["money", "cigarettes", "alcohol"],
		"safe": ["money", "documents", "jewelry", "forged_papers"],
		"back_room": ["stolen_goods", "contraband", "weapons"],
		"locker": ["worker_clothes", "personal_items", "tools"],
		"toolbox": ["tools", "parts", "weapons"],
		"supply_crate": ["food", "medicine", "ammo"],
		"machine_parts": ["scrap_metal", "parts", "tools"],
		"evidence_locker": ["confiscated_items", "weapons", "documents"],
		"weapon_cabinet": ["weapons", "ammo"],
		"filing_cabinet": ["documents", "files", "evidence"],
		"crate": ["supplies", "food", "weapons"],
		"barrel": ["alcohol", "chemicals", "water"],
		"hiding_spot": ["money", "jewelry", "documents"],
		"secret_compartment": ["important_documents", "weapons", "maps"],
		"rubble": ["scrap", "bottle", "small_money"],
		"collapsed_shelf": ["old_books", "photographs", "memorabilia"],
		"buried_box": ["family_heirloom", "money", "documents"]
	}
	
	return loot_tables.get(container_type, ["junk"])

func generate_room_furniture(room_type: InteriorRoom) -> Dictionary:
	var furniture = {
		"bed": false,
		"table": false,
		"chairs": 0,
		"cupboard": false,
		"lamp": false,
		"window": false,
		"decorations": []
	}
	
	match room_type:
		InteriorRoom.BEDROOM:
			furniture["bed"] = true
			furniture["cupboard"] = true
			furniture["lamp"] = true
			furniture["decorations"] = ["photo", "clock"]
		InteriorRoom.KITCHEN:
			furniture["table"] = true
			furniture["chairs"] = 2
			furniture["decorations"] = ["plates", "pots"]
		InteriorRoom.BATHROOM:
			furniture["decorations"] = ["mirror", "toiletries"]
		InteriorRoom.LIVING_ROOM:
			furniture["table"] = true
			furniture["chairs"] = 4
			furniture["lamp"] = true
			furniture["decorations"] = ["radio", "books", "plant"]
		InteriorRoom.CORRIDOR:
			furniture["decorations"] = ["coat_rack", "mirror"]
		InteriorRoom.STORAGE:
			furniture["cupboard"] = true
			furniture["decorations"] = ["boxes", "crates"]
		InteriorRoom.OFFICE:
			furniture["table"] = true
			furniture["chair"] = 1
			furniture["cupboard"] = true
			furniture["lamp"] = true
			furniture["decorations"] = ["documents", "phone", "computer"]
		InteriorRoom.WORKSHOP:
			furniture["table"] = true
			furniture["decorations"] = ["tools", "materials", "machines"]
	
	return furniture

func generate_doors(building: Dictionary):
	var door_count = randi_range(1, 4)
	
	for i in range(door_count):
		var door_id = building["id"] + "_door_" + str(i)
		door_states[door_id] = {
			"open": false,
			"locked": building["is_locked"],
			"lock_difficulty": building["lock_difficulty"],
			"building_id": building["id"]
		}
		building["doors"].append(door_id)

func generate_windows(building: Dictionary):
	var window_count = randi_range(2, 6)
	
	for i in range(window_count):
		var window_id = building["id"] + "_window_" + str(i)
		windows_open[window_id] = false
		building["windows"].append(window_id)

func generate_graffiti(building: Dictionary):
	if not building["hidden_lore"]:
		return
	
	var graffiti_count = randi_range(1, 3)
	for i in range(graffiti_count):
		var text = graffiti_texts[randi() % graffiti_texts.size()]
		if not building["graffiti"].has(text):
			building["graffiti"].append(text)

func attempt_enter_building(building_id: String) -> Dictionary:
	if not buildings.has(building_id):
		return {"success": false, "message": "Здание не найдено"}
	
	var building = buildings[building_id]
	
	if not building["can_enter"]:
		return {"success": false, "message": "Вход запрещен", "type": "restricted"}
	
	if building["is_locked"]:
		return {
			"success": false,
			"message": "Здание заперто",
			"type": "locked",
			"lock_difficulty": building["lock_difficulty"]
		}
	
	player_in_building = true
	is_indoors = true
	current_building = building
	building_entered.emit(building)
	
	return {
		"success": true,
		"message": "Вы вошли в здание",
		"building": building,
		"rooms": building["rooms"]
	}

func exit_building() -> Dictionary:
	if not player_in_building:
		return {"success": false, "message": "Вы не в здании"}
	
	player_in_building = false
	is_indoors = false
	var building = current_building
	current_building = {}
	building_exited.emit(building)
	
	return {"success": true, "message": "Вы вышли из здания"}

func open_door(door_id: String) -> Dictionary:
	if not door_states.has(door_id):
		return {"success": false, "message": "Дверь не найдена"}
	
	var door = door_states[door_id]
	
	if door["locked"]:
		return {
			"success": false,
			"message": "Дверь заперта",
			"locked": true,
			"lock_difficulty": door["lock_difficulty"]
		}
	
	door["open"] = true
	door_states[door_id] = door
	door_opened.emit(door_id)
	
	return {"success": true, "message": "Дверь открыта"}

func close_door(door_id: String) -> Dictionary:
	if not door_states.has(door_id):
		return {"success": false, "message": "Дверь не найдена"}
	
	door_states[door_id]["open"] = false
	door_closed.emit(door_id)
	
	return {"success": true, "message": "Дверь закрыта"}

func unlock_door(door_id: String, tool_skill: int = 0) -> Dictionary:
	if not door_states.has(door_id):
		return {"success": false, "message": "Дверь не найдена"}
	
	var door = door_states[door_id]
	
	if not door["locked"]:
		return {"success": false, "message": "Дверь уже открыта"}
	
	var lock_difficulty = door["lock_difficulty"]
	var success_chance = (tool_skill + 50) / 100.0
	success_chance = clamp(success_chance, 0.1, 0.95)
	
	if randf() < success_chance:
		door["locked"] = false
		door_states[door_id] = door
		return {"success": true, "message": "Замок взломан!"}
	else:
		if randf() < 0.3:
			door_states[door_id]["alarm_triggered"] = true
			return {
				"success": false,
				"message": "Сработала сигнализация!",
				"alarm": true
			}
		return {"success": false, "message": "Не удалось открыть замок"}

func attempt_lockpick(lock_difficulty: int) -> Dictionary:
	var success_chance = 0.3 + (randi_range(1, 100) / 200.0)
	success_chance = clamp(success_chance, 0.1, 0.8)
	
	if randf() < success_chance:
		return {"success": true, "message": "Замок взломан!", "difficulty": lock_difficulty}
	else:
		var noise_made = randf() < 0.4
		return {
			"success": false,
			"message": "Замок не поддается",
			"noise_made": noise_made,
			"detection_risk": noise_made
		}

func search_container(building_id: String, room_id: String, container_id: String) -> Dictionary:
	if not buildings.has(building_id):
		return {"success": false, "message": "Здание не найдено"}
	
	var building = buildings[building_id]
	
	for room in building["rooms"]:
		if room["id"] == room_id:
			for container in room["containers"]:
				if container["id"] == container_id:
					if container["searched"]:
						return {"success": false, "message": "Это уже обыскано"}
					
					var detection_roll = randf()
					if detection_roll < building["search_chance"]:
						return {
							"success": false,
							"message": "Вас заметили!",
							"detected": true
						}
					
					var items = []
					for loot_id in container["loot_table"]:
						if randf() < 0.5:
							items.append({"id": loot_id, "count": 1})
					
					container["searched"] = true
					
					container_searched.emit(container_id, items)
					
					return {
						"success": true,
						"message": "Найдены предметы",
						"items": items,
						"value": items.size() * 10
					}
	
	return {"success": false, "message": "Контейнер не найден"}

func read_graffiti(building_id: String) -> Array:
	if not buildings.has(building_id):
		return []
	
	var building = buildings[building_id]
	var messages = []
	
	for text in building["graffiti"]:
		messages.append(text)
		wall_graffiti_found.emit(text)
	
	return messages

func get_building_story(building_id: String) -> String:
	if not buildings.has(building_id):
		return ""
	
	var building = buildings[building_id]
	if building["stories"].size() > 0:
		return building["stories"][randi() % building["stories"].size()]
	return ""

func is_player_indoors() -> bool:
	return is_indoors

func get_current_building() -> Dictionary:
	return current_building

func get_all_buildings() -> Dictionary:
	return buildings

func get_buildings_by_category(category: BuildingCategory) -> Array:
	var result = []
	for building_id in buildings:
		if buildings[building_id]["category"] == category:
			result.append(buildings[building_id])
	return result

func toggle_window(window_id: String) -> Dictionary:
	if not windows_open.has(window_id):
		return {"success": false, "message": "Окно не найдено"}
	
	windows_open[window_id] = not windows_open[window_id]
	
	return {
		"success": true,
		"message": "Окно " + ("открыто" if windows_open[window_id] else "закрыто"),
		"open": windows_open[window_id]
	}

func can_break_in(building_id: String) -> Dictionary:
	if not buildings.has(building_id):
		return {"success": false, "message": "Здание не найдено"}
	
	var building = buildings[building_id]
	
	if building["dangerous"]:
		return {
			"success": true,
			"method": "force",
			"risk": 0.8,
			"noise": true,
			"message": "Опасно, но возможно"
		}
	
	return {
		"success": true,
		"method": "lockpick",
		"risk": building["lock_difficulty"] / 100.0,
		"noise": false,
		"message": "Можно попытаться взломать"
	}

func get_enterable_buildings() -> Array:
	var result = []
	for building_id in buildings:
		if buildings[building_id]["can_enter"]:
			result.append(buildings[building_id])
	return result
