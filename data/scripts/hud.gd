extends Node2D

const HUD_SHADOW_STEP = 1.7 
const HUD_STATE_GAME_ON: int = -1
const HUD_STATE_WIN: int = 0
const HUD_STATE_LOSE: int = 1
const HUD_STATE_CONTINUE: int = 2
const HUD_STATE_EXIT: int = 3

var is_game_hidden: bool = false
var bar_to_health_ratio: float
var hud_state: int = HUD_STATE_GAME_ON
var shadow_transparency: float = 1.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	EventBus.connect("health_changed", _on_health_changed)
	EventBus.connect("character_died", _on_character_died)
	EventBus.connect("game_hidden", _on_game_hidden)
	$hp_bar_enemy/bar.color = Color(1.0, 0.0, 0.0, 0.8)
	$hp_bar_player/bar.color = Color(0.0, 0.0, 1.0, 0.8)
	bar_to_health_ratio = $hp_bar_enemy/bar.size.x / Character.MAX_HEALTH
	$post_game.hide()
	$post_game/new_record.hide()

func _on_character_died(actor: Character):
	if actor is Player:
		hud_state = HUD_STATE_LOSE
		$post_game/label_win.hide()
		$post_game/label_continue.text = "НАЧАТЬ СНАЧАЛА"
	else:
		hud_state = HUD_STATE_WIN
		$post_game/label_lose.hide()
		Global.calculate_score()
		if Global.score > Global.high_score:
			Global.high_score = Global.score
			$post_game/new_record.show()
	$post_game/high_score.text = str(Global.high_score)
	$post_game/current_score.text = str(Global.score)

func _on_game_hidden():
	is_game_hidden = true

func _on_health_changed(target: Character):
	var bar
	if target is Player:
		bar = $hp_bar_player/bar
	else:
		bar = $hp_bar_enemy/bar
	bar.size.x = bar_to_health_ratio * target.health
	bar.size.x = bar_to_health_ratio * target.health

func _process(delta: float) -> void:
	match hud_state:
		HUD_STATE_WIN, HUD_STATE_LOSE:
			if !is_game_hidden:
				return
			$post_game.show()
			shadow_transparency = move_toward(
					shadow_transparency, 0.0, 
					HUD_SHADOW_STEP * delta * 0.3,)
			$post_game/shadow.color.a = shadow_transparency
			if shadow_transparency <= 0.05:
				$post_game/shadow.hide()
		HUD_STATE_CONTINUE:
			$post_game/shadow.show()
			shadow_transparency = move_toward(
					shadow_transparency, 1.0, 
					HUD_SHADOW_STEP * delta * 0.1,)
			$post_game/shadow.color.a = shadow_transparency
			if shadow_transparency >= 1.0:
				Global.dificulty += Global.DIFICULTY_STEP
				EventBus.emit_signal("reload_game")
		HUD_STATE_EXIT:
			shadow_transparency = move_toward(
					shadow_transparency, 1.0, 
					HUD_SHADOW_STEP * delta,)
			$post_game/shadow.color.a = shadow_transparency
			if shadow_transparency >= 1.0:
				EventBus.emit_signal("menu")
				Global.dificulty = Global.DIFICULTY_START
				Global.score = 0

func _on_exit_button_down() -> void:
	hud_state = HUD_STATE_EXIT


func _on_contine_button_down() -> void:
	hud_state = HUD_STATE_CONTINUE
