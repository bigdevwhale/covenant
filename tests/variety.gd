extends SceneTree

const Run = preload("res://run.gd")
const R = Run.Relic
const SAVE = "user://variety-rules.save"

func round_trip(r):
	r.save_run(SAVE)
	var loaded = Run.new()
	assert(loaded.restore(SAVE) and loaded.s==r.s)
	return loaded

func start_battle(hero,relics=[]):
	var r = Run.new()
	r.start(hero)
	r.s.relics = relics
	r.fight(0)
	r.s.hand = [0,0,6]
	r.s.hits = [4,0,0]
	r.s.mana = 6
	return r

func relics():
	var r = start_battle(0,[R.HOURGLASS,R.SCROLL])
	var s = r.s
	var before = s.duplicate(true)
	assert(r.cast(2) and s.hand[2]==6 and s.mana==7)
	r.undo()
	assert(s==before)
	assert(r.cast(2) and r.cast(2) and not r.cast(2))
	assert(s.mana==6 and s.enemy==17)
	r.strike()
	assert(s.mana==5)
	s.mana = 1
	r.strike()
	assert(s.mana==4)
	r = start_battle(0,[R.VEIL,R.THRONE])
	s = r.s
	s.faith = 3
	s.poison = 1
	s.hand = [0,0,0]
	r.summon(0,0)
	assert(r.damage()==5)
	r.summon(1,1)
	r.summon(2,2)
	before = s.duplicate(true)
	assert(r.offering_damage()==5 and r.offering_mana(0)==2)
	r.offer(0)
	assert(s.hp==22 and s.mana==5 and s.enemy==16 and s.faith==4)
	assert(s.hits==[0,0,0] and r.damage()==13 and r.exposed_damage()==0)
	r.undo()
	assert(s==before)
	s.hp = 2
	r.offer(0)
	assert(s.field[0] and not s.ritual)
	s.faith = 2
	r.offer(0)
	assert(s.mana==4 and s.hp==2 and s.enemy==19)
	return true

func routes():
	var r = Run.new()
	r.start(1)
	assert(r.paths()==[0])
	r.fight(17)
	assert(r.s.phase=="road")
	for id in Run.BOSSES:
		r.start(1)
		var s = r.s
		s.stage = 4
		s.boss = id
		assert(round_trip(r).paths()==[id])
		r.fight(id)
		assert(s.phase=="battle")
		s.hand = [0,1,6]
		if id==14:
			assert(s.hits==[9,0,9])
			r.summon(0,0)
			assert(r.damage()==0)
			r.summon(1,1)
			assert(r.damage()==7)
			s.turn = 3
			r.deal()
			assert(s.hits==[9,9,9])
		if id==15:
			assert(s.hits.count(0)==1 and r.drain()==3)
			assert(r.cast(2) and r.drain()==0)
			r.undo()
			r.summon(0,0)
			r.offer(0)
			assert(r.drain()==0)
			r.strike()
			assert(r.drain()==3 and s.hits.count(0)==0)
		s.enemy = 0
		s.faith = 8
		s.progress = Run.L.GOALS[1]
		r.check()
		assert(s.phase=="choice" and s.cleared and 1 in s.unlocked)
		r.ending(true)
		assert(s.phase=="awake")
		r.start(2)
		assert(r.s.boss!=id and r.paths()==Run.GATES)
	for id in [16,17]:
		r.start(1)
		var s = r.s
		r.set_trial(2)
		r.fight(id)
		assert(s.enemy==Run.L.FOES[id][2])
		if id==16: assert(s.hits.max()==5 and s.hits.count(0)==2)
		else:
			assert(s.hits==[4,0,4])
			s.hand = [0,0,6]
			r.summon(0,0)
			assert(r.exposed_damage()==5)
		r.strike()
		if id==16: assert(s.hits.count(0)==1)
		else: assert(s.hp==19 and s.hits==[0,4,0])
		s.enemy = 0
		r.check()
		r.reward(s.options[0])
		r.take_loot(-1)
		assert(not s.has("bounty") and s.has("event"))
		r.encounter(false)
		r.take_relic(s.draft[0])
		r.fight(2)
		if id==16: assert(s.mana==4)
		else: assert(s.faith==2)
	r.start(0)
	r.s.erase("boss")
	r.save_run(SAVE)
	assert(r.restore(SAVE) and r.s.boss==7)
	return true

func guests():
	for h in 6:
		for owner in 6:
			if owner==h: continue
			for slot in 6:
				var id = Run.guest(owner,slot)
				var r = start_battle(h)
				var s = r.s
				s.enemy = 0
				r.check()
				r.reward(s.options[0])
				r.take_loot(-1)
				assert(s.visitors.size() in [2,3] and s.event[1] in s.visitors)
				# The shop offers creatures of your own cult, never another cult's guests.
				for visitor in s.visitors:
					assert((Run.legendary(visitor) or (Run.is_extra(visitor) and Run.cult(visitor,h)==h)) and r.can_swap(s.event[0],visitor))
				r.cycle_trade(1)
				assert(s.event[1]==s.visitors[1])
				if slot==0: round_trip(r)
				s.visitors = [id]
				s.event = [0,id,1]
				r.encounter(true)
				assert(id in r.pack() and r.pack().size()==12 and not Run.is_spell(id))
				assert(r.card(id)==Run.L.CARDS[owner][slot] and r.description(id)==r.card(id)[4])
				r.take_relic(s.draft[0])
				s.relics = []
				r.fight(2)
				var cards = s.hand+s.deck
				assert(cards.count(id)==1 and cards.filter(Run.is_spell).size()==2)
				s.hand = [id,0,1]
				s.mana = 8
				s.hp = 12
				s.hits = [4,0,0]
				var before = s.duplicate(true)
				r.summon(0,0)
				assert(s.field[0].id==id)
				if h==4: assert(s.poison>=2)
				if owner==1 and slot==2: assert(s.hp==14)
				if owner==1 and slot==0: assert(r.offering_mana(id)==2)
				if owner==4 and slot==1: assert(r.boost_life(s.field[0])==4)
				r.undo()
				assert(s==before)
				r.summon(0,0)
				r.summon(1,1)
				var after = r.forecast()
				r.strike()
				assert(after==s.field)
				if owner==2 and slot==2: assert(s.field[0].hp==5+2*int(h==3)+int(h==5))
				if owner==4 and slot==0: assert(s.poison==2)
				s.enemy = 0
				r.check()
				s.options = [id,1]
				var native = s.traits[slot]
				r.reward(id,1)
				r.take_loot(-1)
				assert(r.has_trait(id,1) and s.traits[slot]==native)
				if slot==5: round_trip(r)
	return true

func _initialize():
	seed(168)
	if relics() and routes() and guests():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
		print("PASS: new relics, sacrifice thresholds, bosses, gates, 180 guest combinations and saves")
		quit()
	else: quit(1)
