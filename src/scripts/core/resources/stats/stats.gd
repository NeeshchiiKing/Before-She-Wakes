class_name Stats extends Resource

signal no_vitality
signal no_intelligence
signal no_charisma
signal no_strength
signal no_dexterity

const MAX_RESOURCE_CAP : int = 100
const NAMES : Array[StringName] = [
	&"vitality", &"intelligence", &"charisma", &"strength", &"dexterity",
]

## Status tier names per Resource. Tier 0 = starting state (what facilities reset to), tier 4 = worst.
const STATUS_TIERS : Dictionary = {
	&"vitality": ["Healthy", "Stable", "Injured", "Critical", "Bleeding"],
	&"intelligence": ["Sober", "Focused", "Tired", "Inebriated", "Confused"],
	&"charisma": ["Radiant", "Fresh", "Presentable", "Dirty", "Repulsive"],
	&"strength": ["Starving", "Hungry", "Satisfied", "Full", "Enervated"],
	&"dexterity": ["Dehydrated", "Thirsty", "Refreshed", "Hydrated", "Encumbered"],
}
const WORST_TIER : int = 4

@export_range(0, WORST_TIER) var vitality_tier     : int = 0
@export_range(0, WORST_TIER) var intelligence_tier : int = 0
@export_range(0, WORST_TIER) var charisma_tier     : int = 0
@export_range(0, WORST_TIER) var strength_tier     : int = 0
@export_range(0, WORST_TIER) var dexterity_tier    : int = 0

@export var unspent_points : int = 0

## Orb grid Tolerance: free tiers that soak up item tier costs before the status drops.
## The orb grid raises the max. The Resource's rest station refills it.
@export var tolerance_max : Dictionary = {} ## "intelligence" -> 2
var tolerance_left : Dictionary = {}         ## How much buffer is left right now
## Draughts in effect: resource -> its timer, and the tier it falls to when the draught wears off
var _forced_timers : Dictionary = {}
var _forced_return : Dictionary = {}

@export var vitality: = 1 :
	set(value):
		var was_alive := vitality > 0
		vitality = value
		emit_changed()
		if was_alive and vitality <= 0: no_vitality.emit()
		
@export var max_vitality: = 1 :
	set(value):
		max_vitality = value
		emit_changed()

@export var intelligence: = 1 :
	set(value):
		intelligence = value
		emit_changed()
		if intelligence <= 0: no_intelligence.emit()
@export var max_intelligence: = 1 :
	set(value):
		max_intelligence = value
		emit_changed()

@export var charisma: = 1 :
	set(value):
		charisma = value
		emit_changed()
		if charisma <= 0: no_charisma.emit()
@export var max_charisma: = 1 :
	set(value):
		max_charisma = value
		emit_changed()

@export var strength: = 1 :
	set(value):
		strength = value
		emit_changed()
		if strength <= 0: no_strength.emit()
@export var max_strength: = 1 :
	set(value):
		max_strength = value
		emit_changed()

@export var dexterity: = 1 :
	set(value):
		dexterity = value
		emit_changed()
		if dexterity <= 0: no_dexterity.emit()
@export var max_dexterity: = 1 :
	set(value):
		max_dexterity = value
		emit_changed()

func add_points(amount: int) -> void:
	unspent_points += amount
	emit_changed()

func can_raise(resource: StringName) -> bool:
	return unspent_points > 0 \
		and resource in NAMES \
		and get("max_" + resource) < MAX_RESOURCE_CAP

## Spends 1 point to raise a Resource's max by 1. The new point comes filled.
func raise(resource: StringName) -> bool:
	if not can_raise(resource):
		return false
	set("max_" + resource, get("max_" + resource) + 1)
	set(resource, get(resource) + 1)
	unspent_points -= 1
	emit_changed()
	return true

## A draught pushes this Resource to its worst tier on purpose for a while.
## Tolerance doesn't soak it. When it wears off the status lands one tier worse than before (hangover).
func force_worst(resource: StringName, seconds: float) -> void:
	var key := String(resource)
	_forced_return[key] = mini(status_tier(resource) + 1, WORST_TIER)
	set(key + "_tier", WORST_TIER)
	# false = the timer stops while the game is paused
	var timer := (Engine.get_main_loop() as SceneTree).create_timer(seconds, false)
	_forced_timers[key] = timer
	emit_changed()
	await timer.timeout
	if _forced_timers.get(key) != timer:
		return # he rested while it was active, so this timer no longer counts
	_forced_timers.erase(key)
	set(key + "_tier", _forced_return[key])
	_forced_return.erase(key)
	emit_changed()

func is_forced(resource: StringName) -> bool:
	return _forced_timers.has(String(resource))

func forced_time_left(resource: StringName) -> float:
	var timer : SceneTreeTimer = _forced_timers.get(String(resource))
	return timer.time_left if timer else 0.0
	
func get_tolerance_max(resource: StringName) -> int:
	return tolerance_max.get(String(resource), 0)

## Unset means full, so a max typed in the Inspector for testing starts filled
func get_tolerance_left(resource: StringName) -> int:
	return tolerance_left.get(String(resource), get_tolerance_max(resource))

## The orb grid calls this. New Tolerance comes filled, like new Resource max.
func add_tolerance(resource: StringName, amount: int) -> void:
	var key := String(resource)
	var left := get_tolerance_left(resource)
	tolerance_max[key] = get_tolerance_max(resource) + amount
	tolerance_left[key] = left + amount
	emit_changed()
	

func status_tier(resource: StringName) -> int:
	return get(String(resource) + "_tier")

func status_name(resource: StringName) -> String:
	return STATUS_TIERS[resource][status_tier(resource)]

func is_worst_status(resource: StringName) -> bool:
	return status_tier(resource) >= WORST_TIER

## Used by healing items: each item says how many tiers it costs.
## Tolerance pays first; only what's left over drops the status.
func worsen_status(resource: StringName, tiers: int) -> void:
	var soaked := mini(tiers, get_tolerance_left(resource))
	if soaked > 0:
		tolerance_left[String(resource)] = get_tolerance_left(resource) - soaked
		tiers -= soaked
	set(String(resource) + "_tier", mini(status_tier(resource) + tiers, WORST_TIER))
	emit_changed()

## Used by town facilities (Rest, Meditate, Cleanse, Discharge, Sweat). Also refills Tolerance.
func reset_status(resource: StringName) -> void:
	set(String(resource) + "_tier", 0)
	tolerance_left[String(resource)] = get_tolerance_max(resource)
	_forced_timers.erase(String(resource))
	_forced_return.erase(String(resource))
	emit_changed()

## Pays a Resource cost. Returns false (and spends nothing) if there isn't enough.
func try_spend(resource: StringName, amount: int) -> bool:
	if amount <= 0:
		return true
	var current : int = get(resource)
	if current < amount:
		return false
	set(resource, current - amount)
	return true

## Town facilities call this: fills a Resource to max and resets its status to the starting tier
func fully_restore(resource: StringName) -> void:
	set(resource, get("max_" + resource))
	reset_status(resource)

	
## Empties every Resource and sets every status to its worst tier (used by the game's opening).
## Vitality stays at 1 so he doesn't die.
func drain_all() -> void:
	for resource in NAMES:
		set(resource, 1)
		tolerance_left[String(resource)] = 0
		set(String(resource) + "_tier", WORST_TIER)
	emit_changed()
