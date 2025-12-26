extends Node

const Constants = preload("res://scripts/constants.gd")

signal dialogue_started(npc_name, dialogue_data, npc_id)
signal dialogue_ended()
signal choice_made(choice_id, result)
signal npc_spoken(npc_id)

var dialogues: Dictionary = {}
var current_dialogue: Dictionary = {}
var current_npc_id: String = ""
var is_dialogue_active: bool = false
var dialogue_history: Array = []

var relationship_system

func _ready():
	initialize_dialogues()

func initialize_dialogues():
	dialogues["citizen_greeting_friendly"] = {
		"npc": "Гражданин",
		"type": "greeting",
		"conditions": {"disposition": "friendly"},
		"lines": [
			{"text": "О, привет! Как дела?", "speaker": "npc"},
			{"text": "Рад тебя видеть в добром здравии.", "speaker": "npc"}
		],
		"choices": [
			{"text": "Все хорошо, спасибо. Как сам?", "id": "ask_about_city"},
			{"text": "Нужна помощь?", "id": "ask_for_help"},
			{"text": "Не сейчас, пока.", "id": "exit"}
		]
	}
	
	dialogues["citizen_greeting_neutral"] = {
		"npc": "Гражданин",
		"type": "greeting",
		"conditions": {"disposition": "neutral"},
		"lines": [
			{"text": "Здравствуй.", "speaker": "npc"},
			{"text": "Что тебе нужно?", "speaker": "npc"}
		],
		"choices": [
			{"text": "Просто здороваюсь.", "id": "greet"},
			{"text": "Можешь рассказать о городе?", "id": "ask_about_city"},
			{"text": "Пока.", "id": "exit"}
		]
	}
	
	dialogues["citizen_greeting_hostile"] = {
		"npc": "Гражданин",
		"type": "greeting",
		"conditions": {"disposition": "hostile"},
		"lines": [
			{"text": "Чего смотришь?", "speaker": "npc"},
			{"text": "Лучше пройди мимо.", "speaker": "npc"}
		],
		"choices": [
			{"text": "Извини.", "id": "apologize"},
			{"text": "Не твое дело.", "id": "intimidate"},
			{"text": "Ухожу.", "id": "exit"}
		]
	}
	
	dialogues["patrol_check_documents"] = {
		"npc": "Патрульный",
		"type": "encounter",
		"conditions": {"npc_type": "patrol"},
		"lines": [
			{"text": "Стой! Предъяви документы!", "speaker": "npc"}
		],
		"choices": [
			{"text": "Вот мои документы.", "id": "show_documents"},
			{"text": "Забыл дома...", "id": "forgot_documents"},
			{"text": "Проверь меня сам.", "id": "ask_for_search"},
			{"text": "Может, договоримся?", "id": "attempt_bribe"}
		]
	}
	
	dialogues["patrol_wanted"] = {
		"npc": "Патрульный",
		"type": "encounter",
		"conditions": {"npc_type": "patrol", "wanted": true},
		"lines": [
			{"text": "ТЫ! Стой, сука!", "speaker": "npc"},
			{"text": "Наконец-то мы тебя поймали!", "speaker": "npc"}
		],
		"choices": [
			{"text": "Бежать!", "id": "run_away"},
			{"text": "Сдаюсь...", "id": "surrender"},
			{"text": "Можно объяснить!", "id": "try_explain"}
		]
	}
	
	dialogues["patrol_loyalty_check"] = {
		"npc": "Патрульный",
		"type": "encounter",
		"conditions": {"npc_type": "patrol", "path": "patrol"},
		"lines": [
			{"text": "Товарищ! Как служба?", "speaker": "npc"},
			{"text": "Видел подозрительных в секторе 7?", "speaker": "npc"}
		],
		"choices": [
			{"text": "Все спокойно.", "id": "report_calm"},
			{"text": "Есть кое-что...", "id": "report_suspicious"},
			{"text": "Пока ничего.", "id": "report_nothing"}
		]
	}
	
	dialogues["trader_shop"] = {
		"npc": "Торговец",
		"type": "shop",
		"conditions": {"npc_type": "trader"},
		"lines": [
			{"text": "Что будем покупать?", "speaker": "npc"},
			{"text": "У меня лучшие цены в городе!", "speaker": "npc"}
		],
		"choices": [
			{"text": "Показать товары.", "id": "show_goods"},
			{"text": "Что есть из еды?", "id": "buy_food"},
			{"text": "Мне нужно кое-что особенное...", "id": "ask_special"},
			{"text": "Просто осматриваюсь.", "id": "exit"}
		]
	}
	
	dialogues["trader_black_market"] = {
		"npc": "Торговец",
		"type": "shop",
		"conditions": {"npc_type": "trader", "reputation_resistance": ">30"},
		"lines": [
			{"text": "Тсс... Не привлекай внимания.", "speaker": "npc"},
			{"text": "У меня есть кое-что для таких, как ты.", "speaker": "npc"}
		],
		"choices": [
			{"text": "Показать черный рынок.", "id": "show_black_market"},
			{"text": "Нужны документы.", "id": "buy_documents"},
			{"text": "Что-нибудь для защиты?", "id": "buy_weapons"},
			{"text": "Увидимся.", "id": "exit"}
		]
	}
	
	dialogues["resistance_contact"] = {
		"npc": "Агент сопротивления",
		"type": "mission",
		"conditions": {"faction": "resistance"},
		"lines": [
			{"text": "Нас могут услышать. Говори тише.", "speaker": "npc"},
			{"text": "У меня есть для тебя задание.", "speaker": "npc"}
		],
		"choices": [
			{"text": "Что нужно сделать?", "id": "accept_mission"},
			{"text": "Расскажи о ситуации.", "id": "briefing"},
			{"text": "Не сейчас.", "id": "postpone"}
		]
	}
	
	dialogues["regime_officer"] = {
		"npc": "Офицер режима",
		"type": "mission",
		"conditions": {"faction": "regime", "path": "patrol"},
		"lines": [
			{"text": "Твоя работа впечатляет.", "speaker": "npc"},
			{"text": "У меня есть особое задание для тебя.", "speaker": "npc"}
		],
		"choices": [
			{"text": "Я готов служить!", "id": "accept_duty"},
			{"text": "Какое задание?", "id": "ask_duty"},
			{"text": "Сначала отдых.", "id": "defer"}
		]
	}
	
	dialogues["old_man_lore"] = {
		"npc": "Старик",
		"type": "lore",
		"conditions": {"npc_type": "quest_giver", "met": true},
		"lines": [
			{"text": "А, это ты снова. Садись, расскажу кое-что.", "speaker": "npc"},
			{"text": "Помнишь, о чем мы говорили в прошлый раз?", "speaker": "npc"}
		],
		"choices": [
			{"text": "Расскажи больше о проекте.", "id": "lore_project"},
			{"text": "Что было ДО?", "id": "lore_before"},
			{"text": "Есть ли выход?", "id": "lore_exit"},
			{"text": "Пока не время.", "id": "exit"}
		]
	}
	
	dialogues["prisoner_conversation"] = {
		"npc": "Заключенный",
		"type": "prison",
		"conditions": {"location": "prison"},
		"lines": [
			{"text": "Новенький, да? Не верь охранникам.", "speaker": "npc"},
			{"text": "Слышал, ты интересуешься побегом...", "speaker": "npc"}
		],
		"choices": [
			{"text": "Расскажи о туннеле.", "id": "ask_tunnel"},
			{"text": "Кто тут главный?", "id": "ask_mafia"},
			{"text": "Не твое дело.", "id": "exit"}
		]
	}
	
	dialogues["bar_fight_invite"] = {
		"npc": "Посетитель бара",
		"type": "social",
		"conditions": {"location": "bar"},
		"lines": [
			{"text": "Эй, ты выглядишь сильным. Давай на спор?", "speaker": "npc"},
			{"text": "Победитель получает всё.", "speaker": "npc"}
		],
		"choices": [
			{"text": "Согласен!", "id": "accept_fight"},
			{"text": "Не интересует.", "id": "decline_fight"},
			{"text": "Покажи, чего ты стоишь.", "id": "challenge"}
		]
	}

