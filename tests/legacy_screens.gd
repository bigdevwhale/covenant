extends "res://tests/variety_screens.gd"

func go():
	seed(190)
	m.menu = false
	m.chosen = 3
	var r = m.game
	r.start(3)
	m.s = r.s
	var s = m.s
	s.cleared = true
	await tap("book")
	await shot("grid19")
	assert(m.buttons.filter(func(b): return b[1]=="inspect").size()==13)
	await tap("inspect",6)
	assert(m.overlay=="book" and m.detail==6)
	await tap("close")
	assert(m.overlay=="grid")
	await tap("close")
	await tap("prepare")
	# The builder lists every card: holding one opens its page.
	m.activate("inspect",0)
	assert(m.overlay=="book")
	m.back()
	assert(m.overlay=="prepare")
	await tap("close")
	await shot("gate19")
	await tap("legacy")
	await shot("leader19")
	await tap("inherit",1)
	s.profile.elites = 3
	s.profile.forms = [0]
	s.record = 9
	await tap("tab",1)
	await tap("inherit",2)
	await shot("starters19")
	await tap("tab",2)
	await tap("inherit",2)
	await shot("modes19")
	await tap("book")
	assert(m.overlay=="grid")
	await tap("close")
	await tap("close")
	assert(s.legacy==[1,2,2])
	await tap("fight",0)
	await tap("book")
	await shot("battlegrid19")
	m.back()
	assert(m.overlay=="" and s.phase=="battle")
	s.enemy = 0
	r.check()
	s.options = [4,1]
	r.reward(4,0)
	r.take_loot(-1)
	var guest = m.Run.LEGEND+1
	s.visitors = [guest]
	s.event = [4,guest,1]
	r.encounter(true)
	r.take_relic(s.draft[0])
	s.way = 6
	await shot("forge19")
	await tap("way",2)
	assert(r.form_of(4)==1)
	await tap("close")
	s.way = 7
	s.sun = false
	await tap("way",1)
	await shot("risk19")
	await tap("close")
	s.way = 8
	s.crypt = r.hidden_pairs()[0].slice(0,2)
	await shot("crypt19")
	await tap("way",1)
	await tap("close")
	await tap("book")
	await shot("guestgrid19")
	await tap("inspect",guest)
	assert(m.detail==guest)
	m.back()
	m.back()
	s.phase = "free"
	s.stage = 4
	r.enter_endless()
	for i in 12: r.next_wave()
	var old = s.tide
	await shot("tide19")
	await tap("tide")
	assert(old!=s.tide)
	await tap("fight",r.paths()[0])
	await tap("pause")
	await tap("legacy")
	for b in m.buttons: assert(b[1]!="inherit")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("PASS: deck, legacy, rooms and tide selection")
	quit()
