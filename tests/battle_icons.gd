extends "res://tests/variety_screens.gd"

func check_tip(key):
	var saved = m.s.duplicate(true)
	var pick = m.pick
	var focus = m.focus
	var overlay = m.overlay
	for frame in 2: await process_frame
	assert(m.tip_targets.has(key))
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = m.tip_targets[key][0].get_center()+m.origin
	for down in [true,false]:
		e.pressed = down
		m._input(e)
	for frame in 2: await process_frame
	assert(m.pinned_tip==key and m.tip_rect.has_area())
	assert(Rect2(0,0,m.W,m.H).encloses(m.tip_rect))
	if overlay=="":
		for other in m.tip_targets:
			if other.begins_with("inline_"): assert(not m.tip_rect.intersects(m.tip_targets[other][0]))
	assert(m.pick==pick and m.focus==focus and m.overlay==overlay and m.s==saved)

func go():
	seed(214)
	m.menu = false
	m.chosen = 5
	var r = m.game
	r.start(5)
	m.s = r.s
	var s = m.s
	s.stage = 1
	r.fight(1)
	s.hp = 17
	s.mana = 6
	s.hand = [3,7,2]
	await tap("card",0)
	await shot("stats21")
	await check_tip("inline_unit_1_Сила")
	await shot("hint21")
	m.back()
	await check_tip("inline_unit_0_Лечение")
	m.back()
	await tap("lane",1)
	await tap("lane",1)
	if m.phone:
		await check_tip("inline_ally_1_Сила")
		m.back()
	await tap("card",1)
	await shot("spell21")
	await check_tip("inline_preview_0_Урон")
	m.back()
	await tap("cast",1)
	assert(s.hand[1]==null)
	s.hand = [1,2,7]
	s.hero = 0
	m.chosen = 0
	s.signs[1] = 2
	s.traits[1] = 3
	s.forms[1] = 0
	await tap("card",0)
	await shot("enhanced21")
	await tap("battle_effects",1)
	await shot("effects21")
	await check_tip("inline_effect3_0_Мана")
	m.back()
	await tap("close")
	assert(m.pick==0)
	await tap("card",2)
	await shot("choir21")
	await check_tip("inline_preview_2_Жизнь")
	m.back()
	m.pick = -1
	s.hero = 4
	m.chosen = 4
	s.hand = [6,m.Run.guest(2,2),0]
	s.traits.resize(48)
	s.traits.fill(0)
	s.levels.resize(48)
	s.levels.fill(0)
	await tap("card",0)
	await check_tip("inline_spell_0_Яд")
	m.back()
	await tap("card",1)
	await check_tip("inline_unit_0_Броня")
	m.back()
	for cult in 6:
		s.hero = cult
		for id in 9:
			var t = m.battle_copy(id)
			assert(t.contains("@"))
			for word in t.split(" "):
				if word.contains("@"): assert(m.BATTLE_TIPS.has(word.get_slice("@",1)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("PASS: stat icons, ability and spell previews, game state preserved")
	quit()
