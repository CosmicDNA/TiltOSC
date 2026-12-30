extends Control

const PASSMARK := 0.85
const THUMB_WIDTH := 60.0

var dragging := false
var thumb_progress := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging = true
				_update_progress(event.position.x)
			else:
				_finish_drag()
	elif event is InputEventScreenTouch:
		if event.pressed:
			dragging = true
			_update_progress(event.position.x)
		else:
			_finish_drag()
	elif dragging and (event is InputEventMouseMotion or event is InputEventScreenDrag):
		_update_progress(event.position.x)

func _update_progress(pointer_x: float) -> void:
	var travel := max(size.x - THUMB_WIDTH, 1.0)
	thumb_progress = clamp((pointer_x - THUMB_WIDTH * 0.5) / travel, 0.0, 1.0)
	queue_redraw()

func _finish_drag() -> void:
	dragging = false
	if thumb_progress >= PASSMARK:
		get_tree().change_scene_to_file("res://Scenes/Preferences.tscn")
		return
	thumb_progress = 0.0
	queue_redraw()

func _draw() -> void:
	var track_rect := Rect2(Vector2.ZERO, size)
	draw_style_box(_rounded_style(Color("#171d26"), 12.0), track_rect)

	var passmark_x := size.x * PASSMARK
	draw_rect(Rect2(passmark_x, 6.0, 2.0, size.y - 12.0), Color("#4e8de7"))

	var thumb_x := thumb_progress * (size.x - THUMB_WIDTH)
	var thumb_rect := Rect2(thumb_x, 4.0, THUMB_WIDTH, size.y - 8.0)
	draw_style_box(_rounded_style(Color("#4e8de7"), 10.0), thumb_rect)

	var font := ThemeDB.fallback_font
	var font_size := 20
	var label := "Slide to settings"
	var label_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(
		font,
		Vector2((size.x - label_size.x) * 0.5, (size.y + font_size * 0.35) * 0.5),
		label,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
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
