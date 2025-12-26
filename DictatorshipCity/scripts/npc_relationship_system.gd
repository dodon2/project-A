extends Node

const Constants = preload("res://scripts/constants.gd")

signal npc_relationship_changed(npc_id, relationship_value)
signal trust_level_changed(npc_id, trust_level)

var npc_relationships: Dictionary = {}
var npc_trust_levels: Dictionary = {}
var npc_data_cache: Dictionary = {}

var npc_dialogue_types: Dictionary = {
	Constants.NPCType.CITIZEN: ["neutral", "friendly", "hostile", "loyal_regime", "resistance_sympathizer"],
	Constants.NPCType.PATROL: ["normal", "suspicious", "bribeable", "strict"],
	Constants.NPCType.TRADER: ["honest", "greedy", "black_market"],
	Constants.NPCType.QUEST_GIVER: ["regime_officer", "resistance_agent", "neutral_contact"]
}

var interaction_outcomes: Dictionary = {
	"greet": {"trust_change": 5, "relationship_change": 2},
	"ask_about_city": {"trust_change": 10, "relationship_change": 5},
	"ask_for_help": {"trust_change": -5, "relationship_change": -10},
	"intimidate": {"trust_change": -20, "relationship_change": -15},
	"bribe": {"trust_change": 15, "relationship_change": 10, "cost": 50},
	"share_information": {"trust_change": 15, "relationship_change": 10},
	"threaten": {"trust_change": -30, "relationship_change": -25},
	"compliment": {"trust_change": 8, "relationship_change": 5},
	"ask_documents": {"trust_change": 0, "relationship_change": -5}
}

func _ready():
	pass

func initialize_npc(npc_id: String, npc_type: Constants.NPCType):
	if not npc_relationships.has(npc_id):
		npc_relationships[npc_id] = 0
		npc_trust_levels[npc_id] = 0
		
		var dialogue_type = get_random_dialogue_type(npc_type)
		npc_data_cache[npc_id] = {
			"type": npc_type,
			"dialogue_type": dialogue_type,
			"met_count": 0,
			"last_interaction_time": 0,
			"personality": get_random_personality(),
			"faction": get_default_faction(npc_type),
			"is_bribeable": randf() < 0.3,
			"will_report_crimes": randf() < 0.4,
			"dialogue_history": []
		}

func get_random_dialogue_type(npc_type: Constants.NPCType) -> String:
	if not npc_dialogue_types.has(npc_type):
		return "neutral"
	var types = npc_dialogue_types[npc_type]
	return types[randi() % types.size()]

func get_random_personality() -> Dictionary:
	var personalities = [
		{"name": "cautious", "social_modifier": -10, "trust_rate": 0.8},
		{"name": "friendly", "social_modifier": 15, "trust_rate": 1.2},
		{"name": "greedy", "social_modifier": 5, "trust_rate": 1.0, "bribe_bonus": 20},
		{"name": "fearful", "social_modifier": -5, "trust_rate": 0.9, "report_chance": 0.5},
		{"name": "idealistic", "social_modifier": 10, "trust_rate": 1.1},
		{"name": "cynical", "social_modifier": -5, "trust_rate": 1.0}
	]
	return personalities[randi() % personalities.size()]

func get_default_faction(npc_type: Constants.NPCType) -> String:
	match npc_type:
		Constants.NPCType.PATROL:
			return "regime"
		Constants.NPCType.QUEST_GIVER:
			return "neutral"
		_:
			var rand = randf()
			if rand < 0.4:
				return "regime"
			elif rand < 0.7:
				return "resistance"
			else:
				return "neutral"

