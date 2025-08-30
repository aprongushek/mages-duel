extends Node2D

const UI_DEFAULT = 0
const UI_START = 1
const UI_EXIT = 2
const HUD_SHADOW_STEP = 1.7 

var ui_state = UI_DEFAULT
var shadow_transparency = 1.0

func _ready() -> void:
	Global.load_high_score()
	$high_score.text = str(Global.high_score)
	$shadow.show()

func _process(delta: float) -> void:
	match ui_state:
		UI_DEFAULT:
			shadow_transparency = move_toward(
					shadow_transparency, 0.0, 
					HUD_SHADOW_STEP * delta * 0.3,)
			$shadow.color.a = shadow_transparency
			if shadow_transparency <= 0.05:
				$shadow.hide()
		UI_START:
			shadow_transparency = move_toward(
					shadow_transparency, 1.0, 
					HUD_SHADOW_STEP * delta * 0.3,)
			$shadow.color.a = shadow_transparency
			if shadow_transparency >= 1.0:
				get_tree().change_scene_to_file("res://data/elements/game.tscn")
		UI_EXIT:
			shadow_transparency = move_toward(
					shadow_transparency, 1.0, 
					HUD_SHADOW_STEP * delta * 0.3,)
			$shadow.color.a = shadow_transparency
			if shadow_transparency >= 1.0:
				Global.save_high_score()
				get_tree().quit()

func _on_start_button_down() -> void:
	$shadow.show()
	ui_state = UI_START


func _on_exit_button_down() -> void:
	$shadow.show()
	ui_state = UI_EXIT
