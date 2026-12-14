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
	while main.clock-main.scene_age<0.17: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(prefix+id+".png")

func go():
	main.resume = false
	main.chosen = 0
	prefix = "res://build/%d-" % root.size.x
	await shot("cover")
	main.page = 2
	await shot("story")
	main.page = -1
	await shot("home")
	main.activate("awakening")
	await shot("awakening")
	main.activate("close")
	for i in 6:
		main.chosen = i
		main.overlay = ""
		await shot("cult%d"%i)
		main.pinned_tip = "gift1"
		await shot("tip%d"%i)
		main.pinned_tip = ""
		main.overlay = "gift"
		await shot("gift%d"%i)
	main.overlay = ""
	main.chosen = 0
	main.menu = false
	main.game.start(0)
	main.s = main.game.s
	await shot("intro")
	main.s.guide = true
	main.game.fight(0)
	await shot("guide")
	main.pick = 0
	await shot("place")
	main.pick = -1
	main.game.summon(0,1)
	main.focus = 1
	await shot("boost")
	main.focus = -1
	main.game.boost(1)
	await shot("attack")
	main.game.strike()
	await shot("result")
	main.activate("preview",8)
	await shot("result8")
	main.game.start(0)
	main.s = main.game.s
	main.s.stage = 1
	main.s.event = [1,3,1]
	await shot("event")
	main.s.hp = 14
	main.s.event[2] = 0
	await shot("healer")
	main.s.hp = 24
	main.game.encounter(false)
	main.game.take_relic(main.s.draft[0])
	await shot("road")
	main.game.fight(1)
	main.s.hand = [0,2,1]
	main.s.hits = [0,4,4]
	await shot("hand")
	for key in main.tip_targets:
		if key.begins_with("ability_"):
			main.pinned_tip = key
			break
	await shot("ability")
	main.pinned_tip = ""
	main.game.summon(0,1)
	main.pick = 1
	await shot("fight")
	main.s.hp = 5
	await shot("low")
	main.s.hp = 24
	main.activate("inspect",2)
	await shot("inspect")
	main.overlay = ""
	main.pick = -1
	main.focus = 1
	await shot("ally")
	main.s.faith = 3
	main.overlay = "sacrifice"
	await shot("offer")
	for popup in ["pause","book","foe","replace"]:
		main.overlay = popup
		await shot(popup)
	main.overlay = "help"
	await shot("help")
	main.overlay = ""
	main.detail = 0
	main.s.phase = "reward"
	main.s.options = [0,1]
	await shot("reward")
	main.s.hp = 11
	await shot("cup")
	main.s.hp = 24
	main.treasure = 1
	await shot("selected")
	main.treasure = -2
	main.s.foe = 7
	main.s.stage = 4
	main.s.phase = "road"
	await shot("last")
	for phase in ["choice","lost","free","awake","sealed"]:
		main.s.phase = phase
		await shot("ending" if phase=="choice" else phase)
	quit()

