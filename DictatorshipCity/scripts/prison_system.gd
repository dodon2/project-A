extends Node

const Constants = preload("res://scripts/constants.gd")

signal jail_state_changed(state)
signal jail_day_passed(day_number)
signal prisoner_event(event_name, data)
signal escape_attempted(method, success)

enum JailState { PROCESSING, IN_CELL, cafeteria, WORKSHOP, LIBRARY, YARD, ISOLATION, ESCAPED, RELEASED }

var current_jail_state: JailState = JailState.PROCESSING
var jail_day: int = 1
var jail_hours_served: float = 0.0
var current_cell: String = ""
var cellmates: Array = []
var prisoner_reputation: int = 0
var prisoner_respect: int = 0
var is_in_isolation: bool = false
var isolation_time: float = 0.0

var jail_routine = {
    "wake": 6,
    "breakfast": 7,
    "work_start": 8,
    "work_end": 12,
    "lunch": 12,
    "yard_time": 14,
    "dinner": 18,
    "lockdown": 22
}

var cell_types = {
    "solitary": {"size": 1, "reputation_loss": -5, "isolation": true},
    "small": {"size": 2, "reputation_loss": -2, "isolation": false},
    "medium": {"size": 4, "reputation_loss": 0, "isolation": false},
    "large": {"size": 8, "reputation_loss": 5, "isolation": false}
}

var escape_methods = {
    "tunnel": {
        "name": "Подкоп",
        "difficulty": 80,
        "time_required": 14.0,
        "tools_needed": ["shovel", "pickaxe"],
        "risk": 0.6,
        "description": "Присоединиться к группе заключенных, которые роют туннель месяцами"
    },
    "fence_cut": {
        "name": "Перепиливание забора",
        "difficulty": 60,
        "time_required": 7.0,
        "tools_needed": ["saw", "metal_file"],
        "risk": 0.7,
        "description": "Медленно перепиливать забор в мастерской или на прогулке"
    },
    "bribe_guard": {
        "name": "Подкуп охранника",
        "difficulty": 20,
        "time_required": 1.0,
        "tools_needed": ["money"],
        "money_required": 500,
        "risk": 0.3,
        "description": "Найти охранника, которого можно купить"
    },
    "riot": {
        "name": "Бунт",
        "difficulty": 50,
        "time_required": 2.0,
        "tools_needed": [],
        "allies_required": 5,
        "risk": 0.8,
        "description": "Организовать восстание заключенных против охраны"
    },
    "fake_documents": {
        "name": "Фальшивые документы",
        "difficulty": 40,
        "time_required": 3.0,
        "tools_needed": ["forged_papers"],
        "contact_required": true,
        "risk": 0.4,
        "description": "Получить фальшивые документы через связи снаружи"
    }
}

var mafia_membership: bool = false
var mafia_respect: int = 0
var in_prison_quests: Array = []
var learned_lore: Array = []

func _ready():
    pass

func begin_arrest_sequence() -> void:
    current_jail_state = JailState.PROCESSING
    jail_state_changed.emit(current_jail_state)
    
    if GameState:
        GameState.is_in_jail = true
        GameState.wanted_level = Constants.WantedLevel.NONE

func process_arrest(crime: String, severity: int, evidence: Array) -> Dictionary:
    var processing_time = 2.0 + severity * 0.5
    var jail_time = calculate_jail_time(crime, severity)
    
    var dialogue_sequence = create_arrest_dialogue(crime, severity)
    
    return {
        "processing_time": processing_time,
        "jail_time_hours": jail_time,
        "dialogue_sequence": dialogue_sequence,
        "confiscated_items": evidence,
        "crime_description": crime,
        "severity": severity
    }

