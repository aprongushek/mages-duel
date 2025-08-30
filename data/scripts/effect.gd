class_name Effect
extends Area2D

const POSITION_MARGIN: float = 5.0

const FX_EXPLOSION = preload("res://data/elements/fx_explosion.tscn")
const FX_ORB = preload("res://data/elements/fx_orb.tscn")
const FX_RING = preload("res://data/elements/fx_ring.tscn")
const FX_CONTRACTION = preload("res://data/elements/fx_contraction.tscn")

const COLOR_MISTAKE = Color(0.1, 0.1, 0.1, 0.8)
const COLOR_PROJECTILE_WEAK = Color(1.0, 1.0, 0.0, 1.0)
const COLOR_PROJECTILE_MEDUUM = Color(1.0, 0.5, 0.0, 1.0)
const COLOR_PROJECTILE_STRONG = Color(1.0, 0.0, 0.0, 1.0)
const COLOR_AREA_WEAK = Color(0.0, 0.7, 1.0, 0.7)
const COLOR_AREA_MEDIUM = Color(0.0, 0.4, 0.55, 0.7)
const COLOR_AREA_STRONG = Color(0.0, 0.3, 1.0, 0.7)
const COLOR_SHIELD = Color(0.9, 0.8, 0.7, 1.0)
const COLOR_HEAL = Color(1.0, 0.6, 0.9, 1.0)
const COLOR_HASTE = Color(0.55, 0.0, 1.0, 1.0)
const COLOR_SLOW = Color(0.0, 1.0, 0.0, 1.0)

var collision_shape
var shape

var target_position: Vector2
var explosion = FX_EXPLOSION.instantiate()
var orb = FX_ORB.instantiate()
var ring = FX_RING.instantiate()
var contraction = FX_CONTRACTION.instantiate()

var is_entered_body: bool = false

func _move(delta: float) -> void:
	pass

func _apply_effect(body: Node) -> void:
	pass

func _init(initial_coords: Vector2, initial_target_position: Vector2):
	position = initial_coords
	target_position = initial_target_position

func _ready() -> void:
	EventBus.connect("game_hidden", _on_game_hidden)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	collision_shape = CollisionShape2D.new()
	shape = CircleShape2D.new()
	shape.radius = 1.0
	collision_shape.shape = shape
	add_child(collision_shape)

func _process(delta: float) -> void:
	_move(delta)

func _on_body_entered(body: Node):
	if (body is CharacterBody2D) and !is_entered_body:
		_apply_effect(body)
		is_entered_body = true
	
func _on_area_entered(area: Node):
	pass
	
func _on_game_hidden():
	queue_free()
	
func _exit_tree():
	shape = null
	collision_shape = null

#---------------СНАРЯДЫ---------------#

class ProjectileWeak extends Effect:
	const RADIUS: float = 5.0
	
	var speed: float = 800.0
	var color: Color = COLOR_PROJECTILE_WEAK
	var damage: float = 10.1
	var is_hit: bool = false
	
	func hit() -> void:
		speed = 0.0
		is_hit = true
		if orb:
			orb.queue_free()
		add_child(explosion)

	func _move(delta: float) -> void:
		var direction: Vector2 = (target_position - position).normalized()
		position += direction * speed * delta
		if !is_hit:
			orb.get_node("CPUParticles2D").gravity = - direction
			if (target_position - position).length() < POSITION_MARGIN:
				hit()

	func _apply_effect(body: Node) -> void:
		if !is_hit and body.has_method("take_damage"):
			body.take_damage(damage)
		hit()

	func _ready() -> void:
		super._ready()  
		collision_shape.shape.radius = RADIUS
		explosion.get_node("CPUParticles2D").color = color
		explosion.get_node("CPUParticles2D").scale_amount_min = 2.0
		explosion.get_node("CPUParticles2D").scale_amount_max = 4.0
		explosion.get_node("CPUParticles2D").initial_velocity_min = 100.0
		explosion.get_node("CPUParticles2D").initial_velocity_max = 110.0
		explosion.get_node("CPUParticles2D").emitting = true
		orb.get_node("CPUParticles2D").color = color
		add_child(orb) 
		
	func _process(delta: float) -> void:
		super._process(delta)
		if is_hit:
			await explosion.get_node("CPUParticles2D").finished
			explosion.queue_free()
			queue_free()

