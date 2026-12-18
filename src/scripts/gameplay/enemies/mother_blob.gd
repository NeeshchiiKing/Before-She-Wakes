class_name MotherBlob extends CharacterBody2D
## A worried mother blob. Not hostile: she paces near where she was placed, and the player can
## try to understand her (Perception / Wisdom, or a hint from Faith). Her baby is lost nearby.
## Hit her and she turns hostile for good: chases, and bumps into the player for damage.

const FLAG_UNDERSTOOD := &"blob_understood"
const FLAG_HINT := &"faith_blob_hint"
const FLAG_CARRYING := &"carrying_baby_blob"
const FLAG_RETURNED := &"baby_blob_returned"
const FLAG_ANGRY := &"mother_blob_angry"
const FLAG_DEAD := &"mother_blob_dead"

@export var stats : Stats
@export var experience_reward : int = 10
@export var loot : LootTable
@export var dialogue : DialogueResource ## mother_blob.dialogue
@export var reward_item : ItemDefinition ## Given when her baby comes home
@export var reward_amount : int = 1

@export_group("Movement")
@export var pace_radius : float = 24.0 ## How far she wanders from her spot while worried
@export var pace_speed : float = 15.0
@export var chase_speed : float = 45.0
@export var aggro_range : float = 220.0 ## When angry: chases within this range
@export var attack_interval : float = 1.0 ## Seconds between bumps when touching the player
@export var friction : float = 200.0

@onready var sprite : AnimatedSprite2D = $AnimatedSprite2D
@onready var hurtbox : Hurtbox = $Hurtbox
@onready var hitbox : Hitbox = $Hitbox
@onready var interact_area : Area2D = $InteractArea
@onready var prompt : Label = $Prompt
@onready var question_mark : CanvasItem = get_node_or_null("QuestionMark")
@onready var baby : CanvasItem = get_node_or_null("Baby") ## Shown beside her once the baby is home

var _angry : bool = false
var _dead : bool = false
var _origin : Vector2
var _pace_target : Vector2
var _pace_wait : float = 0.0
var _player_in_range : bool = false
var _talking : bool = false
var _hit_stun : float = 0.0
var _attack_timer : float = 0.0

func _ready() -> void:
	if Story.is_set(FLAG_DEAD):
		queue_free()
		return
	stats = stats.duplicate() # her own health
	stats.no_vitality.connect(die)
	hurtbox.hurt.connect(take_hit.call_deferred)
	add_to_group("enemies") # only counts as combat once she's angry (see is_player_in_range)
	_origin = global_position
	_pace_target = _origin
	prompt.hide()
	interact_area.body_entered.connect(_on_interact_entered)
	interact_area.body_exited.connect(_on_interact_exited)
	if Story.is_set(FLAG_ANGRY):
		_become_angry()
	else:
		hitbox.monitorable = false # no bump damage while she's calm
	_refresh_look()

func _physics_process(delta: float) -> void:
	if _dead:
		return
	if _hit_stun > 0.0:
		_hit_stun -= delta
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	elif _angry:
		_chase(delta)
	elif not _talking:
		_pace(delta)
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	if absf(velocity.x) > 0.1:
		sprite.flip_h = velocity.x < 0.0

func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range or _talking or _angry or _dead:
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_talk()

# ---------- Calm ----------

## Worried pacing: hop to a spot near home, wait a moment, pick another
func _pace(delta: float) -> void:
	if _pace_wait > 0.0:
		_pace_wait -= delta
		velocity = Vector2.ZERO
		_play(&"happy" if Story.is_set(FLAG_RETURNED) else &"worried")
		return
	if global_position.distance_to(_pace_target) < 2.0:
		_pace_wait = randf_range(0.8, 2.0)
		_pace_target = _origin + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * pace_radius
		return
	velocity = global_position.direction_to(_pace_target) * pace_speed
	_play(&"hop")

func _on_interact_entered(body: Node2D) -> void:
	if body is Player and not _angry:
		_player_in_range = true
		prompt.text = "E: Blob"
		prompt.show()

func _on_interact_exited(body: Node2D) -> void:
	if body is Player:
		_player_in_range = false
		prompt.hide()

