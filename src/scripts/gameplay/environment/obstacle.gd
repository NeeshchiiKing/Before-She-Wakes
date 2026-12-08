class_name Obstacle extends Node2D
## Something in the way: a locked door, a lever, a boulder, a guard dog...
## Each Solution names an Attribute and the level it needs. Press E to choose one.
## Put any art under Visual (Sprite2D, AnimatedSprite2D, or an AnimationPlayer); it's found automatically.
## Blocker (optional) is removed once solved. Up to 4 Solutions per obstacle.

signal solved(solution: ObstacleSolution)

const CHOICES : DialogueResource = preload("res://dialogue/pinetop/obstacle.dialogue")

@export var title : String = "Locked Door" ## Prompt text and first line of the choice box
@export var solutions : Array[ObstacleSolution] = []
## Remembers it's solved across level loads. Set this for anything that should stay open.
@export var solved_flag : StringName = &""
## Animation held once solved, e.g. "open". Also played instantly when the level reloads already solved.
@export var solved_animation : StringName = &""
@export var hide_when_solved : bool = false ## For boulders, or monsters that run off

@onready var interact_area : Area2D = $InteractArea
@onready var prompt : Label = $PromptLabel
@onready var visual : Node2D = $Visual
@onready var blocker : CollisionObject2D = get_node_or_null("Blocker")

var _player : Player = null
var _busy : bool = false
var _is_solved : bool = false
var _animator : Node = null

func _ready() -> void:
	prompt.hide()
	_animator = _find_animator(visual)
	if solved_flag != &"" and Story.is_set(solved_flag):
		_apply_solved()
		return
	if solutions.is_empty():
		push_warning("%s: add at least one Solution in the Inspector" % name)
	elif solutions.size() > 4:
		push_warning("%s: only the first 4 Solutions are shown" % name)
	interact_area.body_entered.connect(_on_body_entered)
	interact_area.body_exited.connect(_on_body_exited)

func _unhandled_input(event: InputEvent) -> void:
	if _player == null or _busy or _is_solved:
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_open_choices(_player)

func _on_body_entered(body: Node2D) -> void:
	if body is Player and not _is_solved:
		_player = body as Player
		prompt.text = "E: %s" % title
		prompt.show()

func _on_body_exited(body: Node2D) -> void:
	if body == _player:
		_player = null
		prompt.hide()

# --- Called from obstacle.dialogue ---

func has_solution(index: int) -> bool:
	return index < solutions.size() and solutions[index] != null

## Safe for empty slots: the choice box builds every option's text before hiding unused ones
func option_text(index: int) -> String:
	if not has_solution(index):
		return ""
	var s := solutions[index]
	return "%s  (%s %d)" % [s.action_name, s.attribute.capitalize(), s.level]

func can_use(index: int) -> bool:
	if not has_solution(index):
		return false
	var s := solutions[index]
	return _player != null and _player.attributes.get(s.attribute) >= s.level

## Returns true when it worked, so the choice box can close
func try_solve(index: int) -> bool:
	if not can_use(index):
		return false
	_solve(solutions[index])
	return true

func fail_text(index: int) -> String:
	if not has_solution(index):
		return ""
	var s := solutions[index]
	if s.fail_text != "":
		return s.fail_text
	return "Needs %s %d." % [s.attribute.capitalize(), s.level]

# --- Internals ---

func _open_choices(player: Player) -> void:
	_busy = true
	prompt.hide()
	player.in_dialogue = true
	var balloon := DialogueManager.show_dialogue_balloon(CHOICES, "start", [self])
	await DialogueManager.dialogue_ended
	if is_instance_valid(balloon):
		balloon.queue_free()
	player.in_dialogue = false
	_busy = false
	if not _is_solved and _player != null:
		prompt.show()

func _solve(s: ObstacleSolution) -> void:
	_is_solved = true
	if solved_flag != &"":
		Story.set_flag(solved_flag)
	if s.sets_flag != &"":
		Story.set_flag(s.sets_flag)
	solved.emit(s)
	await _play(s.animation)
	_apply_solved()

## The solved state: no blocker, no prompt, held on the solved animation (or hidden)
func _apply_solved() -> void:
	_is_solved = true
	_player = null
	prompt.hide()
	interact_area.set_deferred("monitoring", false)
	if blocker != null:
		blocker.queue_free()
		blocker = null
	if hide_when_solved:
		visual.hide()
	else:
		_play(solved_animation)

## Plays an animation on whatever animator is under Visual. Waits for one-shots, returns at once for loops.
func _play(anim: StringName) -> void:
	if anim == &"" or _animator == null:
		return
	if _animator is AnimatedSprite2D:
		var sprite := _animator as AnimatedSprite2D
		if not sprite.sprite_frames.has_animation(anim):
			push_warning("%s: no animation '%s'" % [name, anim])
			return
		sprite.play(anim)
		if not sprite.sprite_frames.get_animation_loop(anim):
			await sprite.animation_finished
	elif _animator is AnimationPlayer:
		var player := _animator as AnimationPlayer
		if not player.has_animation(anim):
			push_warning("%s: no animation '%s'" % [name, anim])
			return
		player.play(anim)
		if player.get_animation(anim).loop_mode == Animation.LOOP_NONE:
			await player.animation_finished

func _find_animator(node: Node) -> Node:
	for child in node.get_children():
		if child is AnimationPlayer or child is AnimatedSprite2D:
			return child
		var found := _find_animator(child)
		if found != null:
			return found
	return null
