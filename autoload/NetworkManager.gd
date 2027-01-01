## Network Manager — WebSocket and HTTP communication with the server.
extends Node

const WS_URL_KEY: String = "server_url"

# WebSocket connection
var websocket: Object
var connected: bool = false
var server_url: String = "ws://localhost:3001"
var player_id: String = ""
var lobby_id: String = ""
var nickname: String = ""

# State tracking
var is_host: bool = false
var current_lobby_id: String = ""

# Queued messages for offline/queue-based communication
var message_queue: Array[Dictionary] = []
var is_online: bool = false

# Auth token for WebSocket connection
var auth_token: String = ""

# Signals
signal connected_to_server()
signal disconnected_from_server()
signal server_message(message: Dictionary)
signal player_joined(player_data: Dictionary)
signal player_left(player_id: String)
signal lobby_updated(lobby_data: Dictionary)
signal game_state_changed(state: Dictionary)
signal connection_error(error_msg: String)
signal auth_success(token: String)
signal auth_failed(error_msg: String)

# Connection states
enum ConnectionState { DISCONNECTED, CONNECTING, CONNECTED, RECONNECTING }
var connection_state: ConnectionState = ConnectionState.DISCONNECTED


func _ready() -> void:
	websocket = ClassDB.instantiate("WebSocketClient")
	websocket.connect("connection_closed", _on_ws_closed)
	websocket.connect("connection_error", _on_ws_error)
	websocket.connect("connection_successful", _on_ws_connected)
	websocket.connect("packet_received", _on_ws_packet)
	
	# Try to get server URL from ConfigManager
	if ConfigManager != null:
		server_url = ConfigManager.server_url.replace("ws://", "ws://").replace("http://", "ws://")
	else:
		server_url = "ws://localhost:3001"


func _process(delta: float) -> void:
	if websocket != null:
		websocket.poll()


