extends SceneTree

const RACE_SCENE := preload("res://scenes/game/race.tscn")
const LOCAL_MATCH_SERVICE := preload("res://scripts/online/local_match_service.gd")


func _initialize() -> void:
	var service := LOCAL_MATCH_SERVICE.new() as LocalMatchService
	root.add_child(service)
	var race := RACE_SCENE.instantiate()
	race.online_service = service
	root.add_child(race)
	await process_frame

	var menu := race.get_node("GlobalUi/TitlePanel") as MainMenu
	var room_code_input := menu.get_node("MenuOverlay/RoomCodeInput") as LineEdit
	assert(menu.get_option_text(0) == "PLAY")
	assert(menu.get_option_text(1) == "ONLINE")
	assert(menu.get_option_text(2) == "SETTINGS")
	assert(menu.get_option_text(3) == "QUIT")
	assert(not room_code_input.visible)

	_send_key(race, KEY_DOWN)
	_send_key(race, KEY_ENTER)
	assert(menu.get_option_text(0) == "QUICK MATCH")
	assert(menu.get_option_text(1) == "WITH FRIEND")

	_send_key(race, KEY_DOWN)
	_send_key(race, KEY_ENTER)
	assert(menu.get_option_text(0) == "CREATE ROOM")
	assert(menu.get_option_text(1) == "JOIN BY CODE")

	_send_key(race, KEY_DOWN)
	_send_key(race, KEY_ENTER)
	assert(room_code_input.visible)
	assert(room_code_input.has_focus())

	# Pressing Enter with empty input stays on JOIN_CODE
	_send_key(race, KEY_ENTER)
	assert(race._menu_screen == race.MenuScreen.JOIN_CODE)
	assert(room_code_input.visible)

	# Pressing Enter with too-short code stays on JOIN_CODE without wiping text
	room_code_input.text = "AB"
	_send_key(race, KEY_ENTER)
	assert(race._menu_screen == race.MenuScreen.JOIN_CODE)
	assert(room_code_input.text == "AB")

	# Pressing Space must NOT trigger ui_accept submission or clear the field
	room_code_input.text = "  echo7777  "
	_send_key(race, KEY_SPACE)
	assert(race._menu_screen == race.MenuScreen.JOIN_CODE)
	assert(room_code_input.text == "  echo7777  ")

	# Prepare a private host room and submit the typed code with Enter
	service.lobbies.append({
		"Name": "ECHO7777",
		"Open": true,
		"PlayerCount": 1,
		"PlayerLimit": 2,
		"Public": false,
		"Tags": {
			"mode": "friend_race",
			"protocol": OnlineProtocol.PROTOCOL_VERSION,
		},
	})
	_send_key(race, KEY_ENTER)
	assert(race._menu_screen == race.MenuScreen.WAITING)
	assert(race._online_match.room_code == "ECHO7777")
	assert(race._online_match.state == OnlineMatch.MatchState.WAITING_FOR_OPPONENT)
	assert(service.active_lobby_name == "ECHO7777")

	# ESC from WAITING returns to MAIN menu while keeping online_service connected
	_send_key(race, KEY_ESCAPE)
	assert(race._menu_screen == race.MenuScreen.MAIN)
	assert(service.is_online())
	assert(not service.has_active_lobby())

	# Creating a room while online_service is already online must succeed immediately
	_send_key(race, KEY_DOWN)
	_send_key(race, KEY_ENTER)
	assert(menu.get_option_text(0) == "QUICK MATCH")
	_send_key(race, KEY_DOWN)
	_send_key(race, KEY_ENTER)
	assert(menu.get_option_text(0) == "CREATE ROOM")
	_send_key(race, KEY_ENTER)
	assert(race._menu_screen == race.MenuScreen.WAITING)
	assert(race._online_match.state == OnlineMatch.MatchState.WAITING_FOR_OPPONENT)
	assert(not race._online_match.room_code.is_empty())
	assert(service.active_lobby_name == race._online_match.room_code)
	assert(race._waiting_room_code == race._online_match.room_code)

	# Cancel waiting and navigate back into JOIN_CODE to verify ESC chain
	_send_key(race, KEY_ESCAPE)
	assert(race._menu_screen == race.MenuScreen.MAIN)
	_send_key(race, KEY_DOWN)
	_send_key(race, KEY_ENTER)
	_send_key(race, KEY_DOWN)
	_send_key(race, KEY_ENTER)
	_send_key(race, KEY_DOWN)
	_send_key(race, KEY_ENTER)
	assert(room_code_input.visible)

	_send_key(race, KEY_ESCAPE)
	assert(not room_code_input.visible)
	assert(menu.get_option_text(0) == "CREATE ROOM")

	# ESC back to online screen
	_send_key(race, KEY_ESCAPE)
	assert(menu.get_option_text(0) == "QUICK MATCH")
	assert(menu.get_option_text(1) == "WITH FRIEND")

	# ESC back to main menu
	_send_key(race, KEY_ESCAPE)
	assert(menu.get_option_text(0) == "PLAY")
	assert(menu.get_option_text(1) == "ONLINE")
	assert(menu.get_option_text(2) == "SETTINGS")
	assert(menu.get_option_text(3) == "QUIT")

	# Test entering PLAY submenu and ESC back to main menu
	_send_key(race, KEY_ENTER)
	assert(menu.get_option_text(0) == "SINGLEPLAYER")
	assert(menu.get_option_text(1) == "TWO PLAYERS")
	_send_key(race, KEY_ESCAPE)
	assert(menu.get_option_text(0) == "PLAY")
	assert(menu.get_option_text(1) == "ONLINE")
	assert(menu.get_option_text(2) == "SETTINGS")
	assert(menu.get_option_text(3) == "QUIT")

	# Test post-match finished state and return to normal main menu on ESC
	race._race_state = race.RaceState.RACING
	race._race_elapsed = 12.34
	race._on_player_finished(1)
	race._race_elapsed = 13.45
	race._on_player_finished(2)
	assert(race._race_state == race.RaceState.FINISHED)
	_send_key(race, KEY_ESCAPE)
	assert(race._race_state == race.RaceState.TITLE)
	assert(menu.get_option_text(0) == "PLAY")
	assert(menu.get_option_text(1) == "ONLINE")
	assert(menu.get_option_text(2) == "SETTINGS")
	assert(menu.get_option_text(3) == "QUIT")

	# Test _restart_course returns to normal main menu
	race._restart_course()
	assert(race._race_state == race.RaceState.TITLE)
	assert(menu.get_option_text(0) == "PLAY")
	assert(menu.get_option_text(1) == "ONLINE")
	assert(menu.get_option_text(2) == "SETTINGS")
	assert(menu.get_option_text(3) == "QUIT")

	# Test local rematch with R key starts countdown immediately on same seed
	race._race_state = race.RaceState.RACING
	var current_seed := int(race._seed)
	race._race_elapsed = 10.0
	race._on_player_finished(1)
	race._on_player_finished(2)
	assert(race._race_state == race.RaceState.FINISHED)
	var result_panel := race.get_node("GlobalUi/ResultPanel") as Control
	assert(result_panel.visible)
	var r_event := InputEventAction.new()
	r_event.action = &"restart"
	r_event.pressed = true
	race._input(r_event)
	assert(race._race_state == race.RaceState.COUNTDOWN)
	assert(not result_panel.visible)
	assert(int(race._seed) == current_seed)

	# Test local new course with N key starts countdown immediately on new seed
	race._race_state = race.RaceState.RACING
	race._race_elapsed = 11.0
	race._on_player_finished(1)
	race._on_player_finished(2)
	assert(race._race_state == race.RaceState.FINISHED)
	assert(result_panel.visible)
	var n_event := InputEventAction.new()
	n_event.action = &"new_seed"
	n_event.pressed = true
	race._input(n_event)
	assert(race._race_state == race.RaceState.COUNTDOWN)
	assert(not result_panel.visible)
	assert(int(race._seed) != current_seed)

	race.queue_free()
	service.queue_free()
	await process_frame
	print("Online menu flow check passed.")
	quit()


func _send_key(race: Control, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	race._input(event)
