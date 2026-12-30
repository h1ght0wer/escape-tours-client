## Settings screen — configuration options.
class_name Settings
extends Control

# Signals
signal back_requested()


@onready var back_btn: Button = $VBoxContainer/BackBtn
@onready var server_url_input: LineEdit = $VBoxContainer/ServerURLPanel/ServerURLInput
@onready var player_name_input: LineEdit = $VBoxContainer/PlayerNamePanel/PlayerNameInput
@onready var save_btn: Button = $VBoxContainer/SaveBtn
@onready var status_label: Label = $VBoxContainer/StatusLabel


func _ready() -> void:
	back_btn.pressed.connect(_on_back_pressed)
	save_btn.pressed.connect(_on_save_pressed)
	
	# Load current settings
	_load_settings()


func _load_settings() -> void:
	if ConfigManager != null:
		server_url_input.text = ConfigManager.server_url
		player_name_input.text = ConfigManager.player_name


func _on_back_pressed() -> void:
	back_requested.emit()


func _on_save_pressed() -> void:
	if ConfigManager != null:
		var new_server_url := server_url_input.text.strip_edges()
		var new_player_name := player_name_input.text.strip_edges()
		
		ConfigManager.set_server_url(new_server_url)
		ConfigManager.set_player_name(new_player_name)
		
		status_label.text = "Settings saved!"
		status_label.add_theme_color_override("font_color", Color(0, 1, 0))


func _on_settings_changed(key: String, value: Variant) -> void:
	if key == "server_url":
		# Trigger reconnection if connected
		if NetworkManager != null:
			NetworkManager.close_connection()
			NetworkManager.server_url = value
			# Reconnect logic would go here
			pass
