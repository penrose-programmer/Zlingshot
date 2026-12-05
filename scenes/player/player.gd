extends CharacterBody2D

# The hierarchal state machine and states
var hsm: LimboHSM
var default_state: LimboState
var launch_state: LimboState
var death_state: LimboState

# Variables defining several transitions
const LAUNCH: String = "Launch" # Default => Launch
const RELEASE: String = "Release" # Launch => Default
const DEATH: String = "Death" # ANY => Death
const RESPAWN: String = "Respawn" # Death => Normal

@export_category("Nodes")
@export var hitbox: Area2D
@export var visuals: Node2D
@export var launch_anchor: Node2D
@export var launch_arrow: Sprite2D
@export var cooldown_bar: TextureProgressBar
@export var launch_sfx: AudioStreamPlayer2D
@export var release_sfx: AudioStreamPlayer2D
@export var collide_sfx: AudioStreamPlayer2D
@export var win_sfx: AudioStreamPlayer2D
@export var camera: Camera2D
@export var death_particles: GPUParticles2D

@export_category("Params")
@export var launch_power: float = 3000.0
@export var cooldown_duration: float = 1.5
@export var gravity: float = 3000.0
@export var bounce_strength: float = 0.9
@export var normal_zoom: float = 0.15
@export var launch_zoom: float = 0.18

var cooldown_time: float = 0.0
var launch_dir: Vector2 = Vector2.UP
var launch_magnitude: float

var target_zoom: float

var mouse_start_pos: Vector2
var mouse_end_pos: Vector2

func _ready():
	_init_state_machine()
	hitbox.body_entered.connect(on_hitbox_body_entered)
	hitbox.area_entered.connect(on_hitbox_area_entered)
	
	target_zoom = normal_zoom

func _init_state_machine():
	hsm = LimboHSM.new()
	add_child(hsm)
	
	default_state = LimboState.new()
	default_state.call_on_update(default_update)
	hsm.add_child(default_state)
	
	launch_state = LimboState.new()
	launch_state.call_on_enter(launch_enter)
	launch_state.call_on_update(launch_update)
	launch_state.call_on_exit(launch_exit)
	hsm.add_child(launch_state)
	
	death_state = LimboState.new()
	death_state.call_on_enter(death_enter)
	hsm.add_child(death_state)
	
	hsm.add_transition(default_state, launch_state, LAUNCH)
	hsm.add_transition(launch_state, default_state, RELEASE)
	hsm.add_transition(hsm.ANYSTATE, death_state, DEATH)
	hsm.add_transition(death_state, default_state, RESPAWN)
	
	hsm.initial_state = default_state
	
	hsm.initialize(self)
	hsm.set_active(true)

func _process(delta: float) -> void:
	camera.zoom = lerp(camera.zoom, Vector2.ONE * target_zoom, 0.1)

func _unhandled_input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("launch") && cooldown_time <= 0:
		hsm.dispatch(LAUNCH)
		cooldown_time = cooldown_duration

func default_update(delta: float):
	velocity.y += gravity * delta
	var collision = move_and_collide(velocity * delta)
	if collision:
		velocity = velocity.bounce(collision.get_normal()) * bounce_strength
	
	cooldown_time -= delta
	cooldown_bar.value = cooldown_time / cooldown_duration

func launch_enter():
	Engine.time_scale = 0.25
	target_zoom = launch_zoom
	cooldown_bar.hide()
	launch_arrow.global_scale = Vector2.ZERO
	launch_arrow.show()
	launch_sfx.play()
	
	mouse_start_pos = get_viewport().get_mouse_position()

func launch_update(delta: float):
	velocity.y += gravity * delta
	var collision = move_and_collide(velocity * delta)
	if collision:
		velocity = velocity.bounce(collision.get_normal()) * bounce_strength
	
	launch_dir = (mouse_start_pos - get_viewport().get_mouse_position()).normalized()
	launch_anchor.look_at(global_position + launch_dir)
	
	launch_magnitude = (mouse_start_pos - get_viewport().get_mouse_position()).length() / 256
	launch_arrow.global_scale = (Vector2.ONE * launch_magnitude).clamp(Vector2.ZERO, Vector2.ONE)
	launch_arrow.position.x = absf(launch_magnitude * 256)
	launch_arrow.position.x = clampf(launch_arrow.position.x, 0, 256)
	
	if Input.is_action_just_released("launch"):
		hsm.dispatch(RELEASE)

func launch_exit():
	mouse_end_pos = get_viewport().get_mouse_position()
	launch_dir = (mouse_start_pos - mouse_end_pos).normalized()
	launch_magnitude = (mouse_start_pos - get_viewport().get_mouse_position()).length() / 256
	
	Engine.time_scale = 1.0
	target_zoom = normal_zoom
	velocity = launch_dir * launch_power * clampf(launch_magnitude, 0.0, 1.0)
	cooldown_bar.show()
	launch_arrow.global_scale = Vector2.ZERO
	launch_arrow.hide()
	release_sfx.play()

func death_enter() -> void:
	Engine.time_scale = 1.0
	death_particles.restart()
	visuals.hide()
	
	await get_tree().create_timer(0.5).timeout
	
	GameManager.player_death.emit()

func on_hitbox_body_entered(body: Node2D):
	if body.is_in_group("goal"):
		GameManager.level_complete.emit()
		win_sfx.play()
	else:
		collide_sfx.play()

func on_hitbox_area_entered(area: Area2D):
	if area.is_in_group("hazard"):
		hsm.dispatch(DEATH)
