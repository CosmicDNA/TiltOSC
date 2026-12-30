extends Control

const PASSMARK := 0.85
const THUMB_WIDTH := 60.0

var dragging := false
var thumb_progress := 0.0
var threshold_crossed := false
var last_pointer_x := 0.0
var last_pointer_time := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100
	visible = true
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging = true
				last_pointer_x = event.position.x
				last_pointer_time = Time.get_ticks_msec() / 1000.0
				_update_progress(event.position.x)
			else:
				_finish_drag()
	elif event is InputEventScreenTouch:
		if event.pressed:
			dragging = true
			last_pointer_x = event.position.x
			last_pointer_time = Time.get_ticks_msec() / 1000.0
			_update_progress(event.position.x)
		else:
			_finish_drag()
	elif dragging and (event is InputEventMouseMotion or event is InputEventScreenDrag):
		_update_progress(event.position.x)

func _update_progress(pointer_x: float) -> void:
	var travel: float = max(size.x - THUMB_WIDTH, 1.0)
	var now := Time.get_ticks_msec() / 1000.0
	var speed := 0.0
	if last_pointer_time > 0.0:
		speed = abs(pointer_x - last_pointer_x) / max(now - last_pointer_time, 0.001)

	if dragging and thumb_progress < PASSMARK and pointer_x >= size.x * PASSMARK:
		var haptic_strength: float = clamp(speed / 1200.0, 0.15, 1.0)
		var haptic_duration: int = int(clampf(35.0 + haptic_strength * 65.0, 35.0, 100.0))
		Input.vibrate_handheld(haptic_duration, haptic_strength)
		threshold_crossed = true

	thumb_progress = clamp((pointer_x - THUMB_WIDTH * 0.5) / travel, 0.0, 1.0)
	last_pointer_x = pointer_x
	last_pointer_time = now
	queue_redraw()

func _finish_drag() -> void:
	dragging = false
	if thumb_progress >= PASSMARK:
		get_tree().change_scene_to_file("res://Scenes/Preferences.tscn")
		return
	thumb_progress = 0.0
	threshold_crossed = false
	last_pointer_time = 0.0
	queue_redraw()

func _draw() -> void:
	var track_rect: Rect2 = Rect2(Vector2.ZERO, size)
	draw_style_box(_rounded_style(Color("#171d26"), 12.0), track_rect)

	var passmark_x: float = size.x * PASSMARK
	draw_rect(Rect2(passmark_x, 6.0, 2.0, size.y - 12.0), Color("#4e8de7"))

	var thumb_x: float = thumb_progress * (size.x - THUMB_WIDTH)
	var thumb_rect: Rect2 = Rect2(thumb_x, 4.0, THUMB_WIDTH, size.y - 8.0)
	draw_style_box(_rounded_style(Color("#4e8de7"), 10.0), thumb_rect)

	var font: Font = ThemeDB.fallback_font
	var gear_font_size: int = 28
	var gear := "\u2699"
	var gear_size: Vector2 = font.get_string_size(gear, HORIZONTAL_ALIGNMENT_LEFT, -1, gear_font_size)
	var gear_baseline: float = (size.y - gear_size.y) * 0.5 + gear_size.y * 0.8
	draw_string(
		font,
		Vector2(thumb_x + (THUMB_WIDTH - gear_size.x) * 0.5, gear_baseline),
		gear,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		gear_font_size,
		Color("#171d26")
	)

	var arrow_font_size: int = 30
	var arrow := "\u2192"
	var arrow_size: Vector2 = font.get_string_size(arrow, HORIZONTAL_ALIGNMENT_LEFT, -1, arrow_font_size)
	var arrow_baseline: float = (size.y - arrow_size.y) * 0.5 + arrow_size.y * 0.8 - 5.0
	draw_string(
		font,
		Vector2((size.x - arrow_size.x) * 0.5, arrow_baseline),
		arrow,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		arrow_font_size,
		Color("#ffffff")
	)

func _rounded_style(color: Color, radius: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = int(radius)
	style.corner_radius_top_right = int(radius)
	style.corner_radius_bottom_left = int(radius)
	style.corner_radius_bottom_right = int(radius)
	return style
