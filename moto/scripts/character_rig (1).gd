extends Node3D
class_name CharacterRig
## Personaje low poly construido 100% por codigo (sin assets externos).
## Rig articulado con pivotes: cadera, torso, cabeza, hombros, codos, muslos, rodillas, tobillos.
## Animacion procedural: idle, caminar/correr, salto/caida, conduccion e inclinacion para levantar la moto.
## Godot 4: rotacion +X lleva los segmentos hacia delante (-Z); las rodillas se flexionan con rotacion -X.

var hips: Node3D
var torso: Node3D
var head_pivot: Node3D
var shoulder_l: Node3D
var shoulder_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var thigh_l: Node3D
var thigh_r: Node3D
var knee_l: Node3D
var knee_r: Node3D
var foot_l: Node3D
var foot_r: Node3D
var chest_mesh: MeshInstance3D
var head_mesh: MeshInstance3D
var hand_l: MeshInstance3D
var hand_r: MeshInstance3D

# Objetivos reales de las manos al conducir (nodos "Grip" en la moto)
var left_hand_target: Node3D = null
var right_hand_target: Node3D = null

const UPPER_ARM: float = 0.33
const LOWER_ARM: float = 0.33

var walk_phase: float = 0.0
var idle_time: float = 0.0
var current_speed: float = 0.0

# Materiales compartidos
var mat_skin: StandardMaterial3D
var mat_shirt: StandardMaterial3D
var mat_pants: StandardMaterial3D
var mat_boots: StandardMaterial3D
var mat_helmet: StandardMaterial3D
var mat_gloves: StandardMaterial3D
var mat_backpack: StandardMaterial3D

func _ready() -> void:
	_make_materials()
	_build_rig()

func set_grip_targets(left: Node3D, right: Node3D) -> void:
	left_hand_target = left
	right_hand_target = right

func clear_grip_targets() -> void:
	left_hand_target = null
	right_hand_target = null

func _make_materials() -> void:
	mat_skin = _mat(Color(0.96, 0.76, 0.60))
	mat_shirt = _mat(Color(0.90, 0.25, 0.15)) # chaqueta roja/naranja
	mat_pants = _mat(Color(0.15, 0.20, 0.35)) # pantalon azul oscuro
	mat_boots = _mat(Color(0.12, 0.10, 0.10))
	mat_helmet = _mat(Color(0.95, 0.95, 0.95)) # casco blanco
	mat_gloves = _mat(Color(0.10, 0.10, 0.10))
	mat_backpack = _mat(Color(0.20, 0.45, 0.20))

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m

