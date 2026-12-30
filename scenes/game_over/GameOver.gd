## Game over screen — displays results and offers navigation options.
class_name GameOver
extends Control


# Signals
signal back_requested()
signal play_again_requested()


@onready var result_label: Label = $VBoxContainer/ResultLabel
@onready var time_label: Label = $VBoxContainer/TimeLabel
@onready var play_again_btn: Button = $VBoxContainer/PlayAgainBtn
@onready var back_btn: Button = $VBoxContainer/BackBtn


var won: bool = false
var time_elapsed: float = 0.0


func _ready() -> void:
	play_again_btn.pressed.connect(_on_play_again_pressed)
	back_btn.pressed.connect(_on_back_pressed)


func set_result(won: bool, time_elapsed: float) -> void:
	self.won = won
	self.time_elapsed = time_elapsed
	
	if won:
		result_label.text = "Congratulations!"
		result_label.add_theme_color_override("font_color", Color(0, 1, 0))
	else:
		result_label.text = "Game Over"
		result_label.add_theme_color_override("font_color", Color(1, 0, 0))
	
	time_label.text = "Time: %.1f seconds" % time_elapsed


func _on_play_again_pressed() -> void:
	play_again_requested.emit()


func _on_back_pressed() -> void:
	back_requested.emit()
