extends SceneTree

var m
const SAVE = "user://variety-ui.save"

func _initialize():
	m = load("res://main.tscn").instantiate()
	m.save_path = SAVE
	m.sound_on = false
	root.add_child(m)
	go.call_deferred()

func tap(action,arg=0):
	for i in 3: await process_frame
	for b in m.buttons:
		if b[1]==action and b[2]==arg:
			m.click(b[0].get_center())
			return
	push_error("Missing %s %d"%[action,arg])
	quit(1)

func shot(id):
	for i in 3: await process_frame
	m.scene_age = m.clock-1
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/%d-variety-%s.png"%[root.size.x,id])

func go():
	seed(162)
	m.menu = false
	m.chosen = 3
	m.game.start(m.chosen)
	m.s = m.game.s
	var s = m.s
	s.cleared = true
	s.boss = 14
	await tap("destination",2)
	await shot("gate")
	await tap("foe",14)
	assert(m.overlay=="foe" and m.detail==14)
	await tap("close")
	await tap("fight",17)
	assert(s.foe==17)
	await shot("choir")
	s.enemy = 0
	m.game.check()
	m.game.reward(s.options[0])
	m.game.take_loot(-1)
	await shot("trade")
	var guest = s.event[1]
	await tap("inspect",guest)
	await shot("guest")
	await tap("detail",s.visitors[1])
	await tap("close")
	await tap("exchange",1)
	assert(guest in m.game.pack())
	s.draft = [26,28,29]
	await shot("draft")
	await tap("relic",28)
	s.stage = 4
	await shot("road")
	await tap("fight",14)
	s.hand = [guest,0,6]
	s.faith = 4
	m.notice_until = 0
	await shot("hand")
	await tap("card",0)
	await tap("lane",0)
	assert(s.field[0].id==guest)
	await shot("field")
	await tap("lane",0)
	await tap("confirm_offer")
	await shot("offer")
	await tap("close")
	s.foe = 15
	s.enemy = m.game.foe_life(15)
	m.game.deal()
	await tap("foe")
	await shot("mother")
	await tap("close")
	s.stage = 3
	s.foe = 6
	s.phase = "reward"
	s.options = [guest,1]
	await tap("treasure",guest)
	await shot("gift")
	await tap("evolve",guest)
	assert(m.game.has_trait(guest,1))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("PASS: alternate gates, guest selection, archive, field, offering and reward")
	quit()
