# 🛠️ Руководство по разработке Dictatorship City

## Архитектура проекта

### Autoload (Глобальные синглтоны)
Проект использует три автозагружаемых скрипта:

1. **GameState** (`scripts/game_state.gd`)
   - Управляет всем состоянием игры
   - Хранит параметры игрока (здоровье, голод, деньги и т.д.)
   - Управляет игровым временем
   - Система сохранения/загрузки
   - События и сигналы состояния

2. **QuestSystem** (`scripts/quest_system.gd`)
   - Управление квестами
   - Система наград
   - Триггеры событий

3. **DialogueSystem** (`scripts/dialogue_system.gd`)
   - Управление диалогами
   - Система выборов
   - Интеграция с квестами

### Основные компоненты

#### WorldGenerator (`scripts/world_generator.gd`)
Отвечает за процедурную генерацию мира:
- Генерация земли
- Размещение зданий
- Создание стен города
- Уличное освещение
- Использует seed для повторяемости

```gdscript
# Генерация нового мира
world_generator.generate_world(seed)

# Получение ближайшего здания
var building = world_generator.get_nearest_building(player_position)

# Получение зданий по типу
var factories = world_generator.get_buildings_by_type(Constants.BuildingType.FACTORY)
```

#### NPCManager (`scripts/npc_manager.gd`)
Управление всеми NPC в игре:
- Создание и размещение NPC
- AI и поведение
- Патрулирование
- Обнаружение игрока

```gdscript
# Создание всех NPC
npc_manager.spawn_npcs(world_generator)

# Получение NPC поблизости
var nearby_npcs = npc_manager.get_npcs_in_radius(position, 50.0)

# Получение ближайшего патруля
var patrol = npc_manager.get_nearest_npc(position, Constants.NPCType.PATROL)
```

#### DayNightCycle (`scripts/day_night_cycle.gd`)
Управление циклом дня/ночи и погодой:
- Динамическое освещение
- Смена погоды
- Эффекты (дождь, туман)
- Настройка окружения

#### Player (`scripts/player.gd`)
Управление игроком:
- Движение и физика
- Камера от первого лица
- Система взаимодействия
- Инпут

#### UIManager (`scripts/ui_manager.gd`)
Управление всем пользовательским интерфейсом:
- HUD (здоровье, голод, деньги)
- Диалоги
- Меню паузы
- Экран game over

## Система констант

Все константы игры хранятся в `scripts/constants.gd`:

```gdscript
# Размеры мира
const WORLD_SIZE = 60
const BLOCK_SIZE = 16

# Параметры игрока
const MAX_HEALTH = 100
const MAX_HUNGER = 100

# Цены
const FOOD_BREAD_COST = 10
const FOOD_SOUP_COST = 20

# Enum'ы
enum BuildingType { RESIDENTIAL, FACTORY, SHOP, ... }
enum NPCType { CITIZEN, PATROL, TRADER, ... }
```

## Система событий и сигналов

### GameState сигналы:
```gdscript
signal health_changed(new_value)
signal hunger_changed(new_value)
signal money_changed(new_value)
signal time_changed(hour, minute)
signal wanted_level_changed(new_level)
signal game_over()
```

### QuestSystem сигналы:
```gdscript
signal quest_added(quest)
signal quest_completed(quest)
signal event_triggered(event_name)
```

### DialogueSystem сигналы:
```gdscript
signal dialogue_started(npc_name, dialogue_data)
signal dialogue_ended()
signal choice_made(choice_id)
```

## Добавление нового контента

### Добавить новый квест

1. Откройте `scripts/quest_system.gd`
2. Добавьте квест в функцию `initialize_quests()`:

```gdscript
quests["my_new_quest"] = {
    "id": "my_new_quest",
    "title": "Название квеста",
    "description": "Описание квеста",
    "objectives": ["Цель 1", "Цель 2"],
    "rewards": {"money": 100, "reputation_regime": 10},
    "completed": false,
    "path": Constants.Path.PATROL
}
```

3. Добавьте триггер в `trigger_event()`:

```gdscript
match event_name:
    "my_trigger":
        add_quest("my_new_quest")
```

### Добавить новый диалог

1. Откройте `scripts/dialogue_system.gd`
2. Добавьте диалог в `initialize_dialogues()`:

```gdscript
dialogues["my_dialogue"] = {
    "npc": "Имя NPC",
    "lines": [
        {"text": "Текст диалога", "speaker": "npc"}
    ],
    "choices": [
        {"text": "Вариант 1", "id": "choice_1"},
        {"text": "Вариант 2", "id": "choice_2"}
    ]
}
```

3. Добавьте обработку выбора в `make_choice()`:

```gdscript
match choice_id:
    "choice_1":
        # Действие
        end_dialogue()
```

