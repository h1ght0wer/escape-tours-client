## Story detail — shows story info and navigation buttons.
class_name StoryDetail
extends Control


# Signals
signal back_requested()
signal play_solo_requested(story_id: String)
signal join_group_requested(story_id: String)
signal create_group_requested(story_id: String)


@onready var back_btn: Button = $VBoxContainer/BackBtn
@onready var play_solo_btn: Button = $VBoxContainer/PlaySoloBtn
@onready var join_group_btn: Button = $VBoxContainer/JoinGroupBtn
@onready var create_group_btn: Button = $VBoxContainer/CreateGroupBtn
@onready var story_title_label: Label = $VBoxContainer/StoryInfoPanel/TitleLabel
@onready var story_description_label: Label = $VBoxContainer/StoryInfoPanel/DescriptionLabel
@onready var story_duration_label: Label = $VBoxContainer/StoryInfoPanel/DurationLabel


var current_story_id: String = ""


func _ready() -> void:
	back_btn.pressed.connect(_on_back_pressed)
	play_solo_btn.pressed.connect(_on_play_solo_pressed)
	join_group_btn.pressed.connect(_on_join_group_pressed)
	create_group_btn.pressed.connect(_on_create_group_pressed)


func set_story(story_id: String) -> void:
	current_story_id = story_id
	
	if LocalStore != null:
		var story := LocalStore.get_story(story_id)
		if not story.is_empty():
			_display_story(story)
			return
	
	# Fallback: try to load from server
	if NetworkManager != null:
		NetworkManager.fetch_stories()
		NetworkManager.connected_to_server.connect(_on_stories_fetched)


func _on_stories_fetched() -> void:
	if LocalStore != null:
		var story := LocalStore.get_story(current_story_id)
		if not story.is_empty():
			_display_story(story)


func _display_story(story: Dictionary) -> void:
	story_title_label.text = story.get("title", "Untitled")
	story_description_label.text = story.get("description", "")
	story_duration_label.text = "Duration: %s" % story.get("duration", "N/A")


func _on_back_pressed() -> void:
	back_requested.emit()


func _on_play_solo_pressed() -> void:
	play_solo_requested.emit(current_story_id)


func _on_join_group_pressed() -> void:
	join_group_requested.emit(current_story_id)


func _on_create_group_pressed() -> void:
	create_group_requested.emit(current_story_id)
