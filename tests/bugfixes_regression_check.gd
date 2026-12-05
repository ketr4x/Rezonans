extends SceneTree

const RACE_SCENE := preload("res://scenes/game/race.tscn")
const PLAYER_WORLD_SCENE := preload("res://scenes/game/player_world.tscn")
const GENERATOR_LAB_SCENE := preload("res://scenes/game/generator_lab.tscn")
const MOVEMENT_LAB_SCENE := preload("res://scenes/game/movement_lab.tscn")
const YELLOW_BLOCK_SCENE := preload("res://scenes/terrain/yellow_block.tscn")
const LOCAL_MATCH_SERVICE := preload("res://scripts/online/local_match_service.gd")
const ONLINE_MATCH := preload("res://scripts/online/online_match.gd")

var _finished_count: int = 0
var _boost_count: int = 0
var _wall_jump_count: int = 0
var _jump_count: int = 0
var _trampoline_count: int = 0
var _blind_slow_count: int = 0
var _death_count: int = 0
var _snapshot_on_floor: bool = true
var _match_failed_count: int = 0


func _initialize() -> void:
	await _test_finish_area_ground_and_slide()
	await _test_join_room_code_and_space_in_inputs()
	await _test_online_match_already_connected_and_edge_cases()
	await _test_online_guest_timers_pause_and_singleplayer_transition()
	await _test_remote_slide_end_and_apex_on_floor()
	await _test_player_reset_and_pause_during_respawn()
	await _test_movement_and_double_boost_fixes()
	await _test_sonar_yellow_block_and_downward_cap()
	await _test_generator_lab_spawn_position()
	for _frame in 10:
		await process_frame
	print("All bugfix regression checks passed.")
	quit()


func _test_finish_area_ground_and_slide() -> void:
	var world := PLAYER_WORLD_SCENE.instantiate() as PlayerWorld
	root.add_child(world)
	await process_frame
	world.generate_course(12_345)
	await physics_frame

	var generator := world.get_node("CourseGenerator") as CourseGenerator
	var player := world.get_node("Player") as RezonansPlayer
	var finish_area := world.get_node("FinishArea") as FinishArea
	_finished_count = 0
	world.player_finished.connect(func(_p: int) -> void: _finished_count += 1)
	world.set_race_active(true)

	# 1. Running on the ground straight into FinishArea must trigger player_finished (no jumping).
	var finish_pos := generator.to_global(generator.finish_position)
	player.global_position = Vector2(finish_pos.x - 90.0, finish_pos.y + 50.0)
	player.velocity = Vector2(300.0, 0.0)
	Input.action_press(&"p1_right")
	for _frame in 40:
		await physics_frame
		if _finished_count > 0:
			break
	Input.action_release(&"p1_right")
	assert(_finished_count == 1, "Standing/running player must trigger FinishArea without jumping")

	# 2. Sliding on the ground straight into FinishArea must also trigger player_finished.
	await process_frame
	_finished_count = 0
	finish_area.monitoring = true
	player.reset_state()
	player.global_position = Vector2(finish_pos.x - 90.0, finish_pos.y + 50.0)
	for _frame in 5:
		await physics_frame
	Input.action_press(&"p1_slide")
	await physics_frame
	Input.action_release(&"p1_slide")
	assert(player.is_sliding(), "Player should be sliding into finish gate")
	for _frame in 35:
		await physics_frame
		if _finished_count > 0:
			break
	assert(_finished_count == 1, "Sliding player must trigger FinishArea without jumping")

	world.queue_free()
	await process_frame


