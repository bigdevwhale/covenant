extends "res://tests/variety_screens.gd"

func go():
	seed(170)
	m.menu = false
	m.chosen = 0
	m.game.start(m.chosen)
	m.s = m.game.s
	var s = m.s
	s.stage = 2
	s.way = 1
	s.pact = 0
	s.relics = [19]
	await shot("way17")
	await tap("pact")
	await shot("pact17")
	await tap("curse")
	assert(s.curses==[0] and not m.game.pending())
	s.curses.append_array([1,2])
	await tap("pause")
	await tap("curses")
	await shot("curses17")
	await tap("close")
	assert(m.overlay=="pause")
	await tap("close")
	m.game.fight(3)
	s.traits[0] = 1
	s.enemy = 0
	m.game.check()
	await tap("treasure",0)
	await shot("reward17")
	await tap("evolve",0)
	assert(m.game.evolved(0))
	m.blessing_time = 0
	await tap("loot",-1)
	await tap("exchange",0)
	await tap("relic",s.draft[0])
	s.history.append(8)
	s.stage = 4
	s.faith = 8
	m.game.fight(s.boss)
	s.enemy = 0
	m.game.check()
	await tap("end",1)
	await shot("ending17")
	await tap("beyond")
	await shot("beyond17")
	await tap("challenge")
	await shot("sixth17")
	await tap("fight",18)
	s.hand = [0,4,1]
	m.notice_until = 0
	await shot("battle17")
	await tap("card",0)
	await tap("lane",1)
	await shot("field17")
	s.enemy = 0
	m.game.check()
	m.focus = -1
	await tap("beyond")
	await tap("endless")
	assert(s.depth==1 and m.Run.legendary(s.event[1]))
	await shot("legend17")
	var id = s.event[1]
	await tap("inspect",id)
	await shot("archive17")
	await tap("close")
	await tap("exchange",1)
	await tap("relic",s.draft[0])
	await shot("wave17")
	await tap("fight",m.game.paths()[0])
	s.hand = [id,0,6]
	await shot("hand17")
	await tap("card",0)
	await tap("lane",1)
	assert(s.field[1].id==id)
	s.enemy = 0
	m.game.check()
	await tap("treasure",s.options[0])
	await tap("reward",s.options[0])
	assert(s.depth==2 and s.record==1)
	m.blessing_time = 0
	await tap("pause")
	await tap("journal")
	await shot("record17")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("PASS: pact, evolution, secret encounter, legendary trade, endless wave and journal")
	quit()
