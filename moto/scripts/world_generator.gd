extends Node3D
class_name WorldGenerator
## Genera la llanura low poly: terreno ondulado 400x400 m, arroyo sinuoso con agua,
## pista de tierra circular, arboles, piedras, arbustos y limites del mapa.
## Todo procedural, sin assets externos. Semilla fija para que el mapa sea siempre el mismo.

const WORLD_SIZE: float = 400.0
const HALF: float = 200.0
const SEGMENTS: int = 128
const SEED: int = 20261201

var noise: FastNoiseLite
var rng := RandomNumberGenerator.new()

# Materiales / mallas compartidas para rendimiento
var mat_trunk: StandardMaterial3D
var mat_leaf_a: StandardMaterial3D
var mat_leaf_b: StandardMaterial3D
var mat_rock: StandardMaterial3D
var mat_bush: StandardMaterial3D
var trunk_mesh: CylinderMesh
var cone_mesh: CylinderMesh
var ball_mesh: SphereMesh
var rock_mesh: SphereMesh
var bush_mesh: CylinderMesh
var grass_mesh: CylinderMesh
var flower_mesh: SphereMesh
var log_mesh: CylinderMesh
var grass_mat_a: StandardMaterial3D
var grass_mat_b: StandardMaterial3D
var log_mat: StandardMaterial3D
var flower_mats: Array[StandardMaterial3D] = []
var reed_mesh: CylinderMesh
var reed_mat: StandardMaterial3D
var tunnel_floors: Array[float] = []
var _tunnel_flatten_on: bool = false

func _ready() -> void:
	rng.seed = SEED
	noise = FastNoiseLite.new()
	noise.seed = SEED
	noise.frequency = 0.012
	noise.fractal_octaves = 3
	_prepare_tunnel_floors() # necesita get_height() SIN el aplanado de tuneles activo
	_make_shared_assets()
	_build_terrain()
	_build_stream_water()
	_build_dirt_track()
	_scatter_trees()
	_scatter_rocks()
	_scatter_bushes()
	_scatter_grass()
	_scatter_flowers()
	_scatter_reeds()
	_scatter_logs()
	_build_ramps()
	_build_tunnels()
	_build_boundaries()
	_build_mountains()
	_build_clouds()

## Calcula UNA VEZ la altura del piso de cada tunel (sin el aplanado de tuneles)
func _prepare_tunnel_floors() -> void:
	tunnel_floors.clear()
	_tunnel_flatten_on = false
	for t in TUNNELS:
		tunnel_floors.append(get_height(t[0], t[1]))
	_tunnel_flatten_on = true

## True si (x,z) esta peligrosamente cerca de un tunel o una rampa (para no spawnear cosas encima)
func _clear_of_structures(x: float, z: float, extra: float = 0.0) -> bool:
	for t in TUNNELS:
		if Vector2(x - t[0], z - t[1]).length() < 10.5 + extra:
			return false
	for r in RAMPS:
		if Vector2(x - r[0], z - r[1]).length() < 5.5 + extra:
			return false
	return true

