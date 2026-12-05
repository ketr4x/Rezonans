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

	# Test online result screen UI when opponent leaves BEFORE local player requests rematch
	var winner_label := race.get_node("GlobalUi/ResultPanel/Winner") as Label
	var times_label := race.get_node("GlobalUi/ResultPanel/Times") as Label
	var result_actions := race.get_node("GlobalUi/ResultPanel/Actions") as Label
	var result_reminder := race.get_node("GlobalUi/ResultPanel/Reminder") as Label
	var leaderboard_section := race.get_node("GlobalUi/ResultPanel/LeaderboardSection") as Control
	var username_input := race.get_node("GlobalUi/ResultPanel/LeaderboardSection/UsernameInput") as LineEdit

	race._return_to_main_menu()
	race.host_friend_room("UI-REMATCH-1")
	service.peer_joined.emit(2)
	var sig_one: String = race._player_one_world.course_signature()
	service.receive_message(2, OnlineProtocol.make_message("course_ready", "UI-REMATCH-1", 1, {"signature": sig_one, "slot": 2}))
	race._online_match.begin_race()
	race._set_race_state(race.RaceState.RACING)
	race._race_elapsed = 12.0
	race._on_player_finished(1)
	service.receive_message(2, OnlineProtocol.make_message("player_finished", "UI-REMATCH-1", 2, {"elapsed": 13.5, "slot": 2}))
	assert(race._race_state == race.RaceState.FINISHED)
	assert(result_panel.visible)
	assert(winner_label.text == "YOU WIN")
	assert(leaderboard_section.visible)

	# Opponent exits to menu while local player is still on result screen
	service.peer_left.emit(2)
	assert(race._online_match.opponent_has_left)
	assert(winner_label.text == "YOU WIN")
	assert(not times_label.text.is_empty())
	assert(leaderboard_section.visible)
	assert(result_actions.text == "ESC  MENU")
	assert(result_reminder.text == "OPPONENT LEFT THE ROOM. REMATCH UNAVAILABLE.")

	# Release focus from username input and press R -> must NOT enter WAITING FOR REMATCH
	username_input.release_focus()
	race._input(r_event)
	assert(race._online_match.state == OnlineMatch.MatchState.FINISHED)
	assert(winner_label.text == "YOU WIN")

	# Test online result screen UI when local player clicks rematch FIRST, then opponent leaves
	race._return_to_main_menu()
	race.host_friend_room("UI-REMATCH-2")
	service.peer_joined.emit(2)
	var sig_two: String = race._player_one_world.course_signature()
	service.receive_message(2, OnlineProtocol.make_message("course_ready", "UI-REMATCH-2", 1, {"signature": sig_two, "slot": 2}))
	race._online_match.begin_race()
	race._set_race_state(race.RaceState.RACING)
	race._race_elapsed = 14.0
	race._on_player_finished(1)
	service.receive_message(2, OnlineProtocol.make_message("player_finished", "UI-REMATCH-2", 2, {"elapsed": 11.5, "slot": 2}))
	assert(race._race_state == race.RaceState.FINISHED)
	username_input.release_focus()
	race._input(r_event)
	assert(race._online_match.state == OnlineMatch.MatchState.REMATCH_WAITING)
	assert(winner_label.text == "WAITING FOR REMATCH")

	service.peer_left.emit(2)
	assert(race._online_match.state == OnlineMatch.MatchState.FINISHED)
	assert(winner_label.text == "OPPONENT LEFT THE MATCH")
	assert(result_actions.text == "ESC  MENU")
	assert(result_reminder.text == "OPPONENT LEFT THE ROOM. REMATCH UNAVAILABLE.")

	# Pressing R again must stay on OPPONENT LEFT and NOT re-enter WAITING FOR REMATCH
	race._input(r_event)
	assert(race._online_match.state == OnlineMatch.MatchState.FINISHED)
	assert(winner_label.text == "OPPONENT LEFT THE MATCH")

	# Test opponent leaving MID-RACE hides leaderboard and blocks rematch
	race._return_to_main_menu()
	race.host_friend_room("UI-MIDRACE")
	service.peer_joined.emit(2)
	var sig_three: String = race._player_one_world.course_signature()
	service.receive_message(2, OnlineProtocol.make_message("course_ready", "UI-MIDRACE", 1, {"signature": sig_three, "slot": 2}))
	race._online_match.begin_race()
	race._set_race_state(race.RaceState.RACING)
	service.peer_left.emit(2)
	assert(race._race_state == race.RaceState.FINISHED)
	assert(winner_label.text == "OPPONENT LEFT THE MATCH")
	assert(not leaderboard_section.visible)
	assert(result_actions.text == "ESC  MENU")
	race._input(r_event)
	assert(race._online_match.state == OnlineMatch.MatchState.FINISHED)
	assert(winner_label.text == "OPPONENT LEFT THE MATCH")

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