func create_arrest_dialogue(crime: String, severity: int) -> Dictionary:
    var lines = []
    var choices = []
    
    match crime:
        "theft":
            lines = [
                {"text": "Патрульный: Руки за голову! Ты пойман на краже!", "speaker": "patrol"},
                {"text": "Патрульный: Это серьезное преступление против государства!", "speaker": "patrol"}
            ]
        "assault":
            lines = [
                {"text": "Патрульный: Стой! Нападение на гражданина!", "speaker": "patrol"},
                {"text": "Патрульный: Ты представляешь угрозу для общества!", "speaker": "patrol"}
            ]
        "resistance":
            lines = [
                {"text": "Патрульный: Арестован за связь с сопротивлением!", "speaker": "patrol"},
                {"text": "Патрульный: Ты враг государства и будешь наказан!", "speaker": "patrol"}
            ]
        "curfew":
            lines = [
                {"text": "Патрульный: Нарушение комендантского часа!", "speaker": "patrol"},
                {"text": "Патрульный: Это серьезный проступок...", "speaker": "patrol"}
            ]
        _:
            lines = [
                {"text": "Патрульный: Ты арестован. Следуй за нами молча.", "speaker": "patrol"}
            ]
    
    if severity >= 3:
        lines.append({"text": "Патрульный: Судя по тяжести преступления, тебя ждет длительный срок.", "speaker": "patrol"})
    
    choices = [
        {"text": "Я не виновен!", "id": "protest"},
        {"text": "Можно договориться?", "id": "bribe_arrest"},
        {"text": "Молча следовать", "id": "comply"}
    ]
    
    return {
        "lines": lines,
        "choices": choices,
        "crime": crime,
        "severity": severity
    }

func calculate_jail_time(crime: String, severity: int) -> float:
    var base_time = 24.0
    
    match crime:
        "theft":
            base_time = 48.0 * severity
        "assault":
            base_time = 72.0 * severity
        "murder":
            base_time = 720.0
        "resistance":
            base_time = 168.0 * severity
        "curfew":
            base_time = 12.0 * severity
        "sabotage":
            base_time = 336.0 * severity
        _:
            base_time = 24.0 * severity
    
    if GameState and GameState.chosen_path == Constants.Path.PATROL:
        base_time *= 0.5
    elif GameState and GameState.chosen_path == Constants.Path.RESISTANCE:
        base_time *= 2.0
    
    var reputation_penalty = 0
    if GameState:
        reputation_penalty = max(0, -GameState.reputation_regime / 10)
    
    return base_time + reputation_penalty

func transfer_to_prison(jail_time_hours: float) -> void:
    if GameState:
        GameState.jail_time_remaining = jail_time_hours * 3600 / Constants.GAME_TIME_MULTIPLIER
    
    assign_cell()
    current_jail_state = JailState.IN_CELL
    jail_state_changed.emit(current_jail_state)
    
    jail_day = 1
    jail_hours_served = 0.0
    prisoner_reputation = 0
    prisoner_respect = 0
    mafia_membership = false
    mafia_respect = 0

func assign_cell() -> void:
    var cell_types_keys = cell_types.keys()
    var weights = []
    
    if GameState:
        if GameState.wanted_level == Constants.WantedLevel.DANGEROUS:
            weights = [0.7, 0.2, 0.1, 0.0]
        elif GameState.reputation_regime > 50:
            weights = [0.1, 0.3, 0.4, 0.2]
        else:
            weights = [0.2, 0.3, 0.3, 0.2]
    
    var cumulative = 0.0
    var rand = randf()
    var selected_type = "medium"
    var current_sum = 0.0
    
    for i in range(cell_types_keys.size()):
        current_sum += weights[i] if i < weights.size() else 0.25
        if rand <= current_sum:
            selected_type = cell_types_keys[i]
            break
    
    var cell_info = cell_types[selected_type]
    current_cell = selected_type
    
    generate_cellmates(cell_info["size"])
    
    prisoner_reputation += cell_info["reputation_loss"]

func generate_cellmates(count: int) -> void:
    cellmates.clear()
    
    for i in range(count - 1):
        var cellmate = {
            "id": "cellmate_" + str(i),
            "type": get_random_cellmate_type(),
            "reputation": randi_range(-50, 50),
            "mood": randi_range(0, 100),
            "has_item": randf() < 0.3,
            "lore_to_share": randf() < 0.5
        }
        cellmates.append(cellmate)

func get_random_cellmate_type() -> String:
    var types = [
        "political_prisoner",
        "common_criminal",
        "repeat_offender",
        "first_time",
        "elderly_prisoner",
        "former_official"
    ]
    return types[randi() % types.size()]

func _process(delta):
    if not GameState or not GameState.is_in_jail:
        return
    
    jail_hours_served += delta * Constants.GAME_TIME_MULTIPLIER / 3600.0
    
    var current_hour = GameState.current_hour
    
    if int(jail_hours_served) > jail_day * 24:
        jail_day += 1
        jail_day_passed.emit(jail_day)
        process_daily_events()
    
    update_jail_state(current_hour, delta)

