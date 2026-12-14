extends SceneTree

var main
var prefix

func _initialize():
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.resume = false
	main.chosen = 0
	go.call_deferred()

func shot(id):
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(prefix+id+".png")

func go():
	main.resume = false
	main.chosen = 0
	prefix = "res://build/%d-" % root.size.x
	main.menu = false
	main.save_path = "user://battle_shots%d.dat"%root.size.x
	for i in 8:
		main.chosen = i%6
		main.game.start(main.chosen)
		main.s = main.game.s
		for stage in main.L.ROUTES.size():
			if i in main.L.ROUTES[stage]: main.s.stage = stage
		if i==7: main.s.boss = i
		main.game.fight(i)
		assert(main.s.phase=="battle")
		main.s.hand = [0,2,1]
		main.s.hits = [0,4,4]
		if i==1:
			main.game.summon(0,1)
			main.pick = 1
			await shot("picked")
			main.pick = -1
			continue
		main.s.mana = 12
		main.s.hand = [0,1,3]
		for lane in 3: main.game.summon(lane,lane)
		main.s.hand = [2,0,1]
		main.s.mana = 3
		main.game.previous = {}
		await shot("boss%d"%i)
		main.activate("strike")
		await shot("lunge%d"%i)
		main.impact_time = 0.39
		await shot("hit%d"%i)
		main.impact_time = 0
	main.game.start(0)
	main.chosen = 0
	main.s = main.game.s
	main.game.fight(0)
	main.s.hand = [0,1,2]
	main.s.hits = [0,4,0]
	main.s.hp = 4
	await shot("fatal")
	main.held = [main.hand_rects[0],"card",0]
	main.held_from = main.hand_rects[0].get_center()
	main.drag_motion(main.lanes[1].get_center())
	await shot("dragging")
	main.release_card(main.drag_point)
	main.s.enemy = 1
	await shot("finisher")
	main.activate("strike")
	await shot("victory")
	assert(main.s.phase=="reward")
	main.sound_on = false
	main.player.stop()
	await create_timer(0.24).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
	quit()
