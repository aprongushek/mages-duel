extends Node2D

var point_count: int = 50
var ring_radius: float = 120.0

func _ready() -> void:
	var points = PackedVector2Array()
	var normals = PackedVector2Array()	
	for i in range(point_count):
		var angle = i * (2 * PI / point_count)
		var point = Vector2(cos(angle), sin(angle)) * ring_radius
		points.append(point)
		normals.append(-Vector2(-cos(angle), -sin(angle)))  # Нормали теперь смотрят ВНУТРЬ
	
	$CPUParticles2D.local_coords = true
	$CPUParticles2D.set_emission_points(points)
	$CPUParticles2D.set_emission_normals(normals)
	$CPUParticles2D.amount = 25
	$CPUParticles2D.lifetime = 0.3
	$CPUParticles2D.direction = Vector2(-1.0, 0.0)
	$CPUParticles2D.spread = 0.0
	$CPUParticles2D.initial_velocity_min = 230.0
	$CPUParticles2D.initial_velocity_max = 230.0
	$CPUParticles2D.gravity = Vector2(0.0, 0.0)
