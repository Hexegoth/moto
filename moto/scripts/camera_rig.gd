extends Node3D
class_name CameraRig
## Camara en tercera persona con colision real contra el mundo.
## - Rayo pivot -> camara: si choca con arboles/piedras/muros, el brazo se acorta
##   (la camara nunca atraviesa objetos).
## - Limite de altura sobre el terreno (world.get_height) para no meterse bajo la llanura.
## - El jugador y la moto se excluyen del rayo (la camara no se engancha a ellos).
## Raton orbita (yaw/pitch); seguimiento suave del objetivo (jugador o moto).

var target: Node3D = null
var yaw: float = 0.0
var pitch: float = -0.32
var distance: float = 7.5
var follow_height: float = 1.7
var follow_smooth: float = 8.0
var mouse_sensitivity: float = 0.0032
var zoom_factor: float = 1.0 # zoom de usuario con la rueda del raton (0.55 = cerca, 1.6 = lejos)
var collision_margin: float = 0.35
var min_distance: float = 0.9
var ground_margin: float = 0.45

var camera: Camera3D
var world: WorldGenerator = null
var _exclusions: Array[RID] = []

func _ready() -> void:
	# YXZ: yaw (orbita) y luego pitch, como cualquier camara orbital
	rotation_order = EULER_ORDER_YXZ
	camera = Camera3D.new()
	camera.fov = 65.0
	camera.current = true
	add_child(camera)

func set_target(t: Node3D, height: float = 1.7, dist: float = 7.5) -> void:
	target = t
	follow_height = height
	distance = dist

## Nodos que el rayo de colision ignora (jugador y moto).
func set_exclusions(nodes: Array) -> void:
	_exclusions.clear()
	for n in nodes:
		if n is CollisionObject3D:
			_exclusions.append(n.get_rid())

## Zoom con la rueda del raton: positivo acerca, negativo aleja. Multiplica la distancia base.
func add_zoom(steps: float) -> void:
	zoom_factor = clampf(zoom_factor - steps * 0.09, 0.55, 1.6)

func add_look(relative: Vector2) -> void:
	yaw -= relative.x * mouse_sensitivity
	pitch = clampf(pitch - relative.y * mouse_sensitivity, -1.2, 0.9)

func _process(delta: float) -> void:
	if target == null:
		return
	var eff_distance: float = distance * zoom_factor
	# Seguir al objetivo con suavizado
	var desired: Vector3 = target.global_position + Vector3(0, follow_height, 0)
	global_position = global_position.lerp(desired, clampf(delta * follow_smooth, 0.0, 1.0))
	# Orientacion orbital: yaw alrededor de Y, luego pitch
	rotation = Vector3(pitch, yaw, 0.0)

	# Direccion del brazo (detras del objetivo, +Z local)
	var arm_dir: Vector3 = global_transform.basis * Vector3(0.0, 0.0, 1.0)
	var arm_len: float = eff_distance

	# Rayo pivot -> posicion deseada de la camara
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if space != null:
		var query := PhysicsRayQueryParameters3D.create(global_position, global_position + arm_dir * eff_distance)
		query.exclude = _exclusions
		query.collide_with_areas = false
		query.collide_with_bodies = true
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty():
			arm_len = clampf(global_position.distance_to(hit.position) - collision_margin, min_distance, eff_distance)

	var cam_pos: Vector3 = global_position + arm_dir * arm_len
	# Nunca por debajo del terreno + margen
	if world != null:
		var min_y: float = world.get_height(cam_pos.x, cam_pos.z) + ground_margin
		if cam_pos.y < min_y:
			cam_pos.y = min_y

	camera.global_position = cam_pos
	camera.look_at(global_position, Vector3.UP)

	# FOV dinamico: un poco mas abierto a alta velocidad en moto
	if target.has_method("get_speed_kmh"):
		var kmh: float = target.get_speed_kmh()
		var target_fov: float = 65.0 + clampf(kmh / 100.0, 0.0, 1.0) * 10.0
		camera.fov = lerpf(camera.fov, target_fov, clampf(delta * 4.0, 0.0, 1.0))
