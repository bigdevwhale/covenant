extends SceneTree

var m
var save_file

func _initialize():
	m = load("res://main.tscn").instantiate()
	save_file = "user://journey%d.bin"%root.size.x
	m.save_path = save_file
	m.sound_on = false
	root.add_child(m)
	go.call_deferred()

func tap(action,index):
	for i in 2: await process_frame
	for b in m.buttons:
		if b[1]==action and b[2]==index:
			m.click(b[0].get_center())
			return
	push_error("Missing %s %d"%[action,index])
	quit(1)

func go():
	m.menu = false
	m.game.start(0)
	m.s = m.game.s
	m.s.cleared = true
	await tap("prepare",0)
	await tap("swap",0)
	await tap("swap",3)
	assert(m.game.pack().count(3)==2)
	await tap("trial",2)
	assert(m.s.trial==2)
	await tap("close",0)
	m.s.stage = 1
	m.s.event = [0,2,1]
	await tap("cycle",1)
	assert(m.s.event[1]!=2)
	await tap("exchange",1)
	assert(m.s.draft.size()==3)
	await tap("relic",m.s.draft[0])
	assert(m.s.relics.size()==1)
	await tap("pause",0)
	await tap("relics",0)
	assert(m.overlay=="relics")
	await tap("close",0)
	assert(m.overlay=="pause")
	await tap("close",0)
	m.s.stage = 2
	m.s.way = 0
	await tap("way",1)
	assert(m.s.hp==18 and m.s.relics.size()==2 and m.overlay=="relics")
	await tap("close",0)
	print("PASS: loadout, trials, trades, relic selection and risk choices")
	for stage in range(1,5):
		for i in (3 if stage<4 else 1):
			m.game.start(0)
			m.s = m.game.s
			m.s.stage = stage
			var id = m.game.paths()[i]
			await tap("destination",i)
			assert(m.s.phase=="road" and m.destination==i)
			await tap("fight",id)
			assert(m.s.phase=="battle" and m.s.foe==id)
	for reward in [0,1,-1]:
		m.game.start(0)
		m.s = m.game.s
		m.s.stage = 1
		m.game.fight(1)
		m.s.enemy = 0
		m.game.check()
		assert(m.s.phase=="reward")
		m.s.hp = 12
		m.s.options = [0,1]
		var before = m.s.duplicate(true)
		await tap("treasure",0)
		await tap("treasure",0)
		assert(m.treasure==-2)
		await tap("treasure",reward)
		assert(m.s==before and m.treasure==reward)
		await tap("evolve" if reward==1 else "reward",reward)
		assert(m.s.phase=="road" and m.treasure==-2)
		if reward==-1: assert(m.s.hp==24)
		else: assert(m.game.has_trait(reward,reward))
		m.blessing_time = 0
	m.game.start(1)
	m.chosen = 1
	m.s = m.game.s
	m.s.unlocked = [1]
	m.s.finales = [0,1,3]
	await tap("prepare",0)
	await tap("secret",0)
	assert(8 in m.game.pack())
	await tap("close",0)
	await tap("pause",0)
	await tap("journal",0)
	await tap("memory",3)
	assert(m.journal_page==3)
	await tap("memory",-1)
	await tap("close",0)
	assert(m.overlay=="pause")
	await tap("close",0)
	m.s.stage = 2
	await tap("destination",2)
	await tap("fight",m.s.elites[1])
	m.s.enemy = 0
	m.game.check()
	await tap("treasure",m.s.options[0])
	await tap("evolve",m.s.options[0])
	m.blessing_time = 0
	assert(m.s.has("bounty") and m.s.has("event"))
	await tap("relic",m.s.draft[0])
	await tap("exchange",0)
	await tap("relic",m.s.draft[0])
	assert(not m.game.pending() and m.s.relics.size()==2)
	print("PASS: new spell, journal and elite reward followed by shop")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_file))
	print("PASS: destinations and reward preview, switching, confirmation")
	quit()
