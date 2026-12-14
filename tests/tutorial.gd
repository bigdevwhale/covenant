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
			m.click(b[0].get_center())
			return
	push_error("Missing button %s %s"%[action,index])
	quit(1)

func go():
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
		await tap("preview",4)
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
		assert(m.preview_runes==1)
		await tap("preview",8)
		assert(m.s.faith==0 and m.preview_runes==8)
		await tap("understood")
		assert(m.s.turn==2 and m.s.faith==0 and m.s.hp==24 and not m.s.guide)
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
		await tap("inspect",m.s.hand[0])
		await tap("gift")
		m.back()
		assert(m.overlay=="book" and m.detail==m.s.hand[0])
		await tap("close")
		assert(m.pick==0 and m.s==before)
		await tap("card",0)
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("PASS: tutorial across six cults")
	quit()
