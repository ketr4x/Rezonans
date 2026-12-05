extends SceneTree

const LOCAL_MATCH_SERVICE := preload("res://scripts/online/local_match_service.gd")
const ONLINE_MATCH := preload("res://scripts/online/online_match.gd")

var _configured_slots: Array = []
var _countdown_duration: float = 0.0
var _finished_winner: int = 0
var _finished_times: Dictionary = {}
var _opponent_progress: float = 0.0
var _opponent_loudness: float = 0.0
var _opponent_boost_active: bool = false
var _opponent_snapshot: Dictionary = {}


func _initialize() -> void:
	var service := LOCAL_MATCH_SERVICE.new() as LocalMatchService
	root.add_child(service)
	var online_match := ONLINE_MATCH.new() as OnlineMatch
	online_match.online_service = service
	root.add_child(online_match)
	online_match.match_configured.connect(_on_online_match_configured)
	online_match.countdown_started.connect(_on_countdown_started)
	online_match.match_finished.connect(_on_online_match_finished)
	online_match.opponent_status_received.connect(_on_opponent_status_received)
	online_match.opponent_snapshot_received.connect(func(pos: Vector2, vel: Vector2, facing: float, on_floor: bool, _loud: float, _boost: bool, events: Array) -> void:
		_opponent_snapshot = {"events": events, "facing": facing, "on_floor": on_floor, "pos": pos, "vel": vel}
	)
	await process_frame

	online_match.host_friend_room("ECHO-TEST")
	assert(online_match.state == OnlineMatch.MatchState.WAITING_FOR_OPPONENT)
	assert(online_match.room_code == "ECHO-TEST")

	service.peer_joined.emit(2)
	assert(online_match.state == OnlineMatch.MatchState.CONFIGURING)
	assert(online_match.player_slot == 1)
	assert(_configured_slots == [1])
	assert(online_match.race_seed > 0)

	online_match.submit_course_signature("same-course")
	service.receive_message(2, OnlineProtocol.make_message(
		"course_ready",
		"ECHO-TEST",
		1,
		{"signature": "same-course", "slot": 2},
	))
	assert(online_match.state == OnlineMatch.MatchState.COUNTDOWN)
	assert(is_equal_approx(_countdown_duration, online_match.countdown_duration))

	online_match.begin_race()
	online_match.submit_local_status(0.4, 55.0, true, Vector2(100.0, 50.0), Vector2(200.0, 0.0), 1.0, true, ["shout"])
	service.receive_message(2, OnlineProtocol.make_message(
		"player_status",
		"ECHO-TEST",
		2,
		{
			"boost_active": false,
			"events": ["shout"],
			"facing": 1.0,
			"loudness": 63.0,
			"on_floor": true,
			"pos": [150.0, 200.0],
			"progress": 0.7,
			"vel": [300.0, -10.0],
		},
	))
	assert(is_equal_approx(_opponent_progress, 0.7))
	assert(is_equal_approx(_opponent_loudness, 63.0))
	assert(not _opponent_boost_active)
	assert(_opponent_snapshot.get("pos") == Vector2(150.0, 200.0))
	assert(_opponent_snapshot.get("vel") == Vector2(300.0, -10.0))
	assert(_opponent_snapshot.get("facing") == 1.0)
	assert(_opponent_snapshot.get("on_floor") == true)
	assert(_opponent_snapshot.get("events") == ["shout"])

	online_match.submit_local_finish(12.5)
	service.receive_message(2, OnlineProtocol.make_message(
		"player_finished",
		"ECHO-TEST",
		2,
		{"elapsed": 13.0, "slot": 2},
	))
	assert(online_match.state == OnlineMatch.MatchState.FINISHED)
	assert(_finished_winner == 1)
	assert(is_equal_approx(float(_finished_times[1]), 12.5))
	assert(is_equal_approx(float(_finished_times[2]), 13.0))

	online_match.request_rematch()
	assert(online_match.state == OnlineMatch.MatchState.REMATCH_WAITING)
	assert(online_match.has_local_rematch_vote())
	service.receive_message(2, OnlineProtocol.make_message(
		"rematch_vote",
		"ECHO-TEST",
		3,
		{"accepted": true, "slot": 2},
	))
	assert(online_match.state == OnlineMatch.MatchState.CONFIGURING)
	assert(_configured_slots == [1, 1])
	assert(online_match.finish_times.is_empty())

	# Test Guest role rematch flow when opponent (host) votes first
	var guest_service := LOCAL_MATCH_SERVICE.new() as LocalMatchService
	root.add_child(guest_service)
	var guest_match := ONLINE_MATCH.new() as OnlineMatch
	guest_match.online_service = guest_service
	root.add_child(guest_match)
	guest_service.lobbies.append({"Name": "GUEST-TEST", "Open": true, "PlayerCount": 1, "PlayerLimit": 2})
	guest_match.join_friend_room("GUEST-TEST")
	guest_service.peer_joined.emit(1)
	guest_service.receive_message(1, OnlineProtocol.make_message(
		"race_setup",
		"GUEST-TEST",
		1,
		{"seed": 99999},
	))
	assert(guest_match.state == OnlineMatch.MatchState.CONFIGURING)
	assert(guest_match.player_slot == 2)
	guest_match.submit_course_signature("sig-1")
	guest_service.receive_message(1, OnlineProtocol.make_message(
		"race_start",
		"GUEST-TEST",
		2,
		{"duration": 3.0},
	))
	guest_match.begin_race()
	guest_match.submit_local_finish(10.0)
	guest_service.receive_message(1, OnlineProtocol.make_message(
		"match_result",
		"GUEST-TEST",
		3,
		{"finish_times": {1: 9.0, 2: 10.0}, "winner_slot": 1},
	))
	assert(guest_match.state == OnlineMatch.MatchState.FINISHED)
	assert(not guest_match.finish_times.is_empty())

	# Host votes for rematch first -> guest receives rematch_vote
	guest_service.receive_message(1, OnlineProtocol.make_message(
		"rematch_vote",
		"GUEST-TEST",
		4,
		{"accepted": true, "slot": 1},
	))
	assert(guest_match.state == OnlineMatch.MatchState.REMATCH_WAITING)
	assert(not guest_match.has_local_rematch_vote())

	# Guest votes for rematch second -> must succeed and not be ignored!
	guest_match.request_rematch()
	assert(guest_match.has_local_rematch_vote())
	assert((guest_service.sent_messages.back() as Dictionary).get("kind") == "rematch_vote")

	# Host configures rematched race
	guest_service.receive_message(1, OnlineProtocol.make_message(
		"race_setup",
		"GUEST-TEST",
		5,
		{"seed": 88888},
	))
	assert(guest_match.state == OnlineMatch.MatchState.CONFIGURING)
	assert(guest_match.finish_times.is_empty()) # Must be cleared on guest!

	# Guest finishes rematch
	guest_match.submit_course_signature("sig-2")
	guest_service.receive_message(1, OnlineProtocol.make_message(
		"race_start",
		"GUEST-TEST",
		6,
		{"duration": 3.0},
	))
	guest_match.begin_race()
	guest_match.submit_local_finish(8.5)
	assert(guest_match.finish_times.has(2))
	assert((guest_service.sent_messages.back() as Dictionary).get("kind") == "player_finished")

	# Re-hosting and re-joining when online_service is ALREADY connected (e.g. after leaving or leaderboard browse)
	online_match.leave_match()
	assert(service.is_online())
	assert(not service.has_active_lobby())
	var room_codes_emitted: Array[String] = []
	online_match.room_code_ready.connect(func(code: String) -> void: room_codes_emitted.append(code))
	online_match.host_friend_room("  rehost-99 ")
	assert(online_match.state == OnlineMatch.MatchState.WAITING_FOR_OPPONENT)
	assert(online_match.room_code == "REHOST-99")
	assert(service.active_lobby_name == "REHOST-99")
	assert(room_codes_emitted == ["REHOST-99"])

	guest_match.leave_match()
	assert(guest_service.is_online())
	guest_service.lobbies.append({"Name": "REJOIN-42", "Open": true, "PlayerCount": 1, "PlayerLimit": 2})
	guest_match.join_friend_room(" rejoin-42 ")
	assert(guest_match.state == OnlineMatch.MatchState.WAITING_FOR_OPPONENT)
	assert(guest_match.room_code == "REJOIN-42")
	assert(guest_service.active_lobby_name == "REJOIN-42")

	# Lobby creation rejection must fail the match instead of hanging in JOINING
	var rejected_service := LOCAL_MATCH_SERVICE.new() as LocalMatchService
	root.add_child(rejected_service)
	var rejected_match := ONLINE_MATCH.new() as OnlineMatch
	rejected_match.online_service = rejected_service
	root.add_child(rejected_match)
	var failed_reasons: Array[String] = []
	rejected_match.match_failed.connect(func(reason: String) -> void: failed_reasons.append(reason))
	rejected_match.state = OnlineMatch.MatchState.JOINING
	rejected_service.operation_rejected.emit("create_lobby", "Room creation on cooldown.")
	assert(rejected_match.state == OnlineMatch.MatchState.FAILED)
	assert(failed_reasons == ["Room creation on cooldown."])

	# Case 1: Opponent leaves on FINISHED screen BEFORE local player votes for rematch
	var leave_fin_service := LOCAL_MATCH_SERVICE.new() as LocalMatchService
	root.add_child(leave_fin_service)
	var leave_fin_match := ONLINE_MATCH.new() as OnlineMatch
	leave_fin_match.online_service = leave_fin_service
	root.add_child(leave_fin_match)
	var leave_fin_events: Array[int] = []
	leave_fin_match.opponent_left.connect(func(cid: int) -> void: leave_fin_events.append(cid))
	leave_fin_match.host_friend_room("REMATCH-FIN")
	leave_fin_service.peer_joined.emit(2)
	leave_fin_match.submit_course_signature("sig-fin")
	leave_fin_service.receive_message(2, OnlineProtocol.make_message("course_ready", "REMATCH-FIN", 1, {"signature": "sig-fin", "slot": 2}))
	leave_fin_match.begin_race()
	leave_fin_match.submit_local_finish(9.0)
	leave_fin_service.receive_message(2, OnlineProtocol.make_message("player_finished", "REMATCH-FIN", 2, {"elapsed": 10.0, "slot": 2}))
	assert(leave_fin_match.state == OnlineMatch.MatchState.FINISHED)
	assert(leave_fin_match.can_request_rematch())
	assert(not leave_fin_match.opponent_has_left)

	var sent_before_leave := leave_fin_service.sent_messages.size()
	leave_fin_service.peer_left.emit(2)
	leave_fin_service.peer_left.emit(2) # Duplicate leave must not emit twice
	assert(leave_fin_events == [2])
	assert(leave_fin_match.opponent_has_left)
	assert(not leave_fin_match.can_request_rematch())
	assert(leave_fin_match.state == OnlineMatch.MatchState.FINISHED)
	leave_fin_match.request_rematch()
	assert(leave_fin_match.state == OnlineMatch.MatchState.FINISHED)
	assert(not leave_fin_match.has_local_rematch_vote())
	assert(leave_fin_service.sent_messages.size() == sent_before_leave)

	# Leaving and hosting a new match must clear opponent_has_left
	leave_fin_match.leave_match()
	assert(not leave_fin_match.opponent_has_left)
	leave_fin_match.host_friend_room("REMATCH-NEW")
	assert(not leave_fin_match.opponent_has_left)

	# Case 2: Local player votes for rematch (REMATCH_WAITING), THEN opponent leaves
	var leave_wait_service := LOCAL_MATCH_SERVICE.new() as LocalMatchService
	root.add_child(leave_wait_service)
	var leave_wait_match := ONLINE_MATCH.new() as OnlineMatch
	leave_wait_match.online_service = leave_wait_service
	root.add_child(leave_wait_match)
	var leave_wait_events: Array[int] = []
	leave_wait_match.opponent_left.connect(func(cid: int) -> void: leave_wait_events.append(cid))
	leave_wait_match.host_friend_room("REMATCH-WAIT")
	leave_wait_service.peer_joined.emit(2)
	leave_wait_match.submit_course_signature("sig-wait")
	leave_wait_service.receive_message(2, OnlineProtocol.make_message("course_ready", "REMATCH-WAIT", 1, {"signature": "sig-wait", "slot": 2}))
	leave_wait_match.begin_race()
	leave_wait_match.submit_local_finish(8.0)
	leave_wait_service.receive_message(2, OnlineProtocol.make_message("player_finished", "REMATCH-WAIT", 2, {"elapsed": 9.0, "slot": 2}))
	leave_wait_match.request_rematch()
	assert(leave_wait_match.state == OnlineMatch.MatchState.REMATCH_WAITING)
	assert(leave_wait_match.has_local_rematch_vote())

	var sent_after_vote := leave_wait_service.sent_messages.size()
	leave_wait_service.peer_left.emit(2)
	assert(leave_wait_events == [2])
	assert(leave_wait_match.opponent_has_left)
	assert(leave_wait_match.state == OnlineMatch.MatchState.FINISHED)
	assert(not leave_wait_match.has_local_rematch_vote())
	assert(not leave_wait_match.can_request_rematch())
	# Pressing rematch again must NOT re-enter REMATCH_WAITING
	leave_wait_match.request_rematch()
	assert(leave_wait_match.state == OnlineMatch.MatchState.FINISHED)
	assert(leave_wait_service.sent_messages.size() == sent_after_vote)

	# Case 3: Opponent votes for rematch first, THEN leaves before local player votes
	var leave_opp_service := LOCAL_MATCH_SERVICE.new() as LocalMatchService
	root.add_child(leave_opp_service)
	var leave_opp_match := ONLINE_MATCH.new() as OnlineMatch
	leave_opp_match.online_service = leave_opp_service
	root.add_child(leave_opp_match)
	var leave_opp_events: Array[int] = []
	leave_opp_match.opponent_left.connect(func(cid: int) -> void: leave_opp_events.append(cid))
	leave_opp_service.lobbies.append({"Name": "REMATCH-OPP", "Open": true, "PlayerCount": 1, "PlayerLimit": 2})
	leave_opp_match.join_friend_room("REMATCH-OPP")
	leave_opp_service.receive_message(1, OnlineProtocol.make_message("race_setup", "REMATCH-OPP", 1, {"seed": 77777}))
	leave_opp_match.submit_course_signature("sig-opp")
	leave_opp_service.receive_message(1, OnlineProtocol.make_message("race_start", "REMATCH-OPP", 2, {"duration": 3.0}))
	leave_opp_match.begin_race()
	leave_opp_match.submit_local_finish(7.5)
	leave_opp_service.receive_message(1, OnlineProtocol.make_message("match_result", "REMATCH-OPP", 3, {"finish_times": {1: 7.0, 2: 7.5}, "winner_slot": 1}))
	leave_opp_service.receive_message(1, OnlineProtocol.make_message("rematch_vote", "REMATCH-OPP", 4, {"accepted": true, "slot": 1}))
	assert(leave_opp_match.state == OnlineMatch.MatchState.REMATCH_WAITING)
	assert(not leave_opp_match.has_local_rematch_vote())

	leave_opp_service.peer_left.emit(1)
	assert(leave_opp_events == [1])
	assert(leave_opp_match.opponent_has_left)
	assert(leave_opp_match.state == OnlineMatch.MatchState.FINISHED)
	assert(not leave_opp_match.can_request_rematch())
	leave_opp_match.request_rematch()
	assert(leave_opp_match.state == OnlineMatch.MatchState.FINISHED)

	leave_opp_match.queue_free()
	leave_opp_service.queue_free()
	leave_wait_match.queue_free()
	leave_wait_service.queue_free()
	leave_fin_match.queue_free()
	leave_fin_service.queue_free()
	rejected_match.queue_free()
	rejected_service.queue_free()
	guest_match.queue_free()
	guest_service.queue_free()
	online_match.queue_free()
	service.queue_free()
	await process_frame
	print("Online friend online_match flow check passed.")
	quit()


func _on_online_match_configured(player_slot: int, _seed: int) -> void:
	_configured_slots.append(player_slot)


func _on_countdown_started(duration: float) -> void:
	_countdown_duration = duration


func _on_online_match_finished(finish_times: Dictionary, winner_slot: int) -> void:
	_finished_times = finish_times
	_finished_winner = winner_slot


func _on_opponent_status_received(progress: float, loudness: float, boost_active: bool) -> void:
	_opponent_progress = progress
	_opponent_loudness = loudness
	_opponent_boost_active = boost_active
