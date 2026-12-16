extends SceneTree
var m
const SAVE = "user://test_tutorial.bin"

func _initialize():
	m = load("res://main.tscn").instantiate()
	m.save_path = SAVE
	m.sound_on = false
	root.add_child(m)
	go.call_deferred()

func tap(action,index=0):
	for i in 2: await process_frame
	for b in m.buttons:
		if b[1]==action and b[2]==index:
			# Tap the gift name. Terms in the description have their own tips.
			var point = b[0].get_center()
			if action=="reward": point.y = b[0].position.y+b[0].size.y*0.22
			m.click(point)
			return
	push_error("Missing button %s %s"%[action,index])
	quit(1)

func drag_to(slot,lane):
	for i in 2: await process_frame
	var mouse = InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.position = m.hand_rects[slot].get_center()+m.origin
	m._input(mouse)
	var move = InputEventMouseMotion.new()
	move.position = m.lanes[lane].get_center()+m.origin
	m._input(move)
	await process_frame
	assert(m.dragging==slot)
	mouse.position = move.position
	mouse.pressed = false
	m._input(mouse)
	assert(m.dragging==-1)

func check_reading_time():
	await process_frame
	await process_frame
	var line = m.mentor_line
	var before = m.s.duplicate(true)
	assert(not line.is_empty())
	m._process(30.0)
	await process_frame
	await process_frame
	assert(m.mentor_line==line and m.s==before)