### Добавить новый тип здания

1. Откройте `scripts/constants.gd`
2. Добавьте тип в enum:

```gdscript
enum BuildingType {
    RESIDENTIAL,
    FACTORY,
    # ...
    NEW_BUILDING_TYPE
}
```

3. Добавьте вероятность:

```gdscript
const BUILDING_PROBABILITIES = {
    # ...
    BuildingType.NEW_BUILDING_TYPE: 0.10
}
```

4. Добавьте цвет в `world_generator.gd`:

```gdscript
match building_type:
    # ...
    Constants.BuildingType.NEW_BUILDING_TYPE:
        material.albedo_color = Color(1, 0, 0)
```

## Система сохранения

Игра автоматически сохраняет:
- Все параметры игрока
- Позицию игрока
- Seed мира (для восстановления)
- Прогресс квестов
- Инвентарь

Файл сохранения: `user://savegame.save`

### Добавить новый параметр для сохранения:

1. В `GameState.save_game()` добавьте параметр:
```gdscript
var save_data = {
    # ...
    "my_new_parameter": my_new_parameter
}
```

2. В `GameState.load_game()` загрузите параметр:
```gdscript
my_new_parameter = save_data.get("my_new_parameter", default_value)
```

## Производительность

### Оптимизация NPC
- NPC используют простые капсулы вместо сложных мешей
- AI обновляется каждый кадр, но можно оптимизировать:

```gdscript
var update_timer = 0.0
func _process(delta):
    update_timer += delta
    if update_timer >= 0.1:  # Обновление каждые 100мс
        update_npcs(update_timer)
        update_timer = 0.0
```

### Оптимизация генерации мира
- Мир генерируется один раз при старте
- Здания создаются с простой геометрией
- Collision shapes оптимизированы

## Расширение игры

### Добавить новую механику выживания

1. Добавьте параметр в `GameState`:
```gdscript
var thirst: float = 50.0
signal thirst_changed(new_value)
```

2. Добавьте обновление в `_process()`:
```gdscript
func update_thirst(delta):
    thirst += THIRST_DECAY_RATE * delta
    thirst_changed.emit(thirst)
```

3. Добавьте UI в `UIManager`

### Добавить новую погоду

1. Добавьте тип в `constants.gd`:
```gdscript
enum Weather {
    SUNNY, CLOUDY, RAIN, FOG,
    SNOW  # новая погода
}
```

2. Реализуйте эффект в `day_night_cycle.gd`:
```gdscript
Constants.Weather.SNOW:
    # Создайте снежные частицы
    snow_particles.emitting = true
```

## Отладка

### Консольные команды (добавьте в player.gd)

```gdscript
func _input(event):
    if event is InputEventKey and event.pressed:
        if event.keycode == KEY_F1:
            GameState.money += 1000
            print("Чит: +1000 денег")
        if event.keycode == KEY_F2:
            GameState.health = 100
            print("Чит: полное здоровье")
```

### Визуализация отладки

```gdscript
func _draw():
    # Показать позицию NPC
    for npc_data in npcs:
        draw_circle(npc_data["position"], 5, Color.RED)
```

## Экспорт проекта

### Windows:
1. Project → Export
2. Add → Windows Desktop
3. Export Project

### Web:
1. Project → Export
2. Add → Web
3. Export Project

### Важно:
- Проверьте все ресурсы перед экспортом
- Протестируйте на целевой платформе
- Оптимизируйте размер (сжатие текстур)

## Работа с Git

```bash
# Клонирование
git clone https://github.com/dodon2/project-A.git

# Создание ветки
git checkout -b feature/new-feature

# Коммит
git add .
git commit -m "Добавлена новая механика"

# Пуш
git push origin feature/new-feature
```

## Известные ограничения

- NPC AI упрощенный (базовый pathfinding)
- Здания процедурные (нет уникальных интерьеров)
- Диалоги статичные (без ветвления)
- Нет системы анимации персонажей

## Будущие улучшения

1. **Навигация**: Интегрировать NavigationMesh для NPC
2. **Анимация**: Добавить AnimationTree для игрока и NPC
3. **Звук**: AudioStreamPlayer для музыки и эффектов
4. **Частицы**: Больше визуальных эффектов
5. **Интерьеры**: Внутренние помещения зданий
6. **Инвентарь**: Расширенная система предметов

## Полезные ресурсы

- [Godot Documentation](https://docs.godotengine.org/)
- [GDScript Style Guide](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html)
- [Godot Q&A](https://godotengine.org/qa/)

## Поддержка

Если возникли вопросы или проблемы:
1. Проверьте консоль Godot на ошибки
2. Убедитесь, что все autoload скрипты загружены
3. Проверьте структуру сцен

---
**Удачной разработки! 🎮**
