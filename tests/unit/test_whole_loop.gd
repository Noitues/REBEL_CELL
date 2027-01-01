extends GutTest
## The four rulings in one test: city, street, rooms, city, raid and city again are places in ONE World that is never left and never made anew
## (`tools/transition_lab/whole_loop.tscn`, pressed by itself). Counted in frames, not in seconds.

const LOOP := preload("res://tools/transition_lab/whole_loop.tscn")
const PARTS := ["STREET", "ROOM", "ROOM", "UP", "RAID", "OVER", "DONE"]
## Far more than it takes: a loop that hangs fails here.
const MOST := 20000
const FAST := 8.0


func after_each() -> void:
	Engine.time_scale = 1.0
	Motion.force_live = false


func test_the_whole_loop_runs_in_one_world() -> void:
	var world := World.of_session()
	var loop := LOOP.instantiate()
	loop.set("auto", true)
	loop.set("from", "city")  # without a picture the title stands before its own flat city; its way down is test_title_city's
	var parts: Array[String] = []
	loop.connect("reached", func(part: String) -> void: parts.append(part))
	Engine.time_scale = FAST
	Motion.force_live = true
	add_child(loop)
	var away := 0
	var frames := 0
	while not "DONE" in parts and frames < MOST:
		await get_tree().process_frame
		frames += 1
		away += int(World.of_session() != world or not world.visible)
	assert_eq(parts, PARTS as Array[String], "every part, in its order (%d frames)" % frames)
	assert_lte(away, 1, "one World, seen all the time")  # the first frame: nobody has borrowed it yet
	loop.queue_free()
	await wait_process_frames(3)
