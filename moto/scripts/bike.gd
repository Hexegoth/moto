extends VehicleBody3D
class_name Bike
## Moto todoterreno con fisica VehicleBody3D (Godot 4.7).
## Controles: W acelerar, S frenar/marcha atras, A/D girar, ESPACIO freno de mano, R enderezar.
## La conduccion la activa Main (is_ridden). Cuando nadie la conduce, freno bloqueado.
## NOTA API Godot 4.7: VehicleBody3D usa `brake` (no `brake_force`) y
## VehicleWheel3D usa `brake`, `wheel_friction_slip` (no `friction_slip` ni `wheel_width`)
## e `is_in_contact()` como metodo (no propiedad asignable).

@export var max_engine_force: float = 480.0
@export var max_brake_force: float = 300.0
@export var max_steering: float = 0.55 # radianes (~31°)
@export var top_speed: float = 30.0 # m/s aprox (108 km/h)

var is_ridden: bool = false
var visual_root: Node3D
var front_fork: Node3D
var front_wheel_vis: Node3D
var rear_wheel_vis: Node3D
var grip_l: Node3D
var grip_r: Node3D
var wheel_fl: VehicleWheel3D
var wheel_rl: VehicleWheel3D
var front_slider: Node3D # baja la horquilla (fender + barras exteriores) con la compresion
var swingarm: Node3D # pivota con la compresion trasera
var rear_shock: MeshInstance3D # espiral trasero: se comprime
var _comp_f: float = 0.0
var _comp_r: float = 0.0
var _comp_f_smooth: float = 0.0
var _comp_r_smooth: float = 0.0
var _stand_weight: float = 0.0 # 1 = parada con piloto: pie izquierdo abajo + moto inclina a la izquierda

func is_stationary() -> bool:
	return absf(_forward_speed()) < 0.6 and wheel_fl != null and wheel_fl.is_in_contact() and wheel_rl.is_in_contact()

func get_stand_weight() -> float:
	return _stand_weight
var dust: GPUParticles3D
var world: WorldGenerator = null # lo asigna Main; para agarre en arena/agua del arroyo
var _steer_visual: float = 0.0
var _accel_smooth: float = 0.0
var _fwd_prev: float = 0.0
var _pitch_vis: float = 0.0
# Enderezado animado (slerp) al levantar la moto
var _righting: float = 0.0
const RIGHT_TIME: float = 0.45
var _q_from: Quaternion
var _q_to: Quaternion
var _y_start: float = 0.0
var _y_target: float = 0.0

func _ready() -> void:
	mass = 115.0
	# Centro de masa POR DEBAJO del origen (antes +0.25, lo que tumbaba la moto al girar).
	# Con masa baja la moto es estable en rectas y curvas de tierra.
	center_of_mass_mode = VehicleBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.30, 0.05)
	angular_damp = 1.0
	# Colision del chasis
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.45, 0.55, 2.1)
	col.shape = box
	col.position = Vector3(0, 0.65, 0.1)
	add_child(col)

	var built: Dictionary = BikeBuilder.build_bike(self)
	visual_root = built["visual"]
	front_fork = built["fork"]
	front_slider = built["front_slider"]
	swingarm = built["swingarm"]
	rear_shock = built["rear_shock"]
	front_wheel_vis = built["front_wheel"]
	rear_wheel_vis = built["rear_wheel"]
	grip_l = built["grip_l"]
	grip_r = built["grip_r"]

	# Ruedas fisicas VehicleWheel3D: una moto lleva 1 rueda delantera + 1 trasera en el eje central (x=0).
	wheel_fl = _make_wheel(Vector3(0, 0.35, -1.00), true)
	wheel_rl = _make_wheel(Vector3(0, 0.35, 1.05), false)

	# Polvo al acelerar sobre tierra
	dust = GPUParticles3D.new()
	dust.amount = 48
	dust.lifetime = 0.9
	dust.position = Vector3(0, 0.25, 1.1)
	dust.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0.6)
	pm.spread = 35.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 3.0
	pm.gravity = Vector3(0, -1.5, 0)
	pm.scale_min = 0.15
	pm.scale_max = 0.45
	pm.color = Color(0.75, 0.65, 0.50, 0.55)
	dust.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.35, 0.35)
	var qmat := StandardMaterial3D.new()
	qmat.albedo_color = Color(0.78, 0.68, 0.52, 0.5)
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = qmat
	dust.draw_pass_1 = quad
	add_child(dust)

