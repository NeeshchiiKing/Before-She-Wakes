class_name FaithNPC extends NPC
## Faith, Coren's daughter and a young Cleric. She can patch Coren up once per visit.

var _healed_this_visit : bool = false ## Resets when the level reloads

func can_heal() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Player
	return player != null and not _healed_this_visit and player.stats.vitality < player.stats.max_vitality

## Fills Vitality (doesn't touch the status tier). Returns true so dialogue can use it in an `if`.
func heal_player() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return false
	player.stats.vitality = player.stats.max_vitality
	_healed_this_visit = true
	return true
	
