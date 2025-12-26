extends Node

const Constants = preload("res://scripts/constants.gd")

signal random_event_triggered(event_data)
signal event_started(event_name)
signal event_ended(event_name)

var active_events: Dictionary = {}
var event_timers: Dictionary = {}
var event_cooldowns: Dictionary = {}

enum RandomEventType {
    NONE,
    EPIDEMIC,
    RIOT,
    REGIME_RAID,
    SHORTAGE,
    ACCIDENT,
    PUBLIC_EXECUTION,
    DISAPPEARANCES,
    WEATHER_EXTREME,
    PATROL_INCREASED,
    BLACKOUT
}

var event_definitions: Dictionary = {
    RandomEventType.EPIDEMIC: {
        "name": "Эпидемия",
        "duration": 72.0,
        "chance": 0.08,
        "cooldown": 168.0,
        "severity": 2,
        "effects": {
            "curfew_strict": true,
            "patrol_density": 2.0,
            "shop_closure": 0.5,
            "infection_chance": 0.02
        }
    },
    RandomEventType.RIOT: {
        "name": "Бунт",
        "duration": 48.0,
        "chance": 0.05,
        "cooldown": 336.0,
        "severity": 4,
        "effects": {
            "street_danger": true,
            "patrol_vs_resistance": true,
            "shop_closure": 0.8,
            "barricades": true
        }
    },
    RandomEventType.REGIME_RAID: {
        "name": "Рейд режима",
        "duration": 12.0,
        "chance": 0.1,
        "cooldown": 120.0,
        "severity": 3,
        "effects": {
            "house_searches": true,
            "curfew_strict": true,
            "arrest_chance": 0.3
        }
    },
    RandomEventType.SHORTAGE: {
        "name": "Нехватка ресурсов",
        "duration": 96.0,
        "chance": 0.12,
        "cooldown": 240.0,
        "severity": 2,
        "effects": {
            "food_prices": 2.0,
            "shop_stock": 0.5,
            "black_market_activity": 2.0
        }
    },
    RandomEventType.ACCIDENT: {
        "name": "Несчастный случай",
        "duration": 6.0,
        "chance": 0.08,
        "cooldown": 72.0,
        "severity": 2,
        "effects": {
            "area_blocked": true,
            "casualties": true,
            "rumors_spread": true
        }
    },
    RandomEventType.PUBLIC_EXECUTION: {
        "name": "Публичная казнь",
        "duration": 4.0,
        "chance": 0.04,
        "cooldown": 168.0,
        "severity": 3,
        "effects": {
            "crowd_mandatory": true,
            "mood_sombre": true,
            "repression_increase": true
        }
    },
    RandomEventType.DISAPPEARANCES: {
        "name": "Исчезновения",
        "duration": 48.0,
        "chance": 0.1,
        "cooldown": 144.0,
        "severity": 3,
        "effects": {
            "npc_fear": true,
            "npc_avoidance": true,
            "reputation_loss": -10
        }
    },
    RandomEventType.WEATHER_EXTREME: {
        "name": "Суровая погода",
        "duration": 24.0,
        "chance": 0.1,
        "cooldown": 120.0,
        "severity": 1,
        "effects": {
            "temperature_extreme": true,
            "outdoor_activity": 0.3
        }
    },
    RandomEventType.PATROL_INCREASED: {
        "name": "Усиление патрулей",
        "duration": 36.0,
        "chance": 0.15,
        "cooldown": 96.0,
        "severity": 2,
        "effects": {
            "patrol_density": 1.5,
            "document_check_frequency": 2.0,
            "suspicion_increase": true
        }
    },
    RandomEventType.BLACKOUT: {
        "name": "Отключение света",
        "duration": 8.0,
        "chance": 0.06,
        "cooldown": 168.0,
        "severity": 2,
        "effects": {
            "no_lighting": true,
            "crime_chance": 1.5,
            "exploration_bonus": true
        }
    }
}

