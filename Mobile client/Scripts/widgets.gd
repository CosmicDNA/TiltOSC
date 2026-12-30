extends Control

# OSC messengers for each widget
@export var trigger: Node
@export var cluster: Node
@export var auxiliary: Node
@export var leftstick: Node
@export var rightstick: Node

var up = [0.0]
var down = [1.0]
var left_stick_active := false
var left_stick_touch_index := -1

var rumble_large_motor := 0.0
var rumble_small_motor := 0.0
var rumble_amplitude := 0.0
var rumble_reconnect_elapsed := 0.0
var rumble_socket := WebSocketPeer.new()
var rumble_socket_connected := false
var rumble_plugin = null

func _ready() -> void:
	LoadNetworkConfig.load_network_conf($"../OSC/OSCClient")
	var leftstick_control = $"MarginContainer/RootLayout/LeftStick"
	leftstick_control.gui_input.connect(_on_leftstick_gui_input)
	var osc_client = $"../OSC/OSCClient"
	var config = ConfigFile.new()
	config.load("user://settings.cfg")
	var rumble_ip = config.get_value("network", "ip", osc_client.ip_address)
	var error = rumble_socket.connect_to_url("ws://%s:4648" % rumble_ip)
	if error != OK:
		push_error("Could not connect rumble WebSocket.")
	if Engine.has_singleton("TiltOSCRumble"):
		rumble_plugin = Engine.get_singleton("TiltOSCRumble")

func _process(delta: float) -> void:
	# Left stick inputs
	var left_input = Input.get_vector("lstick_left", "lstick_right", "lstick_up", "lstick_down") # Reads left stick analogue outputs clamped to +-1.0
	leftstick.send_message([left_input.x, left_input.y, left_stick_active]) # Sends X and Y values and whether the stick is held
	
	# Right stick
	var right_input = Input.get_vector("rstick_left", "rstick_right", "rstick_up", "rstick_down") # Reads left stick analogue outputs clamped to +-1.0
	rightstick.send_message([right_input.x, right_input.y]) # Sends X and Y values for rright stick

	rumble_socket.poll()
	if rumble_socket.get_ready_state() == WebSocketPeer.STATE_OPEN and not rumble_socket_connected:
		rumble_socket_connected = true
	elif rumble_socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		if rumble_socket_connected and rumble_plugin != null:
			rumble_plugin.stop_rumble()
		rumble_socket_connected = false
		rumble_reconnect_elapsed += delta
		if rumble_reconnect_elapsed >= 2.0:
			var osc_client = $"../OSC/OSCClient"
			var config = ConfigFile.new()
			config.load("user://settings.cfg")
			var rumble_ip = config.get_value("network", "ip", osc_client.ip_address)
			rumble_socket.connect_to_url("ws://%s:4648" % rumble_ip)
			rumble_reconnect_elapsed = 0.0

	while rumble_socket.get_available_packet_count() > 0:
		var packet = rumble_socket.get_packet()
		var message = JSON.parse_string(packet.get_string_from_utf8())
		if message is Dictionary:
			_apply_rumble_message(message)

func _on_leftstick_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			left_stick_touch_index = event.index
			left_stick_active = true
		elif event.index == left_stick_touch_index:
			left_stick_touch_index = -1
			left_stick_active = false
	elif event is InputEventScreenDrag and event.index == left_stick_touch_index:
		left_stick_active = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		left_stick_active = event.pressed

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and rumble_plugin != null:
		rumble_plugin.stop_rumble()

func _apply_rumble_message(message: Dictionary) -> void:
	var large_motor := 0.0
	var small_motor := 0.0
	if message.has("large_motor"):
		var large_type = typeof(message["large_motor"])
		if large_type != TYPE_FLOAT and large_type != TYPE_INT:
			push_warning("Ignoring rumble feedback with a non-numeric large motor value.")
			return
		large_motor = clampf(float(message["large_motor"]), 0.0, 1.0)
	if message.has("small_motor"):
		var small_type = typeof(message["small_motor"])
		if small_type != TYPE_FLOAT and small_type != TYPE_INT:
			push_warning("Ignoring rumble feedback with a non-numeric small motor value.")
			return
		small_motor = clampf(float(message["small_motor"]), 0.0, 1.0)
	if not message.has("intensity") and not message.has("large_motor") and not message.has("small_motor"):
		push_warning("Ignoring malformed rumble feedback message.")
		return
	rumble_large_motor = large_motor
	rumble_small_motor = small_motor
	if message.has("intensity"):
		var intensity_type = typeof(message["intensity"])
		if intensity_type == TYPE_FLOAT or intensity_type == TYPE_INT:
			var intensity := float(message["intensity"])
			rumble_amplitude = clampf(
				intensity / 100.0 if intensity > 1.0 else intensity,
				0.0,
				1.0
			)
	else:
		rumble_amplitude = (large_motor + small_motor) / 2.0
	if rumble_amplitude > 0.0:
		if rumble_plugin != null:
			rumble_plugin.start_rumble(rumble_amplitude)
		else:
			Input.vibrate_handheld(100, rumble_amplitude)
	elif rumble_plugin != null:
		rumble_plugin.stop_rumble()


