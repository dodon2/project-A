extends Node

const Constants = preload("res://scripts/constants.gd")

signal combat_started(target)
signal combat_ended(result)
signal hit_registered(target, damage, hit_type)
signal dodge_successfull(attacker)
signal block_successfull(attacker)

enum CombatState { IDLE, IN_COMBAT, FLEEING, KNOCKED_DOWN }
enum AttackType { LIGHT, HEAVY, GRAB, SPECIAL }
enum HitType { SLASH, BLUNT, PUNCH, KICK, WEAPON }

var combat_state: CombatState = CombatState.IDLE
var combat_target: Dictionary = {}
var combat_timer: float = 0.0
var combo_count: int = 0
var last_attack_time: float = 0.0

var player_combat_stats: Dictionary = {
	"strength": 10,
	"agility": 10,
	"defense": 5,
	"stamina": 100,
	"max_stamina": 100,
	"stamina_regen": 5.0,
	"block_chance": 0.3,
	"dodge_chance": 0.2,
	"crit_chance": 0.1
}

var combat_moves: Dictionary = {
	"light_punch": {
		"name": "Быстрый удар",
		"damage": 5,
		"stamina_cost": 10,
		"speed": 1.0,
		"hit_type": HitType.PUNCH,
		"accuracy": 0.8
	},
	"heavy_punch": {
		"name": "Сильный удар",
		"damage": 15,
		"stamina_cost": 25,
		"speed": 0.6,
		"hit_type": HitType.PUNCH,
		"accuracy": 0.6
	},
	"kick": {
		"name": "Пинок",
		"damage": 12,
		"stamina_cost": 20,
		"speed": 0.7,
		"hit_type": HitType.KICK,
		"accuracy": 0.7
	},
	"light_kick": {
		"name": "Быстрый пинок",
		"damage": 6,
		"stamina_cost": 12,
		"speed": 0.9,
		"hit_type": HitType.KICK,
		"accuracy": 0.85
	},
	"block": {
		"name": "Блок",
		"damage_reduction": 0.5,
		"stamina_cost": 5,
		"duration": 0.5
	},
	"dodge": {
		"name": "Уклонение",
		"stamina_cost": 15,
		"duration": 0.3
	},
	"grab": {
		"name": "Захват",
		"damage": 8,
		"stamina_cost": 30,
		"speed": 0.5,
		"effect": "stun",
		"accuracy": 0.5
	},
	"headbutt": {
		"name": "Удар головой",
		"damage": 10,
		"stamina_cost": 20,
		"speed": 0.6,
		"accuracy": 0.6
	}
}

var weapon_moves: Dictionary = {
	"knife_stab": {
		"name": "Удар ножом",
		"damage": 25,
		"stamina_cost": 15,
		"speed": 0.8,
		"hit_type": HitType.WEAPON,
		"accuracy": 0.75
	},
	"knife_slash": {
		"name": "Рубящий удар",
		"damage": 20,
		"stamina_cost": 12,
		"speed": 1.0,
		"hit_type": HitType.SLASH,
		"accuracy": 0.85
	},
	"bat_swing": {
		"name": "Удар битой",
		"damage": 30,
		"stamina_cost": 20,
		"speed": 0.6,
		"hit_type": HitType.BLUNT,
		"accuracy": 0.7
	},
	"pipe_swing": {
		"name": "Удар трубой",
		"damage": 35,
		"stamina_cost": 25,
		"speed": 0.5,
		"hit_type": HitType.BLUNT,
		"accuracy": 0.65
	},
	"brick_throw": {
		"name": "Бросок кирпича",
		"damage": 40,
		"stamina_cost": 15,
		"speed": 0.4,
		"hit_type": HitType.BLUNT,
		"accuracy": 0.5,
		"consumable": true
	}
}

