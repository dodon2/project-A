# 🏙️ Project-A: Dictatorship City

[![Godot Engine](https://img.shields.io/badge/Godot-4.3-blue.svg)](https://godotengine.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Status](https://img.shields.io/badge/Status-Prototype-green.svg)]()

**Антиутопический симулятор выживания с пиксель-арт эстетикой**

![Game Banner](https://via.placeholder.com/800x200/1a1a2e/808080?text=Dictatorship+City)

---

## 📖 О проекте

**Dictatorship City** - это игра-симулятор выживания в открытом мире с элементами RPG. Вы просыпаетесь без памяти в мрачном антиутопическом городе, окруженном высокими стенами. Ваша задача - выжить, принимая решения, которые определят вашу судьбу.

### 🎯 Ключевые особенности

- 🌆 **Процедурно генерируемый город** 60x60 блоков
- 👥 **665+ NPC** с собственным AI
- 🔄 **3 пути развития**: Режим, Сопротивление, Нейтралитет
- 🎬 **8 уникальных концовок**
- ⏰ **Динамический день/ночь цикл** с погодой
- 💰 **Глубокая экономическая система**
- 📜 **15+ квестов** с ветвлением
- 💾 **Система сохранений** с seed-based миром

## 🚀 Быстрый старт

### Установка

1. **Скачайте Godot 4.3+**
   ```bash
   # Скачайте с https://godotengine.org/download
   ```

2. **Клонируйте репозиторий**
   ```bash
   git clone https://github.com/dodon2/project-A.git
   cd project-A
   ```

3. **Откройте проект в Godot**
   - Запустите Godot
   - Import → Выберите `DictatorshipCity/project.godot`
   - Нажмите F5 для запуска

### Быстрый запуск
Подробная инструкция: [QUICKSTART.md](DictatorshipCity/QUICKSTART.md)

## 🎮 Геймплей

### Управление
- **W/A/S/D** - Движение
- **Shift** - Бег
- **E** - Взаимодействие
- **I/M/J** - Инвентарь/Карта/Квесты
- **P** - Пауза
- **Q** - Быстрое сохранение

### Три пути

#### 🔴 Путь Режима
Присоединитесь к патрулю, поддерживайте порядок, станьте частью системы.

#### 🟢 Путь Сопротивления
Боритесь против диктатуры, саботируйте режим, освободите город.

#### ⚪ Путь Нейтралитета
Выживайте, исследуйте, раскрывайте тайны "Проекта Утопия".

## 📂 Структура проекта

```
project-A/
├── DictatorshipCity/        # Основная папка игры
│   ├── main.tscn           # Главная сцена
│   ├── project.godot       # Конфиг Godot
│   ├── scripts/            # Все скрипты GDScript
│   ├── scenes/             # Сцены игры
│   ├── assets/             # Ресурсы (текстуры, звуки)
│   ├── README.md           # Документация игры
│   ├── QUICKSTART.md       # Быстрый старт
│   ├── GAME_DESIGN.md      # Game Design Document
│   ├── DEVELOPMENT.md      # Гайд для разработчиков
│   └── CHANGELOG.md        # История изменений
├── README.md               # Этот файл
└── .gitignore             # Git игнор файлы
```

## 🛠️ Технологии

- **Движок**: Godot Engine 4.3
- **Язык**: GDScript
- **Графика**: 3D с pixel art фильтром
- **Платформы**: Windows, Linux, MacOS, Web

## 📊 Статистика проекта

- **Код**: ~3000 строк GDScript
- **Сцены**: 5 основных сцен
- **NPC**: 665+ с AI
- **Квесты**: 15 основных
- **Концовки**: 8 уникальных
- **Размер мира**: 60x60 блоков

## 📚 Документация

- 📖 [README игры](DictatorshipCity/README.md) - полная информация
- 🚀 [Quick Start](DictatorshipCity/QUICKSTART.md) - быстрый старт
- 🎨 [Game Design](DictatorshipCity/GAME_DESIGN.md) - дизайн документ
- 🛠️ [Development](DictatorshipCity/DEVELOPMENT.md) - для разработчиков
- 📝 [Changelog](DictatorshipCity/CHANGELOG.md) - история изменений
- 🎉 [Release Notes](DictatorshipCity/RELEASE_NOTES.md) - заметки релиза

## 🤝 Вклад в проект

Мы приветствуем любой вклад! См. [CONTRIBUTING.md](DictatorshipCity/CONTRIBUTING.md)

### Как помочь:
- 🐛 Сообщить о багах
- 💡 Предложить улучшения
- 🔧 Внести код
- 🎨 Создать ассеты
- 📝 Улучшить документацию
- 🌍 Перевести на другой язык

## 🗺️ Roadmap

### ✅ v1.0.0 (Текущая)
- [x] Полнофункциональный прототип
- [x] Все основные механики
- [x] 3 пути и 8 концовок
- [x] Документация

### 🔜 v1.1.0 (Планируется)
- [ ] Исправление критических багов
- [ ] Балансировка экономики
- [ ] Оптимизация производительности
- [ ] Дополнительные квесты

### 🌟 v1.5.0 (Будущее)
- [ ] Улучшенный AI с NavMesh
- [ ] Уникальные интерьеры зданий
- [ ] Система анимации
- [ ] Настройки графики в игре

### 🚀 v2.0.0 (Мечты)
- [ ] Расширенная карта
- [ ] Новые фракции
- [ ] Система крафта
- [ ] Мультиплеер (кооп)

## 📸 Скриншоты

*Скриншоты будут добавлены после первого запуска*

## 🎥 Видео

*Трейлер и геймплей будут добавлены позже*

## 🏆 Достижения

- ✨ Первый полнофункциональный прототип
- 🎮 Более 3 часов геймплея
- 📜 Глубокий сюжет с множественными концовками
- 🤖 665+ NPC с AI

## 🐛 Известные проблемы

См. [Issues](https://github.com/dodon2/project-A/issues)

### Текущие ограничения:
- Упрощенный AI (базовый pathfinding)
- Процедурные здания без интерьеров
- Нет анимации персонажей
- Нет настроек графики в игре

## 📜 Лицензия

Этот проект распространяется под лицензией MIT. См. [LICENSE](DictatorshipCity/LICENSE)

## 👥 Авторы

- **Главный разработчик**: Project-A Team
- **Движок**: Godot Engine
- **Язык**: GDScript

## 🙏 Благодарности

- Godot Engine за отличный движок
- Сообществу Godot за поддержку
- Всем тестировщикам за обратную связь

## 📞 Контакты

- **GitHub**: [dodon2/project-A](https://github.com/dodon2/project-A)
- **Issues**: [Сообщить о проблеме](https://github.com/dodon2/project-A/issues)
- **Discussions**: [Обсуждения](https://github.com/dodon2/project-A/discussions)

## 🌟 Поддержите проект

Если вам понравилась игра:
- ⭐ Поставьте звезду на GitHub
- 🐛 Сообщите о багах
- 💡 Предложите идеи
- 🔧 Внесите вклад в код
- 📢 Расскажите друзьям

---

## 🎮 Начните играть прямо сейчас!

```bash
git clone https://github.com/dodon2/project-A.git
cd project-A/DictatorshipCity
# Откройте в Godot 4.3 и нажмите F5
```

**Выберите свой путь. Выживайте. Раскройте правду.**

---

<p align="center">
  <strong>Dictatorship City v1.0.0</strong><br>
  Powered by Godot Engine 4.3<br>
  Декабрь 2024
</p>

<p align="center">
  <a href="DictatorshipCity/README.md">📖 Полная документация</a> •
  <a href="DictatorshipCity/QUICKSTART.md">🚀 Быстрый старт</a> •
  <a href="DictatorshipCity/GAME_DESIGN.md">🎨 Game Design</a> •
  <a href="DictatorshipCity/CONTRIBUTING.md">🤝 Вклад</a>
</p>