func update_jail_state(hour: int, delta: float):
    if is_in_isolation:
        isolation_time -= delta
        if isolation_time <= 0:
            is_in_isolation = false
            current_jail_state = JailState.IN_CELL
            jail_state_changed.emit(current_jail_state)
        return
    
    match hour:
        _ when hour < jail_routine["wake"]:
            if current_jail_state != JailState.IN_CELL:
                current_jail_state = JailState.IN_CELL
                jail_state_changed.emit(current_jail_state)
        jail_routine["wake"] to jail_routine["breakfast"] - 1:
            if current_jail_state != JailState.IN_CELL:
                current_jail_state = JailState.IN_CELL
                jail_state_changed.emit(current_jail_state)
        jail_routine["breakfast"]:
            if current_jail_state != JailState.cafeteria:
                current_jail_state = JailState.cafeteria
                jail_state_changed.emit(current_jail_state)
        jail_routine["work_start"] to jail_routine["work_end"] - 1:
            if current_jail_state != JailState.WORKSHOP:
                current_jail_state = JailState.WORKSHOP
                jail_state_changed.emit(current_jail_state)
        jail_routine["work_end"] to jail_routine["lunch"] - 1:
            if current_jail_state != JailState.WORKSHOP:
                current_jail_state = JailState.WORKSHOP
                jail_state_changed.emit(current_jail_state)
        jail_routine["lunch"]:
            if current_jail_state != JailState.cafeteria:
                current_jail_state = JailState.cafeteria
                jail_state_changed.emit(current_jail_state)
        jail_routine["yard_time"]:
            if current_jail_state != JailState.YARD:
                current_jail_state = JailState.YARD
                jail_state_changed.emit(current_jail_state)
        jail_routine["dinner"]:
            if current_jail_state != JailState.cafeteria:
                current_jail_state = JailState.cafeteria
                jail_state_changed.emit(current_jail_state)
        _:
            if current_jail_state != JailState.IN_CELL:
                current_jail_state = JailState.IN_CELL
                jail_state_changed.emit(current_jail_state)

func process_daily_events():
    var event_roll = randf()
    
    if event_roll < 0.15:
        trigger_prison_event("fight")
    elif event_roll < 0.25:
        trigger_prison_event("guard_raid")
    elif event_roll < 0.35:
        trigger_prison_event("new_cellmate")
    elif event_roll < 0.45:
        trigger_prison_event("mafia_offer")
    elif event_roll < 0.55:
        trigger_prison_event("lore_sharing")
    elif event_roll < 0.65:
        trigger_prison_event("work_accident")
    elif event_roll < 0.75:
        trigger_prison_event("food_poisoning")
    elif event_roll < 0.85:
        trigger_prison_event("escape_discussion")

func trigger_prison_event(event_name: String, data: Dictionary = {}) -> void:
    match event_name:
        "fight":
            var fight_outcome = resolve_fight()
            prisoner_event.emit("fight", fight_outcome)
        "guard_raid":
            prisoner_event.emit("guard_raid", {"search": true, "found_contraband": randf() < 0.3})
        "new_cellmate":
            var new_cellmate = {
                "id": "cellmate_new",
                "type": get_random_cellmate_type(),
                "reputation": randi_range(-30, 30),
                "has_lore": true
            }
            cellmates.append(new_cellmate)
            prisoner_event.emit("new_cellmate", new_cellmate)
        "mafia_offer":
            if not mafia_membership:
                mafia_membership = true
                mafia_respect = 10
                prisoner_event.emit("mafia_offer", {"joined": true})
        "lore_sharing":
            var lore = learn_prison_lore()
            prisoner_event.emit("lore_sharing", {"lore": lore})
        "work_accident":
            if GameState:
                GameState.health -= randf_range(5, 15)
                GameState.health_changed.emit(GameState.health)
                prisoner_event.emit("work_accident", {"injury": true, "damage": 10})
        "food_poisoning":
            if GameState:
                GameState.hunger += randf_range(10, 20)
                GameState.hunger_changed.emit(GameState.hunger)
            prisoner_event.emit("food_poisoning", {"sick": true})
        "escape_discussion":
            prisoner_event.emit("escape_discussion", {"methods_available": 3})