var npc_combat_styles: Dictionary = {
	"aggressive": {"attack_frequency": 0.8, "heavy_attack_chance": 0.4, "defense": 0.2},
	"defensive": {"attack_frequency": 0.4, "block_chance": 0.5, "dodge_chance": 0.4},
	"balanced": {"attack_frequency": 0.6, "block_chance": 0.3, "dodge_chance": 0.3},
	"reckless": {"attack_frequency": 0.9, "heavy_attack_chance": 0.6, "defense": 0.1},
	"cowardly": {"attack_frequency": 0.2, "flee_chance": 0.5, "dodge_chance": 0.5}
}

var environmental_weapons: Dictionary = {
	"brick": {"damage": 25, "throwable": true, "breakable": true},
	"bottle": {"damage": 15, "throwable": true, "breakable": true},
	"chair": {"damage": 20, "throwable": false, "two_handed": true},
	"table_leg": {"damage": 18, "throwable": false},
	"broken_glass": {"damage": 20, "throwable": false, "dangerous": true},
	"metal_pipe": {"damage": 30, "throwable": false, "durable": true}
}

func _ready():
	pass

func start_combat(target_npc: Dictionary) -> Dictionary:
	if player_combat_stats["stamina"] < 20:
		return {"success": false, "message": "Слишком устал для драки"}
	
	combat_state = CombatState.IN_COMBAT
	combat_target = target_npc
	combat_timer = 0.0
	combo_count = 0
	
	combat_started.emit(target_npc)
	
	return {
		"success": true,
		"message": "Началась драка!",
		"target": target_npc,
		"stamina": player_combat_stats["stamina"]
	}

func end_combat(victory: bool, loot: Array = []) -> Dictionary:
	var result = {
		"victory": victory,
		"stamina_used": 100 - player_combat_stats["stamina"],
		"rewards": {}
	}
	
	if victory:
		result["rewards"] = {
			"money": randi_range(5, 30),
			"items": loot,
			"reputation_change": randi_range(-5, 5),
			"respect": randi_range(5, 15)
		}
		
		if GameState:
			GameState.money += result["rewards"]["money"]
			GameState.money_changed.emit(GameState.money)
	else:
		result["damage_taken"] = randi_range(10, 30)
		if GameState:
			GameState.health -= result["damage_taken"]
			GameState.health_changed.emit(GameState.health)
	
	combat_state = CombatState.IDLE
	combat_target = {}
	combat_timer = 0.0
	combo_count = 0
	
	combat_ended.emit(result)
	
	return result

func perform_attack(move_id: String, use_weapon: bool = false) -> Dictionary:
	if combat_state != CombatState.IN_COMBAT:
		return {"success": false, "message": "Вы не в бою"}
	
	var current_time = Time.get_ticks_msec() / 1000.0
	if current_time - last_attack_time < 0.5:
		return {"success": false, "message": "Слишком быстро"}
	
	var moves = weapon_moves if use_weapon else combat_moves
	if not moves.has(move_id):
		return {"success": false, "message": "Неизвестный прием"}
	
	var move = moves[move_id]
	
	if player_combat_stats["stamina"] < move["stamina_cost"]:
		return {"success": false, "message": "Недостаточно выносливости"}
	
	player_combat_stats["stamina"] -= move["stamina_cost"]
	last_attack_time = current_time
	combo_count += 1
	
	var hit_roll = randf()
	var accuracy = move.get("accuracy", 0.8)
	
	if hit_roll > accuracy:
		return {
			"success": false,
			"message": "Промах!",
			"stamina_used": move["stamina_cost"],
			"hit": false
		}
	
	var damage = move["damage"]
	var is_crit = randf() < player_combat_stats["crit_chance"]
	
	if is_crit:
		damage = int(damage * 1.5)
	
	if use_weapon:
		var armor = get_npc_armor()
		damage = max(0, damage - armor)
	
	damage = int(damage * (1 + player_combat_stats["strength"] / 100.0))
	
	combo_count += 1
	if combo_count >= 3:
		damage = int(damage * 1.2)
		combo_count = 0
	
	hit_registered.emit(combat_target, damage, move["hit_type"])
	
	return {
		"success": true,
		"message": move["name"] + " на " + str(damage) + (" (КРИТ!)" if is_crit else ""),
		"damage": damage,
		"hit_type": move["hit_type"],
		"stamina_used": move["stamina_cost"],
		"hit": true,
		"critical": is_crit
	}

