extends CanvasLayer
class_name HUD
## Interfaz minima: velocidad, modo (a pie / en moto), ayuda de controles y aviso para subir/bajar.

var speed_label: Label
var mode_label: Label
var prompt_label: Label
var help_label: Label

func _ready() -> void:
	layer = 10

	speed_label = _make_label(Vector2(20, 16), 34)
	mode_label = _make_label(Vector2(20, 58), 22)
	prompt_label = _make_label(Vector2(20, 92), 20)
	help_label = _make_label(Vector2(20, 0), 16)
	help_label.anchor_left = 0.0
	help_label.anchor_top = 1.0
	help_label.anchor_right = 1.0
	help_label.anchor_bottom = 1.0
	help_label.offset_left = 20
	help_label.offset_top = -110
	help_label.offset_right = -20
	help_label.offset_bottom = -12
	help_label.text = "WASD mover / acelerar  •  Ratón cámara  •  E subir/bajar  •  E o R levantar moto si cae  •  ESPACIO saltar / freno  •  SHIFT correr  •  ESC liberar ratón"
	help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _make_label(pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	add_child(l)
	return l

func update_hud(speed_kmh: float, on_bike: bool, near_bike: bool, bike_tipped: bool = false) -> void:
	speed_label.text = "%d km/h" % int(round(speed_kmh))
	mode_label.text = "EN MOTO" if on_bike else "A PIE"
	if on_bike:
		prompt_label.text = "Pulsa E para bajarte  •  R levantar si vuelca"
	elif near_bike and bike_tipped:
		prompt_label.text = "Pulsa E o R para levantar la moto"
	elif near_bike:
		prompt_label.text = "Pulsa E para subirte a la moto"
	else:
		prompt_label.text = ""
