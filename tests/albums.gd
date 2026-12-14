extends "res://tests/variety_screens.gd"

func _initialize():
	m = load("res://main.tscn").instantiate()
	m.save_path = "user://albums-%d.save"%OS.get_process_id()
	m.sound_on = false
	root.add_child(m)
	go.call_deferred()

func go():
	await tap("journal")
	await shot("chronicle-first")
	await tap("memory",1)
	assert(m.journal_page==1)
	m.back()
	await tap("feats")
	await shot("honors-first")
	await tap("journal")
	await tap("close")
	m.menu = false
	m.chosen = 4
	m.game.start(m.chosen)
	m.s = m.game.s
	var s = m.s
	s.profile.feats = [0]
	s.profile.runs = 17
	s.profile.wins = 6
	s.profile.losses = 10
	s.profile.forms = [0]
	s.profile.elites = 9
	s.profile.hunted = [19]
	s.profile.waves = 44
	s.profile.cult_wins = [0,2,4,5]
	s.progress = 6
	s.finales = [0,3,7]
	s.unlocked = [0,2,5]
	s.record = 9
	var before = s.duplicate(true)
	await tap("pause")
	await tap("journal")
	await shot("chronicle")
	for i in 8:
		await tap("memory",i)
		assert(m.journal_page==i)
		if i==5: await shot("hint-locked")
		if i==3: await shot("ending-open")
		await tap("memory",-1)
	await tap("feats")
	assert(m.selected_feat==5)
	await shot("honors")
	for i in 8:
		await tap("feat",i)
		assert(m.selected_feat==i)
		if i==0: await shot("honor-earned")
		if i==7: await shot("honor-secret")
	m.back()
	assert(m.overlay=="journal")
	m.back()
	assert(m.overlay=="pause" and s==before)
	s.finales = range(8)
	s.unlocked = range(6)
	s.victory = true
	s.sixth_win = true
	s.record = 14
	s.profile.feats = [0,1]
	s.profile.forms = [0,1]
	s.profile.hunted = [19,20,21]
	s.profile.cult_wins = range(6)
	s.profile.cards = range(m.Run.CARD_COUNT,m.Run.LEGEND+3)
	await tap("journal")
	await shot("chronicle-complete")
	await tap("feats")
	await shot("honors-complete")
	print("PASS: locked and unlocked endings, 8 achievement details, empty and full profile, pause and game intact")
	quit()
