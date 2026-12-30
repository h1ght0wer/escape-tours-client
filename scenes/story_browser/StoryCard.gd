## Story card — displays a single story in the browser.
class_name StoryCard
extends MarginContainer

signal story_selected(story_id: String)


var story_data: Dictionary = {}


func set_story(story: Dictionary) -> void:
	story_data = story
	$StoryPanel/VBoxContainer/TitleLabel.text = story.get("title", "Untitled")
	$StoryPanel/VBoxContainer/DescriptionLabel.text = story.get("description", "")
	$StoryPanel/VBoxContainer/DurationLabel.text = "Duration: %s" % story.get("duration", "N/A")
	$StoryPanel/VBoxContainer/PlayersLabel.text = "Players: %d-%d" % [
		story.get("minPlayers", 1), story.get("maxPlayers", 1)
	]


func _on_story_panel_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		story_selected.emit(story_data.get("id", ""))
