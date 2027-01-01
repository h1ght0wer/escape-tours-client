## Configuration Manager — persists user settings and server URL.
extends Node

const _SETTINGS_PATH: String = "user://escape_tours_settings.cfg"

# Signals
signal config_loaded()
signal config_saved()
signal settings_changed(key: String, value: Variant)


# Configurable values
var server_url: String = "ws://localhost:3001"
var player_name: String = ""
var debug_mode: bool = false


func _ready() -> void:
	load_config()


func load_config() -> void:
	var config: ConfigFile = ConfigFile.new()
	var err: Error = config.load(_SETTINGS_PATH)
	if err == OK:
		server_url = config.get_value("connection", "server_url", "ws://localhost:3001")
		player_name = config.get_value("player", "name", "")
		debug_mode = config.get_value("debug", "enabled", false)
	config_loaded.emit()
	if debug_mode:
		print("[ConfigManager] Config loaded successfully")


func save_config() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("connection", "server_url", server_url)
	config.set_value("player", "name", player_name)
	config.set_value("debug", "enabled", debug_mode)
	var err: Error = config.save(_SETTINGS_PATH)
	if err == OK:
		config_saved.emit()
		if debug_mode:
			print("[ConfigManager] Config saved successfully")
	else:
		push_error("[ConfigManager] Failed to save config: %d" % err)


func set_server_url(url: String) -> void:
	server_url = url
	save_config()
	settings_changed.emit("server_url", url)


func set_player_name(name: String) -> void:
	player_name = name
	save_config()
	settings_changed.emit("player_name", name)