func interact_with_npc(npc_id: String, interaction_type: String) -> Dictionary:
	if not npc_relationships.has(npc_id):
		return {"success": false, "message": "NPC не найден"}
	
	var outcome = interaction_outcomes.get(interaction_type, {"trust_change": 0, "relationship_change": 0})
	var data = npc_data_cache.get(npc_id, {})
	var personality = data.get("personality", {})
	var trust_rate = personality.get("trust_rate", 1.0)
	var social_modifier = personality.get("social_modifier", 0)
	
	var trust_change = outcome.get("trust_change", 0) * trust_rate
	var relationship_change = outcome.get("relationship_change", 0) + social_modifier
	
	if outcome.has("cost"):
		if GameState and GameState.money < outcome["cost"]:
			return {"success": false, "message": "Недостаточно денег для подкупа"}
		if GameState:
			GameState.money -= outcome["cost"]
			GameState.money_changed.emit(GameState.money)
	
	npc_relationships[npc_id] = clamp(npc_relationships[npc_id] + relationship_change, -100, 100)
	npc_trust_levels[npc_id] = clamp(npc_trust_levels[npc_id] + int(trust_change), 0, 100)
	
	npc_relationship_changed.emit(npc_id, npc_relationships[npc_id])
	trust_level_changed.emit(npc_id, npc_trust_levels[npc_id])
	
	npc_data_cache[npc_id]["met_count"] += 1
	npc_data_cache[npc_id]["last_interaction_time"] = Time.get_ticks_msec() / 1000.0
	
	var message = get_interaction_message(interaction_type, npc_id)
	
	return {
		"success": true,
		"message": message,
		"new_relationship": npc_relationships[npc_id],
		"new_trust": npc_trust_levels[npc_id]
	}

func get_interaction_message(interaction_type: String, npc_id: String) -> String:
	var messages = {
		"greet": "Вы поздоровались",
		"ask_about_city": "NPC рассказал о ситуации в городе",
		"ask_for_help": "NPC задумался о вашей просьбе",
		"intimidate": "NPC выглядит напуганным",
		"bribe": "NPC взял деньги и кивнул",
		"share_information": "NPC заинтересовался вашими словами",
		"threaten": "NPC отступил, но выглядит обиженным",
		"compliment": "NPC улыбнулся",
		"ask_documents": "NPC проверил ваши документы"
	}
	return messages.get(interaction_type, "Взаимодействие завершено")

func get_npc_disposition(npc_id: String) -> String:
	if not npc_relationships.has(npc_id):
		return "unknown"
	
	var relationship = npc_relationships[npc_id]
	var trust = npc_trust_levels.get(npc_id, 0)
	
	if relationship >= 75:
		return "friendly"
	elif relationship >= 25:
		return "neutral_positive"
	elif relationship >= -25:
		return "neutral"
	elif relationship >= -75:
		return "neutral_negative"
	else:
		return "hostile"

func get_dialogue_for_npc(npc_id: String) -> String:
	var data = npc_data_cache.get(npc_id, {})
	var disposition = get_npc_disposition(npc_id)
	var base_type = data.get("dialogue_type", "neutral")
	
	if GameState and GameState.wanted_level != Constants.WantedLevel.NONE:
		if data.get("will_report_crimes", false):
			return "report_crime"
	
	if GameState and GameState.chosen_path == Constants.Path.PATROL:
		if data.get("faction") == "resistance":
			return "hostile_to_patrol"
		elif data.get("faction") == "regime":
			return "friendly_to_patrol"
	
	if GameState and GameState.chosen_path == Constants.Path.RESISTANCE:
		if data.get("faction") == "regime":
			return "hostile_to_resistance"
		elif data.get("faction") == "resistance":
			return "friendly_to_resistance"
	
	return disposition + "_" + base_type

func should_npc_report_crime(npc_id: String, crime_severity: int) -> bool:
	var data = npc_data_cache.get(npc_id, {})
	if not data.get("will_report_crimes", false):
		return false
	
	var personality = data.get("personality", {})
	var report_chance = personality.get("report_chance", 0.3)
	
	if crime_severity >= 3:
		report_chance += 0.3
	elif crime_severity >= 2:
		report_chance += 0.15
	
	var relationship = npc_relationships.get(npc_id, 0)
	if relationship > 50:
		report_chance *= 0.5
	elif relationship < -50:
		report_chance *= 1.5
	
	return randf() < report_chance