func _make_wheel(pos: Vector3, is_front: bool) -> VehicleWheel3D:
	var w := VehicleWheel3D.new()
	w.position = pos
	w.wheel_radius = 0.35
	# Godot 4.7 no tiene `wheel_width` en VehicleWheel3D: no asignar.
	w.wheel_rest_length = 0.40
	w.suspension_travel = 0.34
	w.suspension_stiffness = 52.0
	w.suspension_max_force = 4200.0 # fuerzas enormes catapultaban la moto en baches
	w.damping_compression = 4.6
	w.damping_relaxation = 7.2
	w.wheel_friction_slip = 1.05 # agarre en tierra (1.0 = asfalto aprox, menor = mas derrape)
	w.steering = 0.0
	w.engine_force = 0.0
	w.brake = 0.0
	# Indicar que rueda tracciona / gira (API Godot 4.7)
	w.use_as_traction = not is_front
	w.use_as_steering = is_front
	add_child(w)
	return w

func is_tipped() -> bool:
	# Umbral generoso para la funcion de LEVANTAR: cualquier moto no-vertical cuenta
	# (una clavada morro abajo asentada casi de pie tambien se levanta).
	return global_transform.basis.y.normalized().dot(Vector3.UP) < 0.85

func is_crashed() -> bool:
	# Umbral estricto para que Main DESALOJE al piloto: solo un vuelco de verdad
	# (moto casi de lado, ~56 grados). En una curva tumbada normal o en una bajada
	# empinada NO debe echar al piloto.
	return global_transform.basis.y.normalized().dot(Vector3.UP) < 0.55

func right_bike() -> void:
	# Si ya esta de pie, no hace nada (evita saltos innecesarios)
	if global_transform.basis.y.normalized().dot(Vector3.UP) > 0.92:
		return
	# Endereza la moto manteniendo el rumbo, con una animacion corta (slerp) en vez de un salto.
	# La altura final es la del terreno + 0.32 m (altura de rodaje), con un pequeno arco para despegar.
	var yaw: float = global_rotation.y
	_q_from = global_transform.basis.orthonormalized().get_rotation_quaternion()
	_q_to = Basis(Vector3.UP, yaw).get_rotation_quaternion()
	_y_start = global_position.y
	_y_target = _y_start
	if world != null:
		_y_target = world.get_height(global_position.x, global_position.z) + 0.32
	_righting = RIGHT_TIME
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	sleeping = false