func _mat(c: Color, rough: float = 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _make_shared_assets() -> void:
	mat_trunk = _mat(Color(0.35, 0.22, 0.12))
	mat_leaf_a = _mat(Color(0.20, 0.55, 0.22))
	mat_leaf_b = _mat(Color(0.30, 0.65, 0.28))
	mat_rock = _mat(Color(0.55, 0.55, 0.58))
	mat_bush = _mat(Color(0.25, 0.60, 0.30))

	trunk_mesh = CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 2.4
	trunk_mesh.radial_segments = 7

	cone_mesh = CylinderMesh.new()
	cone_mesh.top_radius = 0.0
	cone_mesh.bottom_radius = 1.35
	cone_mesh.height = 2.8
	cone_mesh.radial_segments = 8

	ball_mesh = SphereMesh.new()
	ball_mesh.radius = 1.25
	ball_mesh.height = 2.5
	ball_mesh.radial_segments = 8
	ball_mesh.rings = 5

	rock_mesh = SphereMesh.new()
	rock_mesh.radius = 1.0
	rock_mesh.height = 2.0
	rock_mesh.radial_segments = 7
	rock_mesh.rings = 4

	bush_mesh = CylinderMesh.new()
	bush_mesh.top_radius = 0.0
	bush_mesh.bottom_radius = 0.55
	bush_mesh.height = 0.7
	bush_mesh.radial_segments = 6

	grass_mesh = CylinderMesh.new()
	grass_mesh.top_radius = 0.0
	grass_mesh.bottom_radius = 0.16
	grass_mesh.height = 0.55
	grass_mesh.radial_segments = 5
	grass_mat_a = _mat(Color(0.36, 0.68, 0.26))
	grass_mat_b = _mat(Color(0.46, 0.74, 0.30))

	flower_mesh = SphereMesh.new()
	flower_mesh.radius = 0.075
	flower_mesh.height = 0.15
	flower_mesh.radial_segments = 6
	flower_mesh.rings = 4
	for c in [Color(0.95, 0.35, 0.45), Color(0.98, 0.85, 0.25), Color(0.85, 0.55, 0.95), Color(0.95, 0.95, 0.95), Color(0.98, 0.55, 0.20)]:
		var fm := _mat(c, 0.7)
		flower_mats.append(fm)

	reed_mesh = CylinderMesh.new()
	reed_mesh.top_radius = 0.015
	reed_mesh.bottom_radius = 0.055
	reed_mesh.height = 1.5
	reed_mesh.radial_segments = 5
	reed_mat = _mat(Color(0.36, 0.52, 0.20), 0.9)

	log_mesh = CylinderMesh.new()
	log_mesh.top_radius = 0.16
	log_mesh.bottom_radius = 0.19
	log_mesh.height = 1.9
	log_mesh.radial_segments = 8
	log_mat = _mat(Color(0.42, 0.28, 0.15))

## Depresiones deterministicas (zonas bajas / canteras): (x, z, profundidad, radio)
const DEPRESSIONS: Array = [
	[48.0, -58.0, 2.4, 11.0],
	[-78.0, 72.0, 2.8, 12.0],
	[-18.0, 58.0, 1.7, 8.0],
	[132.0, 8.0, 2.2, 10.0],
]

## Rampas de salto deterministicas: (x, z, yaw, ancho, largo)
const RAMPS: Array = [
	[20.0, 62.0, 0.8, 3.0, 6.4],
	[-38.0, -64.0, 2.4, 3.0, 6.0],
	[14.0, 118.0, 4.2, 3.2, 6.8],
	[-118.0, 30.0, 1.6, 3.0, 6.2],
]

## Tuneles: (x, z, yaw del eje). Aplanado en estadio + taludes laterales en get_height()
const TUNNELS: Array = [
	[-64.0, -18.0, 0.0],
	[88.0, 96.0, 0.0],
]

## Monticulos deterministicos para saltar (x, z, altura, radio) — EXAGERADOS
const MOUNDS: Array = [
	[70.0, 35.0, 3.0, 8.0],
	[-65.0, -45.0, 2.4, 6.5],
	[25.0, -95.0, 3.4, 7.5],
	[-95.0, 60.0, 2.2, 6.0],
	[120.0, -30.0, 4.2, 9.0],
	[-30.0, 110.0, 2.6, 7.0],
	[135.0, 80.0, 3.0, 7.5],
	[-140.0, -90.0, 3.6, 8.5],
	[-120.0, 140.0, 2.8, 7.0],
	[95.0, -120.0, 3.2, 8.0],
]

## Altura del terreno en (x,z). Misma funcion para malla, agua, pista y colocacion de objetos.
func get_height(x: float, z: float) -> float:
	var h: float = noise.get_noise_2d(x, z) * 6.2
	h += noise.get_noise_2d(x * 3.0 + 100.0, z * 3.0) * 0.75
	var dist_c0: float = Vector2(x, z).length()
	# Colinas grandes lejos del centro (EXAGERADO: hasta ~10 m de desnivel)
	if dist_c0 > 40.0:
		var big: float = clampf((dist_c0 - 40.0) / 55.0, 0.0, 1.0)
		h += noise.get_noise_2d(x * 0.045 + 777.0, z * 0.045 + 333.0) * 11.5 * big
	# Rugosidad fina fuera del centro (EXAGERADO: baches grandes)
	if dist_c0 > 26.0:
		var rough: float = clampf((dist_c0 - 26.0) / 32.0, 0.0, 1.0)
		h += noise.get_noise_2d(x * 1.6 + 200.0, z * 1.6 - 150.0) * 1.35 * rough
	# Rodillos (rollers): una banda de lomos de ritmo para saltar, al noreste
	var u: float = x * 0.8 + z * 0.6
	var v: float = -x * 0.6 + z * 0.8
	if absf(v) < 26.0 and u > 45.0 and u < 165.0:
		var env: float = 1.0 - absf(v) / 26.0
		env *= smoothstep(45.0, 70.0, u) * (1.0 - smoothstep(140.0, 165.0, u))
		h += pow(maxf(0.0, sin(u * 0.55)), 1.6) * 1.5 * env
	# Monticulos de salto
	for m in MOUNDS:
		var d: float = Vector2(x - m[0], z - m[1]).length()
		if d < m[3]:
			var t: float = d / m[3] # 0 en el centro -> 1 en el borde
			h += pow(cos(t * PI) * 0.5 + 0.5, 1.4) * m[2]
	# Depresiones (cuencas): zonas marcadamente mas bajas
	for dep in DEPRESSIONS:
		var dd: float = Vector2(x - dep[0], z - dep[1]).length()
		if dd < dep[3]:
			var td: float = dd / dep[3]
			h -= pow(cos(td * PI) * 0.5 + 0.5, 1.4) * dep[2]
	# Arroyo: cauce sinuoso que cruza el mapa en Z
	var sx: float = stream_x(z)
	var dist_stream: float = absf(x - sx)
	if dist_stream < 10.0:
		var t: float = clampf(1.0 - dist_stream / 10.0, 0.0, 1.0)
		h -= pow(t, 1.6) * 2.3
	# Tuneles: piso llano garantizado bajo el casco (estadio a lo largo del eje)
	if _tunnel_flatten_on:
		for i in range(TUNNELS.size()):
			var tun: Array = TUNNELS[i]
			var tyaw: float = tun[2]
			var dx: float = x - tun[0]
			var dz: float = z - tun[1]
			var ca: float = cos(tyaw)
			var sa: float = sin(tyaw)
			var tu: float = ca * dx + sa * dz # a lo largo del eje
			var tv: float = -sa * dx + ca * dz # a traves
			var across_d: float = maxf(0.0, absf(tv) - 3.6)
			var along_d: float = maxf(0.0, absf(tu) - 7.0)
			var dt: float = sqrt(across_d * across_d + along_d * along_d)
			var bt: float = clampf(dt / 5.0, 0.0, 1.0)
			bt = bt * bt * (3.0 - 2.0 * bt)
			h = lerpf(tunnel_floors[i], h, bt)
		# Taludes (terraplenes de hierba) flanqueando el tunel: el casco queda medio enterrado
		for i in range(TUNNELS.size()):
			var tun: Array = TUNNELS[i]
			var tyaw: float = tun[2]
			var dx: float = x - tun[0]
			var dz: float = z - tun[1]
			var ca: float = cos(tyaw)
			var sa: float = sin(tyaw)
			var tu: float = ca * dx + sa * dz
			var tv: float = -sa * dx + ca * dz
			var along: float = 1.0 - smoothstep(6.0, 9.5, absf(tu))
			var across: float = smoothstep(4.1, 5.2, absf(tv)) * (1.0 - smoothstep(8.0, 10.5, absf(tv)))
			h += 3.6 * along * across
	# Aplanar el centro (spawn + pista)
	var dist_center: float = Vector2(x, z).length()
	if dist_center < 34.0:
		var blend: float = clampf((dist_center - 12.0) / 22.0, 0.0, 1.0)
		h = lerpf(0.0, h, blend)
	# Colinas en los bordes para cerrar el mapa visualmente
	var edge: float = maxf(absf(x), absf(z))
	if edge > 165.0:
		h += (edge - 165.0) * 0.22
	return h

func stream_x(z: float) -> float:
	return sin(z * 0.018) * 38.0 + sin(z * 0.005 + 1.3) * 18.0

func _ground_color(x: float, z: float, h: float) -> Color:
	var dist_stream: float = absf(x - stream_x(z))
	if dist_stream < 5.5:
		return Color(0.76, 0.68, 0.48) # arena del arroyo
	# Variacion de verde con ruido
	var v: float = noise.get_noise_2d(x * 0.08 + 500.0, z * 0.08) * 0.5 + 0.5
	var base := Color(0.32, 0.62, 0.24)
	var dry := Color(0.55, 0.62, 0.30)
	var c: Color = base.lerp(dry, v * 0.6)
	# Manchas de tierra/barro mas oscuras (parches)
	var patch: float = noise.get_noise_2d(x * 0.045 + 900.0, z * 0.045 - 700.0)
	if patch > 0.18:
		var w: float = clampf((patch - 0.18) / 0.35, 0.0, 1.0) * 0.75
		c = c.lerp(Color(0.42, 0.36, 0.24), w)
	# Un poco mas claro en alto
	c = c.lerp(Color(0.65, 0.68, 0.45), clampf(h / 6.0, 0.0, 0.35))
	return c

func _build_terrain() -> void:
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var step: float = WORLD_SIZE / float(SEGMENTS)

	for iz in range(SEGMENTS + 1):
		for ix in range(SEGMENTS + 1):
			var x: float = -HALF + float(ix) * step
			var z: float = -HALF + float(iz) * step
			var y: float = get_height(x, z)
			verts.append(Vector3(x, y, z))
			colors.append(_ground_color(x, z, y))

	for iz in range(SEGMENTS):
		for ix in range(SEGMENTS):
			var a: int = iz * (SEGMENTS + 1) + ix
			var b: int = a + 1
			var c: int = a + (SEGMENTS + 1)
			var d: int = c + 1
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# Normales suaves (low poly por la resolucion y los colores por vertice)
	mesh.surface_set_material(0, _terrain_material())

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)

	# Colision exacta con el terreno.
	# IMPORTANTE (Godot 4.7): ConcavePolygonShape3D con backface_collision=false
	# solo colisiona por el lado frontal; con el orden de indices de la malla
	# visual el rayo/cuerpo desde arriba atraviesa el suelo. Se activa
	# backface_collision para que la colision funcione desde arriba (y abajo).
	var faces := PackedVector3Array()
	for i in range(0, indices.size(), 3):
		faces.append(verts[indices[i]])
		faces.append(verts[indices[i + 1]])
		faces.append(verts[indices[i + 2]])
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	add_child(body)

