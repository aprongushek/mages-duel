class_name Enemy
extends Character

const AI_IDLE: int = 0
const AI_CASTING: int = 1
const AI_AIMING: int = 2

const MISTAKE_MULTIPLIER: float = 0.5
const MISTAKE_MARGIN: float = 0.2
const CHANGE_DIRECTION_TIME: float = 1.0
const CHANGE_TARGET_TIME: float = 3.0
const IDLE_TIME: float = 5.0
const AIMING_TIME: float = 1.5
const TIME_MARGIN: float = 0.25
const ACCURACY_MULTIPLIER: float = 200.0

var ai_state: int = AI_IDLE
var symbol: int = -1

var player
var direction: Vector2 = Vector2(-1.0, 0.0)
var direction_timer: float = 0.0
var target: Vector2 = Vector2(320.0, 360.0)
var target_margin: Vector2 = Vector2(0.0, 0.0)
var target_timer: float = 0.0
var ai_timer: float = 0.65

var is_player_lost: bool = false

func try_to_cast() -> int:
	var mistake: float = ((1.0 - Global.dificulty) * 
			MISTAKE_MULTIPLIER + MISTAKE_MARGIN)
	if randf_range(0.0, 1.0) > mistake:
		return randi_range(0, Global.N_PATTERNS - 1)
	else:
		return -1;

func change_target_margin() -> void:
	var left_right = randf_range(-1.0, 1.0)
	var up_down = randf_range(-1.0, 1.0)
	target_margin = (Vector2(left_right, up_down).normalized() * 
			(1.0 - Global.dificulty) * ACCURACY_MULTIPLIER)

func get_time_limit(default: float) -> float:
	return (default * (1.0 - Global.dificulty) + 
			TIME_MARGIN * randf_range(1.0, 2.0))
			
func clock(delta: float):
	direction_timer -= 1.0 * delta;
	target_timer -= 1.0 * delta;
	ai_timer -= 1.0 * delta

func _ready() -> void:
	super._ready()
	EventBus.connect("character_died", _on_character_died)
	facing_dir = Vector2.LEFT
	player = get_parent().get_node_or_null("player") as Player
	change_target_margin()
	$turret.stop()

func _on_character_died(actor: Character):
	if actor is Player:
		is_player_lost = true

func _physics_process(delta: float) -> void:
	if !is_active:
		return
	elif !is_alive:
		return
	# направление прицеливания
	target = player.position + target_margin
	var to_target: Vector2 = (target - position).normalized()
	var target_angle: float = facing_dir.angle_to(to_target)
	var rotation_speed: float = 1.0  # Скорость поворота (рад/сек)
	var current_angle = move_toward(0.0, target_angle, rotation_speed * delta)
	facing_dir = facing_dir.rotated(current_angle).normalized()
	$turret.rotation = -facing_dir.angle_to(Vector2.RIGHT)
	# движение
	target_angle = -direction.angle_to(Vector2.RIGHT)
	$body.rotation = lerp_angle(
			$body.rotation, target_angle, 
			rotation_speed * 13.0 * delta,)
	velocity = direction * speed
	move_and_slide()
	mistake.position = facing_dir * 60.0
	orb.position = facing_dir * 60.0

func _process(delta: float) -> void:
	if !is_alive:
		return
	super._process(delta)
	clock(delta)
	# смена направления движения
	if direction_timer < 0.0:
		direction = Vector2(
				randi_range(-1.0, 1.0), 
				randi_range(-1.0, 1.0)).normalized()
		direction_timer = get_time_limit(CHANGE_DIRECTION_TIME)
		if direction == Vector2.ZERO:
			$body.pause()
		else:
			$body.play("moving")
	# смена цели (в окрестности позиции игрока)
	if target_timer < 0.0:
		change_target_margin()
		target_timer = get_time_limit(CHANGE_TARGET_TIME)
	# искусственный интеллект противника
	if ai_timer < 0.0:
		ai_timer = 0.0
	match ai_state:
		AI_IDLE:
			if (ai_timer == 0.0) and !is_player_lost:
				ai_state = AI_CASTING
		AI_CASTING:
			symbol = try_to_cast()
			EventBus.emit_signal("ended_drawing_symbol", symbol, self)
			if symbol != -1:
				ai_state = AI_AIMING
				ai_timer = get_time_limit(AIMING_TIME)
			else:
				$turret.play("firing")
				ai_state = AI_IDLE
				ai_timer = get_time_limit(IDLE_TIME)
		AI_AIMING:
			if ai_timer == 0.0:
				ai_state = AI_IDLE
				$turret.play("firing")
				EventBus.emit_signal("create_effect", symbol, self, target) 
				symbol = -1
				ai_timer = get_time_limit(IDLE_TIME)
