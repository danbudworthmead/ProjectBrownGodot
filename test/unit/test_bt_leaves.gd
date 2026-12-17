extends GutTest
## The guard's custom Beehave leaves, ticked directly with a fake guard.

const LEAVES := "res://scenes/characters/guard/ai/leaves/"
const BlackboardHasKey := preload(LEAVES + "blackboard_has_key_condition.gd")
const BlackboardEraseKey := preload(LEAVES + "blackboard_erase_key_action.gd")
const CanSeePlayer := preload(LEAVES + "can_see_player.gd")
const ChasePlayer := preload(LEAVES + "chase_player.gd")
const FollowPatrolPath := preload(LEAVES + "follow_patrol_path.gd")
const PlayerRecentlySpotted := preload(LEAVES + "player_recently_spotted.gd")
const MoveToLastKnown := preload(LEAVES + "move_to_last_kown_player_location.gd")
const Wait := preload(LEAVES + "wait.gd")

const SUCCESS := BeehaveNode.SUCCESS
const FAILURE := BeehaveNode.FAILURE
const RUNNING := BeehaveNode.RUNNING
const KEY := "last_known_player_location"


## Stands in for guard.gd: records calls and returns canned values.
class FakeGuard extends Node3D:
	var can_see_player := false
	var chase_result := Vector3(1, 2, 3)
	var distance_to_target := 10.0
	var chase_calls := 0
	var follow_calls := 0
	var targets: Array[Vector3] = []

	func chase_player() -> Vector3:
		chase_calls += 1
		return chase_result

	func follow_path() -> void:
		follow_calls += 1

	func set_target_position(target: Vector3) -> float:
		targets.append(target)
		return distance_to_target


var actor: FakeGuard
var blackboard: Blackboard


func before_each() -> void:
	actor = add_child_autofree(FakeGuard.new())
	blackboard = add_child_autofree(Blackboard.new())


func _make_leaf(script: GDScript, timer_name := "", wait_time := 1.0) -> Node:
	var leaf: Node = script.new()
	if timer_name:
		var timer := Timer.new()
		timer.name = timer_name
		timer.one_shot = true
		timer.wait_time = wait_time
		leaf.add_child(timer)
	add_child_autofree(leaf)
	return leaf


# --- blackboard_has_key_condition ---

func test_has_key_fails_when_key_missing() -> void:
	var leaf = _make_leaf(BlackboardHasKey)
	leaf.key_to_check = KEY
	assert_eq(leaf.tick(actor, blackboard), FAILURE)


func test_has_key_succeeds_when_key_set() -> void:
	var leaf = _make_leaf(BlackboardHasKey)
	leaf.key_to_check = KEY
	blackboard.set_value(KEY, Vector3.ONE)
	assert_eq(leaf.tick(actor, blackboard), SUCCESS)


func test_has_key_fails_after_key_erased() -> void:
	var leaf = _make_leaf(BlackboardHasKey)
	leaf.key_to_check = KEY
	blackboard.set_value(KEY, Vector3.ONE)
	blackboard.erase_value(KEY)
	assert_eq(leaf.tick(actor, blackboard), FAILURE)


# --- blackboard_erase_key_action ---

func test_erase_key_fails_when_key_missing() -> void:
	var leaf = _make_leaf(BlackboardEraseKey)
	leaf.key_to_erase = KEY
	assert_eq(leaf.tick(actor, blackboard), FAILURE)


func test_erase_key_removes_key_and_succeeds() -> void:
	var leaf = _make_leaf(BlackboardEraseKey)
	leaf.key_to_erase = KEY
	blackboard.set_value(KEY, Vector3.ONE)
	assert_eq(leaf.tick(actor, blackboard), SUCCESS)
	assert_false(blackboard.has_value(KEY))


# --- can_see_player ---

func test_can_see_player_mirrors_actor_flag() -> void:
	var leaf = _make_leaf(CanSeePlayer)
	actor.can_see_player = false
	assert_eq(leaf.tick(actor, blackboard), FAILURE)
	actor.can_see_player = true
	assert_eq(leaf.tick(actor, blackboard), SUCCESS)


# --- chase_player ---

func test_chase_player_chases_and_records_location() -> void:
	var leaf = _make_leaf(ChasePlayer)
	assert_eq(leaf.tick(actor, blackboard), SUCCESS)
	assert_eq(actor.chase_calls, 1)
	assert_eq(blackboard.get_value(KEY), actor.chase_result)


# --- follow_patrol_path ---

func test_follow_patrol_path_keeps_patrolling_while_player_unseen() -> void:
	var leaf = _make_leaf(FollowPatrolPath)
	assert_eq(leaf.tick(actor, blackboard), RUNNING)
	assert_eq(actor.follow_calls, 1)


func test_follow_patrol_path_stops_when_player_seen() -> void:
	var leaf = _make_leaf(FollowPatrolPath)
	actor.can_see_player = true
	assert_eq(leaf.tick(actor, blackboard), SUCCESS)
	assert_eq(actor.follow_calls, 0)


# --- player_recently_spotted ---

func test_player_recently_spotted_reads_blackboard() -> void:
	var leaf = _make_leaf(PlayerRecentlySpotted)
	assert_eq(leaf.tick(actor, blackboard), FAILURE)
	blackboard.set_value(KEY, Vector3.ONE)
	assert_eq(leaf.tick(actor, blackboard), SUCCESS)


# --- move_to_last_kown_player_location ---

func test_move_to_last_known_heads_for_recorded_location() -> void:
	var leaf = _make_leaf(MoveToLastKnown, "GiveUpTimer", 2.4)
	blackboard.set_value(KEY, Vector3(4, 0, 5))
	leaf.before_run(actor, blackboard)
	assert_eq(leaf.tick(actor, blackboard), RUNNING)
	assert_eq(actor.targets, [Vector3(4, 0, 5)] as Array[Vector3])


func test_move_to_last_known_succeeds_on_arrival() -> void:
	var leaf = _make_leaf(MoveToLastKnown, "GiveUpTimer", 2.4)
	blackboard.set_value(KEY, Vector3(4, 0, 5))
	actor.distance_to_target = 0.05
	leaf.before_run(actor, blackboard)
	assert_eq(leaf.tick(actor, blackboard), SUCCESS)


func test_move_to_last_known_succeeds_when_player_seen_again() -> void:
	var leaf = _make_leaf(MoveToLastKnown, "GiveUpTimer", 2.4)
	blackboard.set_value(KEY, Vector3(4, 0, 5))
	leaf.before_run(actor, blackboard)
	actor.can_see_player = true
	assert_eq(leaf.tick(actor, blackboard), SUCCESS)


func test_move_to_last_known_gives_up_when_timer_runs_out() -> void:
	var leaf = _make_leaf(MoveToLastKnown, "GiveUpTimer", 0.1)
	blackboard.set_value(KEY, Vector3(4, 0, 5))
	leaf.before_run(actor, blackboard)
	assert_eq(leaf.tick(actor, blackboard), RUNNING)
	await wait_seconds(0.2)
	assert_eq(leaf.tick(actor, blackboard), SUCCESS)


# --- wait ---

func test_wait_runs_until_time_is_up() -> void:
	var leaf = _make_leaf(Wait, "Timer")
	leaf.time_to_wait = 0.1
	leaf.before_run(actor, blackboard)
	assert_eq(leaf.tick(actor, blackboard), RUNNING)
	await wait_seconds(0.2)
	assert_eq(leaf.tick(actor, blackboard), SUCCESS)