func perform_block() -> Dictionary:
	if player_combat_stats["stamina"] < combat_moves["block"]["stamina_cost"]:
		return {"success": false, "message": "Недостаточно выносливости"}
	
	player_combat_stats["stamina"] -= combat_moves["block"]["stamina_cost"]
	
	var block_roll = randf()
	if block_roll < player_combat_stats["block_chance"]:
		block_successfull.emit(combat_target)
		return {
			"success": true,
			"message": "Блок успешен!",
			"blocked": true,
			"damage_reduction": combat_moves["block"]["damage_reduction"]
		}
	
	return {
		"success": true,
		"message": "Блок не удался",
		"blocked": false
	}

func perform_dodge() -> Dictionary:
	if player_combat_stats["stamina"] < combat_moves["dodge"]["stamina_cost"]:
		return {"success": false, "message": "Недостаточно выносливости"}
	
	player_combat_stats["stamina"] -= combat_moves["dodge"]["stamina_cost"]
	
	var dodge_roll = randf()
	if dodge_roll < player_combat_stats["dodge_chance"]:
		dodge_successfull.emit(combat_target)
		return {
			"success": true,
			"message": "Уклонение успешно!",
			"dodged": true
		}
	
	return {
		"success": true,
		"message": "Уклонение не удалось",
		"dodged": false
	}

func attempt_flee() -> Dictionary:
	if combat_state != CombatState.IN_COMBAT:
		return {"success": false, "message": "Вы не в бою"}
	
	var flee_chance = 0.4 + (player_combat_stats["agility"] / 100.0 * 0.3)
	
	if randf() < flee_chance:
		combat_state = CombatState.FLEEING
		combat_timer = 3.0
		return {
			"success": true,
			"message": "Удалось убежать!",
			"flee_success": true
		}
	else:
		player_combat_stats["stamina"] -= 20
		return {
			"success": false,
			"message": "Не удалось убежать",
			"flee_success": false
		}

func _process(delta):
	if combat_state == CombatState.IN_COMBAT:
		combat_timer += delta
		
		if combat_timer > 120:
			attempt_flee()
		
		player_combat_stats["stamina"] = min(
			player_combat_stats["max_stamina"],
			player_combat_stats["stamina"] + player_combat_stats["stamina_regen"] * delta
		)
		
		update_npc_behavior(delta)

func get_npc_armor() -> int:
	if not combat_target.has("equipment"):
		return 0
	
	var armor = 0
	var equipment = combat_target.get("equipment", {})
	
	for slot in ["torso", "outer"]:
		if equipment.has(slot) and equipment[slot] != null:
			armor += 5
	
	return armor

func update_npc_behavior(delta: float):
	if not combat_target.has("combat_style"):
		combat_target["combat_style"] = get_random_combat_style()
	
	var style = npc_combat_styles[combat_target["combat_style"]]
	var npc_stamina = combat_target.get("stamina", 100)
	
	if npc_stamina < 30 and style["flee_chance"] > 0:
		if randf() < style["flee_chance"]:
			end_combat(false)
			return
	
	var attack_frequency = style["attack_frequency"]
	if randf() < attack_frequency * delta:
		receive_npc_attack(style)

func get_random_combat_style() -> String:
	var styles = npc_combat_styles.keys()
	return styles[randi() % styles.size()]

func receive_npc_attack(npc_style: Dictionary) -> Dictionary:
	var attack_choice = randf()
	var is_heavy = attack_choice < npc_style["heavy_attack_chance"]
	var damage = randi_range(5, 15)
	
	if is_heavy:
		damage = int(damage * 1.5)
	
	var block_result = perform_block()
	if block_result.get("blocked", false):
		damage = int(damage * block_result.get("damage_reduction", 0.5))
		return {
			"success": true,
			"message": "Блок снизил урон до " + str(damage),
			"damage_taken": damage
		}
	
	var dodge_result = perform_dodge()
	if dodge_result.get("dodged", false):
		return {
			"success": true,
			"message": "Уклонение от атаки!",
			"damage_taken": 0
		}
	
	if GameState:
		var armor = get_total_armor()
		damage = max(0, damage - armor)
		GameState.health -= damage
		GameState.health_changed.emit(GameState.health)
	
	return {
		"success": true,
		"message": "Получено " + str(damage) + " урона",
		"damage_taken": damage
	}

