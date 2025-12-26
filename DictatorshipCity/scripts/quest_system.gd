extends Node

signal quest_added(quest)
signal quest_completed(quest)
signal event_triggered(event_name)

const Constants = preload("res://scripts/constants.gd")

var quests: Dictionary = {}
var active_quest_ids: Array = []

func _ready():
	initialize_quests()

func initialize_quests():
	quests["intro"] = {
		"id": "intro",
		"title": "Пробуждение",
		"description": "Ты проснулся в незнакомом подвале. Найди выход и узнай, где ты.",
		"objectives": ["Выйти из подвала", "Изучить город"],
		"rewards": {"money": 0},
		"completed": false,
		"path": Constants.Path.NONE
	}
	
	quests["first_job"] = {
		"id": "first_job",
		"title": "Первая работа",
		"description": "Найди работу на заводе, чтобы заработать деньги.",
		"objectives": ["Найти завод", "Проработать 2 часа"],
		"rewards": {"money": 40},
		"completed": false,
		"path": Constants.Path.NONE
	}
	
	quests["meet_regime_officer"] = {
		"id": "meet_regime_officer",
		"title": "Встреча с офицером",
		"description": "Офицер режима хочет поговорить с тобой о карьере.",
		"objectives": ["Встретиться с офицером", "Принять решение"],
		"rewards": {"reputation_regime": 10},
		"completed": false,
		"path": Constants.Path.PATROL
	}
	
	quests["join_patrol"] = {
		"id": "join_patrol",
		"title": "Присоединиться к патрулю",
		"description": "Офицер предлагает тебе стать частью патруля. Это путь лояльности.",
		"objectives": ["Получить форму патруля", "Выйти на первое дежурство"],
		"rewards": {"money": 100, "reputation_regime": 20},
		"completed": false,
		"path": Constants.Path.PATROL
	}
	
	quests["catch_thief"] = {
		"id": "catch_thief",
		"title": "Поймать вора",
		"description": "В районе замечен вор. Найди и задержи его.",
		"objectives": ["Найти вора", "Задержать вора"],
		"rewards": {"money": 50, "reputation_regime": 15},
		"completed": false,
		"path": Constants.Path.PATROL
	}
	
	quests["suppress_protest"] = {
		"id": "suppress_protest",
		"title": "Подавить протест",
		"description": "Группа граждан устроила незаконный митинг. Разгони их.",
		"objectives": ["Найти протестующих", "Разогнать толпу"],
		"rewards": {"money": 80, "reputation_regime": 20},
		"completed": false,
		"path": Constants.Path.PATROL
	}
	
	quests["eliminate_leader"] = {
		"id": "eliminate_leader",
		"title": "Ликвидировать лидера",
		"description": "Финальное задание: ликвидировать лидера сопротивления.",
		"objectives": ["Найти базу сопротивления", "Ликвидировать лидера"],
		"rewards": {"money": 500, "reputation_regime": 50},
		"completed": false,
		"path": Constants.Path.PATROL
	}
	
	quests["meet_resistance_leader"] = {
		"id": "meet_resistance_leader",
		"title": "Встреча с агентом",
		"description": "Подпольный агент хочет встретиться с тобой в подземелье.",
		"objectives": ["Найти подземелье", "Встретиться с агентом"],
		"rewards": {"reputation_resistance": 10},
		"completed": false,
		"path": Constants.Path.RESISTANCE
	}
	
	quests["join_resistance"] = {
		"id": "join_resistance",
		"title": "Присоединиться к сопротивлению",
		"description": "Агент предлагает тебе помочь освободить город от диктатуры.",
		"objectives": ["Согласиться помочь", "Получить первое задание"],
		"rewards": {"reputation_resistance": 20},
		"completed": false,
		"path": Constants.Path.RESISTANCE
	}
	
	quests["recruit_ally"] = {
		"id": "recruit_ally",
		"title": "Вербовка товарища",
		"description": "Найди человека, готового присоединиться к сопротивлению.",
		"objectives": ["Найти симпатизирующего", "Убедить его присоединиться"],
		"rewards": {"reputation_resistance": 15},
		"completed": false,
		"path": Constants.Path.RESISTANCE
	}
	
	quests["sabotage_factory"] = {
		"id": "sabotage_factory",
		"title": "Саботаж на заводе",
		"description": "Выведи из строя производственную линию на заводе режима.",
		"objectives": ["Проникнуть на завод ночью", "Испортить оборудование"],
		"rewards": {"reputation_resistance": 25},
		"completed": false,
		"path": Constants.Path.RESISTANCE
	}
	
	quests["assassinate_governor"] = {
		"id": "assassinate_governor",
		"title": "Убить губернатора",
		"description": "Финальная миссия: убить губернатора города.",
		"objectives": ["Пройти в резиденцию", "Устранить губернатора"],
		"rewards": {"reputation_resistance": 50},
		"completed": false,
		"path": Constants.Path.RESISTANCE
	}
	
	quests["find_records"] = {
		"id": "find_records",
		"title": "Найти записи",
		"description": "Старик говорил о секретных архивах. Найди их.",
		"objectives": ["Найти архивное здание", "Прочитать документы"],
		"rewards": {"money": 50},
		"completed": false,
		"path": Constants.Path.NEUTRAL
	}
	
	quests["meet_old_man"] = {
		"id": "meet_old_man",
		"title": "Встретить старика",
		"description": "В руинах живет старик, который помнит прошлое города.",
		"objectives": ["Найти руины", "Поговорить со стариком"],
		"rewards": {"money": 0},
		"completed": false,
		"path": Constants.Path.NEUTRAL
	}
	
	quests["find_exit"] = {
		"id": "find_exit",
		"title": "Найти выход",
		"description": "Есть способ выбраться из города. Найди его.",
		"objectives": ["Исследовать стены", "Найти скрытый проход"],
		"rewards": {"money": 0},
		"completed": false,
		"path": Constants.Path.NEUTRAL
	}

