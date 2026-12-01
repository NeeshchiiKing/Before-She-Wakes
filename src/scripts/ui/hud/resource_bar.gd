class_name ResourceBar extends HBoxContainer
## One HUD row: short name, bar, and current/max for a single Resource

@export var stat_name  : StringName = &"vitality" ## Must match the variable name in stats.gd
@export var short_name : String = "Vit"
@export var fill_color : Color = Color.RED

@onready var name_label  : Label = $NameLabel
@onready var bar         : ProgressBar = $Bar
@onready var value_label : Label = $ValueLabel

var _stats : Stats = null

func _ready() -> void:
	name_label.text = short_name

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	bar.add_theme_stylebox_override(&"fill", fill)

	var background := StyleBoxFlat.new()
	background.bg_color = Color(0, 0, 0, 0.6)
	bar.add_theme_stylebox_override(&"background", background)
	
	set_process(false)
	
func update_from(stats: Stats) -> void:
	_stats = stats
	var current : int = stats.get(stat_name)
	var maximum : int = stats.get("max_" + stat_name)
	bar.max_value = maximum # set max before value so it doesn't clamp wrong
	bar.value = current

	var status := stats.status_name(stat_name)
	if stats.is_forced(stat_name):
		var seconds := ceili(stats.forced_time_left(stat_name))
		status += " %d:%02d" % [seconds / 60, seconds % 60]
	var text := "%d/%d %s" % [current, maximum, status]
	
	var tolerance := stats.get_tolerance_max(stat_name)
	if tolerance > 0:
		text += "  Tol %d/%d" % [stats.get_tolerance_left(stat_name), tolerance]
	value_label.text = text
	
	set_process(stats.is_forced(stat_name)) # only tick every frame while a draught is counting down

func _process(_delta: float) -> void:
	if _stats != null:
		update_from(_stats)
