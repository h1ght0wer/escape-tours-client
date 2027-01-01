## Local Store — offline-first caching for stories and game data.
extends Node

const _STORIES_KEY: String = "stories_cache"
const _GAME_STATES_KEY: String = "game_states_cache"
const _CACHE_PATH: String = "user://local_store.json"


# Signals
signal cache_updated()
signal cache_cleared()


# Cached data
var stories: Array = []
var game_states: Dictionary = {}


func _ready() -> void:
	_load_cache()


func _load_cache() -> void:
	var file: FileAccess = FileAccess.open(_CACHE_PATH, FileAccess.READ)
	if file != null:
		var content: String = file.get_as_text()
		file.close()
		var parsed: Variant = JSON.parse_string(content)
		if parsed is Dictionary:
			stories = parsed.get("stories", [])
			game_states = parsed.get("game_states", {})
			print("[LocalStore] Cache loaded: %d stories, %d game states" % [len(stories), len(game_states)])
	else:
		print("[LocalStore] No cache found, starting fresh")


func _save_cache() -> void:
	var data: Dictionary = {
		"stories": stories,
		"game_states": game_states,
	}
	var json_str: String = JSON.stringify(data)
	var file: FileAccess = FileAccess.open(_CACHE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(json_str)
		file.close()
		cache_updated.emit()
	else:
		push_error("[LocalStore] Failed to save cache")


func update_stories(new_stories: Array) -> void:
	stories = new_stories
	_save_cache()


func add_story(story: Dictionary) -> void:
	# Check if story already exists
	for i in range(len(stories)):
		if stories[i].get("id") == story.get("id"):
			stories[i] = story
			_save_cache()
			return
	stories.append(story)
	_save_cache()


func get_story(story_id: String) -> Dictionary:
	for story in stories:
		if story.get("id") == story_id:
			return story
	return {}


func has_story(story_id: String) -> bool:
	for story in stories:
		if story.get("id") == story_id:
			return true
	return false


func save_game_state(game_id: String, state: Dictionary) -> void:
	game_states[game_id] = state
	_save_cache()


func load_game_state(game_id: String) -> Dictionary:
	return game_states.get(game_id, {})


func clear_game_state(game_id: String) -> void:
	if game_id in game_states:
		game_states.erase(game_id)
		_save_cache()


func clear_cache() -> void:
	stories.clear()
	game_states.clear()
	var file: FileAccess = FileAccess.open(_CACHE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string("{}")
		file.close()
	cache_cleared.emit()