func start_dialogue(npc_id: String, npc_type: Constants.NPCType):
	if relationship_system:
		relationship_system.initialize_npc(npc_id, npc_type)
	
	var disposition = ""
	if relationship_system:
		disposition = relationship_system.get_npc_disposition(npc_id)
	
	var dialogue_id = select_dialogue(npc_id, npc_type, disposition)
	
	if dialogue_id == "" or not dialogues.has(dialogue_id):
		dialogue_id = "citizen_greeting_neutral"
	
	current_dialogue = dialogues[dialogue_id]
	current_npc_id = npc_id
	is_dialogue_active = true
	
	dialogue_started.emit(current_dialogue["npc"], current_dialogue, npc_id)

func select_dialogue(npc_id: String, npc_type: Constants.NPCType, disposition: String) -> String:
	if GameState:
		if GameState.wanted_level != Constants.WantedLevel.NONE:
			if npc_type == Constants.NPCType.PATROL:
				return "patrol_wanted"
		
		if GameState.is_in_jail:
			return "prisoner_conversation"
		
		if npc_type == Constants.NPCType.PATROL:
			return "patrol_check_documents"
		
		if npc_type == Constants.NPCType.TRADER:
			if GameState.reputation_resistance > 30:
				return "trader_black_market"
			return "trader_shop"
		
		if npc_type == Constants.NPCType.QUEST_GIVER:
			if GameState.chosen_path == Constants.Path.PATROL:
				return "regime_officer"
			elif GameState.chosen_path == Constants.Path.RESISTANCE:
				return "resistance_contact"
			elif GameState.met_old_man:
				return "old_man_lore"
	
	return disposition + "_greeting"

