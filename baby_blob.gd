class_name BabyBlob extends NPC
## The lost baby blob. Talk to it to pick it up, then bring it back to its mother.

func _ready() -> void:
	super._ready()
	if Story.is_set(MotherBlob.FLAG_CARRYING) or Story.is_set(MotherBlob.FLAG_RETURNED):
		queue_free() # already picked up

## Called from baby_blob.dialogue. Returns true so dialogue can use it in an `if`.
func take_baby() -> bool:
	Story.set_flag(MotherBlob.FLAG_CARRYING)
	hide()
	interact_area.set_deferred("monitoring", false)
	set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	return true
