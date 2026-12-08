class_name GumballMachine extends NPC
## Old-world capsule machine. Takes Runes, gives a random prize from its list.
## Optional: give the AnimatedSprite2D a one-shot "spin" animation and it plays on every spin.

const RARITY_COLORS : Dictionary = {
	"Common": "#F5EBD5",
	"Uncommon": "#8FE88F",
	"Rare": "#8FC9E8",
	"Legendary": "#E8C66A",
}

@export var currency : CurrencyDefinition ## Drag in runes.tres
@export var price : int = 1
@export var prizes : Array[GumballPrize] = []

var _last_prize : GumballPrize = null
var _bag_was_full : bool = false

# --- Called from gumball_machine.dialogue ---

func price_text() -> String:
	return "%d %s" % [price, currency.display_name if currency else "?"]

func can_afford_spin() -> bool:
	var player := get_tree().get_first_node_in_group("player")
	return player != null and currency != null and player.wallet.can_afford(StringName(currency.id), price)

func bag_was_full() -> bool:
	return _bag_was_full

## Pays and hands out a random prize. False if the player can't pay or the bag is full (nothing is charged).
func spin() -> bool:
	_last_prize = null
	_bag_was_full = false
	var player := get_tree().get_first_node_in_group("player")
	if player == null or prizes.is_empty() or not can_afford_spin():
		return false
	# Checked before rolling, so a full bag can't be used to re-roll for a better prize
	var inventory : Inventory = player.inventory
	if inventory.get_items().size() >= inventory.bag_capacity:
		_bag_was_full = true
		return false

	var prize := _roll()
	player.wallet.spend(StringName(currency.id), price)
	if prize.item != null:
		inventory.add(prize.item, prize.amount)
	elif prize.gear != null:
		inventory.add_gear(prize.gear)
	elif prize.orbs > 0:
		player.orb_grid.gain_orbs(prize.orbs)
	_last_prize = prize
	_play_spin()
	return true

## "[color=#8FC9E8]Rare![/color] Fool's Draught"
func prize_text() -> String:
	if _last_prize == null:
		return ""
	var color : String = RARITY_COLORS.get(_last_prize.rarity, "#F5EBD5")
	return "[color=%s]%s![/color] %s" % [color, _last_prize.rarity, _last_prize.display_name()]

# --- Internals ---

func _roll() -> GumballPrize:
	var total := 0
	for prize in prizes:
		total += prize.weight
	var pick := randi_range(1, total)
	for prize in prizes:
		pick -= prize.weight
		if pick <= 0:
			return prize
	return prizes.back()

func _play_spin() -> void:
	var sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"spin"):
		sprite.play(&"spin")
