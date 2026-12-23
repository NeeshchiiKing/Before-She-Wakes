class_name ObstacleSolution extends Resource
## One way past an Obstacle: which Attribute, how high it must be, and what it looks like when it works.

enum Kind { ATTRIBUTE, TOOL, SPELL }

@export var action_name : String = "Pick the Lock"
## ATTRIBUTE: an Attribute check. TOOL: the player must own a tool. SPELL: the player must know a spell (casting costs its Resource).
@export var kind : Kind = Kind.ATTRIBUTE
## TOOL / SPELL only: what the player needs, and the lowest tier that works (1 = the basic version)
@export var ability : AbilityDefinition
@export_range(1, 5) var min_tier : int = 1
## ATTRIBUTE only: which Attribute, and how high it must be
@export_enum("fortitude", "stamina", "wisdom", "willpower", "guile", "perception", "power", "endurance", "reflexes", "agility") var attribute : String = "guile"
@export_range(1, 10) var level : int = 3
## One-shot animation played on the Visual when this works, e.g. "unlock" or "kicked_in". Empty = none.
@export var animation : StringName = &""
## Said when the Attribute is too low. Empty = "Needs Guile 3."
@export var fail_text : String = ""
## Extra story flag for this way only, e.g. sarge_door_forced so Sarge knows his door was kicked in
@export var sets_flag : StringName = &""