func add_quest(quest_id: String):
	if quests.has(quest_id) and not active_quest_ids.has(quest_id):
		active_quest_ids.append(quest_id)
		quest_added.emit(quests[quest_id])
		if GameState:
			GameState.active_quests.append(quest_id)

func complete_quest(quest_id: String):
	if quests.has(quest_id) and active_quest_ids.has(quest_id):
		quests[quest_id]["completed"] = true
		active_quest_ids.erase(quest_id)
		
		var quest = quests[quest_id]
		apply_rewards(quest["rewards"])
		
		quest_completed.emit(quest)
		if GameState:
			GameState.completed_quests.append(quest_id)
			GameState.active_quests.erase(quest_id)

func apply_rewards(rewards: Dictionary):
	if rewards.has("money") and GameState:
		GameState.money += rewards["money"]
		GameState.money_changed.emit(GameState.money)
	
	if rewards.has("reputation_regime") and GameState:
		GameState.change_reputation("regime", rewards["reputation_regime"])
	
	if rewards.has("reputation_resistance") and GameState:
		GameState.change_reputation("resistance", rewards["reputation_resistance"])

func trigger_event(event_name: String):
	event_triggered.emit(event_name)
	
	match event_name:
		"meet_regime_officer":
			add_quest("meet_regime_officer")
		"meet_resistance_leader":
			add_quest("meet_resistance_leader")
		"join_patrol":
			add_quest("join_patrol")
		"join_resistance":
			add_quest("join_resistance")

func get_active_quests() -> Array:
	var result = []
	for quest_id in active_quest_ids:
		result.append(quests[quest_id])
	return result

func get_completed_quests() -> Array:
	var result = []
	for quest_id in quests.keys():
		if quests[quest_id]["completed"]:
			result.append(quests[quest_id])
	return result
