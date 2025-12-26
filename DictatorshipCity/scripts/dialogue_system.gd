extends Node

signal dialogue_started(npc_name, dialogue_data)
signal dialogue_ended()
signal choice_made(choice_id)

const Constants = preload("res://scripts/constants.gd")

var dialogues: Dictionary = {}
var current_dialogue: Dictionary = {}
var is_dialogue_active: bool = false

func _ready():
	initialize_dialogues()

func initialize_dialogues():
	dialogues["trader_general"] = {
		"npc": "Торговец",
		"lines": [
			{"text": "Привет, что тебе нужно?", "speaker": "npc"}
		],
		"choices": [
			{"text": "Хочу купить еду", "id": "buy_food"},
			{"text": "Как дела в городе?", "id": "ask_about_city"},
			{"text": "Ничего, пока", "id": "exit"}
		]
	}
	
	dialogues["buy_food"] = {
		"npc": "Торговец",
		"lines": [
			{"text": "У меня есть хлеб (10₽), суп (20₽) и кофе (15₽).", "speaker": "npc"}
		],
		"choices": [
			{"text": "Хлеб", "id": "buy_bread"},
			{"text": "Суп", "id": "buy_soup"},
			{"text": "Кофе", "id": "buy_coffee"},
			{"text": "Передумал", "id": "exit"}
		]
	}
	
	dialogues["citizen_neutral"] = {
		"npc": "Гражданин",
		"lines": [
			{"text": "...", "speaker": "npc"},
			{"text": "Лучше не разговаривать на улице.", "speaker": "npc"}
		],
		"choices": [
			{"text": "Понятно", "id": "exit"}
		]
	}
	
	dialogues["citizen_friendly"] = {
		"npc": "Гражданин",
		"lines": [
			{"text": "О, привет! Ты же из патруля, да?", "speaker": "npc"},
			{"text": "Спасибо, что следишь за порядком.", "speaker": "npc"}
		],
		"choices": [
			{"text": "Просто делаю свою работу", "id": "exit"}
		]
	}
	
	dialogues["patrol_stop"] = {
		"npc": "Патрульный",
		"lines": [
			{"text": "Стой! Предъяви документы!", "speaker": "npc"}
		],
		"choices": [
			{"text": "Вот мои документы", "id": "show_docs"},
			{"text": "Какие проблемы?", "id": "ask_problem"},
			{"text": "Бежать!", "id": "run"}
		]
	}
	
	dialogues["regime_officer"] = {
		"npc": "Офицер режима",
		"lines": [
			{"text": "Здравствуй. Я наблюдал за тобой.", "speaker": "npc"},
			{"text": "Ты хорошо работаешь. Нам нужны такие люди.", "speaker": "npc"},
			{"text": "Хочешь присоединиться к патрулю?", "speaker": "npc"}
		],
		"choices": [
			{"text": "Да, я готов служить", "id": "join_patrol_yes"},
			{"text": "Нет, спасибо", "id": "join_patrol_no"},
			{"text": "Мне нужно подумать", "id": "think_about_it"}
		]
	}
	
	dialogues["resistance_agent"] = {
		"npc": "Агент сопротивления",
		"lines": [
			{"text": "Тише. Нас могут услышать.", "speaker": "npc"},
			{"text": "Ты выглядишь так, будто тебя достало жить в этой клетке.", "speaker": "npc"},
			{"text": "Хочешь помочь нам изменить город?", "speaker": "npc"}
		],
		"choices": [
			{"text": "Да, я с вами", "id": "join_resistance_yes"},
			{"text": "Это слишком опасно", "id": "join_resistance_no"},
			{"text": "Расскажи больше", "id": "ask_more"}
		]
	}
	
	dialogues["old_man"] = {
		"npc": "Старик",
		"lines": [
			{"text": "Молодой человек... Ты помнишь, кто ты?", "speaker": "npc"},
			{"text": "Никто здесь не помнит. Все забыли.", "speaker": "npc"},
			{"text": "Это был эксперимент... 'Проект Утопия'.", "speaker": "npc"},
			{"text": "Город - это тюрьма. Мы все подопытные.", "speaker": "npc"}
		],
		"choices": [
			{"text": "Как выбраться?", "id": "ask_exit"},
			{"text": "Что случилось?", "id": "ask_what_happened"},
			{"text": "Спасибо за правду", "id": "exit"}
		]
	}
	
	dialogues["factory_manager"] = {
		"npc": "Менеджер завода",
		"lines": [
			{"text": "Ищешь работу?", "speaker": "npc"},
			{"text": "20 денег в час. Смена 8 часов максимум.", "speaker": "npc"}
		],
		"choices": [
			{"text": "Начать работу", "id": "start_work_factory"},
			{"text": "Не сейчас", "id": "exit"}
		]
	}

func start_dialogue(dialogue_id: String):
	if dialogues.has(dialogue_id):
		current_dialogue = dialogues[dialogue_id]
		is_dialogue_active = true
		dialogue_started.emit(current_dialogue["npc"], current_dialogue)

func end_dialogue():
	is_dialogue_active = false
	current_dialogue = {}
	dialogue_ended.emit()

func make_choice(choice_id: String):
	choice_made.emit(choice_id)
	
	match choice_id:
		"exit":
			end_dialogue()
		"buy_food":
			start_dialogue("buy_food")
		"buy_bread":
			if GameState:
				if GameState.eat_food("bread"):
					print("Куплен хлеб")
			end_dialogue()
		"buy_soup":
			if GameState:
				if GameState.eat_food("soup"):
					print("Куплен суп")
			end_dialogue()
		"buy_coffee":
			if GameState:
				if GameState.eat_food("coffee"):
					print("Куплен кофе")
			end_dialogue()
		"join_patrol_yes":
			if GameState:
				GameState.choose_path(Constants.Path.PATROL)
				QuestSystem.trigger_event("join_patrol")
			end_dialogue()
		"join_patrol_no":
			end_dialogue()
		"join_resistance_yes":
			if GameState:
				GameState.choose_path(Constants.Path.RESISTANCE)
				QuestSystem.trigger_event("join_resistance")
			end_dialogue()
		"join_resistance_no":
			end_dialogue()
		"start_work_factory":
			if GameState:
				GameState.work_job("factory", 2)
			end_dialogue()
		_:
			end_dialogue()
