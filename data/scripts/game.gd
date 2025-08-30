extends Node2D

const FX_ORB = preload("res://data/elements/fx_orb.tscn")
var orb = FX_ORB.instantiate()

const SHADOW_TRANSPARECY = 0.5 # уровень прозрачности фона
const SHADOW_STEP = 1.7 # скорость плавного затенения фона
const LINE_STEP = 7.0  # минимальное расстояние между точками (чтобы избежать "мусора")

var is_drawing: bool = false
var is_unfading: bool = true
var is_fading: bool = false
var shadow_transparency: float = 1.0

func _ready() -> void:
	$shadow.color = Color(0.0, 0.0, 0.0, 1.0)
	# задаем функции реагирующие на прием сигналов
	EventBus.connect("started_drawing_symbol", _on_started_drawing_symbol)
	EventBus.connect("ended_drawing_symbol", _on_ended_drawing_symbol)
	EventBus.connect("create_effect", _on_create_effect)
	EventBus.connect("character_died", _on_character_died)
	EventBus.connect("reload_game", _on_reload_game)
	EventBus.connect("menu", _on_menu)
	# настройка  линии
	$symbol_line.width = 8  # толщина линии
	$symbol_line.default_color = Color(1.0, 1.0, 1.0, 1.0)
	$symbol_line.joint_mode = Line2D.LINE_JOINT_ROUND  
	$symbol_line.sharp_limit = 2.0  
	# настройка эффекта при рисовании
	orb.top_level = true
	orb.get_node("CPUParticles2D").color = Color(1.0, 1.0, 1.0, 1.0)
	orb.get_node("CPUParticles2D").emitting = false
	add_child(orb)

func _on_started_drawing_symbol() -> void:
	is_drawing = true
	
func _on_ended_drawing_symbol(symbol: int, actor: Character) -> void:
	if actor is Player:
		is_drawing = false
	var orb_shortcut = actor.orb.get_node("CPUParticles2D")
	match symbol:
		0: 
			orb_shortcut.color = Effect.COLOR_PROJECTILE_WEAK
		1: 
			orb_shortcut.color = Effect.COLOR_PROJECTILE_MEDUUM
		2: 
			orb_shortcut.color = Effect.COLOR_PROJECTILE_STRONG
		3: 
			orb_shortcut.color = Effect.COLOR_AREA_WEAK
		4: 
			orb_shortcut.color = Effect.COLOR_AREA_MEDIUM
		5: 
			orb_shortcut.color = Effect.COLOR_AREA_STRONG
		6: 
			orb_shortcut.color = Effect.COLOR_SHIELD
		7: 
			orb_shortcut.color = Effect.COLOR_HEAL
		8: 
			orb_shortcut.color = Effect.COLOR_HASTE
		9: 
			orb_shortcut.color = Effect.COLOR_SLOW
		_:
			orb_shortcut.emitting = false
			actor.mistake.get_node("CPUParticles2D").restart()
			return
	orb_shortcut.emitting = true

func _on_create_effect (symbol: int, actor: Character, target: Vector2):
	actor.orb.get_node("CPUParticles2D").emitting = false
	var projectile
	match symbol:
		0: projectile = Effect.ProjectileWeak.new(
				actor.position + actor.facing_dir * 100.0,
				target,)
		1: projectile = Effect.ProjectileMedium.new(
				actor.position + actor.facing_dir * 100.0,
				target,)
		2: projectile = Effect.ProjectileStrong.new(
				actor.position + actor.facing_dir * 100.0,
				target,)
		3: projectile = Effect.AreaWeak.new(target)
		4: projectile = Effect.AreaMedium.new(target)
		5: projectile = Effect.AreaStrong.new(target)
		6: projectile = Effect.Shield.new(actor)
		7: projectile = Effect.Heal.new(actor)
		8: projectile = Effect.Haste.new(actor)
		9: projectile = Effect.Slow.new(
				actor.position + actor.facing_dir * 100.0,
				target,)
		_: return
	add_child(projectile)

func _on_character_died(actor: Character):
	is_fading = true

func _on_reload_game():
	get_tree().reload_current_scene()
	
func _on_menu():
	get_tree().change_scene_to_file("res://data/elements/menu.tscn")

func _process(delta: float) -> void:
	if is_drawing:
		# затеняем фон
		shadow_transparency = move_toward(
				shadow_transparency, 
				SHADOW_TRANSPARECY, 
				SHADOW_STEP * delta,)
		$shadow.color.a = shadow_transparency
		
		# получаем координаты мыши
		var mouse_pos: Vector2 = get_viewport().get_mouse_position()
		orb.position = mouse_pos
		# если линия пустая, добавляем первую точку
		if $symbol_line.points.size() == 0:
			$symbol_line.add_point(mouse_pos)
			orb.get_node("CPUParticles2D").gravity = Vector2.ZERO
			orb.get_node("CPUParticles2D").emitting = true
			return
		# проверяем расстояние между последней точкой и текущей позицией мыши
		var last_point = $symbol_line.points[$symbol_line.points.size() - 1]
		if last_point.distance_to(mouse_pos) > LINE_STEP:
			$symbol_line.add_point(mouse_pos)
		orb.get_node("CPUParticles2D").gravity = mouse_pos - last_point
	elif is_unfading:
		shadow_transparency = move_toward(
				shadow_transparency, 0.0, 
				SHADOW_STEP * delta * 0.5,)
		$shadow.color.a = shadow_transparency
		if shadow_transparency <= 0.0:
			is_unfading = false
			EventBus.emit_signal("allow_action")
			Global.start_time = Time.get_ticks_msec()
	elif is_fading:
		shadow_transparency = move_toward(
				shadow_transparency, 1.0, 
				SHADOW_STEP * delta * 0.1,)
		$shadow.color.a = shadow_transparency
		if shadow_transparency >= 1.0:
			$shadow.hide()
			EventBus.emit_signal("game_hidden")
			
	else:
#		# осветляем фон
		shadow_transparency = move_toward(
				shadow_transparency, 0.0, 
				SHADOW_STEP * delta,)
		$shadow.color.a = shadow_transparency
		# удаляем все точки линии
		if $symbol_line.points.size() != 0:
			$symbol_line.clear_points()
		if orb.get_node("CPUParticles2D").emitting:
			orb.get_node("CPUParticles2D").emitting = false
