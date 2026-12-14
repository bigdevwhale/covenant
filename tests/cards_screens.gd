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
	main.s = main.game.s
	for h in 6:
		main.chosen = h
		main.game.start(h)
		main.s = main.game.s
		main.game.fight(0)
		main.s.hand = [4,5,6]
		main.s.hits = [4,0,0]
		main.pick = 2
		await shot("magic%d"%h)
		main.pick = -1
		main.activate("inspect",6)
		await shot("scroll%d"%h)
		main.detail = 7
		await shot("scrollB%d"%h)
		main.overlay = ""
		main.game.summon(0,0)
		main.game.summon(1,1)
		main.s.mana = 3
		main.s.hand = [0,7,5]
		main.pick = 1
		await shot("units%d"%h)
		main.pick = -1
	main.s.phase = "reward"
	main.s.options = [4,5]
	await shot("reward13")
	main.s.phase = "road"
	main.s.event = [0,5,1]
	await shot("shop13")
	main.s.erase("event")
	main.activate("help",6)
	await shot("how13")
	quit()
