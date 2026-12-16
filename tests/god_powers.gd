extends SceneTree

const Run = preload("res://run.gd")
var m
var capture = false

func _initialize():
	m = load("res://main.tscn").instantiate()
	m.save_path = "user://powers-%d.bin"%OS.get_process_id()
	m.sound_on = false
	root.add_child(m)
	capture = "--capture" in OS.get_cmdline_user_args()
	if capture: DirAccess.make_dir_recursive_absolute("res://build/powers")
	run.call_deferred()

func show_frame(name=""):
	for i in 2: await process_frame
	if capture and name:
		await RenderingServer.frame_post_draw
		var path = "res://build/powers/%d-%s.png"%[root.size.x,name]
		assert(root.get_texture().get_image().save_png(path)==OK)

func tap(action,arg=0):
	await show_frame()
	for b in m.buttons:
		if b[1]==action and b[2]==arg:
			m.click(b[0].get_center())
			return
	push_error("Missing action "+action)
	quit(1)

func prepare(hero):
	m.menu = false
	m.chosen = hero
	m.game = Run.new()
	m.game.start(hero)
	m.s = m.game.s
	m.s.stage = 1
	m.s.faith = 7
	m.activate("fight",1)
	m.s.hand = [0,1,6]
	m.s.hits = [0,7,9]
	m.s.enemy = 60
	m._process(1.0)

func run():
	seed(452)
	m.set_process(false)
	for hero in 6:
		prepare(hero)
		var r = m.game
		var s = m.s
		var locked = s.duplicate(true)
		await tap("awakening")
		await tap("preview",8)
		await show_frame("locked%d"%hero)
		assert(not m.buttons.any(func(b): return b[1]=="invoke"))
		assert(r.invoke_god().is_empty() and s==locked)
		await tap("close")
		r.summon(0,0)
		m.focus = 0
		m.activate("offer")
		assert(s.faith==8 and s.field[0]==null)
		if hero in [2,3]:
			var prev = r.previous.duplicate(true)
			assert(r.invoke_god().is_empty() and prev==r.previous)
			r.summon(1,1)
			if hero==3:
				assert(r.invoke_god().is_empty())
				s.hand = [0,0,6]
				s.mana = 3
				r.summon(0,0)
				r.summon(1,2)
		if hero==4: s.poison = 7
		if hero==5: s.hp = 18
		m._process(1.1)
		var before = s.duplicate(true)
		var preview = r.god_power()
		assert(preview.reason.is_empty())
		await show_frame("eye%d"%hero)
		await tap("awakening")
		m._process(0.3)
		await show_frame("power%d"%hero)
		assert(m.preview_runes==8 and s==before)
		await tap("invoke")
		assert(m.overlay=="" and s.god_used and m.god_effect==preview)
		assert(s.faith==8 and s.mana==before.mana and s.hand==before.hand and s.turn==before.turn)
		match hero:
			0: assert(s.field[2].id==0 and s.field[2].hp==6 and s.field[2].revived)
			1: assert(s.enemy==before.enemy-8)
			2: assert(s.field[1].atk==before.field[1].atk+2 and s.field[1].hp==before.field[1].hp+4)
			3:
				assert(s.enemy==before.enemy-8)
				for i in 3: assert(s.field[i].atk==before.field[i].atk+[1,2,1][i])
			4: assert(s.poison==10 and s.enemy==before.enemy-8)
			5: assert(s.hits==[0,2,4] and s.hp==23)
		m._process(0.39)
		await show_frame("effect%d"%hero)
		var loaded = Run.new()
		assert(loaded.restore(m.save_path) and loaded.s==s)
		assert(loaded.invoke_god().is_empty() and loaded.s==s)
		await tap("awakening")
		await show_frame("spent%d"%hero)
		assert(not m.buttons.any(func(b): return b[1]=="invoke"))
		await tap("close")
		await tap("undo")
		assert(s==before and r.god_power()==preview)
		assert(loaded.restore(m.save_path) and loaded.s==before)
		assert(r.invoke_god()==preview)
		r.strike()
		assert(s.phase=="battle" and r.invoke_god().is_empty())
		s.phase = "road"
		r.fight(1)
		assert(not s.has("god_used") and not s.has("last_fallen"))
	prepare(0)
	m.s.faith = 8
	assert(m.game.invoke_god().is_empty())
	m.game.summon(0,2)
	m.game.strike()
	assert(m.s.field[2].revived and m.game.invoke_god().is_empty())
	m.s.hits = [0,0,6]
	m.game.strike()
	assert(m.s.last_fallen.id==0 and not m.game.invoke_god().is_empty())
	prepare(5)
	m.s.faith = 8
	m.s.hits = [0,0,0]
	assert(m.game.invoke_god().is_empty())
	prepare(1)
	m.s.faith = 8
	m.s.offerings = 9
	m.s.enemy = 12
	await tap("awakening")
	await tap("invoke")
	assert(m.s.phase=="reward" and m.finish_time>0 and m.s.enemy==0)
	m._process(1.1)
	await show_frame("victory")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.save_path))
	print("PASS: six god powers, preview, unlock, saves, undo, cooldown, revival and victory")
	quit()