func _terrain_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _build_stream_water() -> void:
	# Cinta de agua siguiendo el cauce
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	var uvs := PackedVector2Array()
	var step_z: float = 4.0
	var count: int = int(WORLD_SIZE / step_z)
	for i in range(count + 1):
		var z: float = -HALF + float(i) * step_z
		var cx: float = stream_x(z)
		var y: float = get_height(cx, z) + 0.55
		verts.append(Vector3(cx - 2.6, y, z))
		verts.append(Vector3(cx + 2.6, y, z))
		uvs.append(Vector2(0, float(i) * 0.25))
		uvs.append(Vector2(1, float(i) * 0.25))
		if i > 0:
			var a: int = (i - 1) * 2
			indices.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.15, 0.55, 0.85, 0.78)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.roughness = 0.15
	water_mat.metallic = 0.05
	water_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = water_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_dirt_track() -> void:
	# Pista circular de tierra alrededor del spawn (radio 24 m, ancho 5 m)
	var segs: int = 72
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(segs + 1):
		var ang: float = float(i) / float(segs) * TAU
		var dir := Vector2(cos(ang), sin(ang))
		for side in [-1.0, 1.0]:
			var r: float = 24.0 + side * 2.5
			var x: float = dir.x * r
			var z: float = dir.y * r
			verts.append(Vector3(x, get_height(x, z) + 0.06, z))
		if i > 0:
			var a: int = (i - 1) * 2
			indices.append_array(PackedInt32Array([a, a + 2, a + 1, a + 1, a + 2, a + 3]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var track_mat := _mat(Color(0.55, 0.42, 0.28))
	track_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = track_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _is_clear_spot(x: float, z: float, min_center_dist: float) -> bool:
	if Vector2(x, z).length() < min_center_dist:
		return false
	if absf(x - stream_x(z)) < 7.0:
		return false
	# Evitar la pista circular
	var ring: float = absf(Vector2(x, z).length() - 24.0)
	if ring < 4.0:
		return false
	if maxf(absf(x), absf(z)) > 185.0:
		return false
	if not _clear_of_structures(x, z):
		return false
	return true

func _scatter_trees() -> void:
	var placed: int = 0
	var tries: int = 0
	while placed < 190 and tries < 3000:
		tries += 1
		var x: float = rng.randf_range(-HALF + 8.0, HALF - 8.0)
		var z: float = rng.randf_range(-HALF + 8.0, HALF - 8.0)
		if not _is_clear_spot(x, z, 10.0):
			continue
		_spawn_tree(x, z)
		placed += 1

func _spawn_tree(x: float, z: float) -> void:
	var y: float = get_height(x, z)
	var tree := Node3D.new()
	tree.position = Vector3(x, y, z)
	tree.rotation.y = rng.randf() * TAU
	var s: float = rng.randf_range(0.8, 1.5)
	tree.scale = Vector3(s, s * rng.randf_range(0.9, 1.25), s)
	add_child(tree)

	var trunk := MeshInstance3D.new()
	trunk.mesh = trunk_mesh
	trunk.material_override = mat_trunk
	trunk.position = Vector3(0, 1.2, 0)
	tree.add_child(trunk)

	var leaf_mat: Material = mat_leaf_a if rng.randf() < 0.6 else mat_leaf_b
	if rng.randf() < 0.55:
		# Pino / conifera: 2 conos
		var c1 := MeshInstance3D.new()
		c1.mesh = cone_mesh
		c1.material_override = leaf_mat
		c1.position = Vector3(0, 3.2, 0)
		tree.add_child(c1)
		var c2 := MeshInstance3D.new()
		c2.mesh = cone_mesh
		c2.material_override = leaf_mat
		c2.position = Vector3(0, 4.4, 0)
		c2.scale = Vector3(0.7, 0.7, 0.7)
		tree.add_child(c2)
	else:
		# Arbol frondoso: copa esferica low poly
		var b := MeshInstance3D.new()
		b.mesh = ball_mesh
		b.material_override = leaf_mat
		b.position = Vector3(0, 3.4, 0)
		tree.add_child(b)

	# Colision con el tronco (la moto y el jugador chocan)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.34 # unidad: el nodo ya escala por s (antes -> doble escalado e inflado invisible)
	cyl.height = 3.4
	col.shape = cyl
	col.position = Vector3(0, 1.7, 0)
	body.add_child(col)
	tree.add_child(body)

func _scatter_rocks() -> void:
	var placed: int = 0
	var tries: int = 0
	while placed < 130 and tries < 2500:
		tries += 1
		var x: float = rng.randf_range(-HALF + 6.0, HALF - 6.0)
		var z: float = rng.randf_range(-HALF + 6.0, HALF - 6.0)
		if not _is_clear_spot(x, z, 8.0):
			continue
		_spawn_rock(x, z)
		placed += 1

func _spawn_rock(x: float, z: float) -> void:
	var y: float = get_height(x, z)
	var rock := Node3D.new()
	rock.position = Vector3(x, y + 0.15, z)
	rock.rotation = Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.4)
	var s: float = rng.randf_range(0.35, 1.6)
	# Algunas rocas grandes como obstaculos
	if rng.randf() < 0.12:
		s = rng.randf_range(1.8, 2.6)
	rock.scale = Vector3(s, s * rng.randf_range(0.55, 0.85), s)
	add_child(rock)

	var mi := MeshInstance3D.new()
	mi.mesh = rock_mesh
	mi.material_override = mat_rock
	rock.add_child(mi)

	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.95 # unidad: el nodo escala hasta 2.6x (antes -> burbuja invisible enorme o minuscula)
	col.shape = sph
	body.add_child(col)
	rock.add_child(body)

func _scatter_bushes() -> void:
	for i in range(380):
		var x: float = rng.randf_range(-HALF + 5.0, HALF - 5.0)
		var z: float = rng.randf_range(-HALF + 5.0, HALF - 5.0)
		if not _is_clear_spot(x, z, 6.0):
			continue
		var y: float = get_height(x, z)
		var b := MeshInstance3D.new()
		b.mesh = bush_mesh
		b.material_override = mat_bush
		b.position = Vector3(x, y + 0.3, z)
		b.rotation.y = rng.randf() * TAU
		var s: float = rng.randf_range(0.6, 1.4)
		b.scale = Vector3(s, s, s)
		add_child(b)

func _scatter_grass() -> void:
	# Hierba tupida: manchones de conitos verde claro/oscuro
	var placed: int = 0
	var tries: int = 0
	while placed < 560 and tries < 5500:
		tries += 1
		var x: float = rng.randf_range(-HALF + 4.0, HALF - 4.0)
		var z: float = rng.randf_range(-HALF + 4.0, HALF - 4.0)
		if Vector2(x, z).length() > 190.0:
			continue
		if absf(x - stream_x(z)) < 3.0: # no en el agua
			continue
		if not _clear_of_structures(x, z, 1.0):
			continue
		var y: float = get_height(x, z)
		var tuft := MeshInstance3D.new()
		tuft.mesh = grass_mesh
		tuft.material_override = grass_mat_a if rng.randf() < 0.5 else grass_mat_b
		tuft.position = Vector3(x, y + 0.22, z)
		tuft.rotation.y = rng.randf() * TAU
		var s: float = rng.randf_range(0.7, 1.6)
		tuft.scale = Vector3(s, s * rng.randf_range(0.8, 1.5), s)
		tuft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(tuft)
		placed += 1

func _scatter_flowers() -> void:
	# Florecillas de colores sobre la pradera
	var placed: int = 0
	var tries: int = 0
	while placed < 240 and tries < 3800:
		tries += 1
		var x: float = rng.randf_range(-HALF + 4.0, HALF - 4.0)
		var z: float = rng.randf_range(-HALF + 4.0, HALF - 4.0)
		if Vector2(x, z).length() > 170.0:
			continue
		if absf(x - stream_x(z)) < 3.0:
			continue
		if not _clear_of_structures(x, z, 1.0):
			continue
		var y: float = get_height(x, z)
		var f := MeshInstance3D.new()
		f.mesh = flower_mesh
		f.material_override = flower_mats[rng.randi() % flower_mats.size()]
		f.position = Vector3(x, y + 0.30 + rng.randf() * 0.1, z)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(f)
		placed += 1

func _scatter_logs() -> void:
	# Troncos caidos: obstaculos que se pueden saltar
	var placed: int = 0
	var tries: int = 0
	while placed < 14 and tries < 1200:
		tries += 1
		var x: float = rng.randf_range(-HALF + 10.0, HALF - 10.0)
		var z: float = rng.randf_range(-HALF + 10.0, HALF - 10.0)
		if not _is_clear_spot(x, z, 12.0):
			continue
		var y: float = get_height(x, z)
		var log := Node3D.new()
		log.position = Vector3(x, y + 0.17, z)
		log.rotation.y = rng.randf() * TAU
		add_child(log)
		var mi := MeshInstance3D.new()
		mi.mesh = log_mesh
		mi.material_override = log_mat
		mi.rotation = Vector3(0, 0, PI / 2.0) # acostado
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		log.add_child(mi)
		# Colision: caja a lo largo del tronco
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.9, 0.35, 0.35)
		col.shape = box
		col.position = Vector3.ZERO
		body.add_child(col)
		log.add_child(body)
		placed += 1