class ProjectileMedium extends ProjectileWeak:
	func _ready() -> void:
		color = COLOR_PROJECTILE_MEDUUM
		damage = 20.1
		super._ready()  

class ProjectileStrong extends ProjectileWeak:
	func _ready() -> void:
		color = COLOR_PROJECTILE_STRONG
		damage = 50.1
		super._ready()  

#-----------УРОН_ПО_ПЛОЩАДИ-----------#

class AreaWeak extends Effect:
	var radius: float = 65.0
	
	var damage: float = 5.1
	var color: Color = COLOR_AREA_WEAK

	func _move(delta: float) -> void:
		pass

	func _apply_effect(body: Node) -> void:
		if body.has_method("take_damage"):
			body.take_damage(damage)
	
	func _add_explosion() -> void:
		explosion.get_node("CPUParticles2D").color = color
		explosion.get_node("CPUParticles2D").lifetime = 1.5
		explosion.get_node("CPUParticles2D").amount = 40
		explosion.get_node("CPUParticles2D").scale_amount_min = 8.0
		explosion.get_node("CPUParticles2D").scale_amount_max = 12.0
		var curve = Curve.new()
		curve.add_point(Vector2(0.0, 1.0))
		curve.add_point(Vector2(0.8, 0.7))
		curve.add_point(Vector2(1.0, 0.2))
		explosion.get_node("CPUParticles2D").scale_amount_curve = curve
		explosion.get_node("CPUParticles2D").angular_velocity_min = 60.0
		explosion.get_node("CPUParticles2D").angular_velocity_max = 120.0
		explosion.get_node("CPUParticles2D").initial_velocity_min = 100.0
		explosion.get_node("CPUParticles2D").initial_velocity_max = 110.0
		explosion.get_node("CPUParticles2D").emitting = true
		add_child(explosion)
	
	func _init(initial_target_position: Vector2):
		super._init(initial_target_position, initial_target_position)

	func _ready() -> void:
		super._ready()  
		collision_shape.shape.radius = radius 
		_add_explosion()
		
	func _process(delta: float) -> void:
		super._process(delta)
		radius += 90.0 * delta
		collision_shape.shape.radius = radius
		await explosion.get_node("CPUParticles2D").finished
		explosion.queue_free()
		queue_free()
	

class AreaMedium extends AreaWeak:
	func _ready() -> void:
		color = COLOR_AREA_MEDIUM
		damage = 10.1
		super._ready()

class AreaStrong extends AreaWeak:
	func _ready() -> void:
		color = COLOR_AREA_STRONG
		damage = 30.1
		super._ready()

#-----------------ЩИТ-----------------#