func _test_join_room_code_and_space_in_inputs() -> void:
	var service := LOCAL_MATCH_SERVICE.new() as LocalMatchService
	service.lobbies.append({"Name": "ECHO1234", "Open": true, "PlayerCount": 1, "PlayerLimit": 2})
	root.add_child(service)

	var race := RACE_SCENE.instantiate()
	race.online_service = service
	root.add_child(race)
	await process_frame
	race.set_leaderboard_service(service)

	var menu := race.get_node("GlobalUi/TitlePanel") as MainMenu
	var room_code_input := menu.get_node("MenuOverlay/RoomCodeInput") as LineEdit
	race._show_menu(race.MenuScreen.JOIN_CODE)
	assert(room_code_input.visible)
	room_code_input.text = "ECHO1234"

	# Pressing SPACE while on JOIN_CODE must NOT submit or wipe the room code
	var space_key := InputEventKey.new()
	space_key.keycode = KEY_SPACE
	space_key.pressed = true
	race._input(space_key)
	assert(race._menu_screen == race.MenuScreen.JOIN_CODE)
	assert(room_code_input.text == "ECHO1234")

	# Pressing ENTER must submit the typed room code, not ""
	var enter_key := InputEventKey.new()
	enter_key.keycode = KEY_ENTER
	enter_key.pressed = true
	race._input(enter_key)
	assert(race._menu_screen == race.MenuScreen.WAITING)
	assert(race._online_match.room_code == "ECHO1234")
	assert(race._online_match.state == OnlineMatch.MatchState.WAITING_FOR_OPPONENT)

	# Pressing SPACE while typing in leaderboard UsernameInput must NOT submit the score
	race._return_to_main_menu()
	race._set_race_state(race.RaceState.RACING)
	race._race_elapsed = 12.0
	race._on_player_finished(1)
	race._race_elapsed = 13.0
	race._on_player_finished(2)
	var username_input := race.get_node("GlobalUi/ResultPanel/LeaderboardSection/UsernameInput") as LineEdit
	username_input.text = "Pro"
	username_input.grab_focus()
	race._input(space_key)
	await process_frame
	assert(not race._leaderboard_submitted, "Pressing SPACE in UsernameInput must not submit leaderboard")

	race.queue_free()
	service.queue_free()
	await process_frame


func _test_online_match_already_connected_and_edge_cases() -> void:
	# 1. Pre-connected service (e.g. after leaderboard browse or previous session) must not hang in CONNECTING
	var service := LOCAL_MATCH_SERVICE.new() as LocalMatchService
	root.add_child(service)
	service.connect_online()
	assert(service.is_online())

	var host_match := ONLINE_MATCH.new() as OnlineMatch
	host_match.online_service = service
	root.add_child(host_match)
	await process_frame

	host_match.host_friend_room("PRECONN1")
	assert(host_match.state == OnlineMatch.MatchState.WAITING_FOR_OPPONENT)
	assert(host_match.room_code == "PRECONN1")

	# Leave and queue quick match while still online
	host_match.leave_match()
	assert(service.is_online())
	host_match.queue_quick_match()
	assert(host_match.state == OnlineMatch.MatchState.WAITING_FOR_OPPONENT)

	# 2. operation_rejected during JOINING must fail cleanly instead of hanging forever
	host_match.leave_match()
	_match_failed_count = 0
	host_match.match_failed.connect(func(_r: String) -> void: _match_failed_count += 1)
	host_match.state = OnlineMatch.MatchState.JOINING
	service.operation_rejected.emit("create_lobby", "Room already exists")
	assert(host_match.state == OnlineMatch.MatchState.FAILED)
	assert(_match_failed_count == 1)

	# 3. After peer_left, request_rematch() must be ignored
	host_match.leave_match()
	host_match.host_friend_room("LEFTROOM")
	service.peer_joined.emit(2)
	host_match.submit_course_signature("sig")
	service.receive_message(2, OnlineProtocol.make_message("course_ready", "LEFTROOM", 1, {"signature": "sig", "slot": 2}))
	host_match.begin_race()
	service.peer_left.emit(2)
	assert(host_match.state == OnlineMatch.MatchState.FINISHED)
	host_match.request_rematch()
	assert(host_match.state == OnlineMatch.MatchState.FINISHED, "Must not enter REMATCH_WAITING after opponent left")
	assert(not host_match.has_local_rematch_vote())

	host_match.queue_free()
	service.queue_free()
	await process_frame


