extends "res://tests/variety_screens.gd"

func check_terms(prefix="term_"):
	for frame in 3: await process_frame
	var keys = m.tip_targets.keys().filter(func(k): return k.begins_with(prefix))
	assert(keys.size()>0)
	var state = m.s.duplicate(true)
	var old = [m.overlay,m.chosen,m.pick,m.focus,m.treasure]
	for key in keys:
		var area = m.tip_targets[key][0]
		assert(Rect2(0,0,m.W,m.H).encloses(area))
		var e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = area.get_center()+m.origin
		for down in [true,false]:
			e.pressed = down
			m._input(e)
		for frame in 2: await process_frame
		assert(m.pinned_tip==key, "Tip failed: "+key)
		assert(m.tip_rect.has_area() and Rect2(0,0,m.W,m.H).encloses(m.tip_rect))
		assert(m.s==state and old==[m.overlay,m.chosen,m.pick,m.focus,m.treasure])
		m.back()
		await process_frame

func go():
	m.page = -1
	for cult in 6:
		await tap("hero",cult)
		await shot("cult22"+str(cult))
		await check_terms()
		if cult==2:
			await tap("tip","term_cult1_0_Сила")
			await shot("cult-tip22")
			m.back()
	await tap("hero",1)
	await tap("gift")
	await shot("gift22")
	m.gift_time = 2.4
	await check_terms()
	await tap("tip","term_example_0_Урон")
	var frozen = m.gift_time
	for frame in 4: await process_frame
	assert(m.gift_time==frozen)
	m.back()
	await tap("return_gift")
	await tap("journal")
	await shot("journal22")
	await check_terms()
	m.back()
	await tap("book")
	await tap("inspect",6)
	await shot("book22")
	await check_terms()
	m.back()
	m.back()
	await tap("awakening")
	await tap("preview",3)
	await shot("runes22")
	await check_terms()
	m.back()
	m.activate("help")
	m.detail = 3
	await shot("help22")
	await check_terms()
	m.back()
	m.menu = false
	m.game.start(1)
	m.s = m.game.s
	var s = m.s
	s.cleared = true
	await tap("legacy")
	await shot("heroes22")
	await check_terms()
	m.back()
	s.stage = 2
	await shot("road22")
	await check_terms()
	await tap("fight",3)
	s.enemy = 0
	m.game.check()
	s.options = [0,1]
	await tap("treasure",0)
	await shot("reward22")
	await check_terms()
	await tap("reward",0)
	m.blessing_time = 0
	assert(s.has("event"))
	await shot("shop22")
	await check_terms()
	await tap("exchange",0)
	s.relics = [14]
	s.draft = [10,4,0]
	await shot("draft22")
	await check_terms()
	await check_terms("relic_")
	await tap("relic",10)
	assert(10 in s.relics)
	s.way = 6
	await shot("forge22")
	await check_terms()
	await tap("way",0)
	s.stage = 4
	s.phase = "free"
	m.game.enter_endless()
	m.game.next_wave()
	await shot("abyss22")
	await check_terms()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("PASS: cults, journal, archive, runes, rules, heroes, map, rewards, shop, relics, events and Abyss")
	quit()
