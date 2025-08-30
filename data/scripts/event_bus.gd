extends Node

signal started_drawing_symbol()
signal ended_drawing_symbol(symbol: int, actor: Character)
signal create_effect(symbol: int, actor: Character, target: Vector2)
signal health_changed(actor: Character)
signal character_died(actor: Character)
signal allow_action()
signal menu()
signal reload_game()
signal game_hidden()
