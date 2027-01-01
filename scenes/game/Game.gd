## Game scene — main puzzle-solving gameplay.
extends Control

# Signals
signal game_over(won: bool, time_elapsed: float)


@onready var timer_label: Label = $VBoxContainer/TopBar/TimerLabel
@onready var step_label: Label = $VBoxContainer/StepLabel
@onready var input_panel: Panel = $VBoxContainer/InputPanel
@onready var answer_input: LineEdit = $VBoxContainer/InputPanel/AnswerInput
@onready var submit_btn: Button = $VBoxContainer/InputPanel/SubmitBtn
@onready var hint_btn: Button = $VBoxContainer/InputPanel/HintBtn
@onready var result_label: Label = $VBoxContainer/InputPanel/ResultLabel
@onready var back_btn: Button = $VBoxContainer/BackBtn


var current_story_id: String = ""
var current_step_index: int = 0
var story_data: Dictionary = {}
var game_start_time: float = 0.0
var is_game_active: bool = false
var hint_used: bool = false


func _ready() -> void:
	back_btn.pressed.connect(_on_back_pressed)
	submit_btn.pressed.connect(_on_submit_pressed)
	hint_btn.pressed.connect(_on_hint_pressed)
	answer_input.text_submitted.connect(_on_answer_submitted)
	
	# Connect network signals for multiplayer
	if NetworkManager != null:
		NetworkManager.game_state_changed.connect(_on_game_state_changed)
		NetworkManager.player_joined.connect(_on_player_joined)
		NetworkManager.player_left.connect(_on_player_left)


func set_story(story_id: String) -> void:
	current_story_id = story_id
	
	if LocalStore != null:
		story_data = LocalStore.get_story(story_id)
		if not story_data.is_empty():
			_start_game()
			return
	
	# Fallback to server
	if NetworkManager != null:
		NetworkManager.fetch_stories()
		NetworkManager.connected_to_server.connect(_on_stories_loaded)


func _on_stories_loaded() -> void:
	if LocalStore != null:
		story_data = LocalStore.get_story(current_story_id)
		if not story_data.is_empty():
			_start_game()


func _start_game() -> void:
	is_game_active = true
	game_start_time = Time.get_ticks_msec() / 1000.0
	current_step_index = 0
	hint_used = false
	_display_current_step()


func _display_current_step() -> void:
	var steps: Array = story_data.get("steps", [])
	if current_step_index < len(steps):
		var step: Dictionary = steps[current_step_index]
		step_label.text = step.get("title", "Step %d" % (current_step_index + 1))
		# Update input panel based on puzzle type
		var puzzle_type: String = step.get("puzzleType", "text")
		_update_input_panel(puzzle_type)
	else:
		# Story complete
		_finish_game(true)


func _update_input_panel(puzzle_type: String) -> void:
	# Simple text-based input for now
	answer_input.visible = true
	answer_input.placeholder_text = "Enter your answer..."
	result_label.text = ""
	
	if puzzle_type == "photo":
		# TODO: Implement photo puzzle
		answer_input.placeholder_text = "Describe the photo..."


func _on_submit_pressed() -> void:
	if not is_game_active:
		return
	
	var answer: String = answer_input.text.strip_edges()
	if answer.is_empty():
		return
	
	_validate_answer(answer)


func _on_answer_submitted(text: String) -> void:
	_validate_answer(text)


func _validate_answer(answer: String) -> void:
	var steps: Array = story_data.get("steps", [])
	if current_step_index >= len(steps):
		return
	
	var step: Dictionary = steps[current_step_index]
	var correct_answer: String = step.get("answer", "").to_lower()
	
	if answer.to_lower() == correct_answer:
		result_label.text = "Correct!"
		result_label.add_theme_color_override("font_color", Color(0, 1, 0))
		current_step_index += 1
		await get_tree().create_timer(1.0).timeout
		_display_current_step()
	else:
		result_label.text = "Try again!"
		result_label.add_theme_color_override("font_color", Color(1, 0, 0))


func _on_hint_pressed() -> void:
	if hint_used:
		return
	
	var steps: Array = story_data.get("steps", [])
	if current_step_index < len(steps):
		var step: Dictionary = steps[current_step_index]
		var hint: String = step.get("hint", "No hint available")
		result_label.text = "Hint: %s" % hint
		result_label.add_theme_color_override("font_color", Color(1, 1, 0))
		hint_used = true
		
		# Send hint_used to server if in multiplayer
		if NetworkManager != null:
			NetworkManager.send_hint_used()


func _finish_game(won: bool) -> void:
	is_game_active = false
	var time_elapsed: float = Time.get_ticks_msec() / 1000.0 - game_start_time
	
	# Record completion on server
	if NetworkManager != null:
		NetworkManager.record_completion(time_elapsed)
	
	game_over.emit(won, time_elapsed)


func _on_back_pressed() -> void:
	# TODO: Implement back navigation
	pass


func _on_game_state_changed(state: Dictionary) -> void:
	# Handle multiplayer game state updates
	pass


func _on_player_joined(player_data: Dictionary) -> void:
	var name: String = player_data.get("nickname", "Unknown")
	print("[Game] %s joined" % name)


func _on_player_left(player_id: String) -> void:
	print("[Game] Player %s left" % player_id)
