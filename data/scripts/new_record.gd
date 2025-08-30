extends Label

var time = 0.0
var amplitude = Vector2(0.0002, 0.0002)  # X и Y колебания
var speed = Vector2(3.0, 3.0)
var rotation_speed = 1.0           # Скорость вращения

func _process(delta):
	if visible:
		time += delta
		var offset_x = sin(time * speed.x) * amplitude.x
		var offset_y = sin(time * speed.y) * amplitude.y
		scale += Vector2(offset_x, offset_y)
