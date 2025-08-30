extends Node

const SAVES_PATH = "user://GestureGame.save"
const N_PATTERNS: int = 10
const DIFICULTY_START: float = 0.1
const DIFICULTY_STEP: float = 0.1

var high_score: int = 0
var score: int = 0
var dificulty: float = DIFICULTY_START
var start_time: float
var end_time: float
var gesture_attempts: float = 0.0
var gesture_failures: float = 0.0
var hp_left: float

func calculate_score():
	var time: float = (end_time - start_time) / 60000.0
	var gesture_successes = gesture_attempts - gesture_failures
	var accuracy: float = gesture_successes / gesture_attempts
	score += hp_left * dificulty * accuracy / time
	if score == 0:
		score = 1

func load_high_score():
	if FileAccess.file_exists(SAVES_PATH):
		var file = FileAccess.open(SAVES_PATH, FileAccess.READ)
		high_score = file.get_32()
		file.close()
		
func save_high_score():
	var file = FileAccess.open(SAVES_PATH, FileAccess.WRITE)
	file.store_32(high_score)
	file.close()
