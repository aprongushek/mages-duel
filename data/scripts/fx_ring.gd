extends Node2D

var point_count: int = 50
var ring_radius: float = 90.0
var color: Color = Color(1.0, 1.0, 1.0, 1.0)

func _ready() -> void:
	var points = PackedVector2Array()
	var normals = PackedVector2Array()	
	for i in range(point_count):
		var angle = i * (2 * PI / point_count)
		var point = Vector2(cos(angle), sin(angle)) * ring_radius
		points.append(point)
		normals.append(Vector2(cos(angle), sin(angle)))
	
	$CPUParticles2D.local_coords = true
	$CPUParticles2D.set_emission_points(points)
	$CPUParticles2D.set_emission_normals(normals)
	$CPUParticles2D.amount = 25
	$CPUParticles2D.lifetime = 1.0
	$CPUParticles2D.direction = Vector2(1, 0)
	$CPUParticles2D.spread = 360
	$CPUParticles2D.gravity = Vector2(0, 0)
	
func _process(delta: float) -> void:
	queue_redraw()

func _draw():   
	draw_circle(Vector2(0, 0), ring_radius, color)
