extends SceneTree
var m

func _initialize():
	m = load("res://main.tscn").instantiate()
	m.sound_on = false
	m.save_path = "user://touch-%d.bin"%root.size.x
	root.add_child(m)
	go.call_deferred()

func touch(action,arg=0,long_press=false):
	for j in 2: await process_frame
	for b in m.buttons:
		if b[1]!=action or b[2]!=arg: continue
		var e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = b[0].get_center()+m.origin
		e.pressed = true
		m._input(e)
		if long_press:
			m.down_at -= 0.6
			await process_frame
			await process_frame
		e.pressed = false
		m._input(e)
		await process_frame
		return
	push_error("Missing %s %s"%[action,str(arg)])
	quit(1)

func drag_card(slot,target):
	for j in 3: await process_frame
	var start = m.hand_rects[slot].get_center()
	var dest = Vector2(33,100) if target<0 else m.lanes[target].get_center()
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = m.origin+start
	m._input(e)
	var move = InputEventMouseMotion.new()
	move.position = dest+m.origin
	m._input(move)
	await process_frame
	assert(m.dragging==slot)
	e.pressed = false
	e.position = move.position
	m._input(e)
	assert(m.dragging==-1)
	await process_frame

func slide(start,end):
	for j in 3: await process_frame
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = m.origin+start
	m._input(e)
	var move = InputEventMouseMotion.new()
	move.position = end+m.origin
	m._input(move)
	await process_frame
	e.pressed = false
	e.position = move.position
	m._input(e)
	for j in 2: await process_frame

func go():
	m.page = -1
	m.chosen = 0
	for j in 3: await process_frame
	var c = Vector2(m.W*0.28,m.H*0.25)
	await slide(c,c-Vector2(115,0))
	assert(m.chosen==1)
	await touch("awakening")
	assert(m.overlay=="awakening" and m.preview_runes==1)
	await touch("preview",8)
	m.back()
	assert(m.overlay=="" and m.chosen==1)
	await touch("book")
	assert(m.overlay=="grid")
	await touch("inspect",0)
	await slide(c,c-Vector2(115,0))
	assert(m.overlay=="book" and m.detail==1)
	await touch("gift")
	assert(m.overlay=="book_gift")
	await touch("return_gift")
	assert(m.overlay=="book" and m.detail==1)
	await touch("detail",m.Run.CREATURE_COUNT)
	assert(m.detail==m.Run.CREATURE_COUNT)
	await touch("detail",0)
	assert(m.detail==0)
	await touch("detail",1)
	assert(m.detail==1)
	await touch("close")
	assert(m.overlay=="grid")
	await touch("close")
	m.activate("help")
	await slide(c,c-Vector2(115,0))
	assert(m.overlay=="help" and m.detail==1)
	await touch("close")
	m.menu = false
	m.chosen = 0
	m.game.start(0)
	m.s = m.game.s
	m.s.stage = 1
	m.s.event = [0,2,1]
	for j in 3: await process_frame
	var from = m.trade_rect.get_center()
	var dest = m.trade_target.get_center()
	await slide(from,from)
	assert(m.overlay=="book" and m.detail==0)
	await touch("close")
	await slide(from,Vector2(0,0))
	assert(m.s.has("event"))
	var n = m.game.pack().count(2)
	await slide(from,dest)
	assert(not m.s.has("event") and m.s.blessing and m.game.pack().count(2)==n+1)
	m.game.start(0)
	m.s = m.game.s
	m.s.stage = 1
	await touch("destination",1)
	await touch("foe",2)
	assert(m.overlay=="foe" and m.detail==2)
	await touch("close")
	await touch("fight",2)
	m.s.hand = [0,1,2]
	var before = m.s.duplicate(true)
	await touch("awakening")
	assert(m.overlay=="awakening")
	for count in [1,3,4,8]:
		await touch("preview",count)
		assert(m.preview_runes==count and m.s==before)
	await touch("close")
	for key in ["mana","forecast","turn"]:
		await touch("tip",key)
		assert(m.pinned_tip==key)
		m.back()
	assert(not m.tip_targets.has("poison"))
	m.s.poison = 14
	await touch("tip","poison")
	assert(m.pinned_tip=="poison" and m.s.poison==14)
	assert(not m.tip_targets.turn[0].intersects(m.tip_targets.poison[0]))
	m.back()
	m.s.poison = 0
	for action in ["strike","pause","book"]:
		await touch(action,0,true)
		assert(m.pinned_tip=="control_"+action and m.s==before)
		m.back()
	await drag_card(0,-1)
	assert(m.s==before)
	await drag_card(0,1)
	assert(m.s.field[1] and m.s.hand[0]==null)
	var summoned = m.s.duplicate(true)
	await drag_card(1,1)
	assert(m.s==summoned)
	var mana = m.s.mana
	m.s.mana = 0
	await drag_card(1,2)
	assert(not m.s.field[2] and m.s.mana==0)
	m.s.mana = mana
	await touch("undo")
	assert(m.s==before)
	await touch("foe")
	assert(m.overlay=="foe")
	await touch("close")
	await touch("card",0,true)
	assert(m.overlay=="book" and m.detail==m.s.hand[0] and m.pick==-1)
	await touch("close")
	await touch("card")
	assert(m.pick==0)
	await touch("inspect",m.s.hand[0])
	await touch("close")
	assert(m.pick==0 and m.s==before)
	await touch("lane",1)
	var placed = m.s.duplicate(true)
	await touch("lane",1,true)
	assert(m.overlay=="book" and m.s==placed)
	await touch("close")
	await touch("lane",1)
	await touch("confirm_offer")
	assert(m.overlay=="sacrifice" and m.s==placed)
	m.back()
	await touch("undo",0,true)
	assert(m.pinned_tip=="control_undo" and m.s==placed)
	m.back()
	await touch("undo")
	assert(m.s==before)
	m.s.hand = [6,4,7]
	before = m.s.duplicate(true)
	await touch("card",0)
	await touch("inspect",6)
	assert(m.detail==6)
	await touch("detail",7)
	await touch("close")
	await touch("cast",0)
	assert(m.s.enemy==before.enemy-2 and m.s.hand[0]==null)
	await touch("undo")
	assert(m.s==before)
	for j in 3: await process_frame
	await slide(m.hand_rects[2].get_center(),m.spell_area().get_center())
	assert(m.s.enemy==before.enemy-3 and m.s.hand[2]==null)
	await touch("undo")
	assert(m.s==before)
	await touch("strike")
	assert(m.s.turn==2)
	# Finish dealing before replacing the entire hand for the lethal spell.
	while not m.card_motion.arrivals.is_empty(): await process_frame
	m.impact_time = 0
	m.attack_from.clear()
	m.s.enemy = 1
	m.s.hand = [6,4,5]
	await touch("card",0)
	await touch("cast",0)
	assert(m.s.phase=="reward" and m.finish_time>0)
	await process_frame
	m.finish_time = 0
	for cult in 6:
		m.chosen = cult
		m.game.start(cult)
		m.s = m.game.s
		m.game.fight(0)
		for id in m.Run.CARD_COUNT:
			m.activate("inspect",id)
			await process_frame
			await process_frame
			assert((m.L.TASKS[cult] if id==m.Run.SECRET else m.L.CARD_TALES[cult][id]).length()>30)
	for id in m.L.FOES.size():
		m.s.foe = id
		m.activate("foe")
		await process_frame
		await process_frame
		assert(m.L.GUARDIAN_TALES[id].length()>30)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.save_path))
	print("PASS: touch, hold, undo, attack, stories and tips")
	quit()