func make_choice(choice_id: String):
	if not is_dialogue_active:
		return
	
	choice_made.emit(choice_id, {})
	
	var result = process_choice(choice_id)
	choice_made.emit(choice_id, result)
	
	if result.has("next_dialogue") and result["next_dialogue"] != "":
		current_dialogue = dialogues[result["next_dialogue"]]
		dialogue_started.emit(current_dialogue["npc"], current_dialogue, current_npc_id)
	elif result.get("end_dialogue", false):
		end_dialogue()

func process_choice(choice_id: String) -> Dictionary:
	var result = {"end_dialogue": false, "next_dialogue": ""}
	
	match choice_id:
		"exit", "bye":
			result["end_dialogue"] = true
			result["message"] = "Прощание"
		
		"greet":
			result["message"] = "Вы поздоровались"
			result["next_dialogue"] = "citizen_greeting_neutral"
			if relationship_system:
				relationship_system.interact_with_npc(current_npc_id, "greet")
		
		"ask_about_city":
			var city_info = get_city_info()
			result["message"] = city_info
			if relationship_system:
				relationship_system.interact_with_npc(current_npc_id, "ask_about_city")
		
		"ask_for_help":
			result["message"] = "NPC задумался..."
			if relationship_system:
				relationship_system.interact_with_npc(current_npc_id, "ask_for_help")
		
		"show_documents":
			result = check_documents()
		
		"forgot_documents":
			result["message"] = "Патрульный нахмурился"
			result["next_dialogue"] = "patrol_arrest"
			if GameState:
				GameState.go_to_jail(6.0)
		
		"attempt_bribe":
			result = attempt_bribe()
		
		"show_goods":
			result["message"] = "Торговля доступна"
			result["shop_open"] = true
		
		"buy_food":
			result["message"] = "Выбор еды"
			result["shop_category"] = "food"
		
		"buy_documents":
			if relationship_system and relationship_system.interact_with_npc(current_npc_id, "bribe").get("success", false):
				result["message"] = "Документы получены"
				result["item_received"] = "forged_papers"
			else:
				result["message"] = "Не удалось получить документы"
		
		"accept_fight":
			result["message"] = "Началась драка!"
			result["combat_start"] = true
			end_dialogue()
		
		"run_away":
			result["message"] = "Вы попытались убежать"
			result["flee_attempt"] = true
		
		"surrender":
			result["message"] = "Патруль вас арестовал"
			if GameState:
				GameState.go_to_jail(24.0)
			result["end_dialogue"] = true
		
		"ask_tunnel":
			result["message"] = "Туннель под мастерской. Но нужно копать неделями."
			if relationship_system:
				result["lore"] = relationship_system.share_lore_with_npc(current_npc_id)
		
		"ask_mafia":
			result["message"] = "Главные - те, у кого сигареты. Подойди к ним, если хочешь жить."
			result["mafia_warning"] = true
		
		_:
			result["end_dialogue"] = true
	
	if relationship_system:
		relationship_system.remember_player_mention(current_npc_id, choice_id)
	
	dialogue_history.append({"choice": choice_id, "result": result})
	
	return result

