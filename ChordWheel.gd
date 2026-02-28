extends Control

@export var guitar_path: NodePath

var guitar: Node

var chord_names: Array[String] = []

var selected_index: int = -1
var last_valid_index: int = -1

var wheel_open: bool = false
var preview_mode: bool = true

var center: Vector2
var locked_center: Vector2

var outer_radius: float = 150.0
var inner_radius: float = 55.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	guitar = get_node(guitar_path)
	guitar.chord_changed.connect(_on_chord_changed)
	_refresh_chords()
	center = get_local_mouse_position()
	show()


func _refresh_chords() -> void:
	chord_names.clear()
	for key in guitar.chords.keys():
		chord_names.append(str(key))


func _on_chord_changed(_name: String) -> void:
	_refresh_chords()
	queue_redraw()


func _input(event: InputEvent) -> void:

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			_open_wheel()
		else:
			_confirm_selection()

	if event is InputEventKey and event.pressed:

		if event.keycode == KEY_Q:
			guitar.change_tab(-1)

		if event.keycode == KEY_E:
			guitar.change_tab(1)

		if event.keycode == KEY_SPACE:
			guitar.strum("down", 1.0, 0.03)


func _process(_delta: float) -> void:

	if preview_mode:
		center = get_local_mouse_position()
		queue_redraw()

	if wheel_open:
		_update_selection()
		queue_redraw()


func _open_wheel() -> void:
	if chord_names.is_empty():
		return

	wheel_open = true
	preview_mode = false
	selected_index = -1
	last_valid_index = -1
	locked_center = get_local_mouse_position()
	center = locked_center


func _confirm_selection() -> void:
	if last_valid_index >= 0 and last_valid_index < chord_names.size():
		var name: String = chord_names[last_valid_index]
		guitar.set_chord(name)
		guitar.strum("down", 1.0, 0.03)

	wheel_open = false
	preview_mode = true


func _update_selection() -> void:

	if chord_names.is_empty():
		return

	var mouse_pos: Vector2 = get_local_mouse_position()
	var dir: Vector2 = mouse_pos - locked_center

	if dir.length() < inner_radius:
		return

	var angle: float = atan2(dir.y, dir.x)
	if angle < 0.0:
		angle += TAU

	var slice: float = TAU / float(chord_names.size())
	selected_index = int(angle / slice)
	last_valid_index = selected_index


func _draw() -> void:

	if preview_mode and not wheel_open:
		draw_circle(center, 8.0, Color(1, 0.85, 0.3, 0.9))
		return

	if not wheel_open:
		return

	if chord_names.is_empty():
		return

	var slice_angle: float = TAU / float(chord_names.size())

	draw_circle(center, outer_radius + 15.0, Color(0,0,0,0.85))
	draw_circle(center, outer_radius, Color(0.15,0.15,0.15))
	draw_circle(center, outer_radius, Color(1,1,1,0.08), false, 2.0)

	for i in range(chord_names.size()):

		var start: float = float(i) * slice_angle
		var end: float = start + slice_angle

		var color: Color = Color(1,1,1,0.05)

		if i == selected_index:
			color = Color(1.0, 0.8, 0.3, 0.65)

		_draw_slice(center, inner_radius, outer_radius, start, end, color)

		var mid: float = start + slice_angle / 2.0
		var text_pos: Vector2 = center + Vector2(cos(mid), sin(mid)) * (outer_radius - 35.0)

		draw_string(
			get_theme_default_font(),
			text_pos,
			chord_names[i],
			HORIZONTAL_ALIGNMENT_CENTER,
			-1,
			18,
			Color(1,1,1,0.95)
		)

	draw_circle(center, inner_radius, Color(0.08,0.08,0.08))
	draw_circle(center, inner_radius, Color(1,1,1,0.08), false, 2.0)

	draw_string(
		get_theme_default_font(),
		center - Vector2(0, -8),
		guitar.current_chord,
		HORIZONTAL_ALIGNMENT_CENTER,
		-1,
		28,
		Color(1.0, 0.85, 0.3)
	)

	var tab_names: Array[String] = ["um","dois","tres","quatro"]
	var tab_text: String = tab_names[guitar.current_tab]

	draw_string(
		get_theme_default_font(),
		center + Vector2(0, outer_radius + 30.0),
		tab_text,
		HORIZONTAL_ALIGNMENT_CENTER,
		-1,
		16,
		Color(1,1,1,0.7)
	)


func _draw_slice(c: Vector2, inner_r: float, outer_r: float, start: float, end: float, color: Color) -> void:
	var points: Array[Vector2] = []
	var steps: int = 28

	for i in range(steps + 1):
		var t: float = lerp(start, end, float(i) / float(steps))
		points.append(c + Vector2(cos(t), sin(t)) * outer_r)

	for i in range(steps, -1, -1):
		var t: float = lerp(start, end, float(i) / float(steps))
		points.append(c + Vector2(cos(t), sin(t)) * inner_r)

	draw_colored_polygon(points, color)
