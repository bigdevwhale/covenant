extends "res://tests/god_powers.gd"

func show_frame(name=""):
	m.queue_redraw()
	await super.show_frame(name)

func run():
	seed(5001)
	m.set_process(false)
	m.menu = false
	m.chosen = 1
	var r = m.game
	r.start(1)
	m.s = r.s
	var s = r.s
	s.stage = 1
	m.destination = 1
	await show_frame("route")
	await tap("fight",2)
	m._process(1.0)
	s.hand = [0,1,6]
	var lane = s.breach
	assert(lane>=0 and r.hero_hit(lane)==s.hits[lane])
	r.summon(0,lane)
	assert(r.hero_hit(lane)==3 and r.exposed_damage()==3)
	await show_frame("breach")
	r.boost(lane)
	assert(r.exposed_damage()==0)
	r.undo()
	assert(r.exposed_damage()==3)
	s.field[lane].hp = r.incoming(lane)-1
	assert(r.exposed_damage()==1)
	var after = r.forecast()
	r.strike()
	assert(s.hp==23 and s.field==after)
	s.turn = 3
	r.deal()
	assert(s.breach==-1)
	for id in Run.BOSSES:
		s.foe = id
		s.turn = 2
		r.deal()
		assert(s.breach>=0 and s.hits[s.breach]>0)
	s.stage = 4
	s.foe = s.boss
	s.history = [0,2,4,6]
	s.enemy = 0
	s.faith = 3
	r.check()
	await show_frame("missing")
	assert(not r.challenge_ready() and "одном забеге" in m.sixth_hint())
	s.faith = 8
	await show_frame("noelite")
	assert(not r.challenge_ready() and "Элита" in m.sixth_hint())
	s.history[1] = Run.ELITE
	s.faith = 7
	assert(not r.challenge_ready() and "8 рун" in m.sixth_hint())
	s.faith = 8
	assert(r.challenge_ready() and not r.can_challenge())
	await show_frame("ready")
	var saved = s.duplicate(true)
	await tap("end",0)
	assert(r.can_challenge())
	r.challenge()
	r.fight(Run.NAME_EATER)
	assert(s.mana==6 and r.god_limit()==1)
	s.hand = [0,1,6]
	r.summon(0,1)
	r.strike()
	assert(s.mana==4)
	r.s = saved
	m.s = saved
	s = saved
	await tap("end",1)
	assert(r.can_challenge())
	await show_frame("awakened")
	await tap("beyond")
	await show_frame("next")
	await tap("challenge")
	await tap("fight",Run.NAME_EATER)
	m._process(1.0)
	assert(r.god_left()==2 and s.mana==4)
	await tap("awakening")
	await show_frame("two_charges")
	await tap("invoke")
	assert(r.god_left()==1 and r.invoke_god().is_empty())
	var loaded = Run.new()
	assert(loaded.restore(m.save_path) and loaded.invoke_god().is_empty())
	loaded.s.hand = [0,1,6]
	loaded.summon(0,1)
	loaded.strike()
	assert(not loaded.invoke_god().is_empty() and loaded.god_left()==0)
	loaded.undo()
	assert(loaded.god_left()==1)
	s.enemy = 0
	r.check()
	r.enter_endless()
	r.encounter(false)
	r.take_relic(s.draft[0])
	r.fight(r.paths()[0])
	assert(r.god_left()==2)
	for wake in [false,true]:
		r.start(1)
		r.s.stage = 4
		r.s.phase = "choice"
		r.s.faith = 8
		r.ending(wake)
		r.enter_endless()
		r.fight(r.paths()[0])
		assert(r.god_limit()==1+int(wake) and r.s.mana==(4 if wake else 6))
	r.start(1)
	r.fight(0)
	assert(r.god_limit()==1 and r.s.mana==3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.save_path))
	print("PASS: piercing hits, sixth fight hints, both endings, two gifts, reload, reset and Abyss")
	quit()
