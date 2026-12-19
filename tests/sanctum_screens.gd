extends "res://tests/variety_screens.gd"

func go():
	seed(204)
	m.menu = false
	m.chosen = 1
	var r = m.game
	r.start(1)
	m.s = r.s
	var s = m.s
	s.stage = 1
	r.open_shop()
	s.event = [1,s.visitors[0],1]
	s.sign = 2
	await shot("shop20")
	await tap("workshop")
	await shot("workshop20")
	await tap("modify",0)
	await tap("choose_craft",2)
	await shot("craft20")
	await tap("craft")
	assert(s.signs[0]==2 and s.has("draft"))
	s.relics = [14]
	s.draft = [10,4,0]
	await shot("draft20")
	s.draft = [17,27,1]
	await shot("draftb20")
	await tap("relic",17)
	await tap("pause")
	await tap("relics")
	await shot("bag20")
	await tap("close")
	assert(m.overlay=="pause")
	await tap("close")
	s.stage = 4
	s.phase = "free"
	s.unlocked = range(6)
	await tap("beyond")
	await shot("beyond20")
	await tap("divine")
	await shot("roadgod20")
	await tap("fight",25)
	await shot("god20")
	s.enemy = 0
	r.check()
	assert(s.victory)
	await shot("win20")
	await tap("beyond")
	await tap("endless")
	for idx in 3:
		s.depth = idx*4
		r.next_wave()
		await shot("area20"+str(idx))
		await tap("fight",22+s.region)
		await shot("field20"+str(idx))
		s.phase = "road"
	await tap("pause")
	await tap("journal")
	await shot("journal20")
	await tap("memory",99)
	await shot("fate20")
	m.back()
	m.back()
	assert(m.overlay=="pause")
	await tap("close")
	r.start(1)
	m.s = r.s
	s = r.s
	s.pack = r.pack().duplicate()+[45,46,47]
	s.traits.resize(48)
	s.traits.fill(0)
	s.levels.resize(48)
	s.levels.fill(0)
	await tap("book")
	await shot("fullgrid20")
	m.back()
	s.stage = 1
	r.fight(1)
	s.enemy = 49
	s.hand = [45,46,47]
	s.mana = 20
	for k in 3:
		await tap("card",k)
		await tap("lane",k)
		m.rite_time = 0.51
		await shot("legend20"+str(k))
	r.offer(0)
	s.hand = [6,null,null]
	r.cast(0)
	m.notice_until = 0
	m.rite_time = 0
	m.focus = -1
	await shot("combo20")
	assert(r.critical()>0 and r.chorus())
	await tap("strike")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("PASS: shop, crafting, relic choices, final god, new regions and journal")
	quit()