func can_bribe_patrol(npc_id: String) -> bool:
	var data = npc_data_cache.get(npc_id, {})
	if not data.get("is_bribeable", false):
		return false
	
	var disposition = get_npc_disposition(npc_id)
	if disposition == "hostile":
		return false
	
	var relationship = npc_relationships.get(npc_id, 0)
	var bribe_amount = calculate_bribe_amount(relationship)
	
	if GameState and GameState.money >= bribe_amount:
		return true
	
	return false

func calculate_bribe_amount(relationship: int) -> int:
	var base_amount = 50
	if relationship > 50:
		base_amount = 30
	elif relationship > 25:
		base_amount = 40
	elif relationship < -25:
		base_amount = 100
	elif relationship < -50:
		base_amount = 200
	
	return base_amount + randi_range(-10, 10)

func check_papers(player_has_papers: bool, wanted_level: Constants.WantedLevel) -> Dictionary:
	if not player_has_papers:
		return {
			"result": "arrest",
			"reason": "Отсутствие документов",
			"penalty_hours": 6.0
		}
	
	match wanted_level:
		Constants.WantedLevel.NONE:
			return {"result": "released", "reason": "Документы в порядке"}
		Constants.WantedLevel.ATTENTION:
			if randf() < 0.5:
				return {"result": "released", "reason": "Пропущен"}
			else:
				return {"result": "detained", "reason": "Требуется дополнительная проверка"}
		Constants.WantedLevel.WANTED:
			return {"result": "arrest", "reason": "Вы в розыске!", "penalty_hours": 24.0}
		Constants.WantedLevel.DANGEROUS:
			return {"result": "arrest", "reason": "Опасный преступник!", "penalty_hours": 72.0}
	
	return {"result": "released", "reason": "Все в порядке"}

func get_conversation_topics(npc_id: String) -> Array:
	var data = npc_data_cache.get(npc_id, {})
	var topics = ["weather", "work", "general"]
	
	var faction = data.get("faction", "neutral")
	if faction == "resistance":
		topics.append("resistance_news")
		topics.append("regime_complaints")
	elif faction == "regime":
		topics.append("patrol_news")
		topics.append("citizen_complaints")
	
	var relationship = npc_relationships.get(npc_id, 0)
	if relationship > 50:
		topics.append("personal_story")
		topics.append("lore_sharing")
	
	return topics

func share_lore_with_npc(npc_id: String) -> String:
	var lores = [
		"Говорят, что стены построены не для защиты, а чтобы мы не вышли",
		"Мой дед помнит время до проекта. Он говорит, что раньше не было этих номеров на домах",
		"В подземных туннелях есть надписи. Их пытались стереть, но не все",
		"Режим уничтожает старые фотографии. Зачем, если не скрывают правду?",
		"Говорят, что за пределами стен есть другие города. Но это запрещено обсуждать",
		"Шахты на окраине - не для добычи. Там что-то другое...",
		"Пропаганда говорит, что мы в безопасности. Но от чего защищаются?",
		"Старики шепчут, что раньше были выборы. Теперь даже слова такого нет"
	]
	return lores[randi() % lores.size()]

func remember_player_mention(npc_id: String, player_action: String):
	var data = npc_data_cache.get(npc_id, {})
	if not data.has("dialogue_history"):
		data["dialogue_history"] = []
	
	data["dialogue_history"].append({
		"action": player_action,
		"time": Time.get_ticks_msec() / 1000.0
	})
	
	if data["dialogue_history"].size() > 10:
		data["dialogue_history"].pop_front()
	
	npc_data_cache[npc_id] = data

func should_npc_trust_player(npc_id: String) -> bool:
	var trust = npc_trust_levels.get(npc_id, 0)
	var met_count = npc_data_cache.get(npc_id, {}).get("met_count", 0)
	var relationship = npc_relationships.get(npc_id, 0)
	
	if trust >= 50 and met_count >= 3 and relationship >= 25:
		return true
	
	return false
