extends Node

signal resources_changed
signal era_changed(new_era: String)
signal game_over(reason: String)
signal population_changed(new_pop: int)

enum Era { TRIBE, VILLAGE, TOWN, CITY, KINGDOM, METROPOLIS }

const ERA_NAMES := {
	Era.TRIBE: "Tribo",
	Era.VILLAGE: "Aldeia",
	Era.TOWN: "Vila",
	Era.CITY: "Cidade",
	Era.KINGDOM: "Reino",
	Era.METROPOLIS: "Metropole"
}

const POP_TO_NEXT_ERA := {
	Era.TRIBE: 50,
	Era.VILLAGE: 200,
	Era.TOWN: 1000,
	Era.CITY: 5000,
	Era.KINGDOM: 20000,
	Era.METROPOLIS: 100000
}

var current_era: Era = Era.TRIBE
var year: int = 1
var turn: int = 0

var population: int = 10
var food: float = 100.0
var water: float = 100.0
var gold: float = 50.0
var happiness: float = 70.0
var loyalty: float = 80.0
var health: float = 80.0

var tax_rate: float = 0.10
var food_production: float = 5.0
var water_production: float = 3.0
var gold_income: float = 0.0

var is_drought: bool = false
var is_plague: bool = false
var is_flood: bool = false
var coup_risk: float = 0.0
var ended: bool = false

func _ready() -> void:
	add_to_group("game_state")
	recalculate_income()
	emit_signal("resources_changed")

func reset_state() -> void:
	current_era = Era.TRIBE
	year = 1
	turn = 0
	population = 10
	food = 100.0
	water = 100.0
	gold = 50.0
	happiness = 70.0
	loyalty = 80.0
	health = 80.0
	tax_rate = 0.10
	food_production = 5.0
	water_production = 3.0
	is_drought = false
	is_plague = false
	is_flood = false
	coup_risk = 0.0
	ended = false
	recalculate_income()
	emit_signal("era_changed", get_era_name())
	emit_signal("population_changed", population)
	emit_signal("resources_changed")

func advance_turn() -> void:
	if ended:
		return

	turn += 1
	if turn % 4 == 0:
		year += 1

	_apply_production()
	_apply_population_growth()
	_apply_happiness_decay()
	_check_era_advance()
	recalculate_income()
	emit_signal("resources_changed")
	_check_game_over()

func _apply_production() -> void:
	var water_gain := water_production
	if is_drought:
		water_gain *= 0.2
	water = clamp(water + water_gain - (population * 0.01), 0.0, 1000.0)

	var food_gain := food_production
	if is_flood:
		food_gain *= 0.3
	food = clamp(food + food_gain - (population * 0.02), 0.0, 1000.0)

	gold = clamp(gold + gold_income, 0.0, 999999.0)

func _apply_population_growth() -> void:
	if food <= 0.0 or water <= 0.0:
		population = max(1, population - max(1, int(population * 0.05)))
		happiness = max(0.0, happiness - 10.0)
	elif happiness > 60.0 and health > 50.0:
		population += max(1, int(population * randf_range(0.01, 0.03)))

	if is_plague:
		population = max(1, population - max(1, int(population * 0.08)))
		health = max(0.0, health - 15.0)

	emit_signal("population_changed", population)

func _apply_happiness_decay() -> void:
	var tax_penalty: float = max(0.0, (tax_rate - 0.10) * 100.0)
	happiness = clamp(happiness - 1.0 - tax_penalty, 0.0, 100.0)

	if happiness < 40.0:
		loyalty = max(0.0, loyalty - 3.0)
		coup_risk = (40.0 - happiness) / 40.0
	else:
		loyalty = min(100.0, loyalty + 1.0)
		coup_risk = 0.0

func _check_era_advance() -> void:
	var next_era := current_era + 1
	if next_era <= Era.METROPOLIS and population >= POP_TO_NEXT_ERA[current_era]:
		current_era = next_era as Era
		emit_signal("era_changed", ERA_NAMES[current_era])

func _check_game_over() -> void:
	if ended:
		return

	var reason := ""
	if population <= 0:
		reason = "Sua civilizacao foi extinta."
	elif loyalty <= 0.0:
		reason = "Voce foi deposto em um golpe."
	elif water <= 0.0 and population > 10:
		reason = "Sua civilizacao morreu de sede."

	if reason != "":
		ended = true
		emit_signal("game_over", reason)

func recalculate_income() -> void:
	gold_income = population * tax_rate

func apply_effects(effects: Dictionary) -> void:
	if ended:
		return

	if "food" in effects: food = clamp(food + float(effects["food"]), 0.0, 9999.0)
	if "water" in effects: water = clamp(water + float(effects["water"]), 0.0, 9999.0)
	if "gold" in effects: gold = clamp(gold + float(effects["gold"]), 0.0, 999999.0)
	if "happiness" in effects: happiness = clamp(happiness + float(effects["happiness"]), 0.0, 100.0)
	if "loyalty" in effects: loyalty = clamp(loyalty + float(effects["loyalty"]), 0.0, 100.0)
	if "health" in effects: health = clamp(health + float(effects["health"]), 0.0, 100.0)
	if "population" in effects: population = max(1, population + int(effects["population"]))
	if "tax_rate" in effects: tax_rate = clamp(tax_rate + float(effects["tax_rate"]), 0.0, 1.0)
	if "drought" in effects: is_drought = bool(effects["drought"])
	if "plague" in effects: is_plague = bool(effects["plague"])
	if "flood" in effects: is_flood = bool(effects["flood"])

	recalculate_income()
	emit_signal("population_changed", population)
	emit_signal("resources_changed")
	_check_game_over()

func get_era_name() -> String:
	return ERA_NAMES[current_era]

func get_era_progress() -> float:
	return clamp(float(population) / float(POP_TO_NEXT_ERA[current_era]), 0.0, 1.0)

func get_save_data() -> Dictionary:
	return {
		"current_era": int(current_era),
		"year": year,
		"turn": turn,
		"population": population,
		"food": food,
		"water": water,
		"gold": gold,
		"happiness": happiness,
		"loyalty": loyalty,
		"health": health,
		"tax_rate": tax_rate,
		"food_production": food_production,
		"water_production": water_production,
		"is_drought": is_drought,
		"is_plague": is_plague,
		"is_flood": is_flood,
		"ended": ended
	}

func load_save_data(data: Dictionary) -> void:
	current_era = int(data.get("current_era", Era.TRIBE)) as Era
	year = int(data.get("year", 1))
	turn = int(data.get("turn", 0))
	population = int(data.get("population", 10))
	food = float(data.get("food", 100.0))
	water = float(data.get("water", 100.0))
	gold = float(data.get("gold", 50.0))
	happiness = float(data.get("happiness", 70.0))
	loyalty = float(data.get("loyalty", 80.0))
	health = float(data.get("health", 80.0))
	tax_rate = float(data.get("tax_rate", 0.10))
	food_production = float(data.get("food_production", 5.0))
	water_production = float(data.get("water_production", 3.0))
	is_drought = bool(data.get("is_drought", false))
	is_plague = bool(data.get("is_plague", false))
	is_flood = bool(data.get("is_flood", false))
	ended = bool(data.get("ended", false))
	recalculate_income()
	emit_signal("era_changed", get_era_name())
	emit_signal("population_changed", population)
	emit_signal("resources_changed")