func search_defeated_npc() -> Dictionary:
	if combat_state != CombatState.IDLE:
		return {"success": false, "message": "Бой еще не окончен"}
	
	var loot = []
	var money_found = randi_range(5, 50)
	
	loot.append({"id": "money", "count": money_found})
	
	var possible_items = ["cigarettes", "alcohol", "small_money", "bread", "water"]
	var item_roll = randf()
	if item_roll < 0.4:
		var item_id = possible_items[randi() % possible_items.size()]
		loot.append({"id": item_id, "count": 1})
	
	return {
		"success": true,
		"message": "Обыск завершен",
		"loot": loot,
		"total_value": money_found
	}

func get_environmental_weapon() -> Dictionary:
	var weapons = environmental_weapons.keys()
	var weapon_id = weapons[randi() % weapons.size()]
	var weapon = environmental_weapons[weapon_id]
	
	return {
		"id": weapon_id,
		"damage": weapon["damage"],
		"throwable": weapon["throwable"],
		"two_handed": weapon.get("two_handed", false)
	}

func use_environmental_weapon(weapon_id: String, target_pos: Vector3 = Vector3.ZERO) -> Dictionary:
	if not environmental_weapons.has(weapon_id):
		return {"success": false, "message": "Нет такого предмета"}
	
	var weapon = environmental_weapons[weapon_id]
	var move = {
		"name": "Удар " + weapon_id,
		"damage": weapon["damage"],
		"stamina_cost": 15,
		"hit_type": HitType.BLUNT
	}
	
	if weapon["throwable"] and target_pos != Vector3.ZERO:
		return throw_weapon(weapon_id, move, target_pos)
	
	return move

func throw_weapon(weapon_id: String, move: Dictionary, target_pos: Vector3) -> Dictionary:
	var accuracy = 0.5
	var distance = 5.0
	
	var hit_chance = accuracy - (distance * 0.05)
	hit_chance = clamp(hit_chance, 0.1, 0.9)
	
	if randf() < hit_chance:
		return {
			"success": true,
			"message": "Попадание из " + weapon_id + "!",
			"damage": move["damage"],
			"consumed": weapon.get("breakable", false)
		}
	
	return {
		"success": false,
		"message": "Промах!",
		"consumed": weapon.get("breakable", false)
	}

func get_combat_state() -> String:
	match combat_state:
		CombatState.IDLE:
			return "Готовность"
		CombatState.IN_COMBAT:
			return "Бой"
		CombatState.FLEEING:
			return "Бегство"
		CombatState.KNOCKED_DOWN:
			return "Нокаут"
	return "Неизвестно"

func get_available_moves() -> Array:
	var moves = []
	for move_id in combat_moves:
		var move = combat_moves[move_id]
		if move.has("stamina_cost"):
			moves.append({
				"id": move_id,
				"name": move["name"],
				"stamina_cost": move["stamina_cost"],
				"damage": move.get("damage", 0)
			})
	return moves

func improve_combat_skill(skill_type: String, amount: int):
	if player_combat_stats.has(skill_type):
		player_combat_stats[skill_type] = min(50, player_combat_stats[skill_type] + amount)

func get_combat_stats() -> Dictionary:
	return {
		"state": get_combat_state(),
		"stamina": player_combat_stats["stamina"],
		"max_stamina": player_combat_stats["max_stamina"],
		"strength": player_combat_stats["strength"],
		"agility": player_combat_stats["agility"],
		"defense": player_combat_stats["defense"],
		"block_chance": player_combat_stats["block_chance"],
		"dodge_chance": player_combat_stats["dodge_chance"],
		"crit_chance": player_combat_stats["crit_chance"]
	}
