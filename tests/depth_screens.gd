extends "res://tests/variety_screens.gd"

func go():
	seed(180)
	m.menu = false
	m.chosen = 3
	var r = m.game
	r.start(3)
	m.s = r.s
	var s = m.s
	s.relics = range(8)
	s.phase = "free"
	s.stage = 4
	r.enter_endless()
	for i in 3: r.next_wave()
	s.tide = m.Run.Tide.STORM
	s.wave_paths = [21]
	await shot("map18")
	await tap("relics")
	await tap("attune",7)
	assert(m.bag_page==0)
	await shot("relics18")
	await tap("attune",1)
	assert(r.has_relic(7) and not r.has_relic(1))
	var saved = m.Run.new()
	assert(saved.restore(SAVE) and saved.s.active==s.active)
	await tap("close")
	await tap("fight",21)
	await shot("queen18")
	await tap("pause")
	await tap("journal")
	await shot("journal18")
	await tap("feats")
	await shot("feats18")
	await tap("journal")
	await tap("gallery",-1)
	await tap("specimen",m.Run.guest(3,4))
	await shot("gallery18")
	await tap("gallery",7)
	await shot("locked18")
	m.gallery_page = 17
	await tap("gallery",18)
	r.discover(m.Run.LEGEND+1)
	m.gallery_page = 17
	await tap("gallery",18)
	await shot("legend18")
	m.back()
	assert(m.overlay=="journal")
	await tap("close")
	assert(m.overlay=="pause")
	await tap("close")
	s.enemy = 0
	r.check()
	s.options = [0,1]
	s.traits[0] = 2
	await tap("treasure",0)
	await shot("choice18")
	await tap("evolve",0)
	assert(r.form_of(0)==m.Run.Form.GUARDIAN)
	m.blessing_time = 0
	await tap("loot",-1)
	await tap("exchange",0)
	await tap("relic",s.draft[0])
	s.wave_paths = [19]
	await tap("fight",19)
	s.hand = [0,1,6]
	await tap("card",0)
	await tap("lane",0)
	await shot("bridge18")
	await tap("pause")
	await tap("relics")
	for b in m.buttons: assert(b[1]!="attune")
	await tap("close")
	assert(m.overlay=="pause")
	await tap("close")
	m.activate("menu")
	m.activate("journal")
	await tap("gallery",-1)
	await shot("menu18")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("PASS: active relic swaps, two bosses, profile and evolution controls")
	quit()
