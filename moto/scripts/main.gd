extends Node3D
class_name Main
## Escena principal: cielo/luz, mundo, jugador, moto, camara y HUD.
## Gestiona subir/bajar de la moto con E, captura del raton y seguimiento de camara.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const BIKE_SCENE: PackedScene = preload("res://scenes/bike.tscn")

var player: Player
var bike: Bike
var world: WorldGenerator
var cam_rig: CameraRig
var hud: HUD
var on_bike: bool = false
var mouse_captured: bool = false
var mounting: float = -1.0 # >=0 mientras dura la animacion de montaje (segundos acumulados)
var mount_from: Vector3 = Vector3.ZERO
var mount_from_yaw: float = 0.0
const MOUNT_DUR: float = 0.9

func _ready() -> void:
	_setup_environment()
	_setup_world()
	_setup_actors()
	_setup_camera_and_hud()
	# Capturar el raton al empezar (clic para recapturar si se libera con ESC)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	mouse_captured = true

func _setup_environment() -> void:
	# Sol
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	sun.light_energy = 2.1
	sun.light_color = Color(1.0, 0.97, 0.92)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 180.0 # sombras mas nitidas sobre el jugador/moto
	sun.shadow_normal_bias = 0.5 # demasiado alto se "come" la sombra del objeto sobre el suelo
	sun.shadow_bias = 0.01
	add_child(sun)

	# Cielo procedural + ambiente
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.55, 0.90)
	sky_mat.sky_horizon_color = Color(0.75, 0.85, 0.95)
	sky_mat.ground_bottom_color = Color(0.30, 0.45, 0.25)
	sky_mat.ground_horizon_color = Color(0.75, 0.85, 0.95)
	sky_mat.sun_angle_max = 30.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.28
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Niebla ligera para dar profundidad a la llanura
	env.fog_enabled = true
	env.fog_light_color = Color(0.80, 0.88, 0.95)
	env.fog_density = 0.0012
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.05
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.12

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _setup_world() -> void:
	world = WorldGenerator.new()
	world.name = "World"
	add_child(world)

func _setup_actors() -> void:
	# Moto junto al spawn, orientada hacia -Z
	bike = BIKE_SCENE.instantiate() as Bike
	bike.name = "Bike"
	bike.world = world
	add_child(bike)
	bike.global_position = Vector3(2.5, 1.2, 0.0)
	bike.global_rotation = Vector3(0, PI - 0.35, 0) # morro hacia la pradera, no al arroyo

	# Jugador en el centro
	player = PLAYER_SCENE.instantiate() as Player
	player.name = "Player"
	add_child(player)
	player.global_position = Vector3(0, 1.0, 2.0)
	player.global_rotation = Vector3(0, -0.90, 0) # mirando a la moto

func _setup_camera_and_hud() -> void:
	cam_rig = CameraRig.new()
	cam_rig.name = "CameraRig"
	add_child(cam_rig)
	cam_rig.global_position = player.global_position + Vector3(0, 2.0, 6.0)
	cam_rig.set_target(player, 1.7, 7.5)
	# Referencias para la colision de la camara: altura del terreno + exclusiones
	cam_rig.world = world
	cam_rig.set_exclusions([player, bike])
	player.cam_pivot = cam_rig

	hud = HUD.new()
	hud.name = "HUD"
	add_child(hud)

func _unhandled_input(event: InputEvent) -> void:
	# Mirar con el raton
	if event is InputEventMouseMotion and mouse_captured:
		cam_rig.add_look(event.relative)
	# Rueda del raton: zoom (acercar/alejar)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_rig.add_zoom(1.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_rig.add_zoom(-1.0)
	# Clic izquierdo: recapturar el raton
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not mouse_captured:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			mouse_captured = true
	# Teclas de accion
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			mouse_captured = false
		if event.keycode == KEY_E:
			_toggle_bike()
		if event.keycode == KEY_R:
			_lift_bike()

func _toggle_bike() -> void:
	if on_bike:
		_exit_bike()
	else:
		if _near_bike():
			if bike and bike.is_crashed():
				_lift_bike()
			else:
				_enter_bike()

