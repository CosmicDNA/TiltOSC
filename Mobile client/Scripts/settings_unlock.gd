extends Control

const PASSMARK := 0.85
const THUMB_WIDTH := 60.0
const MIN_SLIDE_SECONDS := 0.6
const MAX_SLIDE_SECONDS := 2.5

const INPUT_NONE := 0
const INPUT_MOUSE := 1
const INPUT_TOUCH := 2

var dragging := false
var thumb_progress := 0.0
var drag_started_msec := 0
var last_pointer_x := 0.0
var last_pointer_msec := 0
var active_input := INPUT_NONE
var active_touch_index := -1
var threshold_crossed := false
var status_text := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100
	visible = true
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and (active_input == INPUT_NONE or active_input == INPUT_MOUSE):
			if event.pressed:
				_begin_drag(event.position.x, INPUT_MOUSE)
			else:
				_finish_drag()
	elif event is InputEventScreenTouch:
		if event.pressed and active_input == INPUT_NONE:
			_begin_drag(event.position.x, INPUT_TOUCH, event.index)
		elif not event.pressed and active_input == INPUT_TOUCH and event.index == active_touch_index:
			_finish_drag()
	elif event is InputEventMouseMotion and active_input == INPUT_MOUSE:
		_update_progress(event.position.x)
	elif event is InputEventScreenDrag and active_input == INPUT_TOUCH and event.index == active_touch_index:
		_update_progress(event.position.x)

func _begin_drag(pointer_x: float, input_type: int, touch_index: int = -1) -> void:
	if pointer_x > THUMB_WIDTH:
		return
	dragging = true
	active_input = input_type
	active_touch_index = touch_index
	drag_started_msec = Time.get_ticks_msec()
	last_pointer_x = pointer_x
	last_pointer_msec = drag_started_msec
	threshold_crossed = false
	status_text = ""
	if input_type == INPUT_TOUCH:
		Input.vibrate_handheld(25, 0.2)
	_update_progress(pointer_x)

func _update_progress(pointer_x: float) -> void:
	if not dragging:
		return
	var travel: float = max(size.x - THUMB_WIDTH, 1.0)
	var now_msec := Time.get_ticks_msec()
	var speed: float = abs(pointer_x - last_pointer_x) * 1000.0 / max(now_msec - last_pointer_msec, 1)
	if thumb_progress < PASSMARK and (pointer_x - THUMB_WIDTH * 0.5) / travel >= PASSMARK and not threshold_crossed:
		var haptic_strength: float = clamp(speed / 1200.0, 0.15, 1.0)
		var haptic_duration: int = int(clampf(35.0 + haptic_strength * 65.0, 35.0, 100.0))
		Input.vibrate_handheld(haptic_duration, haptic_strength)
		threshold_crossed = true
	thumb_progress = clamp((pointer_x - THUMB_WIDTH * 0.5) / travel, 0.0, 1.0)
	last_pointer_x = pointer_x
	last_pointer_msec = now_msec
	queue_redraw()

func _finish_drag() -> void:
	if not dragging:
		return
	var elapsed_seconds := float(Time.get_ticks_msec() - drag_started_msec) / 1000.0
	dragging = false
	active_input = INPUT_NONE
	active_touch_index = -1
	if thumb_progress >= PASSMARK and elapsed_seconds >= MIN_SLIDE_SECONDS and elapsed_seconds <= MAX_SLIDE_SECONDS:
		Input.vibrate_handheld(80, 0.7)
		get_tree().change_scene_to_file("res://Scenes/Preferences.tscn")
		return

	Input.vibrate_handheld(45, 0.3)
	if thumb_progress >= PASSMARK and elapsed_seconds < MIN_SLIDE_SECONDS:
		status_text = "Too fast - try again"
	elif elapsed_seconds > MAX_SLIDE_SECONDS:
		status_text = "Too slow - try again"
	else:
		status_text = ""
	thumb_progress = 0.0
	threshold_crossed = false
	queue_redraw()

func _draw() -> void:
	var track_rect := Rect2(Vector2.ZERO, size)
	draw_style_box(_rounded_style(Color("#171d26"), 12.0), track_rect)

	var passmark_x := (size.x - THUMB_WIDTH) * PASSMARK + THUMB_WIDTH * 0.5
	draw_rect(Rect2(passmark_x, 6.0, 2.0, size.y - 12.0), Color("#4e8de7"))

	var thumb_x := thumb_progress * (size.x - THUMB_WIDTH)
	var thumb_rect := Rect2(thumb_x, 4.0, THUMB_WIDTH, size.y - 8.0)
	draw_style_box(_rounded_style(Color("#4e8de7"), 10.0), thumb_rect)

	var font := ThemeDB.fallback_font
	if not status_text.is_empty():
		var status_font_size := 18
		var status_size := font.get_string_size(status_text, HORIZONTAL_ALIGNMENT_LEFT, -1, status_font_size)
		draw_string(font, Vector2((size.x - status_size.x) * 0.5, (size.y + status_font_size * 0.35) * 0.5), status_text, HORIZONTAL_ALIGNMENT_LEFT, -1, status_font_size, Color("#ffffff"))
	else:
		var gear_font_size := 28
		var gear := "\u2699"
		var gear_size := font.get_string_size(gear, HORIZONTAL_ALIGNMENT_LEFT, -1, gear_font_size)
		var gear_baseline := (size.y - gear_size.y) * 0.5 + gear_size.y * 0.8
		draw_string(font, Vector2(thumb_x + (THUMB_WIDTH - gear_size.x) * 0.5, gear_baseline), gear, HORIZONTAL_ALIGNMENT_LEFT, -1, gear_font_size, Color("#171d26"))

		var arrow_font_size := 30
		var arrow := "\u2192"
		var arrow_size := font.get_string_size(arrow, HORIZONTAL_ALIGNMENT_LEFT, -1, arrow_font_size)
		var arrow_baseline := (size.y - arrow_size.y) * 0.5 + arrow_size.y * 0.8 - 5.0
		draw_string(font, Vector2((size.x - arrow_size.x) * 0.5, arrow_baseline), arrow, HORIZONTAL_ALIGNMENT_LEFT, -1, arrow_font_size, Color("#ffffff"))

func _rounded_style(color: Color, radius: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = int(radius)
	style.corner_radius_top_right = int(radius)
	style.corner_radius_bottom_left = int(radius)
	style.corner_radius_bottom_right = int(radius)
	return style