# Settings menu
func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/Preferences.tscn")


'''
OSC syntax examples for quick reference

<NodeName>.send_message(<Message>)

<NodeName>.osc_address = "<Address>"
'''


'''
Controller layout widgets
'''


## Triggers

# LT up/down
func _on_lt_button_down() -> void:
	trigger.osc_address = "/lt"
	trigger.send_message(down)
func _on_lt_button_up() -> void:
	trigger.osc_address = "/lt"
	trigger.send_message(up)

# RT up/down
func _on_rt_button_down() -> void:
	trigger.osc_address = "/rt"
	trigger.send_message(down)
	print("RT down")

func _on_rt_button_up() -> void:
	trigger.osc_address = "/rt"
	trigger.send_message(up)
	print("RT up")


# LB up/down
func _on_lb_button_down() -> void:
	trigger.osc_address = "/lb"
	trigger.send_message(down)

func _on_lb_button_up() -> void:
	trigger.osc_address = "/lb"
	trigger.send_message(up)


# RB up/down
func _on_rb_button_down() -> void:
	trigger.osc_address = "/rb"
	trigger.send_message(down)

func _on_rb_button_up() -> void:
	trigger.osc_address = "/rb"
	trigger.send_message(up)


## Button Cluster

# Y up/down
func _on_y_button_down() -> void:
	cluster.osc_address = "/y_button"
	cluster.send_message(down)

func _on_y_button_up() -> void:
	cluster.osc_address = "/y_button"
	cluster.send_message(up)


# X up/down
func _on_x_button_down() -> void:
	cluster.osc_address = "/x_button"
	cluster.send_message(down)

func _on_x_button_up() -> void:
	cluster.osc_address = "/x_button"
	cluster.send_message(up)


# B up/down
func _on_b_button_down() -> void:
	cluster.osc_address = "/b_button"
	cluster.send_message(down)

func _on_b_button_up() -> void:
	cluster.osc_address = "/b_button"
	cluster.send_message(up)


# A up/down
func _on_a_button_down() -> void:
	cluster.osc_address = "/a_button"
	cluster.send_message(down)

func _on_a_button_up() -> void:
	cluster.osc_address = "/a_button"
	cluster.send_message(up)


## D Pad

# UP button up/down
func _on_up_button_down() -> void:
	auxiliary.osc_address = "/up_button"
	auxiliary.send_message(down)

func _on_up_button_up() -> void:
	auxiliary.osc_address = "/up_button"
	auxiliary.send_message(up)


# DOWN button up/down
func _on_down_button_down() -> void:
	auxiliary.osc_address = "/down_button"
	auxiliary.send_message(down)

func _on_down_button_up() -> void:
	auxiliary.osc_address = "/down_button"
	auxiliary.send_message(up)


# LEFT button up/down
func _on_left_button_down() -> void:
	auxiliary.osc_address = "/left_button"
	auxiliary.send_message(down)

func _on_left_button_up() -> void:
	auxiliary.osc_address = "/left_button"
	auxiliary.send_message(up)


# RIGHT button up/down
func _on_right_button_down() -> void:
	auxiliary.osc_address = "/right_button"
	auxiliary.send_message(down)

func _on_right_button_up() -> void:
	auxiliary.osc_address = "/right_button"
	auxiliary.send_message(up)


## Auxiliary

# Back button up/down
func _on_back_button_down() -> void:
	auxiliary.osc_address = "/back"
	auxiliary.send_message(down)

func _on_back_button_up() -> void:
	auxiliary.osc_address = "/back"
	auxiliary.send_message(up)


# Guide button up/down
func _on_guide_button_down() -> void:
	auxiliary.osc_address = "/guide"
	auxiliary.send_message(down)

func _on_guide_button_up() -> void:
	auxiliary.osc_address = "/guide"
	auxiliary.send_message(up)


# Start button up/down
func _on_start_button_down() -> void:
	auxiliary.osc_address = "/start"
	auxiliary.send_message(down)

func _on_start_button_up() -> void:
	auxiliary.osc_address = "/start"
	auxiliary.send_message(up)


# Quick calibration
func _on_quick_calib_pressed() -> void:
	auxiliary.osc_address = "/landscape"
	auxiliary.send_message([])