func _lift_bike() -> void:
	# Endereza la moto (cualquier estado en el que no este de pie). Sin umbral de inclinacion:
	# una moto clavada morro abajo asentada casi de pie no debe bloquear la accion.
	if bike == null:
		return
	if not on_bike and not _near_bike():
		return
	bike.right_bike()
	player.start_lift(0.9)

func _near_bike() -> bool:
	if bike == null or player == null:
		return false
	return player.global_position.distance_to(bike.global_position) < 4.0

func _enter_bike() -> void:
	# Montaje animado: el piloto se apoya en el estribo, pasa la pierna por encima y se sienta.
	if mounting >= 0.0:
		return
	mount_from = player.global_position
	mount_from_yaw = player.global_rotation.y
	mounting = 0.0
	player.begin_mount()

func _exit_bike() -> void:
	on_bike = false
	bike.is_ridden = false
	player.set_bike_reference(null)
	# Aparecer al lado de la moto, en el suelo; si esta caida, salir sin atravesarla
	var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, bike.global_rotation.y) * 1.45
	var sx: float = bike.global_position.x + side.x
	var sz: float = bike.global_position.z + side.z
	var ground_y: float = world.get_height(sx, sz) if world else bike.global_position.y
	player.global_position = Vector3(sx, ground_y + 0.4, sz)
	player.global_rotation = Vector3(0, bike.global_rotation.y, 0)
	player.set_riding(false)
	cam_rig.set_target(player, 1.7, 7.5)

func _physics_process(delta: float) -> void:
	# Montaje en curso: el piloto sube solo (Main mueve la raiz; el rig anima piernas/brazos)
	if mounting >= 0.0 and bike and player:
		mounting += delta
		var p: float = clampf(mounting / MOUNT_DUR, 0.0, 1.0)
		var sm: float = p * p * (3.0 - 2.0 * p)
		# Asiento de la moto visual CADA frame (la moto puede rodar un poco)
		var seat_offset := Vector3(0, 0.05, 0.18)
		var anchor: Transform3D = bike.visual_root.global_transform if bike.visual_root else bike.global_transform
		var seat_target: Vector3 = anchor * seat_offset
		# Arco de subida: sube, pasa la pierna y asienta
		var pos: Vector3 = mount_from.lerp(seat_target, sm)
		pos.y += sin(p * PI) * 0.14
		var seat_yaw: float = bike.global_rotation.y
		var yaw: float = lerp_angle(mount_from_yaw, seat_yaw, sm)
		var lean: float = bike.get_visual_lean() * smoothstep(0.70, 1.0, p) # la tumbada entra al final
		var basis: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3(0.0, 0.0, 1.0), lean)
		player.global_transform = Transform3D(basis, pos)
		if p >= 1.0:
			# Montaje terminado: a la moto
			mounting = -1.0
			on_bike = true
			bike.is_ridden = true
			player.set_bike_reference(bike)
			player.set_riding(true)
			cam_rig.set_target(bike, 1.9, 8.5)
		return
	# La moto NUNCA expulsa al piloto sola: si salta o aterriza mal, el piloto sigue en el
	# asiento (como en los juegos de motocross). Para bajarse/levantar la moto: E o R.
	if on_bike and bike and player:
		# El jinete sigue EXACTAMENTE al nodo visual de la moto (yaw + pitch + tumble):
		# misma base, mismo eje de tumbado, 1:1 con el chasis. (origen del jugador = pies; cadera +0.95)
		var sw: float = bike.get_stand_weight() if bike.has_method("get_stand_weight") else 0.0
		var seat_offset := Vector3(lerpf(0.0, -0.13, sw), lerpf(0.05, -0.03, sw), 0.18)
		var anchor: Transform3D = bike.visual_root.global_transform if bike.visual_root else bike.global_transform
		player.global_transform = anchor * Transform3D(Basis.IDENTITY, seat_offset)

func _process(_delta: float) -> void:
	if hud and bike and player:
		var kmh: float = bike.get_speed_kmh() if on_bike else 0.0
		# Velocidad a pie para el HUD cuando camina
		if not on_bike:
			kmh = Vector2(player.velocity.x, player.velocity.z).length() * 3.6
		hud.update_hud(kmh, on_bike, _near_bike() and not on_bike, bike != null and bike.is_tipped())
