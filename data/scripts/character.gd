class_name Character
extends CharacterBody2D

const FX_EXPLOSION = preload("res://data/elements/fx_explosion.tscn")
const FX_ORB = preload("res://data/elements/fx_orb.tscn")

const MAX_HEALTH: float = 100.0
const IMMUNE_TIME: float = 0.05
const DEFAULT_SPEED: float = 500.0
const MIN_SPEED: float = 100.0
const MAX_SPEED: float = 700.0
const CHANGE_SPEED_TIME: float = 10.0

var collision_shape
var shape
var mistake = FX_EXPLOSION.instantiate()
var orb = FX_ORB.instantiate()

var facing_dir: Vector2 = Vector2.RIGHT # направление прицеливания персонажа

var is_active = false
var health: float = MAX_HEALTH # здоровье персонажа
var is_alive = true
var is_shield_on: bool = false # флаг наличия щита
var immune_timer:float  = 0.0
var speed: float = DEFAULT_SPEED # скорость персонажа
var change_speed_timer:float = 0.0

func add_effect_mistake():
	mistake.get_node("CPUParticles2D").local_coords = true
	mistake.get_node("CPUParticles2D").color = Effect.COLOR_MISTAKE
	mistake.get_node("CPUParticles2D").lifetime = 0.7
	mistake.get_node("CPUParticles2D").amount = 8
	mistake.get_node("CPUParticles2D").scale_amount_min = 4.0
	mistake.get_node("CPUParticles2D").scale_amount_max = 6.0
	mistake.get_node("CPUParticles2D").angular_velocity_min = 60.0
	mistake.get_node("CPUParticles2D").angular_velocity_max = 120.0
	mistake.get_node("CPUParticles2D").initial_velocity_min = 70.0
	mistake.get_node("CPUParticles2D").initial_velocity_max = 90.0
	mistake.get_node("CPUParticles2D").emitting = false
	add_child(mistake)
	
func add_effect_orb():
	orb.get_node("CPUParticles2D").local_coords = true
	orb.get_node("CPUParticles2D").emitting = false
	add_child(orb)

func take_damage(damage_amount: float) -> void:
	health -= damage_amount;
	if health < 0.0:
		health = 0.0
		is_alive = false
		Global.end_time = Time.get_ticks_msec()
		EventBus.emit_signal("character_died", self)
		mistake.position = Vector2.ZERO
		mistake.get_node("CPUParticles2D").color = Color(1.0, 0.7, 0.0, 1.0)
		mistake.get_node("CPUParticles2D").lifetime = 3.0
		mistake.get_node("CPUParticles2D").amount = 40
		mistake.get_node("CPUParticles2D").scale_amount_min = 10.0
		mistake.get_node("CPUParticles2D").scale_amount_max = 20.0
		mistake.get_node("CPUParticles2D").angular_velocity_min = 60.0
		mistake.get_node("CPUParticles2D").angular_velocity_max = 120.0
		mistake.get_node("CPUParticles2D").initial_velocity_min = 150.0
		mistake.get_node("CPUParticles2D").initial_velocity_max = 170.0
		mistake.get_node("CPUParticles2D").hue_variation_min = -0.5
		mistake.get_node("CPUParticles2D").hue_variation_max = 0.5
		mistake.get_node("CPUParticles2D").restart()
		get_node("turret").hide()
		orb.position = Vector2.ZERO
		orb.get_node("CPUParticles2D").color = Effect.COLOR_MISTAKE
		orb.get_node("CPUParticles2D").lifetime = 2.0
		orb.get_node("CPUParticles2D").angular_velocity_min = 40.0
		orb.get_node("CPUParticles2D").angular_velocity_max = 80.0
		orb.get_node("CPUParticles2D").initial_velocity_min = 20.0
		orb.get_node("CPUParticles2D").initial_velocity_max = 30.0
		orb.get_node("CPUParticles2D").scale_amount_min = 6.0
		orb.get_node("CPUParticles2D").scale_amount_max = 10.0
		orb.get_node("CPUParticles2D").emitting = true
	EventBus.emit_signal("health_changed", self)
		
func heal(heal_amount: float) -> void:
	health += heal_amount;
	if health > MAX_HEALTH:
		health = MAX_HEALTH
	EventBus.emit_signal("health_changed", self)
	
func create_shield() -> void:
	is_shield_on = true
	
func destroy_shield() -> void:
	immune_timer = IMMUNE_TIME
	
func change_speed(delta_speed: float):
	if (delta_speed < 0.0) and is_shield_on:
		destroy_shield()
		return
	speed += delta_speed
	if speed < MIN_SPEED:
		speed = MIN_SPEED
	elif speed > MAX_SPEED:
		speed = MAX_SPEED
	change_speed_timer = CHANGE_SPEED_TIME
	
func _ready() -> void:
	EventBus.connect("allow_action", _on_allow_action)
	collision_shape = CollisionShape2D.new()
	shape = CircleShape2D.new()
	shape.radius = 47.0
	collision_shape.shape = shape
	add_child(collision_shape)
	add_effect_mistake()
	add_effect_orb()
	
func _on_allow_action() -> void:
	is_active = true

func _process(delta: float) -> void:
	if !is_active:
		return
	if change_speed_timer > 0.0:
		change_speed_timer -= 1.0 * delta
		if change_speed_timer < 0.0:
			change_speed_timer = 0.0
			speed = DEFAULT_SPEED
			
	if immune_timer > 0.0:
		immune_timer -= 1.0 * delta
		if immune_timer < 0.0:
			immune_timer = 0.0
			is_shield_on = false

func _exit_tree():
	shape = null
	collision_shape = null