func _scatter_reeds() -> void:
	# Juncos junto al cauce (plantas altas de ribera)
	var placed: int = 0
	var tries: int = 0
	while placed < 90 and tries < 1600:
		tries += 1
		var z: float = rng.randf_range(-HALF + 6.0, HALF - 6.0)
		var side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var x: float = stream_x(z) + side * rng.randf_range(3.4, 6.2)
		if Vector2(x, z).length() > 195.0:
			continue
		if not _clear_of_structures(x, z, 0.5):
			continue
		var y: float = get_height(x, z)
		var reed := MeshInstance3D.new()
		reed.mesh = reed_mesh
		reed.material_override = reed_mat
		reed.position = Vector3(x, y + 0.70, z)
		reed.rotation.y = rng.randf() * TAU
		var s: float = rng.randf_range(0.7, 1.3)
		reed.scale = Vector3(s, s * rng.randf_range(0.9, 1.5), s)
		reed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(reed)
		placed += 1

func _build_ramps() -> void:
	# Rampas de salto: tabla inclinada de madera con laterales, franja blanca y patas.
	# El borde alto mira hacia +Z local (el yaw define hacia donde lanzan).
	var wood := _mat(Color(0.55, 0.38, 0.20), 0.8)
	var wood_dark := _mat(Color(0.40, 0.27, 0.14), 0.9)
	var stripe := _mat(Color(0.92, 0.92, 0.90), 0.6)
	for i in range(RAMPS.size()):
		var r: Array = RAMPS[i]
		var x: float = r[0]
		var z: float = r[1]
		var yaw: float = r[2]
		var w: float = r[3]
		var length: float = r[4]
		var y: float = get_height(x, z)
		var tilt: float = 0.30
		var lip_y: float = 0.95 + sin(tilt) * (length * 0.5)
		var lip_z: float = cos(tilt) * (length * 0.5)
		var ramp := Node3D.new()
		ramp.name = "Ramp%d" % i
		ramp.position = Vector3(x, y, z)
		ramp.rotation.y = yaw
		add_child(ramp)
		# Tabla inclinada (muerde el suelo por atras, corona al frente)
		var deck := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(w, 0.28, length)
		deck.mesh = dm
		deck.material_override = wood
		deck.position = Vector3(0, 0.95, 0)
		deck.rotation.x = -tilt
		deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		ramp.add_child(deck)
		# Laterales de seguridad
		for side in [-1.0, 1.0]:
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.18, 0.5, length)
			bar.mesh = bm
			bar.material_override = wood_dark
			bar.position = Vector3(side * (w * 0.5 + 0.06), 1.15, 0)
			bar.rotation.x = -tilt
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			ramp.add_child(bar)
			# Colision del lateral (madera maciza: frena la rueda, no atraviesa)
			var bbody := StaticBody3D.new()
			var bcol := CollisionShape3D.new()
			var bbox := BoxShape3D.new()
			bbox.size = Vector3(0.18, 0.5, length)
			bcol.shape = bbox
			bcol.position = Vector3(side * (w * 0.5 + 0.06), 1.15, 0)
			bcol.rotation = Vector3(-tilt, 0, 0)
			bbody.add_child(bcol)
			ramp.add_child(bbody)
		# Franja blanca en el labio delantero
		var lip := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(w + 0.3, 0.08, 0.3)
		lip.mesh = lm
		lip.material_override = stripe
		lip.position = Vector3(0, lip_y + 0.10, lip_z)
		lip.rotation.x = -tilt
		lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		ramp.add_child(lip)
		# Patas bajo el borde alto
		for side in [-1.0, 1.0]:
			var leg := MeshInstance3D.new()
			var gm := BoxMesh.new()
			gm.size = Vector3(0.22, lip_y, 0.22)
			leg.mesh = gm
			leg.material_override = wood_dark
			leg.position = Vector3(side * (w * 0.5 - 0.2), lip_y * 0.5, lip_z - 0.3)
			ramp.add_child(leg)
		# Colision: caja inclinada como la tabla
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(w, 0.28, length)
		col.shape = box
		col.position = Vector3(0, 0.95, 0)
		col.rotation = Vector3(-tilt, 0, 0)
		body.add_child(col)
		ramp.add_child(body)

