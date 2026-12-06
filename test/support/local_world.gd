class_name LocalWorld
## Starts the game world for tests that aren't about connecting. It plays on
## the local network, on ports no other test uses, and the tests start once it's
## hosting, so nothing covers the game and no test needs the internet.

const WORLD_SCENE := "res://scenes/world/world.tscn"
const TIMEOUT_MSEC := 5000


static func start(suite: GdUnitTestSuite) -> GdUnitSceneRunner:
	# The scene runner only frees scenes it loads itself, so free this one too.
	var world: World = suite.auto_free(load(WORLD_SCENE).instantiate())
	world.local = true
	var session: GameSession = world.get_node("Session")
	var port := 40000 + 4 * randi_range(0, 4999)
	session.game_port = port
	session.discovery_port = port + 1
	session.bind_address = "127.0.0.1"
	session.search_time = 0.1
	var runner := suite.scene_runner(world)
	var deadline := Time.get_ticks_msec() + TIMEOUT_MSEC
	while session.state != GameSession.State.HOSTING:
		if Time.get_ticks_msec() > deadline:
			suite.fail("The world never started hosting a game.")
			break
		await runner.simulate_frames(1)
	return runner
