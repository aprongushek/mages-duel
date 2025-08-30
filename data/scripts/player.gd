class_name Player
extends Character

const LINE_STEP = 10.0 # задержка "сбора" точек

var direction: Vector2 = Vector2.RIGHT
var last_point: Vector2
var is_drawing: float = false
var is_enemy_died: bool = false
var symbol: int = -1

func _ready() -> void:
	super._ready()
	EventBus.connect("character_died", _on_character_died)
	$turret.stop()
	
func _on_character_died(actor: Character):
	if actor is Enemy:
		Global.hp_left = health
		is_enemy_died = true

func _physics_process(delta: float) -> void:
	if !is_active:
		return
	elif !is_alive:
		return
	$turret.rotation = -facing_dir.angle_to(Vector2.RIGHT)
	direction.x = Input.get_axis("move_left", "move_right")
	direction.y = Input.get_axis("move_up", "move_down")
	var target_angle = -direction.angle_to(Vector2.RIGHT)
	if direction != Vector2.ZERO:
		$body.rotation = lerp_angle($body.rotation, target_angle, 13.0 * delta)
		$body.play("moving")
	else:
		$body.pause()
	velocity = direction.normalized() * speed
	move_and_slide()
	mistake.position = facing_dir * 60.0
	orb.position = facing_dir * 60.0

func _process(delta: float) -> void:
	if !is_alive:
		return
	super._process(delta)
	# обработка ввода кривой с мыши
	var mouse_pos = get_viewport().get_mouse_position()
	if is_enemy_died:
		facing_dir = (mouse_pos - position).normalized()
		$turret.rotation = -facing_dir.angle_to(Vector2.RIGHT)
	elif is_drawing:
		# кнопка зажата - начинаем "собирать" координаты точек
		if last_point.distance_to(mouse_pos) > LINE_STEP:
			# собираем точки только спустя некоторый промежуток,
			# чтобы точек было не так много
			$gestures.add_point(mouse_pos)
			last_point = mouse_pos
			
		if Input.is_action_just_released("draw"):
			# кнопка отпущена - сохраняем последнюю точку 
			# и начинам сравнивать кривую
			is_drawing = false
			$gestures.add_point(mouse_pos)
			symbol = $gestures.compare()
			$gestures.clear_points()
			Global.gesture_attempts += 1.0 
			if symbol == -1:
				$turret.play("firing")
				Global.gesture_failures += 1.0 
			
			# посылаем сигнал о завершении рисования 
			# и передаем идентификатор нарисованного символа
			EventBus.emit_signal("ended_drawing_symbol", symbol, self)
	else:
		facing_dir = (mouse_pos - position).normalized()
		$turret.rotation = -facing_dir.angle_to(Vector2.RIGHT)
		if Input.is_action_just_pressed("draw"):
			# посылаем сигнал о начале рисования 
			# и меняем внутреннее состояние на "сбор точек"
			EventBus.emit_signal("started_drawing_symbol") 
			is_drawing = true
			$gestures.add_point(mouse_pos)
		if Input.is_action_just_pressed("shoot"):
			# посылаем сигнал о создании эффекта
			if symbol != -1:
				$turret.play("firing")
			EventBus.emit_signal("create_effect", symbol, self, mouse_pos) 
			symbol = -1