func _build_tunnels() -> void:
	# Tunel: media-cuna abierta (ArrayMesh, sin tapas) + portales de hormigon +
	# luz calida interior + colision concava con backface_collision.
	var shell_mat := _mat(Color(0.42, 0.36, 0.30), 1.0) # roca
	shell_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var concrete := _mat(Color(0.52, 0.52, 0.50), 0.9)
	var radius: float = 3.0
	var length: float = 11.0
	var segs: int = 18
	for i in range(TUNNELS.size()):
		var t: Array = TUNNELS[i]
		var floor_y: float = tunnel_floors[i]
		var root := Node3D.new()
		root.name = "Tunnel%d" % i
		root.position = Vector3(t[0], floor_y - 0.05, t[1])
		root.rotation.y = t[2]
		add_child(root)
		# Casco semi-cilindrico abierto en los extremos
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var indices := PackedInt32Array()
		for ix in range(2):
			var x: float = -length * 0.5 + float(ix) * length
			for iu in range(segs + 1):
				var u: float = float(iu) / float(segs) * PI
				# Irregularidad de roca: desplaza el casco para que parezca un afloramiento natural
				var jag: float = 1.0 + 0.16 * sin(u * 5.0 + x * 0.9 + 1.7) * cos(u * 2.0 - x * 0.5 + 0.4) + 0.08 * sin(u * 9.0 + x * 1.7)
				var z: float = cos(u) * radius * jag
				var y: float = sin(u) * radius * jag
				verts.append(Vector3(x, y, z))
				normals.append(Vector3(0.0, sin(u), cos(u)))
		for iu in range(segs):
			var a: int = iu
			var b: int = iu + 1
			var c: int = (segs + 1) + iu
			var d: int = (segs + 1) + iu + 1
			indices.append_array(PackedInt32Array([a, b, c, b, d, c]))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_INDEX] = indices
		var tunnel_mesh := ArrayMesh.new()
		tunnel_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.mesh = tunnel_mesh
		mi.material_override = shell_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(mi)
		# Portales: 2 pilares + dintel por boca
		for side in [-1.0, 1.0]:
			var x: float = side * (length * 0.5)
			for pz in [-2.45, 2.45]:
				var pillar := MeshInstance3D.new()
				var pm := BoxMesh.new()
				pm.size = Vector3(0.7, 3.1, 0.6)
				pillar.mesh = pm
				pillar.material_override = concrete
				pillar.position = Vector3(x, 1.5, pz)
				pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				root.add_child(pillar)
			var lintel := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.7, 0.7, 5.5)
			lintel.mesh = lm
			lintel.material_override = concrete
			lintel.position = Vector3(x, 3.3, 0.0)
			lintel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(lintel)
			# Colision del portal (los postes y el dintel son de hormigon: chocan)
			var pbody := StaticBody3D.new()
			for pz2 in [-2.45, 2.45]:
				var pcol := CollisionShape3D.new()
				var pbox := BoxShape3D.new()
				pbox.size = Vector3(0.7, 3.1, 0.6)
				pcol.shape = pbox
				pcol.position = Vector3(x, 1.5, pz2)
				pbody.add_child(pcol)
			var lcol := CollisionShape3D.new()
			var lbox := BoxShape3D.new()
			lbox.size = Vector3(0.7, 0.7, 5.5)
			lcol.shape = lbox
			lcol.position = Vector3(x, 3.3, 0.0)
			pbody.add_child(lcol)
			root.add_child(pbody)
		# Luz calida tenue dentro del tunel
		var ol := OmniLight3D.new()
		ol.light_color = Color(1.0, 0.85, 0.62)
		ol.light_energy = 1.6
		ol.omni_range = 7.0
		ol.position = Vector3(0, 2.3, 0)
		root.add_child(ol)
		# Colision concava del arco (ambas caras)
		var faces := PackedVector3Array()
		for i2 in range(0, indices.size(), 3):
			faces.append(verts[indices[i2]])
			faces.append(verts[indices[i2 + 1]])
			faces.append(verts[indices[i2 + 2]])
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		shape.backface_collision = true
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		col.shape = shape
		body.add_child(col)
		root.add_child(body)

