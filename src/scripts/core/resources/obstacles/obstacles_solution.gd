class_name ObstacleSolution extends Resource
## One way past an Obstacle: which Attribute, how high it must be, and what it looks like when it works.

@export var action_name : String = "Pick the Lock"
@export_enum("fortitude", "stamina", "wisdom", "willpower", "guile", "perception", "power", "endurance", "reflexes", "agility") var attribute : String = "guile"
@export_range(1, 10) var level : int = 3
## One-shot animation played on the Visual when this works, e.g. "unlock" or "kicked_in". Empty = none.
@export var animation : StringName = &""
## Said when the Attribute is too low. Empty = "Needs Guile 3."
@export var fail_text : String = ""
## Extra story flag for this way only, e.g. sarge_door_forced so Sarge knows his door was kicked in
@export var sets_flag : StringName = &""
