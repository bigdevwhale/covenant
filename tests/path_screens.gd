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
	for i in 4: await process_frame
	while main.clock-main.scene_age<0.18: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(prefix+id+".png")

func go():
	prefix = "res://build/%d-path-" % root.size.x
	main.page = -1
	for i in 6:
		main.chosen = i
		await shot("vow%d"%i)
	main.chosen = 0
	main.menu = false
	main.save_path = "user://path_shots%d.dat"%root.size.x
	main.sound_on = false
	main.game.start(0)
	main.s = main.game.s
	var s = main.s
	s.cleared = true
	await shot("gate")
	main.overlay = "prepare"
	await shot("prepare")
	main.overlay = ""
	s.stage = 1
	s.event = [0,5,1]
	await shot("trade")
	s.erase("event")
	s.draft = [3,20,25]
	await shot("relics")
	s.erase("draft")
	s.relics = [3,20,25,11]
	main.overlay = "relics"
	await shot("bag")
	main.overlay = ""
	s.way = 1
	await shot("way")
	s.erase("way")
	s.stage = 2
	await shot("road")
	main.game.fight(3)
	s.hand = [0,1,6]
	s.hits = [4,0,4]
	main.game.summon(0,0)
	s.hand = [2,3,7]
	s.mana = 3
	await shot("fight")
	main.overlay = "foe"
	await shot("foe")
	main.overlay = "book"
	main.detail = 2
	await shot("ally")
	main.detail = 6
	await shot("spell")
	main.overlay = ""
	s.phase = "reward"
	s.options = [0,3]
	await shot("reward")
	for hero in [1,2,3,4,5]:
		main.chosen = hero
		main.game.start(hero)
		main.s = main.game.s
		main.game.fight(0)
		main.s.hand = [0,4,5]
		await shot("hand"+str(hero))
	main.chosen = 4
	main.game.start(4)
	main.s = main.game.s
	main.game.fight(0)
	main.s.hand = [1,0,5]
	main.game.summon(0,1)
	main.game.boost(1)
	main.s.hand = [0,6,3]
	main.s.turn = 2
	main.s.enemy = 15
	main.s.field[1].hp = 5
	main.s.hits = [0,4,0]
	main.s.mana = 3
	main.s.poison = 1
	main.focus = 1
	await shot("slug")
	main.focus = -1
	main.pick = 1
	await shot("casting")
	main.pick = -1
	main.focus = 1
	main.overlay = "foe"
	await shot("gatekeeper")
	main.overlay = "book"
	main.detail = 1
	await shot("creature")
	main.overlay = ""
	main.focus = -1
	main.s.hand = [0,6,5]
	main.game.summon(0,0)
	main.game.summon(2,2)
	main.s.hits = [7,7,7]
	main.s.enemy = 88
	main.s.foe = 7
	main.s.mana = 3
	main.s.hand = [0,1,7]
	await shot("trio")
	main.s.turn = 12
	main.s.poison = 14
	await shot("counters")
	main.overlay = "foe"
	await shot("poison-foe")
	main.overlay = "book"
	main.detail = 7
	await shot("last")
	quit()