func connect_as_player(lobby_id: String, nickname: String) -> void:
	self.lobby_id = lobby_id
	self.nickname = nickname
	
	# First, connect via HTTP to join the lobby and get auth token
	var http_request: HTTPRequest = HTTPRequest.new()
	add_child(http_request)
	
	var join_url: String = server_url.replace("ws://", "http://").replace("wss://", "https://") + "/api/lobbies/join"
	var body: String = JSON.stringify({
		"lobbyId": lobby_id,
		"nickname": nickname,
	})
	
	var headers: PackedStringArray = [
		"Content-Type: application/json",
	]
	
	# Connect HTTP response signal
	http_request.request_completed.connect(_on_http_join_completed)
	
	# Send join request
	var err: Error = http_request.request(join_url, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		connection_error.emit("Failed to connect to server: %d" % err)
		http_request.queue_free()


func _on_http_join_completed(result: int, status_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	# Remove HTTP request node
	for child in get_children():
		if child is HTTPRequest:
			child.queue_free()
			break
	
	if status_code != 200:
		auth_failed.emit("Server returned error: %d" % status_code)
		return
	
	var response: Variant = JSON.parse_string(body.get_string_from_utf8())
	if response == null:
		auth_failed.emit("Invalid response from server")
		return
	
	auth_token = response.get("token", "")
	player_id = response.get("playerId", "")
	is_host = response.get("isHost", false)
	
	print("[NetworkManager] Auth successful: token=%s, player=%s, host=%s" % [auth_token, player_id, is_host])
	
	# Now connect WebSocket with auth token
	auth_success.emit(auth_token)
	_connect_websocket()


func _connect_websocket() -> void:
	connection_state = ConnectionState.CONNECTING
	
	var result: Error = websocket.connect_to_url(server_url + "?token=" + auth_token)
	if result != OK:
		connection_error.emit("Failed to connect WebSocket: %d" % result)
		connection_state = ConnectionState.DISCONNECTED


func _on_ws_connected() -> void:
	connected = true
	is_online = true
	connection_state = ConnectionState.CONNECTED
	connected_to_server.emit()
	
	# Send auth message to bind connection to player
	var auth_msg: Dictionary = {
		"type": "auth",
		"token": auth_token,
	}
	websocket.send_packet(JSON.stringify(auth_msg).to_utf8_buffer())


func _on_ws_closed(was_clean: bool = true) -> void:
	connected = false
	is_online = false
	connection_state = ConnectionState.DISCONNECTED
	disconnected_from_server.emit()


func _on_ws_error() -> void:
	connection_state = ConnectionState.RECONNECTING
	connection_error.emit("WebSocket connection error")


func _on_ws_packet() -> void:
	var data: String = websocket.get_packet().get_string_from_utf8()
	var message: Dictionary = {}
	var result: Variant = JSON.parse_string(data)
	if result is Dictionary:
		message = result as Dictionary
	
	if message.is_empty():
		return
	
	# Route messages based on type
	match message.get("type", ""):
		"player_joined":
			player_joined.emit(message.get("player", {}))
		"player_left":
			player_left.emit(message.get("playerId", ""))
		"lobby_updated":
			lobby_updated.emit(message.get("lobby", {}))
		"game_state":
			game_state_changed.emit(message.get("state", {}))
		"system":
			pass
		_:
			pass
	
	server_message.emit(message)


# --- Public API ---

func send_answer(answer: String) -> void:
	if not connected:
		_queue_message({
			"type": "answer",
			"answer": answer,
			"lobbyId": lobby_id,
			"playerId": player_id,
			"timestamp": Time.get_unix_time_from_system(),
		})
		return
	
	var msg: Dictionary = {
		"type": "answer",
		"answer": answer,
		"lobbyId": lobby_id,
		"playerId": player_id,
		"timestamp": Time.get_unix_time_from_system(),
	}
	websocket.send_packet(JSON.stringify(msg).to_utf8_buffer())


func send_hint_used() -> void:
	if not connected:
		_queue_message({
			"type": "hint_used",
			"lobbyId": lobby_id,
			"playerId": player_id,
			"timestamp": Time.get_unix_time_from_system(),
		})
		return
	
	var msg: Dictionary = {
		"type": "hint_used",
		"lobbyId": lobby_id,
		"playerId": player_id,
		"timestamp": Time.get_unix_time_from_system(),
	}
	websocket.send_packet(JSON.stringify(msg).to_utf8_buffer())


func record_completion(completed_at: float) -> void:
	if not connected:
		_queue_message({
			"type": "completion",
			"lobbyId": lobby_id,
			"playerId": player_id,
			"completedAt": completed_at,
			"timestamp": Time.get_unix_time_from_system(),
		})
		return
	
	var msg: Dictionary = {
		"type": "completion",
		"lobbyId": lobby_id,
		"playerId": player_id,
		"completedAt": completed_at,
		"timestamp": Time.get_unix_time_from_system(),
	}
	websocket.send_packet(JSON.stringify(msg).to_utf8_buffer())


func fetch_stories() -> void:
	var http_request: HTTPRequest = HTTPRequest.new()
	add_child(http_request)
	
	var http_url: String = server_url.replace("ws://", "http://").replace("wss://", "https://") + "/api/stories"
	
	http_request.request_completed.connect(_on_http_stories_completed)
	
	var result: Error = http_request.request(http_url)
	if result != OK:
		connection_error.emit("Failed to fetch stories: %d" % result)
		http_request.queue_free()


func _on_http_stories_completed(result: int, status_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	for child in get_children():
		if child is HTTPRequest:
			child.queue_free()
			break
	
	if status_code != 200:
		connection_error.emit("Failed to fetch stories: HTTP %d" % status_code)
		return
	
	var response: Variant = JSON.parse_string(body.get_string_from_utf8())
	if response == null:
		connection_error.emit("Invalid stories response")
		return
	
	if LocalStore != null:
		if response is Array:
			LocalStore.update_stories(response)
		elif response is Dictionary:
			LocalStore.update_stories(response.get("stories", []))


func close_connection() -> void:
	if websocket != null and connected:
		websocket.close()


func _queue_message(message: Dictionary) -> void:
	message_queue.append(message)


func _flush_message_queue() -> void:
	pass