func _build_mountains() -> void:
	# Cordillera lejana: conos grandes azulados fuera del limite jugable
	var m := _mat(Color(0.38, 0.44, 0.58), 1.0)
	var m_snow := _mat(Color(0.92, 0.93, 0.96), 1.0)
	var defs: Array = [
		[Vector3(-260.0, 0.0, -140.0), 55.0, 75.0],
		[Vector3(-240.0, 0.0, 90.0), 45.0, 60.0],
		[Vector3(0.0, 0.0, -270.0), 60.0, 80.0],
		[Vector3(80.0, 0.0, -250.0), 42.0, 55.0],
		[Vector3(270.0, 0.0, 40.0), 55.0, 70.0],
		[Vector3(230.0, 0.0, -160.0), 38.0, 50.0],
		[Vector3(40.0, 0.0, 265.0), 50.0, 65.0],
		[Vector3(-90.0, 0.0, 245.0), 40.0, 55.0],
	]
	for d in defs:
		var pos: Vector3 = d[0]
		var radius: float = d[1]
		var hgt: float = d[2]
		var cone := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = radius
		mesh.height = hgt
		mesh.radial_segments = 9
		cone.mesh = mesh
		cone.material_override = m
		cone.position = Vector3(pos.x, hgt * 0.5 - 2.0, pos.z)
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cone)
		# Nieve en la cima
		var cap := MeshInstance3D.new()
		var cap_mesh := CylinderMesh.new()
		cap_mesh.top_radius = 0.0
		cap_mesh.bottom_radius = radius * 0.34
		cap_mesh.height = hgt * 0.30
		cap_mesh.radial_segments = 9
		cap.mesh = cap_mesh
		cap.material_override = m_snow
		cap.position = Vector3(pos.x, hgt - hgt * 0.17 - 2.0, pos.z)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cap)

