extends SceneTree
var m
func _initialize():
	m = load("res://main.tscn").instantiate()
	m.save_path = "user://rework-screens.save"
	m.sound_on = false
	root.add_child(m)
	go.call_deferred()

func shot(id):
	for i in 3: await process_frame
	m.scene_age = m.clock-1
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/%d-new-%s.png"%[root.size.x,id])

func go():
	seed(27)
	await shot("cover")
	m.chosen = 1
	m.page = -1
	await shot("home")
	m.overlay = "journal"
	await shot("journal")
	m.overlay = ""
	m.menu = false
	m.game.start(1)
	m.s = m.game.s
	var s = m.s
	s.unlocked = [1]
	s.cleared = true
	await shot("gate")
	m.overlay = "prepare"
	await shot("prepare")
	m.overlay = ""
	s.stage = 1
	s.event = [0,5,1]
	await shot("trade")
	s.hp = 18
	s.event = [1,3,0]
	await shot("fire")
	s.erase("event")
	s.relics = [0,14]
	s.draft = [6,10,23]
	s.bounty = true
	await shot("draft")
	m.game.take_relic(6)
	s.way = 1
	await shot("way")
	m.game.accept_way(false)
	m.destination = 2
	await shot("road")
	m.game.fight(s.elites[0])
	s.hand = [0,8,2]
	await shot("fight")
	m.overlay = "foe"
	await shot("foe")
	m.overlay = "pause"
	await shot("pause")
	m.overlay = "help"
	m.detail = 10
	await shot("help")
	m.overlay = "relics"
	s.relics = [0,6,2,16,3,4,22]
	await shot("bag")
	m.overlay = "journal"
	s.finales = [0,1,3]
	await shot("goals")
	m.journal_page = 3
	await shot("memory")
	m.overlay = "book"
	m.detail = 8
	await shot("secret")
	m.overlay = ""
	s.enemy = 0
	m.game.check()
	s.options = [2,3]
	s.hp = 14
	m.treasure = 2
	await shot("reward")
	m.treasure = -2
	await shot("reward_start")
	s.phase = "awake"
	await shot("ending")
	quit()
