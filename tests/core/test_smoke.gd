extends GdUnitTestSuite
## Proves the test runner works on this Godot version.


func test_runner_works() -> void:
	assert_int(1 + 1).is_equal(2)