func _build_clouds() -> void:
	# Nubes low poly flotando alto (sin sombras para no ensuciar)
	var cloud_mat := _mat(Color(0.98, 0.99, 1.0), 1.0)
	cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var cloud_rng := RandomNumberGenerator.new()
	cloud_rng.seed = 987123
	for i in range(9):
		var cloud := Node3D.new()
		cloud.position = Vector3(cloud_rng.randf_range(-230.0, 230.0), cloud_rng.randf_range(48.0, 72.0), cloud_rng.randf_range(-230.0, 230.0))
		add_child(cloud)
		var lumps: int = cloud_rng.randi_range(3, 5)
		for j in range(lumps):
			var lump := MeshInstance3D.new()
			var lm := SphereMesh.new()
			lm.radius = cloud_rng.randf_range(2.2, 4.2)
			lm.height = lm.radius * 1.15
			lm.radial_segments = 7
			lm.rings = 4
			lump.mesh = lm
			lump.material_override = cloud_mat
			lump.position = Vector3(float(j) * 3.4 - float(lumps) * 1.7, cloud_rng.randf_range(-0.6, 0.6), cloud_rng.randf_range(-1.4, 1.4))
			lump.scale = Vector3(1.35, 0.75, 1.0)
			lump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cloud.add_child(lump)

func _build_boundaries() -> void:
	# Muros invisibles en los 4 bordes para no salirse del mapa
	var defs: Array = [
		[Vector3(0, 3, -HALF), Vector3(WORLD_SIZE + 20.0, 8.0, 2.0)],
		[Vector3(0, 3, HALF), Vector3(WORLD_SIZE + 20.0, 8.0, 2.0)],
		[Vector3(-HALF, 3, 0), Vector3(2.0, 8.0, WORLD_SIZE + 20.0)],
		[Vector3(HALF, 3, 0), Vector3(2.0, 8.0, WORLD_SIZE + 20.0)],
	]
	for d in defs:
		var body := StaticBody3D.new()
		body.position = d[0]
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = d[1]
		col.shape = box
		body.add_child(col)
		add_child(body)
