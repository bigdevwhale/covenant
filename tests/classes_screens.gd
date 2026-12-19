extends SceneTree

# Screens of the nine cults, the deck builder and the loot choice.
# Run with a window: godot --path . --resolution 432x936 -s tests/classes_screens.gd
const Run = preload("res://run.gd")
var m
const SAVE = "user://classes-ui.save"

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
	root.get_texture().get_image().save_png("res://build/%d-classes-%s.png"%[root.size.x,id])

func go():
	seed(91)
	m.resume = false
	m.menu = true
	m.page = -1
	for hero in [6,7,8]:
		m.chosen = hero
		m.overlay = ""
		await shot("cult%d"%hero)
	m.overlay = "gift"
	await shot("gift8")
	m.overlay = ""
	await tap("hero",6)
	await tap("new")
	await tap("prepare")
	await shot("builder")
	m.builder_page = 1
	await shot("builder2")
	m.builder_page = 0
	await tap("deck_add",Run.extra(6,1))
	await shot("builder_full")
	await tap("deck_remove",0)
	await tap("deck_add",Run.extra(6,1))
	await tap("deck_apply")
	assert(Run.extra(6,1) in m.game.pack() and m.overlay=="")
	m.activate("inspect",Run.extra(6,1))
	await shot("book")
	m.activate("close")
	var s = m.s
	m.activate("fight",0)
	s.hand = [Run.extra(6,1),4,6]
	s.mana = 6
	s.field[0] = {"id":Run.extra(6,5),"atk":6,"hp":6,"revived":false,"up":false}
	s.field[2] = {"id":3,"atk":6,"hp":8,"revived":false,"up":true}
	m.start_deal()
	await shot("battle")
	s.enemy = 0
	m.game.check()
	m.activate("reward",s.options[0])
	assert(s.has("loot"))
	m.blessing_time = 0
	await shot("loot")
	await tap("loot",s.loot[0])
	assert(not s.has("loot"))
	m.overlay = "gallery"
	m.gallery_page = 13
	await shot("gallery")
	m.overlay = "journal"
	m.journal_page = -1
	await shot("album")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("PASS: cult screens, deck builder, loot and collection")
	quit()