func _test_online_guest_timers_pause_and_singleplayer_transition() -> void:
	var service := LOCAL_MATCH_SERVICE.new() as LocalMatchService
	root.add_child(service)

	var race := RACE_SCENE.instantiate()
	race.online_service = service
	root.add_child(race)
	await process_frame
	race._online_match.online_service = service

	# Enter singleplayer first, then directly start online session
	race.start_singleplayer_match()
	var p2_label := race.get_node("GlobalUi/PlayerTwoLabel") as Label
	var p2_timer := race.get_node("GlobalUi/PlayerTwoTimer") as Label
	var p1_timer := race.get_node("GlobalUi/PlayerOneTimer") as Label
	var p2_world := race.get_node("Presentation/SplitScreen/BottomContainer/BottomViewport/PlayerTwoWorld") as PlayerWorld
	assert(not p2_label.visible)
	assert(not p2_world.is_physics_processing())

	race._begin_online_session()
	assert(p2_label.visible)
	assert(p2_timer.visible)
	assert(p2_world.is_physics_processing())

	# Configure as Guest (player_slot = 2): top timer = slot 2 (YOU), bottom timer = slot 1 (OPPONENT)
	service.connect_online()
	service.create_lobby("GUESTTMR", "", false, 2)
	service.join_lobby("GUESTTMR")
	race._online_match.room_code = "GUESTTMR"
	race._online_match.player_slot = 2
	race._online_match.state = OnlineMatch.MatchState.RACING
	race._set_race_state(race.RaceState.RACING)
	race._race_elapsed = 9.5
	race._on_player_finished(2)
	assert(p1_timer.text == "TIME  00:09.500", "Guest top timer must freeze on slot 2 finish")
	race._process(2.0)
	assert(p1_timer.text == "TIME  00:09.500", "Guest top timer must stay frozen")
	assert(p2_timer.text == "TIME  00:11.500", "Guest bottom timer must keep running for slot 1")

	# Online pause must NOT pause SceneTree or stop race timer
	race._toggle_pause()
	assert(race._race_state == race.RaceState.PAUSED)
	assert(not paused, "Online pause must not freeze the SceneTree")
	var elapsed_before := float(race._race_elapsed)
	race._process(1.0)
	assert(is_equal_approx(float(race._race_elapsed), elapsed_before + 1.0), "Online timer must keep ticking while pause overlay is open")

	race.queue_free()
	service.queue_free()
	await process_frame