var event_messages: Dictionary = {
    RandomEventType.EPIDEMIC: [
        "Эпидемия охватила город! Патруль закрывает сектора.",
        "Бол spread по улицам. Люди прячутся по домам.",
        "Режим объявил карантин. Нарушителей арестуют."
    ],
    RandomEventType.RIOT: [
        "На улицах начался бунт! Слышны выстрелы!",
        "Повстанцы вышли на улицы. Патруль подавляет восстание.",
        "Баррикады на центральных улицах. Граждане прячутся."
    ],
    RandomEventType.REGIME_RAID: [
        "Патруль проводит облаву! Прячься или покажи документы!",
        "Обыски домов в вашем секторе. Найдены нарушители.",
        "Режим ищет 'врагов государства'. Будь осторожен."
    ],
    RandomEventType.SHORTAGE: [
        "В магазинах нет еды! Цены взлетели!",
        "Конфискация продуктов. Люди в отчаянии.",
        "Черный рынок - единственный выход, но там дорого."
    ],
    RandomEventType.ACCIDENT: [
        "На заводе произошел взрыв! Много пострадавших!",
        "Обрушение здания. Патруль оцепил район.",
        "Авария на шахте. Рабочих ищут под завалами."
    ],
    RandomEventType.PUBLIC_EXECUTION: [
        "На площади казнь. Режим заставляет смотреть.",
        "Публичная казнь повстанца. Народ в шоке.",
        "Страх - оружие режима. Казнь на центральной площади."
    ],
    RandomEventType.DISAPPEARANCES: [
        "Люди исчезают. Тайная полиция работает.",
        "Вашего соседа забрали ночью. Никто не знает куда.",
        "Страх охватывает город. Никому не доверяй."
    ],
    RandomEventType.WEATHER_EXTREME: [
        "Ураганный ветер! На улице опасно!",
        "Снежная буря замела улицы. Никуда не выйти.",
        "Жара невыносимая. Режим не включает кондиционеры."
    ],
    RandomEventType.PATROL_INCREASED: [
        "Патрули удвоили состав. Проверяют всех подряд.",
        "Усиление режима. На улицах напряженно.",
        "Офицеры нервничают. Больше проверок документов."
    ],
    RandomEventType.BLACKOUT: [
        "Свет погас! Город погрузился во тьму!",
        "Отключение электричества. Самое время для... дел.",
        "Во тьме легко потеряться или найти что-то."
    ]
}

func _ready():
    pass

func _process(delta):
    check_event_timers(delta)
    try_trigger_random_event()

func check_event_timers(delta):
    for event_type in event_timers.keys():
        event_timers[event_type] -= delta
        
        if event_timers[event_type] <= 0:
            end_event(event_type)

func try_trigger_random_event():
    if not GameState:
        return
    
    var current_hour = GameState.current_hour
    if current_hour >= 6 and current_hour < 8:
        return
    
    for event_type in event_definitions.keys():
        if active_events.has(event_type):
            continue
        
        if event_cooldowns.has(event_type) and event_cooldowns[event_type] > 0:
            continue
        
        var definition = event_definitions[event_type]
        var chance = definition["chance"]
        
        if GameState.current_day % 7 == 0:
            chance *= 1.5
        
        if GameState.wanted_level != Constants.WantedLevel.NONE:
            chance *= 1.3
        
        if randf() < chance / 1000.0:
            start_event(event_type)
            return

func start_event(event_type: RandomEventType):
    if not event_definitions.has(event_type):
        return
    
    var definition = event_definitions[event_type]
    
    active_events[event_type] = {
        "start_time": Time.get_ticks_msec() / 1000.0,
        "duration": definition["duration"],
        "definition": definition
    }
    
    event_timers[event_type] = definition["duration"]
    event_cooldowns[event_type] = definition["cooldown"]
    
    apply_event_effects(event_type, true)
    
    var message = event_messages[event_type][randi() % event_messages[event_type].size()]
    
    var event_data = {
        "type": event_type,
        "name": definition["name"],
        "duration": definition["duration"],
        "message": message,
        "severity": definition["severity"],
        "effects": definition["effects"]
    }
    
    random_event_triggered.emit(event_data)
    event_started.emit(definition["name"])
    
    print("Началось событие: " + definition["name"])

