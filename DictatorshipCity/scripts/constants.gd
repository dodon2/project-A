extends Node

const WORLD_SIZE = 60
const BLOCK_SIZE = 16

const MAX_HEALTH = 100
const MAX_HUNGER = 100
const MAX_FATIGUE = 100
const MAX_REPUTATION = 100
const MIN_REPUTATION = -100

const STARTING_MONEY = 50
const STARTING_HEALTH = 100
const STARTING_HUNGER = 50
const STARTING_FATIGUE = 0

const HUNGER_DECAY_RATE = 5.0 / 60.0
const HEALTH_DECAY_FROM_HUNGER = 1.0
const FATIGUE_FROM_WORK = 1.0 / 60.0

const FOOD_BREAD_COST = 10
const FOOD_BREAD_HUNGER = 20
const FOOD_SOUP_COST = 20
const FOOD_SOUP_HUNGER = 40
const FOOD_COFFEE_COST = 15
const FOOD_COFFEE_HUNGER = 15
const FOOD_COFFEE_FATIGUE = 20

const JOB_FACTORY_PAY = 20
const JOB_BLACK_MARKET_PAY = 40
const JOB_PATROL_PAY = 30

const CURFEW_START = 22
const CURFEW_END = 6

const DAY_START = 6
const NIGHT_START = 22

const GAME_TIME_MULTIPLIER = 60.0

enum NPCType {
	CITIZEN,
	PATROL,
	TRADER,
	QUEST_GIVER
}

enum BuildingType {
	RESIDENTIAL,
	FACTORY,
	SHOP,
	POLICE_STATION,
	UNDERGROUND,
	RUIN
}

enum Weather {
	SUNNY,
	CLOUDY,
	RAIN,
	FOG
}

enum Path {
	NONE,
	PATROL,
	RESISTANCE,
	NEUTRAL
}

enum WantedLevel {
	NONE,
	ATTENTION,
	WANTED,
	DANGEROUS
}

const BUILDING_PROBABILITIES = {
	BuildingType.RESIDENTIAL: 0.40,
	BuildingType.FACTORY: 0.15,
	BuildingType.SHOP: 0.10,
	BuildingType.POLICE_STATION: 0.05,
	BuildingType.UNDERGROUND: 0.05,
	BuildingType.RUIN: 0.25
}

const NPC_COUNTS = {
	NPCType.CITIZEN: 500,
	NPCType.PATROL: 120,
	NPCType.TRADER: 35,
	NPCType.QUEST_GIVER: 10
}

const COLORS = {
	"background": Color(0.1, 0.1, 0.18),
	"main_gray": Color(0.5, 0.5, 0.5),
	"danger_red": Color(0.545, 0, 0),
	"nature_green": Color(0.176, 0.314, 0.086),
	"light_yellow": Color(1, 0.843, 0)
}
