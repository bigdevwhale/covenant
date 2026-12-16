extends SceneTree

# Optional -- --capture writes a deterministic 30 fps sequence for visual review.
var m
var capture = false
var frame = 0

func _initialize():
	m = load("res://main.tscn").instantiate()
	m.save_path = "user://motion-%d.bin" % OS.get_process_id()
	m.sound_on = false
	root.add_child(m)
	capture = "--capture" in OS.get_cmdline_user_args()
	if capture: DirAccess.make_dir_recursive_absolute("res://build/card-motion")
	run.call_deferred()

func advance(frames):
	for i in frames:
		var before = m.clock
		m._process(1.0/30)
		await process_frame
		if capture:
			await RenderingServer.frame_post_draw
			var path = "res://build/card-motion/%04d.jpg" % frame
			assert(root.get_texture().get_image().save_jpg(path,0.95)==OK)
		assert(is_equal_approx(m.clock-before,1.0/30))
		frame += 1

func run():
	m.set_process(false)
	seed(423)
	m.menu = false
	m.game.start(0)
	m.s = m.game.s
	var s = m.s
	s.stage = 1
	m.activate("fight",1)
	var fx = m.card_motion
	assert(fx.arrivals.size()==3)
	s.hand = [0,1,7]
	s.hits = [0,4,4]
	m.start_deal()
	var before = s.duplicate(true)
	await advance(25)
	assert(fx.arrivals.is_empty() and s==before)
	m.activate("card",0)
	await advance(12)
	m.activate("lane",1)
	assert(s.field[1] and fx.departures.size()==1)
	await advance(18)
	assert(fx.departures.is_empty())
	m.activate("undo")
	assert(s==before and fx.arrivals.has(0))
	await advance(15)
	var start = m.hand_rects[0].get_center()
	var target = m.lanes[1].get_center()
	m.held = [m.hand_rects[0],"card",0]
	m.held_from = start
	for i in 12:
		m.drag_motion(start.lerp(target,(i+1)/12.0))
		await advance(1)
	var drop_center = m.dragged_pose(0,target).center
	m.release_card(target)
	assert(fx.departures[0].from.center==drop_center)
	await advance(18)
	m.activate("card",2)
	await advance(12)
	m.activate("cast",2)
	assert(fx.departures[0].kind=="spell" and s.hand[2]==null)
	await advance(22)
	m.activate("hold",1)
	await advance(12)
	var saved = fx.poses[1].center
	m.activate("strike")
	assert(s.turn==2 and s.held and s.hand[0]==1 and s.hand.size()==4)
	assert(fx.arrivals[0].from.center==saved and fx.arrivals[1].from.is_empty())
	await advance(40)
	assert(fx.arrivals.is_empty() and fx.poses.size()==4)
	m.activate("strike")
	assert(fx.departures.size()==4)
	await advance(48)
	capture = false
	# The next deal may contain the same id in the same slot. It must still flip.
	s.hits = [0,0,0]
	s.hand = [0,0,1,2]
	await advance(2)
	m.activate("hold",1)
	await advance(9)
	m.activate("strike")
	assert(fx.departures.size()==3 and fx.arrivals.size()==4)
	assert(fx.arrivals[0].from.id==0 and fx.departures[0].from.id==0)
	await advance(38)
	var hand = s.hand.duplicate()
	m.dragging = 0
	m.release_card(Vector2.ZERO)
	assert(fx.arrivals.has(0) and s.hand==hand)
	await advance(10)
	assert(fx.arrivals.is_empty() and s.hand==hand)
	m.start_deal()
	await advance(1)
	var press = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = m.hand_rects[0].get_center()+m.origin
	press.pressed = true
	m._input(press)
	press.pressed = false
	m._input(press)
	assert(fx.arrivals.is_empty() and fx.departures.is_empty() and m.pick==-1 and s.hand==hand)
	m.activate("menu")
	assert(fx.poses.is_empty() and fx.departures.is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.save_path))
	print("PASS: deal, summon, undo, drag, spell, hold, duplicate discard, return")
	quit()
