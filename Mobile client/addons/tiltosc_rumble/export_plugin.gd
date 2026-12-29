@tool
extends EditorPlugin

var export_plugin: AndroidExportPlugin


func _enter_tree() -> void:
	export_plugin = AndroidExportPlugin.new()
	add_export_plugin(export_plugin)


func _exit_tree() -> void:
	remove_export_plugin(export_plugin)
	export_plugin = null


class AndroidExportPlugin extends EditorExportPlugin:
	func _supports_platform(platform) -> bool:
		return platform is EditorExportPlatformAndroid


	func _get_android_libraries(platform, debug) -> PackedStringArray:
		if debug:
			return PackedStringArray(["res://addons/tiltosc_rumble/bin/debug/tiltosc_rumble-debug.aar"])
		return PackedStringArray(["res://addons/tiltosc_rumble/bin/release/tiltosc_rumble-release.aar"])


	func _get_name() -> String:
		return "TiltOSC Rumble"