func resolve_fight() -> Dictionary:
    var player_wins = randf() < 0.5
    
    if player_wins:
        var respect_gain = randi_range(5, 15)
        prisoner_respect += respect_gain
        var item_found = randf() < 0.3
        return {
            "won": true,
            "respect_gain": respect_gain,
            "item_found": item_found,
            "enemy_learned": randf() < 0.5
        }
    else:
        var health_loss = randf_range(10, 20)
        if GameState:
            GameState.health -= health_loss
            GameState.health_changed.emit(GameState.health)
        return {
            "won": false,
            "health_loss": health_loss,
            "respect_loss": randi_range(5, 10)
        }

func learn_prison_lore() -> String:
    var lores = [
        "Говорят, тюрьма построена на месте старой деревни. Жителей просто переселили... или хуже",
        "Охранники знают о туннеле, но закрывают глаза. Говорят, им за это платят",
        "В изоляторе был один человек, который провел там 10 лет. Он разговаривал сам с собой о проекте",
        "Библиотекарь - бывший ученый. Он знает больше, чем говорит",
        "Комендант тюрьмы получает взятки от мафии. Это давно не секрет",
        "Несколько заключенных видели документы о людях, которые были здесь, но не числятся",
        "Под мастерской есть подвал. Туда никого не пускают",
        "Говорят, был побег через шахту. Человек вернулся через год и рассказал, что там",
        "Один охранник признался, что слышит крики из подвала ночью",
        "Режим использует тюрьму для экспериментов. Не все выходят живыми"
    ]
    var new_lore = lores[randi() % lores.size()]
    if not learned_lore.has(new_lore):
        learned_lore.append(new_lore)
    return new_lore

func attempt_escape(method: String) -> Dictionary:
    if not escape_methods.has(method):
        return {"success": false, "message": "Неизвестный метод побега"}
    
    var escape_data = escape_methods[method]
    var difficulty = escape_data["difficulty"]
    var success_chance = (100 - difficulty) / 100.0
    
    var success = randf() < success_chance
    
    escape_attempted.emit(method, success)
    
    if success:
        current_jail_state = JailState.ESCAPED
        jail_state_changed.emit(current_jail_state)
        if GameState:
            GameState.is_in_jail = false
        return {
            "success": true,
            "message": "Побег удался! Ты на свободе... пока",
            "new_wanted_level": Constants.WantedLevel.DANGEROUS
    }
    else:
        var penalty_hours = 168.0
        if GameState:
            GameState.jail_time_remaining += penalty_hours * 3600 / Constants.GAME_TIME_MULTIPLIER
            GameState.set_wanted_level(Constants.WantedLevel.DANGEROUS)
        
        if randf() < 0.5:
            is_in_isolation = true
            isolation_time = 72.0 * 3600 / Constants.GAME_TIME_MULTIPLIER
            current_jail_state = JailState.ISOLATION
            jail_state_changed.emit(current_jail_state)
        
        return {
            "success": false,
            "message": "Попытка провалилась! Теперь срок увеличен",
            "penalty_hours": penalty_hours,
            "sent_to_isolation": is_in_isolation
        }

func get_escape_methods_available() -> Array:
    var available = []
    for method in escape_methods:
        var data = escape_methods[method]
        
        if data.has("money_required"):
            if GameState and GameState.money < data["money_required"]:
                continue
        
        if data.has("tools_needed"):
            var has_all = true
            if GameState:
                for tool in data["tools_needed"]:
                    if not has_item_in_inventory(tool):
                        has_all = false
                        break
            if not has_all:
                continue
        
        if data.has("allies_required"):
            if prisoner_respect < 30:
                continue
        
        available.append({
            "method": method,
            "name": data["name"],
            "difficulty": data["difficulty"],
            "time_required": data["time_required"],
            "risk": data["risk"],
            "description": data["description"]
        })
    
    return available

func has_item_in_inventory(item_id: String) -> bool:
    if not GameState:
        return false
    
    for item in GameState.inventory:
        if item == item_id or (typeof(item) == TYPE_DICTIONARY and item.get("id", "") == item_id):
            return true
    
    return false

