class_name LevelTransition extends Area2D

signal transition_requested(scene_uid : String, entry : StringName)

@export var destination_level_uid : String = ""


## Which PlayerSpawn to arrive at in the destination, e.g. "south". Empty = its default spawn.
@export var destination_entry : StringName = &""
var _has_triggered : bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body : Node2D) -> void:
	if _has_triggered:
		return
	
	if body is not Player:
		return
	
	_has_triggered = true
	
	if destination_level_uid.is_empty():
		push_warning("LevelTransition '%s' has no destination set" % name)
		return
		
	transition_requested.emit(destination_level_uid, destination_entry)	