class Shield extends Effect:
	const RADIUS: float = 90.0
	const LIFE_TIME: float = 20.0
	
	var life_timer: float = 0.0
	var target: Node
	var color: Color = COLOR_SHIELD
	var is_destroyed: bool = false

	func _move(delta: float) -> void:
		position = target.position

	func _apply_effect(body: Node) -> void:
		if target is Character:
			if target.is_shield_on:
				explosion.get_node("CPUParticles2D").restart()
				is_destroyed = true
			else:
				target.create_shield()
				life_timer = LIFE_TIME
			
	func _add_explosion() -> void:
		var sphere = CPUParticles2D.EMISSION_SHAPE_SPHERE
		explosion.get_node("CPUParticles2D").emission_shape = sphere
		explosion.get_node("CPUParticles2D").emission_sphere_radius = RADIUS 
		explosion.get_node("CPUParticles2D").color = color
		explosion.get_node("CPUParticles2D").lifetime = 0.5
		explosion.get_node("CPUParticles2D").amount = 15
		explosion.get_node("CPUParticles2D").scale_amount_min = 4.0
		explosion.get_node("CPUParticles2D").scale_amount_max = 8.0
		var curve = Curve.new()
		curve.add_point(Vector2(0.0, 1.0))
		curve.add_point(Vector2(0.8, 0.7))
		curve.add_point(Vector2(1.0, 0.2))
		explosion.get_node("CPUParticles2D").scale_amount_curve = curve
		explosion.get_node("CPUParticles2D").angular_velocity_min = 60.0
		explosion.get_node("CPUParticles2D").angular_velocity_max = 120.0
		explosion.get_node("CPUParticles2D").initial_velocity_min = 10.0
		explosion.get_node("CPUParticles2D").initial_velocity_max = 20.0
		explosion.get_node("CPUParticles2D").emitting = true
		add_child(explosion)

	func _init(initial_target: Node):
		super._init(initial_target.position, initial_target.position)
		target = initial_target
		
	func _ready() -> void:
		super._ready()
		collision_shape.shape.radius = RADIUS
		_add_explosion()
		ring.color = Color(color.r, color.g, color.b, 0.5)
		ring.get_node("CPUParticles2D").color = color
		ring.get_node("CPUParticles2D").emitting = false
		add_child(ring)
		
	func _process(delta: float) -> void:
		super._process(delta)
		if life_timer > 0.0:
			life_timer -= 1.0 * delta
			if life_timer < 0.0:
				_on_area_entered(target)
		if ring.color.a < 0.5:
			ring.color.a += 2.0 * delta
		else:
			collision_shape.shape.radius = RADIUS
			ring.color.a = 0.5
			ring.get_node("CPUParticles2D").emitting = true
		if is_destroyed:
			if ring.color.a >= 0.5:
				ring.color.a -= 2.0 * delta
			else:
				ring.color.a = 0.0;
			await explosion.get_node("CPUParticles2D").finished
			explosion.queue_free()
			ring.queue_free()
			queue_free()
		
	func _on_area_entered(area: Node):
		if area is Shield:
			life_timer = LIFE_TIME
		if (area is Character or 
				!((area is Haste) or 
				(area is Heal) or 
				(area is Shield))):
			if target is Character:
				target.destroy_shield()
			explosion.get_node("CPUParticles2D").restart()
			is_destroyed = true
			if area.has_method("hit"):
				area.hit()

#---------------ЛЕЧЕНИЕ---------------#

class Heal extends Effect:
	const HEAL_AMOUNT:float = 20.1
	
	var target: Node
	var color: Color = COLOR_HEAL

	func _move(delta: float) -> void:
		position = target.position

	func _apply_effect(body: Node) -> void:
		if target is Character:
			target.heal(HEAL_AMOUNT)
		queue_free()

	func _init(initial_target: Node):
		super._init(initial_target.position, initial_target.position)
		target = initial_target

	func _ready() -> void:
		contraction.get_node("CPUParticles2D").color = color
		contraction.get_node("CPUParticles2D").emitting = true
		add_child(contraction)
	
	func _process(delta: float) -> void:
		super._process(delta)
		await contraction.get_node("CPUParticles2D").finished
		if !is_entered_body:
			_apply_effect(target)
		is_entered_body = true
		contraction.queue_free()
		queue_free()
		
	func _on_body_entered(body: Node):
		pass

#---------УСКОРЕНИЕ/ЗАМЕДЛЕНИЕ--------#

class Haste extends Heal:
	const HASTE_AMOUNT:float = 100.0

	func _apply_effect(body: Node) -> void:
		if target is Character:
			target.change_speed(HASTE_AMOUNT)

	func _ready() -> void:
		color = COLOR_HASTE
		super._ready()

class Slow extends ProjectileWeak:
	const SLOW_AMOUNT:float = -200.0

	func _apply_effect(body: Node) -> void:
		if !is_hit and body.has_method("change_speed"):
			body.change_speed(SLOW_AMOUNT)
		hit()

	func _ready() -> void:
		color = COLOR_SLOW
		super._ready()
