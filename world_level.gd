class_name WorldLevel extends BaseLevel
## Any ordinary map square (forest, field, road...). Set Grid Pos in the Inspector, e.g. F7 = (5, 6).
## Needs: Player/PlayerSpawn (the default spawn), Player/PlayerCamera, and LevelObjects (Y-sorted).
## Extra PlayerSpawns with an Entry Id ("north", "east"...) mark where you arrive from each side.

@onready var player_spawn_marker : PlayerSpawn = $Player/PlayerSpawn
@onready var player_camera       : Camera2D = $Player/PlayerCamera

func get_default_player_spawn() -> Vector2:
	return player_spawn_marker.global_position

func get_player_camera() -> Camera2D:
	return player_camera
