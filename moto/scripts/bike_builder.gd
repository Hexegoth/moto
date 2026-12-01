extends RefCounted
class_name BikeBuilder
## Construye el modelo low poly de la moto todoterreno con primitivas.
## Devuelve referencias utiles: visual_root, front_fork (para girar), ruedas (para girar visualmente).

static func _mat(c: Color, rough: float = 0.6, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metallic
	return m

static func _box(size: Vector3, mat: Material, pos: Vector3, parent: Node, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func mat_shock_spring() -> StandardMaterial3D:
	var m := _mat(Color(0.90, 0.15, 0.15), 0.35, 0.35) # muelle rojo metalizado
	return m

static func _cyl(r_top: float, r_bot: float, h: float, mat: Material, pos: Vector3, parent: Node, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bot
	mesh.height = h
	mesh.radial_segments = 12
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

## Crea una rueda: neumatico (cilindro oscuro) + llanta + tacos.
## El cilindro se rota para que su eje sea X (lateral), como una rueda real.
static func build_wheel(parent: Node, pos: Vector3) -> Dictionary:
	var wheel_root := Node3D.new()
	wheel_root.position = pos
	parent.add_child(wheel_root)

	var mat_tire := _mat(Color(0.08, 0.08, 0.08), 0.95)
	var mat_rim := _mat(Color(0.85, 0.85, 0.85), 0.35, 0.6)
	var mat_spoke := _mat(Color(0.70, 0.70, 0.70), 0.4, 0.5)

	# Neumatico: cilindro con eje en X -> rotar Z 90°
	var tire := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.35
	tm.bottom_radius = 0.35
	tm.height = 0.14
	tm.radial_segments = 18
	tire.mesh = tm
	tire.material_override = mat_tire
	tire.rotation = Vector3(0, 0, PI / 2.0)
	wheel_root.add_child(tire)

	# Llanta
	var rim := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.20
	rm.bottom_radius = 0.20
	rm.height = 0.15
	rm.radial_segments = 12
	rim.mesh = rm
	rim.material_override = mat_rim
	rim.rotation = Vector3(0, 0, PI / 2.0)
	wheel_root.add_child(rim)

	# Radios (cajas finas cruzadas)
	for i in range(4):
		var ang: float = float(i) * PI / 4.0
		var spoke := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.02, 0.36, 0.02)
		spoke.mesh = sm
		spoke.material_override = mat_spoke
		spoke.rotation = Vector3(ang, 0, 0)
		wheel_root.add_child(spoke)

	# Tacos del neumatico (pequenos bloques alrededor)
	for i in range(10):
		var ang2: float = float(i) * TAU / 10.0
		var lug := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.16, 0.05, 0.06)
		lug.mesh = lm
		lug.material_override = mat_tire
		lug.position = Vector3(0, sin(ang2) * 0.35, cos(ang2) * 0.35)
		lug.rotation = Vector3(ang2, 0, 0)
		wheel_root.add_child(lug)

	return {"root": wheel_root, "tire": tire}

## Construye toda la moto dentro de `parent` (el VehicleBody3D).
## Frente = -Z. Retorna diccionario con nodos para animar.
static func build_bike(parent: Node) -> Dictionary:
	var visual := Node3D.new()
	visual.name = "VisualRoot"
	parent.add_child(visual)

	var mat_frame := _mat(Color(0.90, 0.20, 0.15), 0.45, 0.2) # rojo
	var mat_black := _mat(Color(0.10, 0.10, 0.10), 0.7)
	var mat_seat := _mat(Color(0.12, 0.12, 0.12), 0.9)
	var mat_metal := _mat(Color(0.75, 0.75, 0.78), 0.3, 0.7)
	var mat_exhaust := _mat(Color(0.80, 0.82, 0.85), 0.25, 0.8)
	var mat_white := _mat(Color(0.95, 0.95, 0.95), 0.5)
	var mat_light := _mat(Color(1.0, 0.95, 0.60), 0.3)
	mat_light.emission_enabled = true
	mat_light.emission = Color(1.0, 0.9, 0.5)
	mat_light.emission_energy_multiplier = 0.6
	var mat_tail := _mat(Color(0.85, 0.10, 0.10), 0.25)
	mat_tail.emission_enabled = true
	mat_tail.emission = Color(0.95, 0.08, 0.05)
	mat_tail.emission_energy_multiplier = 1.4 # luz trasera visible de dia (freno)
	var mat_steel := _mat(Color(0.55, 0.56, 0.60), 0.35, 0.75)
	var mat_disc := _mat(Color(0.45, 0.46, 0.50), 0.3, 0.8)
	var mat_gun := _mat(Color(0.16, 0.16, 0.18), 0.5, 0.4)

	# Chasis / motor
	_box(Vector3(0.28, 0.30, 0.90), mat_frame, Vector3(0, 0.62, 0.10), visual)
	_box(Vector3(0.30, 0.22, 0.35), mat_black, Vector3(0, 0.48, 0.05), visual) # motor
	# Deposito
	_box(Vector3(0.30, 0.22, 0.45), mat_frame, Vector3(0, 0.82, -0.15), visual)
	# Asiento largo
	_box(Vector3(0.26, 0.10, 0.75), mat_seat, Vector3(0, 0.88, 0.35), visual)
	# Guardabarros trasero
	_box(Vector3(0.28, 0.04, 0.55), mat_frame, Vector3(0, 0.92, 0.85), visual, Vector3(0.25, 0, 0))
	# Guardabarros delantero (va con la horquilla)
	# Basculante (swingarm): pivote en el chasis, extremo trasero en el eje de la rueda
	var swingarm := Node3D.new()
	swingarm.name = "Swingarm"
	swingarm.position = Vector3(0, 0.52, 0.62)
	visual.add_child(swingarm)
	_box(Vector3(0.09, 0.06, 0.55), mat_frame, Vector3(-0.11, 0.0, 0.24), swingarm, Vector3(0.10, 0, 0))
	_box(Vector3(0.09, 0.06, 0.55), mat_frame, Vector3(0.11, 0.0, 0.24), swingarm, Vector3(0.10, 0, 0))
	# Bieleta del amortiguador
	_box(Vector3(0.08, 0.10, 0.08), mat_black, Vector3(0, 0.0, 0.46), swingarm)
	# Monoamortiguador inclinado (fijo por arriba al chasis): el visual se escala con la compresion
	var rear_shock := MeshInstance3D.new()
	var shock_mesh := CylinderMesh.new()
	shock_mesh.top_radius = 0.055
	shock_mesh.bottom_radius = 0.055
	shock_mesh.height = 0.42
	shock_mesh.radial_segments = 10
	rear_shock.mesh = shock_mesh
	rear_shock.material_override = mat_shock_spring()
	rear_shock.position = Vector3(0, 0.68, 0.55)
	rear_shock.rotation = Vector3(0.62, 0, 0)
	visual.add_child(rear_shock)

	# Escape lateral derecho
	_cyl(0.05, 0.05, 0.70, mat_exhaust, Vector3(0.20, 0.68, 0.45), visual, Vector3(PI / 2.0 - 0.15, 0, 0))
	# Silenciador
	_cyl(0.07, 0.07, 0.26, mat_exhaust, Vector3(0.20, 0.72, 0.84), visual, Vector3(PI / 2.0 - 0.22, 0, 0))
	# Aletas de refrigeracion del cilindro (4 laminas)
	for fi in range(4):
		_box(Vector3(0.34, 0.025, 0.30), mat_gun, Vector3(0, 0.42 + fi * 0.045, 0.05), visual)
	# Protector de carter (bash plate)
	_box(Vector3(0.34, 0.035, 0.46), mat_steel, Vector3(0, 0.315, 0.02), visual, Vector3(0.10, 0, 0))
	# Curva de escape desde el frente del motor
	_cyl(0.038, 0.038, 0.30, mat_exhaust, Vector3(0.07, 0.375, 0.02), visual, Vector3(1.38, 0, 0))
	# Tapon del deposito
	_cyl(0.035, 0.035, 0.02, mat_gun, Vector3(0, 0.935, -0.15), visual)
	# Tapa de llenado de aceite
	_cyl(0.022, 0.022, 0.02, mat_steel, Vector3(0.12, 0.60, 0.06), visual, Vector3(0, 0, PI / 2.0))
	# Cadena (izquierda) del pinon delantero a la corona trasera
	_box(Vector3(0.014, 0.028, 0.98), mat_gun, Vector3(-0.155, 0.375, 0.66), visual, Vector3(0.045, 0, 0))
	# Pinon delantero y su tapa
	_cyl(0.052, 0.052, 0.022, mat_steel, Vector3(-0.155, 0.42, 0.24), visual, Vector3(0, 0, PI / 2.0))
	# Corona trasera (disco) + centro
	_cyl(0.095, 0.095, 0.018, mat_steel, Vector3(-0.155, 0.35, 1.05), visual, Vector3(0, 0, PI / 2.0))
	_cyl(0.045, 0.045, 0.024, mat_gun, Vector3(-0.157, 0.35, 1.05), visual, Vector3(0, 0, PI / 2.0))
	# Radiador / placa frontal
	_box(Vector3(0.24, 0.22, 0.04), mat_white, Vector3(0, 0.815, -0.42), visual, Vector3(-0.2, 0, 0))
	# Faro
	_box(Vector3(0.16, 0.12, 0.06), mat_light, Vector3(0, 0.92, -0.45), visual, Vector3(-0.2, 0, 0))
	# Portanumeros laterales (blancas) con circulo negro de carrera
	for side in [-1.0, 1.0]:
		_box(Vector3(0.024, 0.17, 0.30), mat_white, Vector3(side * 0.175, 0.70, 0.28), visual)
		var disc := MeshInstance3D.new()
		var dm2 := CylinderMesh.new()
		dm2.top_radius = 0.055
		dm2.bottom_radius = 0.055
		dm2.height = 0.012
		dm2.radial_segments = 14
		disc.mesh = dm2
		disc.material_override = mat_gun
		disc.position = Vector3(side * 0.189, 0.70, 0.28)
		disc.rotation = Vector3(0, 0, PI / 2.0)
		visual.add_child(disc)
	# Tapacubos / shrouds del deposito (paneles laterales angulosos estilo MX)
	for side in [-1.0, 1.0]:
		var shroud := _box(Vector3(0.035, 0.14, 0.28), mat_frame, Vector3(side * 0.162, 0.755, -0.14), visual, Vector3(-0.30, 0.0, -side * 0.20))
	# Protectores laterales del silenciador
	_box(Vector3(0.03, 0.09, 0.24), mat_gun, Vector3(0.235, 0.715, 0.82), visual, Vector3(0.22, 0, 0))
	# Luz trasera
	_box(Vector3(0.12, 0.05, 0.03), mat_tail, Vector3(0, 0.90, 1.115), visual, Vector3(-0.30, 0, 0))
	# Portanumeros trasero (blanco, inclinado)
	_box(Vector3(0.17, 0.13, 0.02), mat_white, Vector3(0, 0.965, 1.045), visual, Vector3(0.50, 0, 0))
	# Estribos
	_box(Vector3(0.18, 0.04, 0.10), mat_metal, Vector3(-0.22, 0.45, 0.15), visual)
	_box(Vector3(0.18, 0.04, 0.10), mat_metal, Vector3(0.22, 0.45, 0.15), visual)
	# Palanca de marchas (izq) y pedal de freno trasero (dcha)
	_box(Vector3(0.10, 0.018, 0.035), mat_steel, Vector3(-0.285, 0.455, -0.02), visual, Vector3(0, 0.15, 0))
	_box(Vector3(0.10, 0.018, 0.035), mat_steel, Vector3(0.285, 0.455, 0.22), visual, Vector3(0, -0.15, 0))
	# Caballete lateral
	_box(Vector3(0.04, 0.38, 0.04), mat_metal, Vector3(-0.19, 0.32, 0.30), visual, Vector3(0, 0, 0.35))

	# Horquilla delantera (gira con la direccion)
	var fork := Node3D.new()
	fork.name = "FrontFork"
	fork.position = Vector3(0, 0.95, -0.38)
	visual.add_child(fork)
	# Barras altas (stanchions): fijas a la tija
	_cyl(0.022, 0.022, 0.45, mat_metal, Vector3(-0.09, -0.13, -0.03), fork, Vector3(0.25, 0, 0))
	_cyl(0.022, 0.022, 0.45, mat_metal, Vector3(0.09, -0.13, -0.03), fork, Vector3(0.25, 0, 0))
	# Discos de freno laterales (delantero y trasero)
	var fdisc := MeshInstance3D.new()
	var fdm := CylinderMesh.new()
	fdm.top_radius = 0.135
	fdm.bottom_radius = 0.135
	fdm.height = 0.018
	fdm.radial_segments = 16
	fdisc.mesh = fdm
	fdisc.material_override = mat_disc
	fdisc.position = Vector3(-0.085, -0.60, -0.62)
	fdisc.rotation = Vector3(0, 0, PI / 2.0)
	fork.add_child(fdisc)
	# Pinza de freno delantera (roja)
	_box(Vector3(0.05, 0.07, 0.09), _mat(Color(0.80, 0.10, 0.10), 0.4, 0.2), Vector3(-0.10, -0.50, -0.55), fork)
	# Slider (botellas): se mueve con la rueda -> visual de compresion
	var front_slider := Node3D.new()
	front_slider.name = "FrontSlider"
	fork.add_child(front_slider)
	# Botellas exteriores de la barra
	_cyl(0.030, 0.032, 0.38, mat_black, Vector3(-0.09, -0.42, -0.075), front_slider, Vector3(0.25, 0, 0))
	_cyl(0.030, 0.032, 0.38, mat_black, Vector3(0.09, -0.42, -0.075), front_slider, Vector3(0.25, 0, 0))
	# Guarda-barras blancos estilo MX (cubren el frente de las botellas)
	for side in [-1.0, 1.0]:
		_box(Vector3(0.075, 0.30, 0.055), mat_white, Vector3(side * 0.09, -0.40, -0.115), front_slider, Vector3(0.25, 0, 0))
	# Guardabarros delantero unido al slider (sube y baja con la rueda)
	_box(Vector3(0.26, 0.04, 0.55), mat_frame, Vector3(0, -0.28, -0.17), front_slider, Vector3(0.35, 0, 0))
	# Placa dorsal delantera
	_box(Vector3(0.24, 0.28, 0.03), mat_white, Vector3(0, 0.05, -0.10), fork, Vector3(0.2, 0, 0))

	# Disco de freno trasero (junto a la corona, lado opuesto de la cadena)
	var rdisc := MeshInstance3D.new()
	var rdm := CylinderMesh.new()
	rdm.top_radius = 0.12
	rdm.bottom_radius = 0.12
	rdm.height = 0.016
	rdm.radial_segments = 16
	rdisc.mesh = rdm
	rdisc.material_override = mat_disc
	rdisc.position = Vector3(0.085, 0.35, 1.05)
	rdisc.rotation = Vector3(0, 0, PI / 2.0)
	visual.add_child(rdisc)
	# Almohadilla del manillar (crossbar pad)
	_box(Vector3(0.14, 0.055, 0.055), _mat(Color(0.80, 0.10, 0.10), 0.5), Vector3(0, 0.245, 0.035), fork)
	# Manillar, punos y espejos unidos a la horquilla para que giren con la direccion
	_cyl(0.02, 0.02, 0.55, mat_metal, Vector3(0, 0.23, 0.035), fork, Vector3(0, 0, PI / 2.0))
	_cyl(0.03, 0.03, 0.10, mat_black, Vector3(-0.28, 0.23, 0.035), fork, Vector3(0, 0, PI / 2.0))
	_cyl(0.03, 0.03, 0.10, mat_black, Vector3(0.28, 0.23, 0.035), fork, Vector3(0, 0, PI / 2.0))
	_box(Vector3(0.10, 0.06, 0.02), mat_black, Vector3(-0.30, 0.32, 0.035), fork)
	_box(Vector3(0.10, 0.06, 0.02), mat_black, Vector3(0.30, 0.32, 0.035), fork)
	# Nodos vacios para IK de las manos del piloto
	var grip_l := Node3D.new()
	grip_l.name = "GripLeft"
	grip_l.position = Vector3(-0.28, 0.23, 0.035)
	fork.add_child(grip_l)
	var grip_r := Node3D.new()
	grip_r.name = "GripRight"
	grip_r.position = Vector3(0.28, 0.23, 0.035)
	fork.add_child(grip_r)
	# Ruedas visuales (alineadas con las VehicleWheel3D fisicas)
	var front_wheel: Dictionary = build_wheel(fork, Vector3(0, -0.60, -0.62))
	var rear_wheel: Dictionary = build_wheel(visual, Vector3(0, 0.35, 1.05))

	return {
		"visual": visual,
		"fork": fork,
		"front_slider": front_slider,
		"swingarm": swingarm,
		"rear_shock": rear_shock,
		"front_wheel": front_wheel["root"],
		"rear_wheel": rear_wheel["root"],
		"grip_l": grip_l,
		"grip_r": grip_r,
	}
