## Story browser — lists all available stories.
class_name StoryBrowser
extends Control

signal back_requested()
signal story_selected(story_id: String)


@onready var back_btn: Button = $VBoxContainer/BackBtn
@onready var story_list: VBoxContainer = $VBoxContainer/StoryList


func _ready() -> void:
	back_btn.pressed.connect(_on_back_pressed)
	_load_stories()


func _on_back_pressed() -> void:
	back_requested.emit()


func _load_stories() -> void:
	# Clear existing cards
	for child in story_list.get_children():
		child.queue_free()
	
	# Fetch stories from LocalStore or NetworkManager
	if LocalStore != null and LocalStore.stories.size() > 0:
		_display_stories(LocalStore.stories)
	elif NetworkManager != null:
		NetworkManager.fetch_stories()
		NetworkManager.connected_to_server.connect(_on_stories_fetched)
	else:
		print("[StoryBrowser] No stories available")


func _on_stories_fetched() -> void:
	if LocalStore != null and LocalStore.stories.size() > 0:
		_display_stories(LocalStore.stories)


func _display_stories(stories: Array) -> void:
	for story in stories:
		var card := preload("res://scenes/story_browser/StoryCard.tscn").instantiate()
		card.set_story(story)
		card.story_selected.connect(_on_story_selected)
		story_list.add_child(card)


func _on_story_selected(story_id: String) -> void:
	story_selected.emit(story_id)