func _test_remote_slide_end_and_apex_on_floor() -> void:
	# 1. Verify OnlineMatch respects explicit on_floor=false even at jump apex (vel.y == 0)
	var service := LOCAL_MATCH_SERVICE.new() as LocalMatchService
	root.add_child(service)
	var match_node := ONLINE_MATCH.new() as OnlineMatch
	match_node.online_service = service
	root.add_child(match_node)
	_snapshot_on_floor = true
	match_node.opponent_snapshot_received.connect(func(_p: Vector2, _v: Vector2, _f: float, on_floor: bool, _l: float, _b: bool, _e: Array) -> void:
		_snapshot_on_floor = on_floor
	)
	await process_frame

	match_node.host_friend_room("APEXROOM")
	service.peer_joined.emit(2)
	match_node.submit_course_signature("sig")
	service.receive_message(2, OnlineProtocol.make_message("course_ready", "APEXROOM", 1, {"signature": "sig", "slot": 2}))
	match_node.begin_race()
	service.receive_message(2, OnlineProtocol.make_message("player_status", "APEXROOM", 2, {
		"boost_active": false,
		"events": [],
		"facing": 1.0,
		"loudness": 0.0,
		"on_floor": false,
		"pos": [120.0, 100.0],
		"progress": 0.2,
		"vel": [260.0, 0.0],
	}))
	assert(not _snapshot_on_floor, "Explicit on_floor=false must not be overridden at jump apex")

	# 2. Verify remote slide ends when "slide_ended" event arrives
	var world := PLAYER_WORLD_SCENE.instantiate() as PlayerWorld
	root.add_child(world)
	await process_frame
	world.configure_as_remote_opponent(2)
	world.generate_course(12_345)
	var remote_player := world.get_node("Player") as RezonansPlayer
	var rect := (remote_player.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
	world.apply_remote_snapshot(Vector2(100, 100), Vector2(400, 0), 1.0, true, 0.0, false, ["slide"])
	assert(remote_player.is_sliding())
	assert(is_equal_approx(rect.size.y, remote_player.sliding_hitbox_size.y))
	world.apply_remote_snapshot(Vector2(180, 100), Vector2(300, 0), 1.0, true, 0.0, false, ["slide_ended"])
	assert(not remote_player.is_sliding(), "Remote player must stop sliding on slide_ended event")
	assert(is_equal_approx(rect.size.y, remote_player.standing_hitbox_size.y))

	world.queue_free()
	match_node.queue_free()
	service.queue_free()
	await process_frame


func _test_player_reset_and_pause_during_respawn() -> void:
	var world := PLAYER_WORLD_SCENE.instantiate() as PlayerWorld
	root.add_child(world)
	await process_frame
	world.generate_course(12_345)
	await physics_frame

	var player := world.get_node("Player") as RezonansPlayer
	var rect := (player.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
	world.set_race_active(true)
	for _frame in 15:
		await physics_frame
		if player.is_on_floor():
			break
	player._start_slide()
	player.apply_rebound_boost()
	player.apply_blind_obstacle_slowdown()
	player._shout_cooldown_remaining = 1.0
	assert(player.is_sliding() or player.is_blind_slowed())
	assert(player.is_stunned())

	# Rematch / new course generation must cleanly reset all player state
	world.generate_course(12_345)
	assert(not player.is_sliding())
	assert(not player.is_rebound_boost_active())
	assert(not player.is_stunned())
	assert(not player.is_blind_slowed())
	assert(is_zero_approx(player._shout_cooldown_remaining))
	assert(is_equal_approx(rect.size.y, player.standing_hitbox_size.y))

	# Pausing and resuming during void-respawn delay must not double-die
	_death_count = 0
	world.player_died.connect(func(_p: int) -> void: _death_count += 1)
	world.set_race_active(true)
	player.global_position.y = world.death_height + 20.0
	await process_frame
	await process_frame
	assert(_death_count == 1)
	assert(world._respawn_time_remaining > 0.0)
	world.set_race_active(false)
	world.set_race_active(true)
	assert(not player.is_physics_processing(), "Player must stay disabled until respawn timer completes")
	await process_frame
	assert(_death_count == 1, "Pause/resume during respawn delay must not trigger a second death")

	world.queue_free()
	await process_frame


func _test_movement_and_double_boost_fixes() -> void:
	# 1. Wall-jump coyote must not override floor jump when standing on floor
	var lab := MOVEMENT_LAB_SCENE.instantiate()
	root.add_child(lab)
	await physics_frame
	var player := lab.get_node("PlayerOne") as RezonansPlayer
	for _frame in 25:
		await physics_frame
		if player.is_on_floor():
			break
	assert(player.is_on_floor())

	_jump_count = 0
	_wall_jump_count = 0
	player.jumped.connect(func(_p: Vector2) -> void: _jump_count += 1)
	player.wall_jumped.connect(func(_p: Vector2, _n: Vector2) -> void: _wall_jump_count += 1)
	player._wall_jump_time_remaining = 0.16
	player._last_wall_normal = Vector2.LEFT
	player._jump_buffer_remaining = player.jump_buffer_time
	player._try_jump()
	assert(_jump_count == 1 and _wall_jump_count == 0, "Standing on floor must perform a floor jump, not a phantom wall jump")

	# 2. Trampoline must be blocked while stunned
	_trampoline_count = 0
	player.trampoline_jumped.connect(func(_p: Vector2) -> void: _trampoline_count += 1)
	player.global_position.y -= 80.0
	player.velocity = Vector2(0.0, 50.0)
	await physics_frame
	assert(not player.is_on_floor())
	player.apply_impact_stun(Vector2.LEFT, 0.3)
	Input.action_press(&"p1_trampoline")
	await physics_frame
	Input.action_release(&"p1_trampoline")
	assert(_trampoline_count == 0, "Trampoline must not fire while stunned")

	lab.queue_free()
	await process_frame

	# 3. Local shout in PlayerWorld must emit rebound_boost_started exactly once
	var world := PLAYER_WORLD_SCENE.instantiate() as PlayerWorld
	root.add_child(world)
	await process_frame
	world.generate_course(12_345)
	world.set_race_active(true)
	var world_player := world.get_node("Player") as RezonansPlayer
	_boost_count = 0
	world_player.rebound_boost_started.connect(func() -> void: _boost_count += 1)
	Input.action_press(&"p1_shout")
	await physics_frame
	await physics_frame
	Input.action_release(&"p1_shout")
	assert(_boost_count == 1, "Local shout must emit rebound_boost_started exactly once (got %d)" % _boost_count)

	world.queue_free()
	await process_frame


func _test_sonar_yellow_block_and_downward_cap() -> void:
	# 1. Ray bouncing off unrevealed yellow block must update position away from block
	var container := Node2D.new()
	root.add_child(container)
	var yellow := YELLOW_BLOCK_SCENE.instantiate() as BreakableWall
	container.add_child(yellow)
	yellow.global_position = Vector2(240.0, 144.0)
	await process_frame

	var sonar := SonarGrid.new()
	container.add_child(sonar)
	sonar.rebuild_from_static_bodies(container, 800.0)
	var block_cell := sonar.world_to_grid(Vector2(240.0, 144.0))
	assert(sonar.get_tile_kind(block_cell) == SonarGrid.TileKind.YELLOW_BLOCK)

	sonar.active_rays.append({
		"pulse_id": 1,
		"ray_index": 0,
		"ray_count": 1,
		"position": Vector2(210.0, 144.0),
		"velocity": Vector2(600.0, 0.0),
		"remaining_lifetime": 2.0,
		"max_lifetime": 2.0,
		"decay_power": 1.0,
		"bounce_count": 0,
		"max_bounces": 4,
		"is_forward": true,
		"pulse_kind": SonarGrid.PulseKind.RUN,
	})
	sonar._update_rays_and_ripples(0.02)
	assert(sonar.active_rays.size() == 1)
	var bounced_ray: Dictionary = sonar.active_rays[0]
	assert(Vector2(bounced_ray["velocity"]).x < 0.0)
	assert(Vector2(bounced_ray["position"]).x > 210.0 or Vector2(bounced_ray["position"]).x <= 216.0)
	# Step once more and ensure ray continues moving left cleanly without getting stuck
	var pos_after_bounce: float = Vector2(bounced_ray["position"]).x
	sonar._update_rays_and_ripples(0.02)
	assert(Vector2(sonar.active_rays[0]["position"]).x < pos_after_bounce)

	# 2. emit_downward_pulse must respect max_active_rays
	sonar.clear_waves()
	for _i in 15:
		sonar.emit_downward_pulse(Vector2(100.0, 100.0), 56)
	assert(sonar.active_rays.size() <= sonar.max_active_rays)

	container.queue_free()
	await process_frame

	# 3. Running blindly into a hidden yellow block must trigger blind slowdown AND reveal it
	var world := PLAYER_WORLD_SCENE.instantiate() as PlayerWorld
	root.add_child(world)
	await process_frame
	world.generate_course(12_345)
	await physics_frame
	var player := world.get_node("Player") as RezonansPlayer
	var generator := world.get_node("CourseGenerator") as CourseGenerator
	var dyn := generator.get_node("DynamicFeatures") as Node2D
	var test_yellow := YELLOW_BLOCK_SCENE.instantiate() as BreakableWall
	dyn.add_child(test_yellow)
	test_yellow.global_position = player.global_position + Vector2(96.0, 0.0)
	world.sonar_grid.rebuild_from_generator(generator)
	_blind_slow_count = 0
	player.blind_impact_slowed.connect(func(_p: Vector2) -> void: _blind_slow_count += 1)
	world.set_race_active(true)
	Input.action_press(&"p1_right")
	for _frame in 40:
		await physics_frame
		if test_yellow.is_revealed:
			break
	Input.action_release(&"p1_right")
	assert(test_yellow.is_revealed, "Colliding with hidden yellow block must reveal it")
	assert(_blind_slow_count == 1, "Colliding blindly with hidden yellow block must apply blind slowdown (got %d)" % _blind_slow_count)

	world.queue_free()
	await process_frame


func _test_generator_lab_spawn_position() -> void:
	var lab := GENERATOR_LAB_SCENE.instantiate()
	root.add_child(lab)
	var generator := lab.get_node("CourseGenerator") as CourseGenerator
	var player := lab.get_node("PlayerOne") as RezonansPlayer
	assert(player.global_position.is_equal_approx(generator.to_global(generator.player_spawn)), "GeneratorLab must spawn player at generator global spawn position")
	lab.queue_free()
	await process_frame
