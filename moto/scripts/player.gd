extends CharacterBody3D
class_name Player
## Personaje a pie (CharacterBody3D). Movimiento relativo a la camara, salto, correr.
## Cuando esta montado (is_riding), Main lo coloca sobre el asiento y desactiva su fisica.

@export var walk_speed: float = 5.0
@export var run_speed: float = 9.0
@export var jump_velocity: float = 7.5
@export var acceleration: float = 14.0

var is_riding: bool = false
var is_mounting: bool = false # true durante la animacion de montaje (0.9 s)
var cam_pivot: Node3D = null # lo asigna Main para movimiento relativo a camara
var bike_ref: Bike = null # lo asigna Main al subir (IK de manos, inclinacion)
var rig: CharacterRig
var collision_shape: CollisionShape3D
var gravity: float = 22.0 # un poco mas que 9.8 para que se sienta "snappy" en low poly
var lift_timer: float = 0.0
var mount_timer: float = 0.0
const MOUNT_DUR: float = 0.9

func set_bike_reference(bike: Bike) -> void:
	bike_ref = bike
	if rig:
		if bike:
			rig.set_grip_targets(bike.grip_l, bike.grip_r)
		else:
			rig.clear_grip_targets()

func start_lift(duration: float = 0.9) -> void:
	lift_timer = duration

func _ready() -> void:
	rotation_order = EULER_ORDER_YXZ # yaw primero, luego roll (inclinarse con la moto)
	# Colision capsula
	collision_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	collision_shape.shape = cap
	collision_shape.position = Vector3(0, 0.90, 0)
	add_child(collision_shape)

	rig = CharacterRig.new()
	rig.name = "Rig"
	add_child(rig)

func begin_mount() -> void:
	is_riding = false
	is_mounting = true
	mount_timer = MOUNT_DUR
	velocity = Vector3.ZERO
	if collision_shape:
		collision_shape.disabled = true

func set_riding(riding: bool) -> void:
	is_riding = riding
	is_mounting = false
	mount_timer = 0.0
	if collision_shape:
		collision_shape.disabled = riding
	# Cuando se baja, reaparecer con fisica activa
	if not riding:
		velocity = Vector3.ZERO
		if rig:
			rig.clear_grip_targets()
		bike_ref = null

func _physics_process(delta: float) -> void:
	if is_mounting:
		# Main interpola la raiz (de junto a la moto -> asiento, con arco). Aqui solo animamos.
		mount_timer = maxf(0.0, mount_timer - delta)
		rig.animate_mount(delta, 1.0 - mount_timer / MOUNT_DUR)
		return
	if is_riding:
		# Main mueve al jugador sobre la moto; aqui solo animamos la postura de conduccion
		var ride_speed: float = 8.0
		var lean: float = 0.0
		var thr: float = 0.0
		var airborne: bool = false
		if bike_ref:
			ride_speed = absf(bike_ref._forward_speed())
			lean = clampf(bike_ref.get_visual_lean(), -1.0, 1.0) # sin amplificar: el piloto tumba con la moto
			thr = bike_ref.get_accel_smooth()
			airborne = bike_ref.is_airborne()
		rig.animate(delta, ride_speed, true, true, lean, thr, airborne)
		return

	# Gravedad
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.5

	# Si esta levantando la moto, no anda; solo animacion de agacharse
	if lift_timer > 0.0:
		lift_timer = maxf(0.0, lift_timer - delta)
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		rig.animate_lift(delta, 1.0 - lift_timer / 0.9)
		return

	# Entrada de movimiento (WASD / flechas)
	var input_dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		input_dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		input_dir.y += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		input_dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		input_dir.x += 1.0
	input_dir = input_dir.normalized() if input_dir.length() > 0.01 else Vector2.ZERO

	var sprinting: bool = Input.is_physical_key_pressed(KEY_SHIFT)
	var target_speed: float = run_speed if sprinting else walk_speed

	# Direccion relativa a la camara
	var basis_yaw: Basis = Basis.IDENTITY
	if cam_pivot:
		basis_yaw = Basis(Vector3.UP, cam_pivot.global_rotation.y)
	var wish_dir: Vector3 = (basis_yaw * Vector3(input_dir.x, 0, input_dir.y))
	if wish_dir.length() > 0.01:
		wish_dir = wish_dir.normalized()

	var horizontal_vel := Vector3(velocity.x, 0, velocity.z)
	horizontal_vel = horizontal_vel.move_toward(wish_dir * target_speed, acceleration * delta * target_speed * 0.35)
	velocity.x = horizontal_vel.x
	velocity.z = horizontal_vel.z

	# Salto
	if Input.is_physical_key_pressed(KEY_SPACE) and is_on_floor():
		velocity.y = jump_velocity

	move_and_slide()

	# Rotar el personaje hacia la direccion de movimiento
	var h_speed: float = Vector2(velocity.x, velocity.z).length()
	if h_speed > 0.5:
		var target_yaw: float = atan2(-velocity.x, -velocity.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 12.0, 0.0, 1.0))

	# Animacion detallada segun estado
	rig.animate(delta, h_speed, is_on_floor(), false, 0.0)
