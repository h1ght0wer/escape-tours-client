## Lobby scene — create or join multiplayer lobbies.
extends Control

# Signals
signal back_requested()
signal game_started(lobby_data: Dictionary)


@onready var back_btn: Button = $VBoxContainer/BackBtn
@onready var lobby_name_input: LineEdit = $VBoxContainer/CreatePanel/LobbyNameInput
@onready var create_btn: Button = $VBoxContainer/CreatePanel/CreateBtn
@onready var join_input: LineEdit = $VBoxContainer/JoinPanel/JoinInput
@onready var join_btn: Button = $VBoxContainer/JoinPanel/JoinBtn
@onready var status_label: Label = $VBoxContainer/StatusLabel


var current_lobby_id: String = ""


func _ready() -> void:
	back_btn.pressed.connect(_on_back_pressed)
	create_btn.pressed.connect(_on_create_pressed)
	join_btn.pressed.connect(_on_join_pressed)
	
	# Connect network signals
	if NetworkManager != null:
		NetworkManager.connected_to_server.connect(_on_connected)
		NetworkManager.disconnected_from_server.connect(_on_disconnected)
		NetworkManager.connection_error.connect(_on_connection_error)
		NetworkManager.player_joined.connect(_on_player_joined)
		NetworkManager.player_left.connect(_on_player_left)


func _on_back_pressed() -> void:
	back_requested.emit()


func _on_create_pressed() -> void:
	var lobby_name: String = lobby_name_input.text.strip_edges()
	if lobby_name.is_empty():
		status_label.text = "Please enter a lobby name"
		return
	
	status_label.text = "Creating lobby..."
	# TODO: Create lobby via HTTP POST /api/lobbies
	_create_lobby(lobby_name)


func _create_lobby(lobby_name: String) -> void:
	# Create lobby via HTTP
	var http_request: HTTPRequest = HTTPRequest.new()
	add_child(http_request)
	
	var server_http: String = NetworkManager.server_url.replace("ws://", "http://").replace("wss://", "https://")
	var join_url: String = server_http + "/api/lobbies"
	var body: String = JSON.stringify({"name": lobby_name})
	
	http_request.request_completed.connect(_on_lobby_created)
	
	var err: Error = http_request.request(join_url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, body)
	if err != OK:
		status_label.text = "Failed to create lobby: %d" % err
		http_request.queue_free()


func _on_lobby_created(result: int, status_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	for child in get_children():
		if child is HTTPRequest:
			child.queue_free()
			break
	
	if status_code != 201:
		status_label.text = "Failed to create lobby: HTTP %d" % status_code
		return
	
	var response: Variant = JSON.parse_string(body.get_string_from_utf8())
	if response == null:
		status_label.text = "Invalid response"
		return
	
	current_lobby_id = response.get("id", "")
	status_label.text = "Lobby created! Waiting for players..."


func _on_join_pressed() -> void:
	var lobby_code: String = join_input.text.strip_edges()
	if lobby_code.is_empty():
		status_label.text = "Please enter a lobby code"
		return
	
	status_label.text = "Joining lobby..."
	# Join lobby via HTTP POST /api/lobbies/join
	_join_lobby(lobby_code)


func _join_lobby(lobby_code: String) -> void:
	var http_request: HTTPRequest = HTTPRequest.new()
	add_child(http_request)
	
	var server_http: String = NetworkManager.server_url.replace("ws://", "http://").replace("wss://", "https://")
	var join_url: String = server_http + "/api/lobbies/join"
	var nickname: String = ConfigManager.player_name if ConfigManager != null and not ConfigManager.player_name.is_empty() else "Player"
	var body: String = JSON.stringify({"lobbyId": lobby_code, "nickname": nickname})
	
	http_request.request_completed.connect(_on_join_result)
	
	var err: Error = http_request.request(join_url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, body)
	if err != OK:
		status_label.text = "Failed to join lobby: %d" % err
		http_request.queue_free()


func _on_join_result(result: int, status_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	for child in get_children():
		if child is HTTPRequest:
			child.queue_free()
			break
	
	if status_code != 200:
		status_label.text = "Failed to join lobby: HTTP %d" % status_code
		return
	
	var response: Variant = JSON.parse_string(body.get_string_from_utf8())
	if response == null:
		status_label.text = "Invalid response"
		return
	
	current_lobby_id = response.get("id", "")
	status_label.text = "Joined lobby! Connecting..."
	
	# Now connect WebSocket
	NetworkManager.connect_as_player(current_lobby_id, response.get("nickname", "Player"))


func _on_connected() -> void:
	status_label.text = "Connected! Waiting for game start..."


func _on_disconnected() -> void:
	status_label.text = "Disconnected from server"


func _on_connection_error(error_msg: String) -> void:
	status_label.text = error_msg


func _on_player_joined(player_data: Dictionary) -> void:
	var player_name: String = player_data.get("nickname", "Unknown")
	status_label.text = "%s has joined the lobby" % player_name


func _on_player_left(player_id: String) -> void:
	status_label.text = "A player has left the lobby"