func go():
	seed(452)
	for h in 6:
		for p in [1,2,3,-1]: await tap("page",p)
		await tap("hero",h)
		for frame in 2: await process_frame
		m.hover = m.tip_targets["gift1"][0].get_center()
		for frame in 2: await process_frame
		assert(m.hovered_tip=="gift1" and m.tip_rect.has_area())
		m.hover = Vector2(-1,-1)
		for key in ["gift0","gift1","gift2","difficulty"]:
			await tap("tip",key)
			assert(m.pinned_tip==key and m.overlay=="" and m.chosen==h)
			await tap("tip",key)
			assert(m.pinned_tip=="")
		await tap("gift")
		assert(m.overlay=="gift")
		await tap("return_gift")
		assert(m.overlay=="" and m.chosen==h)
		await tap("book")
		assert(m.overlay=="grid")
		await tap("inspect",0)
		await tap("tip","stat0_1")
		assert(m.pinned_tip=="stat0_1")
		m.back()
		assert(m.overlay=="book" and m.pinned_tip=="")
		await tap("gift")
		assert(m.overlay=="book_gift")
		await tap("return_gift")
		assert(m.overlay=="book")
		await tap("close")
		assert(m.overlay=="grid")
		await tap("close")
		await tap("new")
		if m.overlay=="replace": await tap("start")
		await tap("learn")
		await tap("awakening")
		assert(m.preview_runes==0)
		var opening = m.s.duplicate(true)
		for count in [0,1,3,4,8]:
			await tap("preview",count)
			assert(m.preview_runes==count and m.s==opening)
		await tap("close")
		assert(m.s.guide and m.s.faith==0)
		await tap("card")
		await tap("lane",1)
		await tap("pause")
		await tap("menu")
		await tap("continue")
		var r = load("res://run.gd").new()
		assert(r.restore(SAVE) and r.s==m.s and m.s.guide and m.s.hero==h)
		await tap("lane",1)
		await tap("boost")
		await tap("strike")
		assert(m.second_lesson() and m.overlay=="" and m.impact_time>0)
		assert(m.s.turn==2 and m.s.faith==0 and m.s.hp==24 and not m.s.guide)
		assert(r.restore(SAVE) and r.s==m.s)
		assert(not m.lesson_note.is_empty())
		await check_reading_time()
		if h%2==0:
			await tap("lesson_next")
			assert(m.lesson_note.is_empty())
		m._process(1.4)
		assert(m.card_motion.arrivals.is_empty())
		assert(m.s.hand.has(0) and m.s.hand.has(4) and m.s.hand.has(6))
		var before = m.s.duplicate(true)
		await process_frame
		await process_frame
		var icon_key = ""
		for key in m.tip_targets:
			if key.begins_with("ability_"): icon_key = key
		assert(icon_key!="")
		await tap("tip",icon_key)
		assert(m.pinned_tip==icon_key and m.pick==-1 and m.s==before)
		await tap("tip",icon_key)
		await tap("card",0)
		assert(m.lesson_note.is_empty())
		await tap("inspect",m.s.hand[0])
		await tap("gift")
		m.back()
		assert(m.overlay=="book" and m.detail==m.s.hand[0])
		await tap("close")
		assert(m.pick==0 and m.s==before)
		await tap("card",0)
		var danger = m.lesson_lane()
		assert(danger!=1)
		var unit = m.s.hand.find(0 if h%2==0 else 4)
		var spell = m.s.hand.find(6)
		await tap("strike")
		assert(m.s==before)
		await tap("card",unit)
		await tap("lane",2-danger)
		assert(m.s==before and m.pick==unit)
		await check_reading_time()
		await tap("lane",danger)
		await tap("undo")
		assert(m.s==before)
		if h%2==0:
			await drag_to(unit,2-danger)
			assert(m.s==before)
			await drag_to(unit,danger)
		await tap("card",spell)
		await tap("cast",spell)
		if h%2==1:
			await tap("card",unit)
			await tap("lane",danger)
		assert(m.s.field[danger] and m.s.magic)
		assert(m.lesson_note==m.CULT_LESSON[h])
		await check_reading_time()
		if h%2==1:
			await tap("lesson_next")
			assert(m.bookmark_lesson())
			await check_reading_time()
		var carry = 4 if h%2==0 else 0
		await tap("hold",m.s.hand.find(carry))
		assert(m.lesson_note.is_empty())
		await tap("strike")
		assert(m.s.turn==3 and m.s.held and m.s.hand[0]==carry and not m.second_lesson())
		assert(m.s.phase=="battle" and m.s.hp==24)
		for i in 3:
			if m.s.phase!="battle": break
			await tap("strike")
		assert(m.s.phase=="reward")
		m._process(1.1)
		var chosen = m.s.options[0]
		await tap("treasure",chosen)
		await tap("reward",chosen)
		assert(m.s.traits[chosen]!=0 and m.s.stage==1)
		m.blessing_time = 0
		m.game.encounter(false)
		m.game.take_relic(m.s.draft[0])
		m.activate("fight",m.game.paths()[0])
		assert(m.s.mentor and not m.s.guide)
		await tap("awakening")
		await tap("preview",8)
		assert(m.s.faith==0 and m.preview_runes==8)
		await tap("close")
		var defender = m.s.hand.find_custom(func(id): return not m.Run.is_spell(id) and m.game.card(id)[1]<=m.s.mana)
		await tap("card",defender)
		await tap("lane",1)
		before = m.s.duplicate(true)
		await tap("lane",1)
		await tap("confirm_offer")
		await tap("close")
		assert(m.s==before)
		await tap("confirm_offer")
		await tap("offer")
		assert(m.overlay=="sacrifice" and m.s==before)
		var seal = m.seal_rect.get_center()
		var e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = seal + m.origin
		for mode in ["short","cancel","confirm"]:
			e.pressed = true
			m._input(e)
			if mode!="short": m.seal_time -= 1
			if mode=="cancel": m.cancel_gesture()
			e.pressed = false
			m._input(e)
			if mode!="confirm": assert(m.s==before and m.overlay=="sacrifice")
		assert(m.s.faith==1 and not m.s.field[1])
		await tap("undo")
		assert(m.s==before)
		await tap("pause")
		await tap("menu")
	# Both guided turns can be skipped. Practice must preserve the campaign.
	var saved = m.s.duplicate(true)
	for turn in [1,2]:
		await tap("practice")
		if turn==2:
			m._process(0.9)
			await drag_to(0,0)
			assert(m.s.field.count(null)==3)
			await drag_to(0,1)
			assert(m.s.field[1])
			await tap("lane",1)
			await tap("boost")
			await tap("strike")
			m._process(1.5)
		await tap("skip")
		assert(not m.s.guide and not m.s.get("mentor",false))
		await tap("strike")
		assert(m.s.turn==turn+1)
		await tap("pause")
		await tap("menu")
		assert(m.s==saved and not m.practice)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("PASS: tutorial across six cults")
	quit()