func end_event(event_type: RandomEventType):
    if not active_events.has(event_type):
        return
    
    var event = active_events[event_type]
    apply_event_effects(event_type, false)
    
    active_events.erase(event_type)
    event_timers.erase(event_type)
    
    var definition = event_definitions[event_type]
    event_ended.emit(definition["name"])
    
    print("Закончилось событие: " + definition["name"])

func apply_event_effects(event_type: RandomEventType, active: bool):
    var event = event_definitions[event_type]
    var effects = event["effects"]
    
    match event_type:
        RandomEventType.EPIDEMIC:
            if active:
                if GameState:
                    GameState.hunger += 5
            else:
                pass
        
        RandomEventType.RIOT:
            pass
        
        RandomEventType.REGIME_RAID:
            pass
        
        RandomEventType.SHORTAGE:
            if active:
                if Economy:
                    Economy.shop_inventory["bread"]["cost"] *= 2
                    Economy.shop_inventory["soup"]["cost"] *= 2
            else:
                if Economy:
                    Economy.shop_inventory["bread"]["cost"] /= 2
                    Economy.shop_inventory["soup"]["cost"] /= 2
        
        RandomEventType.PATROL_INCREASED:
            if NPCManager:
                if active:
                    NPCManager.patrol_multiplier = 1.5
                else:
                    NPCManager.patrol_multiplier = 1.0

func is_event_active(event_type: RandomEventType) -> bool:
    return active_events.has(event_type)

func get_active_events() -> Array:
    var result = []
    for event_type in active_events:
        var event = active_events[event_type]
        result.append({
            "type": event_type,
            "name": event["definition"]["name"],
            "time_remaining": event_timers.get(event_type, 0)
        })
    return result

func get_event_modifier(modifier_type: String) -> float:
    var total_modifier = 1.0
    
    for event_type in active_events:
        var event = event_definitions[event_type]
        if event.has("effects") and event["effects"].has(modifier_type):
            var effect = event["effects"][modifier_type]
            if typeof(effect) == TYPE_FLOAT:
                total_modifier *= effect
    
    return total_modifier

func get_event_message() -> String:
    if active_events.size() == 0:
        return ""
    
    var event_types = active_events.keys()
    var event_type = event_types[randi() % event_types.size()]
    var messages = event_messages.get(event_type, [])
    
    return messages[randi() % messages.size()]

func survive_event(event_type: RandomEventType) -> Dictionary:
    var event = event_definitions[event_type]
    var severity = event["severity"]
    
    var survival_chance = 0.8
    if GameState:
        if GameState.health < 50:
            survival_chance -= 0.2
        if GameState.hunger > 70:
            survival_chance -= 0.1
        if get_event_modifier("patrol_density") > 1.0:
            survival_chance -= 0.1
    
    var success = randf() < survival_chance
    
    if success:
        var reward = severity * 10
        if GameState:
            GameState.reputation_resistance += int(reward / 2)
            GameState.change_reputation("resistance", int(reward / 2))
        
        return {
            "success": true,
            "message": "Вы пережили событие!",
            "reputation_gained": reward
        }
    else:
        var damage = severity * 15
        if GameState:
            GameState.health -= damage
            GameState.health_changed.emit(GameState.health)
        
        return {
            "success": false,
            "message": "Событие нанесло вам урон",
            "damage_taken": damage
        }

func get_cooldown_remaining(event_type: RandomEventType) -> float:
    return event_cooldowns.get(event_type, 0.0)

func force_event(event_type: RandomEventType) -> void:
    start_event(event_type)

func cancel_all_events():
    for event_type in active_events.keys():
        apply_event_effects(event_type, false)
    
    active_events.clear()
    event_timers.clear()
    
    print("Все события отменены")

func get_severity_level() -> int:
    var total_severity = 0
    
    for event_type in active_events:
        var event = event_definitions[event_type]
        total_severity += event.get("severity", 1)
    
    return total_severity
