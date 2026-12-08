class_name GumballPrize extends Resource
## One possible prize in a Gumball Machine. Fill in ONE of item / gear / orbs.

@export var item : ItemDefinition
@export var gear : EquipmentDefinition
@export var orbs : int = 0 ## Orb grid orbs instead of an item
@export var amount : int = 1 ## How many of the item
## Higher = more common. Chance = this weight / all prizes' weights added up.
@export_range(1, 100) var weight : int = 10
@export_enum("Common", "Uncommon", "Rare", "Legendary") var rarity : String = "Common"

func display_name() -> String:
	if item != null:
		return item.display_name if amount <= 1 else "%s x%d" % [item.display_name, amount]
	if gear != null:
		return gear.display_name
	return "Glowing Orb" if orbs <= 1 else "%d Glowing Orbs" % orbs
