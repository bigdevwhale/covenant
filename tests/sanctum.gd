extends SceneTree

const Run = preload("res://run.gd")
const SAVE = "user://sanctum-tests.bin"

func restore_run(r):
	r.save_run(SAVE)
	var clone = Run.new()
	assert(clone.restore(SAVE))
	return clone

func shop():
	var r = Run.new()
	r.start(3)
	r.s.stage = 1
	r.open_shop()
	return r

func workshop():
	var r = shop()
	var s = r.s
	var source = s.event[0]
	var target = s.event[1]
	var before = r.pack().duplicate()
	r.encounter(true)
	assert(r.pack().count(source)==before.count(source)-1)
	assert(r.pack().count(target)==before.count(target)+1)
	assert(not r.craft(0,0))
	for sign_id in 3:
		r = shop()
		s = r.s
		s.sign = sign_id
		assert(not r.craft(6,2))
		assert(r.craft(0,2) and s.signs[0]==sign_id)
		assert(s.has("draft") and not s.has("event") and not s.has("blessing"))
		r.take_relic(s.draft[0])
		s.relics = []
		r.fight(1)
		s.hp = 10
		s.hand = [0,0,0]
		var old = s.duplicate(true)
		r.summon(0,1)
		assert(s.hp==10+2*int(sign_id==0))
		assert(s.enemy==old.enemy-5*int(sign_id==1))
		assert(s.mana==old.mana-1+int(sign_id==2))
		assert(restore_run(r).s==s)
		r.undo()
		assert(s==old)
		assert(r.sign_ready(0))
		r.summon(0,1)
		assert(not r.sign_ready(0))
		r.summon(1,2)
		assert(s.hp==10+2*int(sign_id==0) and s.enemy==old.enemy-5*int(sign_id==1))
		assert(s.mana==old.mana-2+int(sign_id==2))
		s.phase = "road"
		r.fight(1)
		assert(r.sign_ready(0))
	r = shop()
	assert(r.craft(3,0) and 3 not in r.creatures() and r.pack().size()==11)
	r = shop()
	assert(r.craft(6,1) and r.pack().count(6)==2)
	r.take_relic(r.s.draft[0])
	r.open_shop()
	assert(not r.craft(7,1))
	r = shop()
	for k in ["sign","region","signs","victory"]: r.s.erase(k)
	r = restore_run(r)
	assert(r.s.has("sign") and r.s.signs.is_empty() and not r.s.victory)
	assert(restore_run(r).s==r.s)
	return true

func variable_pack():
	for hero in 6:
		for n in range(9,Run.MAX_PACK+1):
			for magic in range(1,4):
				var r = shop()
				var s = r.s
				s.hero = hero
				s.pack = [0,0]+[6,7,6].slice(0,magic)
				while s.pack.size()<n: s.pack.append(1+randi_range(0,4))
				if n==9: assert(not r.craft(1,0))
				if n==Run.MAX_PACK: assert(not r.craft(0,1))
				if magic==1: assert(not r.craft(6,0))
				r.encounter(false)
				r.take_relic(s.draft[0])
				var deck = r.pack().duplicate()
				deck.sort()
				for trial in 8:
					var drawn = r.shuffled_deck(r.pack())
					drawn.sort()
					assert(drawn==deck)
				r.fight(1)
				for i in 12:
					assert(s.hand.size()==3 and null not in s.hand and s.hand.filter(Run.is_spell).size()<=1)
					r.deal()
				assert(restore_run(r).s==s)
	return true

func combo():
	var r = Run.new()
	r.start(3)
	r.fight(0)
	var s = r.s
	s.enemy = 999
	s.hand = [0,0,0]
	s.mana = 12
	for i in 3: r.summon(i,i)
	r.offer(0)
	s.hand = [6,null,null]
	var before = s.duplicate(true)
	r.cast(0)
	var bonus = maxi(r.power(s.field[1]),r.power(s.field[2]))
	assert(r.critical()==bonus and r.chorus())
	assert(r.damage()==bonus+4+r.power(s.field[1])+r.power(s.field[2]))
	r.undo()
	assert(s==before and not r.chorus() and not r.critical())
	r.cast(0)
	var expected = s.enemy-r.damage()
	r.strike()
	assert(s.enemy==expected and r.combo_text()=="")
	return true

func divine():
	var r = Run.new()
	r.start(0)
	var s = r.s
	s.stage = 4
	s.phase = "choice"
	s.faith = 1
	r.ending(false)
	s.unlocked = range(5)
	r.face_god()
	assert(s.phase=="sealed" and not r.can_face_god())
	s.unlocked.append(5)
	r.face_god()
	assert(r.paths()==[25] and restore_run(r).s==s)
	r.fight(25)
	assert(s.enemy==250 and r.drain()==4)
	s.hand = [0,0,0]
	r.summon(0,1)
	assert(r.drain()==0)
	s.turn = 2
	s.enemy = 100
	r.deal()
	assert(s.hits.min()>0 and r.drain()==4)
	s.hand = [6,0,0]
	r.cast(0)
	assert(r.drain()==0)
	s.turn = 3
	r.deal()
	assert(r.drain()==4)
	r.offer(1)
	assert(r.drain()==0)
	var fail = restore_run(r)
	fail.s.hp = 0
	fail.check()
	assert(fail.s.phase=="lost" and not fail.s.victory)
	s.enemy = 0
	r.check()
	assert(s.phase=="sealed" and s.victory and not r.can_face_god())
	assert(restore_run(r).s==s)
	r.enter_endless()
	var order = []
	for n in 12:
		if n>0: r.next_wave()
		var area = Run.L.REGIONS[s.region]
		if n%4==0:
			assert(r.paths().front()==22+s.region)
			order.append(s.region)
		if n%4==3: assert(r.paths()==[area[4]])
		else: assert(r.paths()[0] in area[2] and r.paths()[1] in area[3])
		assert(restore_run(r).s==s)
	order.sort()
	assert(order==[0,1,2])
	r.start(1)
	assert(r.s.victory and r.s.unlocked.size()==6)
	return true

func regions():
	for id in 3:
		var r = Run.new()
		r.start(3)
		var s = r.s
		s.phase = "awake"
		s.stage = 4
		r.enter_endless()
		s.wave_paths = [22+id]
		s.region = id
		r.fight(22+id)
		s.turn = 2
		r.deal()
		s.hand = [0,0,6]
		s.mana = 10
		if id==0:
			var hit = s.hits.max()
			r.cast(2)
			assert(s.hits.max()==hit-4)
			s.turn = 3
			r.deal()
			assert(s.mana==4)
		elif id==1:
			assert(r.drain()==2)
			r.summon(0,1)
			assert(r.drain()==0)
			r.offer(1)
			assert(s.poison==3)
		else:
			r.summon(0,0)
			r.summon(1,2)
			assert(r.mirrored() and r.damage()==0 and r.boost_life(s.field[0])==4)
	return true

func _initialize():
	seed(203)
	if workshop() and variable_pack() and combo() and divine() and regions():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
		print("PASS: workshop, 126 deck variants, combos, god, regional rotation, rules and saves")
		quit()
	else: quit(1)