func _physics_process(delta: float) -> void:
	# Enderezado en curso: interpolar orientacion/altura y no procesar manejo
	if _righting > 0.0:
		_righting = maxf(0.0, _righting - delta)
		var t: float = 1.0 - _righting / RIGHT_TIME
		var sm: float = t * t * (3.0 - 2.0 * t)
		var q: Quaternion = _q_from.slerp(_q_to, sm)
		var arc: float = sin(sm * PI) * 0.18
		global_position = Vector3(global_position.x, lerpf(_y_start, _y_target, sm) + arc, global_position.z)
		global_transform = Transform3D(Basis(q), global_position)
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		axis_lock_angular_z = true
		axis_lock_angular_x = not is_tipped()
		if visual_root:
			visual_root.rotation.z = lerp(visual_root.rotation.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))
			visual_root.rotation.x = 0.0
		_accel_smooth = 0.0
		_update_visuals(delta, 0.0)
		return

	var tipped: bool = is_tipped()
	# Balanceo (roll) SIEMPRE bloqueado: un VehicleBody3D de 2 ruedas en linea no tiene
	# estabilidad lateral fisica y volcaba a los ~2 s. La tumbada en curvas es visual
	# (visual_root.rotation.z). El cabeceo (pitch) queda libre con piloto para el terreno.
	axis_lock_angular_z = true
	if not is_ridden:
		# Moto aparcada y derecha: bloqueo de cabeceo como caballete.
		# Si esta caida, no la "congelamos"; puede volver a levantarse con E/R.
		axis_lock_angular_x = not tipped
		# Freno suave para que ruede hasta parar sin volcar
		engine_force = 0.0
		brake = 80.0
		steering = 0.0
		wheel_fl.engine_force = 0.0
		wheel_rl.engine_force = 0.0
		wheel_fl.brake = 80.0
		wheel_rl.brake = 80.0
		_update_visuals(delta, 0.0)
		return

	# Con piloto: cabeceo tambien bloqueado (arcade): la moto no puede hacer endo y
	# volcar hacia delante; la inclinacion visual (wheelie/stoppie) la pone _update_visuals.
	axis_lock_angular_x = true
	# Agarre segun superficie: asfalto/tierra normal, arena en la orilla, agua en el cauce
	var grip: float = 1.2
	if world != null:
		var ds: float = absf(global_position.x - world.stream_x(global_position.z))
		if ds < 2.8:
			grip = 0.55 # dentro del agua: patina y empuja poco
		elif ds < 5.5:
			grip = 0.85 # arena mojada: cosa divertida y dificultosa
	wheel_fl.wheel_friction_slip = grip
	wheel_rl.wheel_friction_slip = grip

	# --- Entrada ---
	var throttle: float = 0.0
	var steer_input: float = 0.0
	var braking: bool = false

	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		throttle = 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		# Si avanza hacia adelante, S frena; si esta casi parada, S da marcha atras
		if _forward_speed() > 1.0:
			braking = true
		else:
			throttle = -0.55
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		steer_input = 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		steer_input = -1.0
	if Input.is_physical_key_pressed(KEY_SPACE):
		braking = true

	# --- Direccion (menos a alta velocidad para estabilidad) ---
	var speed_factor: float = clampf(absf(_forward_speed()) / 12.0, 0.0, 1.0)
	var steer_amount: float = max_steering * (1.0 - speed_factor * 0.55)
	steering = steer_input * steer_amount
	# Aplicar tambien a la rueda delantera (VehicleBody usa `steering` global, pero lo reforzamos)
	wheel_fl.steering = steering
	wheel_rl.steering = 0.0

	# --- Aceleracion longitudinal suavizada (para wheelie/stoppie visual) ---
	var raw_accel: float = (_forward_speed() - _fwd_prev) / maxf(delta, 0.001)
	_fwd_prev = _forward_speed()
	_accel_smooth = lerpf(_accel_smooth, clampf(raw_accel, -12.0, 12.0), clampf(delta * 6.0, 0.0, 1.0))

	# --- Motor y freno ---
	# Godot 4.7 VehicleBody3D empuja la moto hacia +Z con engine_force positivo.
	# La moto tiene el morro en -Z, asi que negated el signo para que W avance.
	var fwd: float = _forward_speed()
	var force: float = -throttle * max_engine_force
	if throttle > 0.0 and fwd > top_speed:
		force = 0.0
	if throttle < 0.0 and fwd < -9.0:
		force = 0.0 # limite de marcha atras (~32 km/h)
	engine_force = force
	wheel_fl.engine_force = force * 0.4
	wheel_rl.engine_force = force # traccion trasera principal en moto de tierra

	var brake_value: float = max_brake_force if braking else 0.0
	brake = brake_value
	wheel_fl.brake = brake_value
	wheel_rl.brake = brake_value
	# Freno motor: al soltar W la moto retiene (transmision), como una MX de verdad
	if throttle == 0.0 and not braking:
		wheel_rl.brake = maxf(wheel_rl.brake, 42.0)

	# --- Levantar con R si esta volcada ---
	if Input.is_physical_key_pressed(KEY_R) and is_tipped():
		right_bike()

	_update_visuals(delta, steer_input)

func _forward_speed() -> float:
	# Velocidad proyectada sobre el frente (-Z local)
	return -global_transform.basis.z.dot(linear_velocity)

func get_speed_kmh() -> float:
	return absf(linear_velocity.length()) * 3.6

func get_visual_lean() -> float:
	if visual_root:
		return visual_root.rotation.z
	return 0.0

func get_accel_smooth() -> float:
	return _accel_smooth

func is_airborne() -> bool:
	if wheel_fl == null or wheel_rl == null:
		return false
	return not wheel_fl.is_in_contact() and not wheel_rl.is_in_contact()

