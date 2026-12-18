extends "res://tests/variety_screens.gd"

func shot(id):
	for i in 3: await process_frame
	m.scene_age = m.clock-1
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/%d-pressure-%s.png"%[root.size.x,id])

func go():
	seed(7)
	m.menu = false
	m.chosen = 0
	m.game.start(0)
	m.s = m.game.s
	var s = m.s
	s.cleared = true
	s.stage = 1
	s.pressure = 3
	await shot("map")
	await tap("destination",1)
	await shot("foe")
	m.game.fight(1)
	s.enemy = 0
	s.pressure = 2
	s.hp = s.fight_hp
	m.game.check()
	await shot("reward")
	quit()
