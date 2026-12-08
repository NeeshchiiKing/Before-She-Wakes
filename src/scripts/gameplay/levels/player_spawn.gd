class_name PlayerSpawn extends Marker2D
## Where the player appears in a level.
## Leave Entry Id empty for the level's default spawn. Give extra spawns an id
## (e.g. "north", "east") so a LevelTransition can send the player to that one.

@export var entry_id : StringName = &""
@export var facing : Vector2 = Vector2.DOWN ## Which way the player faces when arriving here