func _update_visuals(delta: float, steer_input: float) -> void:
	# Giro visual de la horquilla (antes de colocar la rueda, que es hija de la horquilla)
	_steer_visual = lerpf(_steer_visual, steering, clampf(delta * 10.0, 0.0, 1.0))
	if front_fork:
		front_fork.rotation.y = _steer_visual
	# La simulacion mueve las ruedas fisicas segun la suspension: las visuales
	# siguen esa altura (antes se quedaban fijas y flotaban ~30 cm sobre el suelo).
	if front_wheel_vis and wheel_fl:
		front_wheel_vis.global_position = wheel_fl.global_position
	if rear_wheel_vis and wheel_rl:
		rear_wheel_vis.global_position = wheel_rl.global_position
	# Compresion desde geometria: la rueda sube respecto al chasis al tragar baches.
	# Extension maxima (rueda caida del todo) = mount_y - rest_length = 0.35 - 0.40 = -0.05.
	var fl_y2: float = to_local(wheel_fl.global_position).y
	var rl_y2: float = to_local(wheel_rl.global_position).y
	_comp_f = clampf((fl_y2 + 0.05) / 0.34, 0.0, 1.0)
	_comp_r = clampf((rl_y2 + 0.05) / 0.34, 0.0, 1.0)
	_comp_f_smooth = lerpf(_comp_f_smooth, _comp_f, clampf(delta * 14.0, 0.0, 1.0))
	_comp_r_smooth = lerpf(_comp_r_smooth, _comp_r, clampf(delta * 14.0, 0.0, 1.0))
	# Visual de suspension: el slider de la horquilla sube (barras se introducen),
	# el basculante gira y el monoamortiguador se acorta.
	if front_slider:
		front_slider.position.y = _comp_f_smooth * 0.16
	if swingarm:
		swingarm.rotation.x = -_comp_r_smooth * 0.24
	if rear_shock:
		rear_shock.scale.y = clampf(1.0 - _comp_r_smooth * 0.42, 0.58, 1.0)
	# Giro de ruedas segun velocidad
	var spin: float = _forward_speed() / 0.35 * delta
	if front_wheel_vis:
		front_wheel_vis.rotation.x += spin
	if rear_wheel_vis:
		rear_wheel_vis.rotation.x += spin
	# Parada con piloto: la moto se inclina levemente a la IZQUIERDA (hacia el pie apoyado)
	var stand_target: float = 1.0 if (is_ridden and is_stationary()) else 0.0
	_stand_weight = lerpf(_stand_weight, stand_target, clampf(delta * 3.5, 0.0, 1.0))
	# Inclinacion del chasis en curvas (visual, no afecta la fisica)
	if visual_root:
		var lean: float = steer_input * clampf(absf(_forward_speed()) / 15.0, 0.0, 1.0) * 0.38 # estilo motocross
		lean += _stand_weight * 0.13 # estática: inclinación a la izquierda al quedar quieta (pie apoyado)
		visual_root.rotation.z = lerpf(visual_root.rotation.z, lean, clampf(delta * 5.0, 0.0, 1.0))
	# Wheelie / stoppie: el morro se levanta al acelerar y cae al frenar
	if visual_root:
		var target_pitch: float = clampf(_accel_smooth * 0.016, -0.10, 0.13)
		_pitch_vis = lerpf(_pitch_vis, target_pitch, clampf(delta * 4.5, 0.0, 1.0))
		# La compresion real de la suspension tambien mueve el chasis:
		# morro comprimido hunde el frente; trasera comprimida hunde la cola.
		var comp_pitch: float = clampf((_comp_f_smooth - _comp_r_smooth) * 0.22, -0.12, 0.12)
		var avg_comp: float = (_comp_f_smooth + _comp_r_smooth) * 0.5
		visual_root.rotation.x = _pitch_vis + comp_pitch
		visual_root.position.y = -avg_comp * 0.11 # el chasis "traga" el golpe, las ruedas no
	# Polvo cuando hay traccion y contacto (is_in_contact() es metodo en Godot 4.7)
	if dust:
		dust.emitting = is_ridden and absf(engine_force) > 40.0 and wheel_rl.is_in_contact()