func check_documents() -> Dictionary:
	var has_id = false
	if InventorySystem and InventorySystem.has_item("id_card"):
		has_id = true
	
	if GameState:
		return relationship_system.check_papers(has_id, GameState.wanted_level)
	
	return {"result": "released", "reason": "Документы проверены"}

func attempt_bribe() -> Dictionary:
	if not relationship_system:
		return {"success": false, "message": "Ошибка системы"}
	
	if relationship_system.can_bribe_patrol(current_npc_id):
		var amount = relationship_system.calculate_bribe_amount(relationship_system.npc_relationships.get(current_npc_id, 0))
		if GameState and GameState.money >= amount:
			GameState.money -= amount
			GameState.money_changed.emit(GameState.money)
			return {
				"success": true,
				"message": "Патрульный кивнул и отвернулся",
				"bribe_paid": true,
				"amount": amount
			}
	
	return {"success": false, "message": "Патрульный: Попытка подкупа - это преступление!"}

func get_city_info() -> String:
	var infos = [
		"В городе неспокойно. Патрули усилили проверки.",
		"Говорят, на черном рынке появились дефицитные лекарства.",
		"Вчера кого-то арестовали. Все видели, но молчат.",
		"Режим готовит что-то масштабное. Чувствуется напряжение.",
		"Сектор 7 закрыт на карантин. Никого не пускают.",
		"Рабочие на заводе бастуют. Пока тихо.",
		"Сопротивление стало активнее. Патрули нервничают."
	]
	return infos[randi() % infos.size()]

func end_dialogue():
	is_dialogue_active = false
	current_dialogue = {}
	current_npc_id = ""
	dialogue_ended.emit()
	npc_spoken.emit(current_npc_id)

func get_conversation_options(npc_id: String) -> Array:
	var topics = []
	if relationship_system:
		topics = relationship_system.get_conversation_topics(npc_id)
	return topics

func discuss_topic(npc_id: String, topic: String) -> String:
	match topic:
		"weather":
			return get_weather_comment()
		"work":
			return get_work_comment()
		"resistance_news":
			return get_resistance_news()
		"regime_complaints":
			return get_regime_complaint()
		"personal_story":
			return get_personal_story(npc_id)
		"lore_sharing":
			if relationship_system:
				return relationship_system.share_lore_with_npc(npc_id)
			return "NPC молчит"
		_:
			return "NPC не понимает о чем ты"

func get_weather_comment() -> String:
	var comments = [
		"Погода отвратительная. Как и всё в этом городе.",
		"Дождь льет уже третий день. Солнца не видно.",
		"Туман. Идеальная погода для... всякого.",
		"Снег. Холодно, а отопление экономят."
	]
	return comments[randi() % comments.size()]

func get_work_comment() -> String:
	var comments = [
		"Работа на заводе - это каторга. Но деваться некуда.",
		"Патруль платит неплохо, но страшно.",
		"Черный рынок - единственный способ выжить.",
		"Я бы с радостью сменил работу, но нужны связи."
	]
	return comments[randi() % comments.size()]

func get_resistance_news() -> String:
	var news = [
		"Сопротивление распространяет листовки ночью.",
		"Говорят, нашли новый склад с оружием.",
		"Кого-то из агентов поймали на прошлой неделе.",
		"Патруль устроил облаву, но никого не нашли."
	]
	return news[randi() % news.size()]

func get_regime_complaint() -> String:
	var complaints = [
		"Режим душит нас налогами.",
		"Комендантский час - это рабство.",
		"Патруль может арестовать за любую мелочь.",
		"Свобода - это слово из прошлого."
	]
	return complaints[randi() % complaints.size()]

func get_personal_story(npc_id: String) -> String:
	var stories = [
		"Я родился в этом городе. Другого мира не видел.",
		"Мой отец работал на заводе. Он умер от болезни легких.",
		"У меня трое детей. Хочу для них лучшей жизни.",
		"Я видел, как арестовывали моего соседа. Он был ни в чем не виновен."
	]
	return stories[randi() % stories.size()]

func is_in_dialogue() -> bool:
	return is_dialogue_active

func get_current_npc_id() -> String:
	return current_npc_id

func get_dialogue_history() -> Array:
	return dialogue_history
