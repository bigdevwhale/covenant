extends SceneTree

const Run = preload("res://run.gd")
const SAVE = "user://abyss-test.bin"

func reload_run(r):
	r.save_run(SAVE)
	var clone = Run.new()
	assert(clone.restore(SAVE) and clone.s==r.s)
	return clone

func finish(hero,faith,elite):
	var r = Run.new()
	r.start(hero)
	r.s.stage = 4
	r.s.faith = faith
	r.s.history = [0,8 if elite else 1,3,5]
	r.fight(r.s.boss)
	r.s.enemy = 0
	r.check()
	r.ending(faith==8)
	return r

func secret():
	for runes in [0,7,8]:
		for elite in [true,false]:
			var r = finish(2,runes,elite)
			var s = r.s
			var eligible = elite and runes==8
			assert(r.can_challenge()==eligible)
			r.challenge()
			if not eligible:
				assert(s.phase in Run.ENDINGS and s.stage==4)
				r.enter_endless()
				assert(s.depth==1 and not r.pending())
				continue
			assert(s.phase=="road" and r.paths()==[18] and s.hp==24)
			assert(reload_run(r).paths()==[18])
			r.fight(18)
			assert(r.drain()==3)
			s.hand = [0,0,0]
			r.summon(0,0)
			assert(s.frost==0 and s.hits[0]==0 and r.damage()==0 and r.drain()==0)
			r.offer(0)
			assert(r.drain()==3)
			r.summon(1,0)
			assert(r.damage()==0)
			for i in [2,3,4]:
				s.turn = i
				r.deal()
				assert(s.frost==(i-1)%3 and s.hits.count(0)==int(i%3!=0))
			var lost = reload_run(r)
			lost.s.hp = 0
			lost.check()
			assert(lost.s.phase=="lost" and 4 in lost.s.finales and not lost.s.sixth_win)
			s.enemy = 0
			r.check()
			assert(s.phase=="awake" and s.sixth_win and not r.can_challenge())
			r.enter_endless()
			assert(s.depth==1 and r.pending() and Run.legendary(s.event[1]))
			assert(reload_run(r).s.event==s.event)
	return true

func legends():
	for i in Run.L.LEGENDS.size():
		var id = Run.LEGEND+i
		var r = finish(1,8,true)
		r.enter_endless()
		r.open_shop(true)
		var s = r.s
		s.visitors = [id]
		s.event = [0,id,1]
		r.encounter(true)
		r.take_relic(s.draft[0])
		s.relics = []
		r.fight(r.paths()[0])
		s.hp = 15
		s.hand = [0,id,0]
		s.mana = 6
		s.hits = [0,10,10]
		r.summon(0,0)
		var original = s.duplicate(true)
		r.summon(1,1)
		assert(s.field[1].id==id and not Run.is_spell(id))
		match i:
			0: assert(s.hits==[0,0,10] and s.enemy==original.enemy-10)
			1: assert(s.hp==18 and s.field[0].atk==original.field[0].atk+2 and s.field[0].hp==original.field[0].hp+2)
			2: assert(s.enemy==original.enemy-16)
		r.undo()
		assert(s==original)
		r.summon(1,1)
		for branch in [0,1,0]:
			s.phase = "reward"
			s.options = [id,0]
			r.reward(id,branch)
			r.take_loot(-1)
		assert(r.evolved(id) and r.level_of(id)==3 and r.level_of(0)==0)
		assert(reload_run(r).evolved(id))
	return true

func curses():
	var r = Run.new()
	r.start(1)
	var s = r.s
	for i in 3:
		s.way = 1
		s.pact = i
		r.accept_curse()
		assert(not r.pending() and s.faith==0)
	assert(reload_run(r).s.curses==[0,1,2])
	r.fight(0)
	assert(s.mana==4 and s.hits.max()==6)
	s.hits = [6,0,0]
	s.hand = [0,1,2]
	r.summon(0,0)
	assert(r.damage()==5 and r.exposed_damage()==3)
	var field = r.forecast()
	r.strike()
	assert(s.enemy==11 and s.hp==21 and field==s.field)
	r.start(1)
	assert(r.s.curses.is_empty())
	r.s.traits[1] = 3
	for key in ["record","depth","curses","sixth_win"]: r.s.erase(key)
	r.save_run(SAVE)
	assert(r.restore(SAVE) and r.level_of(1)==2 and r.s.record==0)
	assert(reload_run(r).level_of(1)==2)
	return true

func stress():
	var r = finish(3,8,false)
	r.enter_endless()
	var s = r.s
	var last_life = 0
	for wave in range(1,121):
		var paths = r.paths()
		assert(s.depth==wave and not r.pending())
		assert(r.foe_life(1)>last_life)
		last_life = r.foe_life(1)
		assert((paths.size()==1 and paths[0] in Run.ABYSS_BOSSES) if wave%4==0 else paths.size()==2)
		r.fight(paths.back())
		assert(s.phase=="battle")
		s.enemy = 0
		r.check()
		assert(s.phase=="reward" and s.record==wave)
		r.reward(s.options[0])
		r.take_loot(-1)
		var steps = 0
		while r.pending():
			steps += 1
			assert(steps<=3)
			if s.has("draft"):
				assert(not s.draft.is_empty())
				r.take_relic(s.draft[0])
			elif s.has("event"):
				assert(r.can_swap(s.event[0],s.event[1]))
				r.encounter(true)
			elif s.has("pact"): r.accept_curse()
			else: r.accept_way(false)
		assert(s.history.size()==5 and r.pack().size()==12)
		if wave%10==0: reload_run(r)
	assert(s.relics.size()==Run.L.RELICS.size() and s.curses.size()==3)
	r.fight(r.paths()[0])
	s.hp = 0
	r.check()
	assert(s.phase=="lost" and s.record==120)
	r.start(4)
	assert(r.s.depth==0 and r.s.record==120 and not r.pending())
	return true

func _initialize():
	seed(176)
	if secret() and legends() and curses() and stress():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
		print("PASS: sixth fight, legends, curses, evolution, migration, 120 forced wave victories and record")
		quit()
	else: quit(1)
