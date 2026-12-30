## Home screen — main entry point with navigation to stories, lobby, and settings.
class_name Home
extends Control

# Signals for navigation
signal story_browser_requested()
signal lobby_requested()
signal solo_requested()
signal settings_requested()


@onready var story_browser_btn: Button = $VBoxContainer/StoryBrowserBtn
@onready var create_lobby_btn: Button = $VBoxContainer/CreateLobbyBtn
@onready var join_lobby_btn: Button = $VBoxContainer/JoinLobbyBtn
@onready var solo_btn: Button = $VBoxContainer/SoloBtn
@onready var settings_btn: Button = $VBoxContainer/SettingsBtn


func _ready() -> void:
	story_browser_btn.pressed.connect(_on_story_browser_pressed)
	create_lobby_btn.pressed.connect(_on_create_lobby_pressed)
	join_lobby_btn.pressed.connect(_on_join_lobby_pressed)
	solo_btn.pressed.connect(_on_solo_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)


func _on_story_browser_pressed() -> void:
	story_browser_requested.emit()


func _on_create_lobby_pressed() -> void:
	lobby_requested.emit()


func _on_join_lobby_pressed() -> void:
	lobby_requested.emit()


func _on_solo_pressed() -> void:
	solo_requested.emit()


func _on_settings_pressed() -> void:
	settings_requested.emit()