func _box(size: Vector3, mat: Material, pos: Vector3, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _capsule(radius: float, height: float, mat: Material, pos: Vector3, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _sphere(radius: float, mat: Material, pos: Vector3, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 8
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _pivot(pos: Vector3, parent: Node) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

func _build_rig() -> void:
	# Hips a ~0.95 m del suelo
	hips = _pivot(Vector3(0, 0.95, 0), self)
	# Pelvis
	_box(Vector3(0.34, 0.22, 0.22), mat_pants, Vector3.ZERO, hips)

	# Torso
	torso = _pivot(Vector3(0, 0.12, 0), hips)
	chest_mesh = _box(Vector3(0.42, 0.52, 0.24), mat_shirt, Vector3(0, 0.30, 0), torso)
	# Mochila
	_box(Vector3(0.30, 0.38, 0.14), mat_backpack, Vector3(0, 0.32, 0.19), torso)
	# Cinturon / detalle
	_box(Vector3(0.44, 0.08, 0.26), mat_boots, Vector3(0, 0.06, 0), torso)

	# Cabeza
	head_pivot = _pivot(Vector3(0, 0.62, 0), torso)
	head_mesh = _sphere(0.14, mat_skin, Vector3(0, 0.10, 0), head_pivot)
	# Casco: media esfera + visera
	var helmet := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.165
	hm.height = 0.33
	hm.radial_segments = 12
	hm.rings = 6
	helmet.mesh = hm
	helmet.material_override = mat_helmet
	helmet.position = Vector3(0, 0.13, 0)
	head_pivot.add_child(helmet)
	# Visera oscura al frente (-Z es frente en Godot)
	_box(Vector3(0.22, 0.07, 0.02), mat_boots, Vector3(0, 0.10, -0.15), head_pivot)
	# Pico del casco
	_box(Vector3(0.20, 0.03, 0.12), mat_helmet, Vector3(0, 0.20, -0.14), head_pivot)

	# Brazos
	shoulder_l = _pivot(Vector3(-0.27, 0.50, 0), torso)
	_box(Vector3(0.11, 0.30, 0.11), mat_shirt, Vector3(0, -0.15, 0), shoulder_l)
	elbow_l = _pivot(Vector3(0, -0.30, 0), shoulder_l)
	_box(Vector3(0.09, 0.28, 0.09), mat_skin, Vector3(0, -0.14, 0), elbow_l)
	hand_l = _sphere(0.06, mat_gloves, Vector3(0, -0.30, 0), elbow_l)

	shoulder_r = _pivot(Vector3(0.27, 0.50, 0), torso)
	_box(Vector3(0.11, 0.30, 0.11), mat_shirt, Vector3(0, -0.15, 0), shoulder_r)
	elbow_r = _pivot(Vector3(0, -0.30, 0), shoulder_r)
	_box(Vector3(0.09, 0.28, 0.09), mat_skin, Vector3(0, -0.14, 0), elbow_r)
	hand_r = _sphere(0.06, mat_gloves, Vector3(0, -0.30, 0), elbow_r)

	# Piernas
	thigh_l = _pivot(Vector3(-0.12, -0.08, 0), hips)
	_box(Vector3(0.14, 0.42, 0.15), mat_pants, Vector3(0, -0.21, 0), thigh_l)
	knee_l = _pivot(Vector3(0, -0.42, 0), thigh_l)
	_box(Vector3(0.12, 0.40, 0.13), mat_pants, Vector3(0, -0.20, 0), knee_l)
	foot_l = _pivot(Vector3(0, -0.40, 0), knee_l)
	_box(Vector3(0.13, 0.09, 0.26), mat_boots, Vector3(0, -0.02, -0.05), foot_l)

	thigh_r = _pivot(Vector3(0.12, -0.08, 0), hips)
	_box(Vector3(0.14, 0.42, 0.15), mat_pants, Vector3(0, -0.21, 0), thigh_r)
	knee_r = _pivot(Vector3(0, -0.42, 0), thigh_r)
	_box(Vector3(0.12, 0.40, 0.13), mat_pants, Vector3(0, -0.20, 0), knee_r)
	foot_r = _pivot(Vector3(0, -0.40, 0), knee_r)
	_box(Vector3(0.13, 0.09, 0.26), mat_boots, Vector3(0, -0.02, -0.05), foot_r)

## Llamar cada frame desde Player.
## speed: magnitud horizontal (m/s). grounded: en suelo. riding: sentado en la moto.
## lean: inclinacion lateral (-1..1) para tumbarse en curvas.
## throttle_s: aceleracion/frenada suavizada (Wheelie/stoppie) para el torso.
## airborne: true si la moto NO toca el suelo (postura de ataque en saltos).
func animate(delta: float, speed: float, grounded: bool, riding: bool, lean: float = 0.0, throttle_s: float = 0.0, airborne: bool = false) -> void:
	current_speed = lerpf(current_speed, speed, clampf(delta * 10.0, 0.0, 1.0))
	idle_time += delta

	if riding:
		_animate_riding(delta, lean, throttle_s, airborne)
		return

	if not grounded:
		_animate_air(delta)
		return

	if current_speed < 0.35:
		_animate_idle(delta)
	else:
		# Frecuencia y amplitud segun velocidad: caminar ~5 m/s, correr ~9 m/s
		var run_factor: float = clampf((current_speed - 4.0) / 5.0, 0.0, 1.0)
		var freq: float = lerpf(6.2, 10.5, run_factor)
		walk_phase += delta * freq * clampf(current_speed / 4.2, 0.65, 1.6)
		_animate_locomotion(delta, run_factor)

func animate_lift(delta: float, progress: float) -> void:
	idle_time += delta
	var p: float = clampf(progress, 0.0, 1.0)
	# Movimiento tipo "agacharse, agarrar y levantar": piernas flexionadas de -X,
	# torso inclinado hacia delante, brazos extendidos hacia la moto.
	var bend: float = sin(p * PI) # 0 -> 1 -> 0 a lo largo de la accion
	hips.position.y = 0.95 - bend * 0.28
	hips.rotation = Vector3(0.0, 0.0, 0.0)
	torso.rotation = Vector3(-(0.18 + bend * 0.72), 0.0, 0.0)
	head_pivot.rotation = Vector3(0.18 + bend * 0.08, 0.0, 0.0)
	thigh_l.rotation = Vector3(0.72 + bend * 0.35, 0.0, 0.10)
	thigh_r.rotation = Vector3(0.72 + bend * 0.35, 0.0, -0.10)
	knee_l.rotation = Vector3(-1.15 - bend * 0.35, 0.0, 0.0)
	knee_r.rotation = Vector3(-1.15 - bend * 0.35, 0.0, 0.0)
	foot_l.rotation = Vector3(0.18, 0.0, 0.0)
	foot_r.rotation = Vector3(0.18, 0.0, 0.0)
	# Brazos hacia delante y abajo, como agarrando el chasis
	shoulder_l.rotation = Vector3(1.20 + bend * 0.35, 0.0, 0.36 + bend * 0.15)
	shoulder_r.rotation = Vector3(1.20 + bend * 0.35, 0.0, -0.36 - bend * 0.15)
	elbow_l.rotation = Vector3(-0.42, 0.0, 0.0)
	elbow_r.rotation = Vector3(-0.42, 0.0, 0.0)

func animate_mount(_delta: float, progress: float) -> void:
	# Montar la moto: de pie junto a ella -> pierna exterior pasa por encima -> sentado.
	# progress 0..1. El cuerpo sube/gira lo hace Main (raiz); aqui actuan piernas, torso y brazos.
	idle_time += _delta
	var p: float = clampf(progress, 0.0, 1.0)
	var s1: float = smoothstep(0.0, 0.45, p)          # fase A: elevar la pierna e inclinarse
	var s2: float = smoothstep(0.45, 0.85, p)         # fase B: pasar la pierna por encima
	var s3: float = smoothstep(0.78, 1.0, p)          # fase C: asentarse y agarrar el manillar
	# --- Pierna DERECHA pasa por encima del asiento (montamos desde +X) ---
	var thigh_r_x: float = lerpf(0.30, 1.55, s1)
	var thigh_r_z: float = lerpf(0.12, 1.05, s1)     # pierna fuera
	var knee_r_x: float = lerpf(-0.25, -2.05, s1)    # talon hacia el glúteo
	thigh_r_x = lerpf(thigh_r_x, 1.24, s2)            # abajo al estribo
	thigh_r_z = lerpf(thigh_r_z, 0.28, s2)
	knee_r_x = lerpf(knee_r_x, -1.34, s2)
	# --- Pierna IZQUIERDA (apoyo) se abre al subir al asiento ---
	var thigh_l_x: float = lerpf(0.18, 1.24, s2)
	var thigh_l_z: float = lerpf(-0.06, -0.30, s2)   # se abre (NO se cruza)
	var knee_l_x: float = lerpf(-0.12, -1.34, s2)
	thigh_l.rotation = Vector3(thigh_l_x, 0.0, thigh_l_z)
	knee_l.rotation = Vector3(knee_l_x, 0.0, 0.0)
	thigh_r.rotation = Vector3(thigh_r_x, 0.0, thigh_r_z)
	knee_r.rotation = Vector3(knee_r_x, 0.0, 0.0)
	foot_l.rotation = Vector3(0.30, 0.0, 0.12)
	foot_r.rotation = Vector3(0.30, 0.0, -0.12)
	# --- Cadera y torso ---
	hips.position.y = 0.95 - s2 * 0.10 + sin(p * PI) * 0.06 # leve braceo de subir
	hips.position.x = lerpf(0.0, 0.05, s2) * 0.0 # se mantiene centrada (Main mueve la raiz)
	hips.rotation = Vector3(0.0, 0.0, -0.06 * s1 + 0.02)
	# Torso: inclina atras al lanzar la pierna, vuelve al morro al sentarse
	var torso_x: float = lerpf(-0.06, 0.20, s1)      # echa el pecho atras al elevar la pierna
	torso_x = lerpf(torso_x, -0.46, s2)               # y al morro al sentarse
	torso.rotation = Vector3(torso_x, lerpf(0.0, 0.20, s3), 0.0)
	head_pivot.rotation = Vector3(0.10, lerpf(-0.30, 0.30, s2), 0.0) # mira a la moto, luego al frente
	# --- Brazos ---
	var shoulder_x: float = lerpf(0.15, 1.10, s3)    # brazos caen -> alcanzan el manillar
	var shoulder_z: float = lerpf(0.10, 0.30, s3)
	shoulder_l.rotation = Vector3(shoulder_x, 0.0, shoulder_z)
	shoulder_r.rotation = Vector3(shoulder_x, 0.0, -shoulder_z)
	elbow_l.rotation = Vector3(lerpf(0.30, 0.55, s3), 0.0, 0.0)
	elbow_r.rotation = Vector3(lerpf(0.30, 0.55, s3), 0.0, 0.0)

func _reset_limbs() -> void:
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3.ZERO
	head_pivot.rotation = Vector3.ZERO
	shoulder_l.rotation = Vector3.ZERO
	shoulder_r.rotation = Vector3.ZERO
	elbow_l.rotation = Vector3.ZERO
	elbow_r.rotation = Vector3.ZERO
	thigh_l.rotation = Vector3.ZERO
	thigh_r.rotation = Vector3.ZERO
	knee_l.rotation = Vector3.ZERO
	knee_r.rotation = Vector3.ZERO
	foot_l.rotation = Vector3.ZERO
	foot_r.rotation = Vector3.ZERO

func _animate_idle(_delta: float) -> void:
	_reset_limbs()
	var breathe: float = sin(idle_time * 2.1) * 0.025
	hips.position.y = 0.95 + breathe * 0.7
	torso.rotation = Vector3(-0.028 - breathe * 0.35, sin(idle_time * 0.65) * 0.055, sin(idle_time * 0.8) * 0.012)
	head_pivot.rotation = Vector3(0.012, sin(idle_time * 0.55) * 0.16, 0.0)
	# Brazos colgando con leve balanceo
	shoulder_l.rotation = Vector3(sin(idle_time * 1.15) * 0.045, 0.0, 0.085)
	shoulder_r.rotation = Vector3(-sin(idle_time * 1.15) * 0.045, 0.0, -0.085)
	elbow_l.rotation.x = 0.15
	elbow_r.rotation.x = 0.15
	# Piernas rectas con microflex de rodilla
	knee_l.rotation.x = -0.06
	knee_r.rotation.x = -0.06

func _animate_locomotion(_delta: float, run_factor: float) -> void:
	var amp: float = lerpf(0.62, 0.98, run_factor)
	var s: float = sin(walk_phase)
	var c: float = cos(walk_phase)

	# Flexion de rodilla: maxima cuando la pierna pasa por debajo del cuerpo (balanceo),
	# casi recta en la fase de apoyo/empuje. Rotacion -X flexiona la espinilla hacia atras.
	var swing_l: float = pow(clampf(c, 0.0, 1.0), 1.35)
	var swing_r: float = pow(clampf(-c, 0.0, 1.0), 1.35)
	var knee_flex: float = lerpf(0.55, 1.45, run_factor)

	thigh_l.rotation.x = s * amp
	thigh_r.rotation.x = -s * amp
	knee_l.rotation.x = -(0.16 + swing_l * knee_flex)
	knee_r.rotation.x = -(0.16 + swing_r * knee_flex)

	# Tobillos: pie mas plano en apoyo; talon levantado en balanceo y despegue
	foot_l.rotation.x = clampf(-thigh_l.rotation.x * 0.50 - 0.10 - swing_l * 0.28, -0.85, 0.7)
	foot_r.rotation.x = clampf(-thigh_r.rotation.x * 0.50 - 0.10 - swing_r * 0.28, -0.85, 0.7)

	# Cadera: balanceo vertical doble y leve giro de pelvis
	hips.position.y = 0.95 + (absf(c) * 0.045) - run_factor * 0.025
	hips.rotation = Vector3(0.0, s * 0.075, s * 0.075)

	# Torso: contrarrotacion y leve inclinacion al correr
	torso.rotation = Vector3(-lerpf(0.04, 0.23, run_factor), -s * 0.105, -s * 0.055)
	head_pivot.rotation = Vector3(lerpf(0.0, 0.09, run_factor), s * 0.035, s * 0.025)

	# Brazos opuestos a las piernas, codos flexionados; al correr los brazos suben
	shoulder_l.rotation = Vector3(-s * amp * 0.82, 0.0, 0.075)
	shoulder_r.rotation = Vector3(s * amp * 0.82, 0.0, -0.075)
	elbow_l.rotation.x = lerpf(0.32, 0.92, run_factor) + clampf(-s, 0.0, 1.0) * 0.24
	elbow_r.rotation.x = lerpf(0.32, 0.92, run_factor) + clampf(s, 0.0, 1.0) * 0.24

func _animate_air(_delta: float) -> void:
	_reset_limbs()
	hips.position.y = 0.92
	torso.rotation = Vector3(-0.16, 0.0, 0.0)
	head_pivot.rotation = Vector3(0.08, 0.0, 0.0)
	# Pierna de delante recogida, atras extendida; rodillas flexionadas (-X)
	thigh_l.rotation.x = 0.78
	thigh_r.rotation.x = -0.35
	knee_l.rotation.x = -1.18
	knee_r.rotation.x = -0.82
	foot_l.rotation.x = 0.28
	foot_r.rotation.x = -0.18
	# Brazos arriba (rotacion +X lleva los brazos hacia delante/arriba)
	shoulder_l.rotation = Vector3(2.35, 0.0, 0.46)
	shoulder_r.rotation = Vector3(2.35, 0.0, -0.46)
	elbow_l.rotation.x = 0.44
	elbow_r.rotation.x = 0.44

func _animate_riding(_delta: float, lean: float, throttle_s: float = 0.0, airborne: bool = false) -> void:
	var bob: float = sin(idle_time * 17.0) * 0.009 + sin(idle_time * 29.0) * 0.004
	var abs_lean: float = absf(lean)
	# Torso: adelante al frenar, atras al acelerar (body english de motocross)
	var torso_x: float = -0.46 + clampf(throttle_s * 0.011, -0.13, 0.17)
	# Cadera: leve colgado hacia el lado bajo (la raiz ya tumba con la moto, 1:1)
	var hip_out: float = -lean * 0.075
	var knee_flare: float = 0.26 + abs_lean * 0.14 # piernas ABIERTAS, mas en curva
	if airborne:
		# En el aire: ataque (agachado sobre la moto), rodillas mas cerradas
		torso_x = -0.56
		hip_out *= 0.4
	# Tumbarse con la moto: EXTRAS MINIMOS para que el piloto TUMBE con el chasis (1:1)
	hips.position.y = (0.88 if airborne else 0.95) + bob
	hips.position.x = hip_out
	hips.rotation = Vector3(0.0, 0.0, lean * 0.02)
	torso.rotation = Vector3(torso_x, lean * 0.20, lean * 0.05) # pecho gira (yaw) hacia dentro de la curva
	head_pivot.rotation = Vector3(0.26, lean * 0.36, -lean * 0.05) # mira hacia dentro de la curva
	# Piernas en estribos: muslo hacia delante (+X) y rodilla flexionada (-X).
	# ROTACION Z: muslo izquierdo se abre a -X (z<0), muslo derecho a +X (z>0).
	var thigh_x: float = 1.24 if not airborne else 1.42
	thigh_l.rotation = Vector3(thigh_x, 0.0, -knee_flare)
	thigh_r.rotation = Vector3(thigh_x, 0.0, knee_flare)
	knee_l.rotation = Vector3(-1.34, 0.0, 0.0)
	knee_r.rotation = Vector3(-1.34, 0.0, 0.0)
	foot_l.rotation = Vector3(0.34, 0.0, 0.10)
	foot_r.rotation = Vector3(0.34, 0.0, -0.10)
	# Quieta (velocidad ~0): el piloto se desliza al borde IZQUIERDO del asiento,
	# estira la pierna izquierda y apoya el pie en el suelo (la moto se inclina
	# levemente a la izquierda por el peso). blend suave con current_speed.
	var idle_w: float = 1.0 - clampf((current_speed - 0.4) / 1.4, 0.0, 1.0)
	if idle_w > 0.01:
		hips.position.y = lerpf(hips.position.y, 0.78, idle_w) # se sienta sobre el borde izquierdo, pierna casi recta
		hips.position.x = lerpf(hips.position.x, -0.13, idle_w)
		thigh_l.rotation = thigh_l.rotation.lerp(Vector3(0.04, 0.0, -0.16), idle_w) # pierna casi recta hacia abajo
		knee_l.rotation = knee_l.rotation.lerp(Vector3(-0.10, 0.0, 0.0), idle_w)
		foot_l.rotation = foot_l.rotation.lerp(Vector3(0.0, 0.0, 0.02), idle_w) # bota plana en el suelo
		torso.rotation = Vector3(lerpf(torso.rotation.x, -0.34, idle_w), torso.rotation.y, torso.rotation.z)
	# Brazos: si hay objetivos de manillar, IK de dos huesos; si no, postura base hacia delante
	if left_hand_target and right_hand_target:
		_solve_arm_to_target(shoulder_l, elbow_l, left_hand_target, -1.0)
		_solve_arm_to_target(shoulder_r, elbow_r, right_hand_target, 1.0)
		# Vibracion del motor en el codo (sutil, no en la mano que va al puno)
		elbow_l.rotation.x -= sin(idle_time * 37.0) * 0.018
		elbow_r.rotation.x -= sin(idle_time * 41.0 + 1.7) * 0.018
	else:
		shoulder_l.rotation = Vector3(1.10, 0.0, 0.30)
		shoulder_r.rotation = Vector3(1.10, 0.0, -0.30)
		elbow_l.rotation = Vector3(0.55, 0.0, 0.0)
		elbow_r.rotation = Vector3(0.55, 0.0, 0.0)

func _solve_arm_to_target(shoulder: Node3D, elbow: Node3D, target: Node3D, side_sign: float) -> void:
	# Composicion MANUAL de la cadena (rig -> cadera -> torso -> hombro).
	# No dependemos de las banderas internas de actualizacion de Godot dentro de
	# _physics_process: dentro del mismo frame, global_transform de los hijos puede
	# venir arrastrando valores del frame anterior (error que crece con la inclinacion).
	var root_basis: Basis = global_transform.basis
	var root_pos: Vector3 = global_position
	var hips_basis: Basis = root_basis * Basis(Quaternion.from_euler(hips.rotation))
	var hips_pos: Vector3 = root_pos + root_basis * hips.position
	var torso_basis: Basis = hips_basis * Basis(Quaternion.from_euler(torso.rotation))
	var torso_pos: Vector3 = hips_pos + hips_basis * torso.position

	var s: Vector3 = torso_pos + torso_basis * shoulder.position
	var t: Vector3 = target.global_position
	var to_target: Vector3 = t - s
	var dist: float = clampf(to_target.length(), 0.18, UPPER_ARM + LOWER_ARM - 0.015)
	var target_dir: Vector3 = to_target.normalized()

	# Codo hacia fuera y abajo RELATIVO AL PILOTO (no al mundo): si el piloto gira
	# la moto, los codos siguen hacia su espalda/lados y los puños no se cruzan.
	var parent_basis: Basis = torso_basis.orthonormalized()
	var pole: Vector3 = (parent_basis * Vector3(side_sign * 0.88, 0.32, 0.12)).normalized() # codos ARRIBA y FUERA (postura de ataque MX)
	# Eje del plano (brazo, codo): perpendicular al plano objetivo/polo
	var axis: Vector3 = target_dir.cross(pole)
	if axis.length() < 0.001:
		axis = parent_basis * Vector3(side_sign, 0.0, 0.0)
	axis = axis.normalized()
	# Componente de `pole` perpendicular a target_dir, hacia el lado del polo (geometricamente exacta)
	var n: Vector3 = pole - target_dir * pole.dot(target_dir)
	if n.length() < 0.001:
		n = parent_basis * Vector3(side_sign, 0.0, 0.0)
	n = n.normalized()

	# Angulo del brazo superior respecto a la linea hombro->objetivo (ley de cosenos)
	var alpha: float = acos(clampf((UPPER_ARM * UPPER_ARM + dist * dist - LOWER_ARM * LOWER_ARM) / (2.0 * UPPER_ARM * dist), -1.0, 1.0))
	var upper_dir: Vector3 = (target_dir * cos(alpha) + n * sin(alpha)).normalized()

	# Basis del hombro en mundo: local -Y sigue el brazo; local X es el eje de flexion del codo.
	var x_axis: Vector3 = axis
	var y_axis: Vector3 = -upper_dir
	var z_axis: Vector3 = x_axis.cross(y_axis).normalized()
	x_axis = y_axis.cross(z_axis).normalized()
	var world_basis := Basis(x_axis, y_axis, z_axis)
	shoulder.basis = parent_basis.inverse() * world_basis

	# Codo: orientacion exacta hacia el objetivo (la mano cae SIEMPRE en el puno)
	var ep: Vector3 = s + upper_dir * UPPER_ARM
	var forearm: Vector3 = t - ep
	if forearm.length() < 0.001:
		forearm = -upper_dir
	forearm = forearm.normalized()
	var e_x: Vector3 = axis
	var e_y: Vector3 = -forearm
	var e_z: Vector3 = e_x.cross(e_y).normalized()
	e_x = e_y.cross(e_z).normalized()
	var elbow_world := Basis(e_x, e_y, e_z)
	elbow.basis = world_basis.inverse() * elbow_world