func join_prison_mafia() -> Dictionary:
    if mafia_membership:
        return {"success": false, "message": "Ты уже в мафии"}
    
    if prisoner_respect < 20:
        return {"success": false, "message": "Недостаточно уважения в тюрьме"}
    
    mafia_membership = true
    mafia_respect = 25
    
    return {
        "success": true,
        "message": "Теперь ты часть тюремной мафии",
        "benefits": ["защита", "контрабанда", "информация", "помощь в побеге"]
    }

func complete_mafia_task(task_type: String) -> Dictionary:
    if not mafia_membership:
        return {"success": false, "message": "Ты не в мафии"}
    
    var tasks = {
        "collect_debt": {"respect": 15, "reward": 50, "danger": 0.4},
        "intimidate_rival": {"respect": 20, "reward": 30, "danger": 0.5},
        "smuggle_item": {"respect": 10, "reward": 100, "danger": 0.6},
        "beat_up_informant": {"respect": 25, "reward": 40, "danger": 0.5}
    }
    
    if not tasks.has(task_type):
        return {"success": false, "message": "Неизвестное задание"}
    
    var task = tasks[task_type]
    var success = randf() > task["danger"]
    
    if success:
        mafia_respect += task["respect"]
        if GameState:
            GameState.money += task["reward"]
            GameState.money_changed.emit(GameState.money)
        return {
            "success": true,
            "message": "Задание выполнено",
            "respect_gained": task["respect"],
            "money_gained": task["reward"]
        }
    else:
        return {
            "success": false,
            "message": "Задание провалено",
            "respect_lost": 10,
            "penalty": "Избит за неудачу"
        }

func get_jail_status() -> Dictionary:
    return {
        "state": current_jail_state,
        "cell": current_cell,
        "day": jail_day,
        "hours_served": jail_hours_served,
        "reputation": prisoner_reputation,
        "respect": prisoner_respect,
        "in_isolation": is_in_isolation,
        "mafia_member": mafia_membership,
        "cellmates_count": cellmates.size(),
        "lore_learned": learned_lore.size()
    }

func work_in_prison(hours: float) -> Dictionary:
    if GameState:
        GameState.fatigue = min(Constants.MAX_FATIGUE, GameState.fatigue + hours * 30)
        GameState.fatigue_changed.emit(GameState.fatigue)
    
    var payment = int(hours * 5)
    
    if mafia_membership:
        payment = int(payment * 1.5)
        mafia_respect += int(hours)
    
    if GameState:
        GameState.money += payment
        GameState.money_changed.emit(GameState.money)
    
    prisoner_respect += int(hours / 2)
    
    return {
        "hours_worked": hours,
        "money_earned": payment,
        "fatigue_gained": hours * 30,
        "respect_gained": int(hours / 2)
    }

func read_in_library() -> String:
    var book_lores = [
        {"title": "История проекта Утопия", "content": "Проект начался 50 лет назад. Цель была создать идеальное общество..."},
        {"title": "Хроники сопротивления", "content": "Сопротивление существует с первых дней режима..."},
        {"title": "Тайны стен", "content": "Стены вокруг города не только для защиты. Они скрывают кое-что..."},
        {"title": "Запрещенные записи", "content": "Правительство уничтожило все записи о времени ДО проекта..."}
    ]
    var book = book_lores[randi() % book_lores.size()]
    
    if not learned_lore.has(book["content"]):
        learned_lore.append(book["content"])
    
    return book["title"] + ": " + book["content"]

func interact_with_cellmate(index: int) -> Dictionary:
    if index >= cellmates.size():
        return {"success": false, "message": "Заключенный не найден"}
    
    var cellmate = cellmates[index]
    var disposition = cellmate["reputation"]
    
    var actions = []
    
    if disposition > 0:
        actions = [
            {"text": "Поговорить", "id": "talk", "trust_cost": 0},
            {"text": "Попросить еду", "id": "ask_food", "trust_cost": 10},
            {"text": "Узнать историю", "id": "ask_lore", "trust_cost": 15}
        ]
    else:
        actions = [
            {"text": "Поговорить", "id": "talk", "trust_cost": 0},
            {"text": "Пригрозить", "id": "threaten", "trust_cost": -10},
            {"text": "Избегать", "id": "avoid", "trust_cost": 0}
        ]
    
    return {
        "success": true,
        "cellmate": cellmate,
        "available_actions": actions
    }
