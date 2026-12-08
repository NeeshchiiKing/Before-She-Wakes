class_name FlagSwitch extends Node2D
## Keeps its children only when the story flags say so. Checked once when the level loads.
## Examples:
##   Sarge's grave in the cemetery:  Show When All = [sarge_dead]
##   Sarge + Pip outside (act one):  Hide When Any = [sarge_resolved]
##   Sarge + Pip happy at home:      Show When All = [sarge_resolved], Hide When Any = [sarge_dead]
##   Pip crying at home:             Show When All = [sarge_dead]

@export var show_when_all : Array[StringName] = [] ## Every one of these must be set
@export var hide_when_any : Array[StringName] = [] ## Any one of these removes it

func _ready() -> void:
	for flag in show_when_all:
		if not Story.is_set(flag):
			queue_free()
			return
	for flag in hide_when_any:
		if Story.is_set(flag):
			queue_free()
			return