func _talk() -> void:
	if dialogue == null:
		return
	var player := get_player()
	_talking = true
	prompt.hide()
	if player:
		player.in_dialogue = true
	var balloon := DialogueManager.show_dialogue_balloon(dialogue, "start", [self])
	await DialogueManager.dialogue_ended
	if is_instance_valid(balloon):
		balloon.queue_free()
	if player:
		player.in_dialogue = false
	await get_tree().create_timer(0.3).timeout # the key that closed it shouldn't reopen it
	_talking = false
	_refresh_look()
	if _player_in_range and not _angry:
		prompt.show()

# ---------- Called from mother_blob.dialogue ----------

## The attribute check. Returns true (and remembers it) if the player's attribute is high enough.
func understand_with(attribute: String, level: int) -> bool:
	var player := get_player()
	if player == null or player.attributes.get(attribute) < level:
		return false
	Story.set_flag(FLAG_UNDERSTOOD)
	return true

## Faith's hint lets anyone understand her, no attribute needed
func understand_from_hint() -> bool:
	Story.set_flag(FLAG_UNDERSTOOD)
	return true

func is_carrying_baby() -> bool:
	return Story.is_set(FLAG_CARRYING)

## Hands the baby back and pays the reward. Returns true for dialogue.
func return_baby() -> bool:
	if not is_carrying_baby():
		return false
	GameState.set_flag(String(FLAG_CARRYING), false)
	Story.set_flag(FLAG_RETURNED)
	Story.set_flag(FLAG_UNDERSTOOD)
	var player := get_player()
	if player != null and reward_item != null:
		player.inventory.add(reward_item, reward_amount)
	_refresh_look()
	return true

func reward_text() -> String:
	if reward_item == null:
		return "nothing"
	return reward_item.display_name if reward_amount <= 1 else "%s x%d" % [reward_item.display_name, reward_amount]

# ---------- Angry ----------

func take_hit(other_hitbox: Hitbox) -> void:
	if _dead:
		return
	stats.vitality -= other_hitbox.damage
	velocity = other_hitbox.knockback_direction * other_hitbox.knockback_amount
	_hit_stun = 0.25
	_play(&"hurt")
	if not _angry:
		Story.set_flag(FLAG_ANGRY) # she never forgives you
		_become_angry()

func _become_angry() -> void:
	_angry = true
	_player_in_range = false
	prompt.hide()
	hitbox.monitorable = true
	_refresh_look()

func _chase(delta: float) -> void:
	var player := get_player()
	if player == null or not is_player_in_range():
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
		_play(&"angry")
		return
	velocity = global_position.direction_to(player.global_position) * chase_speed
	hitbox.knockback_direction = global_position.direction_to(player.global_position)
	_play(&"hop")
	# A hurtbox only notices a hitbox when they first touch, so blink the hitbox to bump again
	_attack_timer -= delta
	if _attack_timer <= 0.0 and global_position.distance_to(player.global_position) < 24.0:
		_attack_timer = attack_interval
		_rebump()

func _rebump() -> void:
	hitbox.set_deferred("monitorable", false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	if _angry and not _dead:
		hitbox.monitorable = true

## Used by Player.is_in_combat(): a calm mother never counts as combat
func is_player_in_range() -> bool:
	if not _angry:
		return false
	var player := get_player()
	return player != null and global_position.distance_to(player.global_position) < aggro_range

func die() -> void:
	if _dead:
		return
	_dead = true
	Story.set_flag(FLAG_DEAD)
	var player := get_player()
	if player:
		player.gain_experience(experience_reward)
	if loot != null:
		loot.drop(global_position, get_parent())
	queue_free()

# ---------- Helpers ----------

func get_player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

## "?" while worried, baby beside her once returned
func _refresh_look() -> void:
	var returned := Story.is_set(FLAG_RETURNED)
	if question_mark != null:
		question_mark.visible = not _angry and not returned
	if baby != null:
		baby.visible = returned and not _angry

func _play(anim: StringName) -> void:
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(anim) and sprite.animation != anim:
		sprite.play(anim)
