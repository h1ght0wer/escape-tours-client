## Device Manager — detects platform and capabilities.
class_name DeviceManager
extends Node


enum DeviceType { DESKTOP, TABLET, PHONE, UNKNOWN }


var device_type: DeviceType = DeviceType.UNKNOWN
var is_mobile: bool = false
var is_desktop: bool = false
var screen_width: int = 1280
var screen_height: int = 720


func _ready() -> void:
	_detect_device()


func _detect_device() -> void:
	var viewport := get_viewport()
	screen_width = viewport.get_visible_rect().size.x
	screen_height = viewport.get_visible_rect().size.y
	
	if OS.is_unix_desktop() or OS.is_windows() or OS.is_macos():
		device_type = DeviceType.DESKTOP
		is_desktop = true
		# Estimate if it might be a large tablet
		if screen_width > 1024 and screen_width < 1400:
			device_type = DeviceType.TABLET
		else:
			device_type = DeviceType.DESKTOP
	elif OS.has_feature("android") or OS.has_feature("ios"):
		device_type = DeviceType.PHONE
		is_mobile = true
	else:
		device_type = DeviceType.UNKNOWN


func get_device_name() -> String:
	match device_type:
		DeviceType.DESKTOP: return "Desktop"
		DeviceType.TABLET: return "Tablet"
		DeviceType.PHONE: return "Phone"
		_: return "Unknown"
