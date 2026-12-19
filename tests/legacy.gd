extends SceneTree

const Run = preload("res://run.gd")
const SAVE = "user://legacy-test.save"

func restore_run(r):
	r.save_run(SAVE)
	var loaded = Run.new()
	assert(loaded.restore(SAVE))
	return loaded

func unlocked():
	var r = Run.new()
	r.start(3)
	r.s.cleared = true
	r.s.record = 8
	r.s.unlocked = [3]
	r.s.profile.merge({"forms":[0],"elites":3,"cult_wins":[2,3],"hunted":[20]},true)
	return r

func loadouts():
	var r = Run.new()
	r.start(3)
	for row in 3:
		for i in [1,2]: r.set_legacy(row,i)
	assert(r.s.legacy==[0,0,0] and r.pack()==Run.PACK)
	for k in ["legacy","other_tide","second_phase"]: r.s.erase(k)
	r.s.profile.erase("modes")
	r = restore_run(r)
	assert(r.s.legacy==[0,0,0] and r.s.profile.modes==[] and r.s.other_tide==-1)
	r = unlocked()
	r.toggle_secret()
	for starter in [1,2,0]:
		r.set_legacy(1,starter)
		assert(r.pack().size()==12 and Run.SECRET in r.pack() and 6 not in r.pack())
		assert(r.level_of(3)==int(starter==2) and r.level_of(5)==int(starter==1))
	for hero in 6:
		for leader in 3:
			for starter in 3:
				for mode in 3:
					r.start(hero)
					r.set_legacy(0,leader)
					r.set_legacy(1,starter)
					r.set_legacy(2,mode)
					assert(r.pack()==Run.STARTERS[starter])
					assert(r.s.legacy==[leader,starter,mode])
					r.fight(0)
					var s = r.s
					s.hand = [0,0,0]
					assert(r.stats(0)[1]==r.card(0)[3]+3*int(leader==1))
					r.summon(0,1)
					assert(r.stats(0)[1]==r.card(0)[3])
					var base = r.damage()
					s.mana = 0
					assert(r.damage()==base+2*int(leader==2))
					r.set_legacy(2,(mode+1)%3)
					assert(s.legacy[2]==mode)
					s.enemy = 0
					r.check()
					var gift = s.options[0]
					r.reward(gift)
					r.take_loot(-1)
					r.encounter(false)
					r.take_relic(s.draft[0])
					assert((s.tide>=0)==(mode==2))
					r.fight(1)
					assert(s.enemy==(72 if mode==2 else 62))
					s.turn = 4
					assert(r.drain()==4*int(mode==1))
					s.enemy = 0
					r.check()
					assert(s.options[0]==gift)
					r.reward(gift,-1,1)
					r.take_loot(-1)
					assert(r.form_of(gift)==Run.Form.GUARDIAN)
	assert(restore_run(r).s==r.s)
	return true

func abyss():
	var r = unlocked()
	var s = r.s
	s.stage = 4
	s.phase = "free"
	r.enter_endless()
	for i in 12: r.next_wave()
	assert(s.depth==13 and s.other_tide>=0 and s.tide!=s.other_tide)
	var a = s.other_tide
	r.switch_tide()
	assert(s.tide==a and restore_run(r).s==s)
	r.fight(r.paths()[0])
	r.switch_tide()
	assert(s.tide==a and s.other_tide<0)
	s.tide = Run.Tide.SNAKES
	s.hand = [0,0,0]
	r.summon(0,1)
	assert(s.poison==2)
	var u = s.field[1]
	s.tide = Run.Tide.WINGS
	assert(r.power(u)==maxi(0,u.atk-2))
	s.tide = Run.Tide.FORGE
	s.region = -1
	var hp = u.hp
	var atk = u.atk
	r.boost(1)
	assert(u.hp==hp+5 and u.atk==atk+5)
	s.tide = Run.Tide.GLASS
	assert(r.power(u)==u.atk+2)
	s.tide = -1
	for foe in Run.ABYSS_BOSSES:
		s.foe = foe
		s.enemy = r.foe_life(foe)
		r.deal()
		assert(not s.second_phase)
		var strength = s.hits.max()
		s.enemy /= 2
		r.deal()
		assert(s.second_phase)
		if foe==19:
			assert(r.enemy_drain()==0)
			s.field[1] = null
			assert(r.enemy_drain()==3)
		elif foe==20:
			s.mana = 4
			assert(r.enemy_drain()==9)
		else: assert(s.hits.max()==strength+2)
	return true

func rooms():
	var r = unlocked()
	var s = r.s
	s.traits[0] = 2
	s.way = 6
	r.accept_way(true,1)
	assert(s.hp==20 and r.form_of(0)==1)
	s.way = 7
	s.sun = true
	var loaded = restore_run(r)
	loaded.accept_way(true)
	assert(loaded.s.levels.slice(0,6)==[5,3,3,3,3,3])
	r.accept_way(false)
	s.way = 9
	r.accept_way(true)
	r.fight(0)
	assert(s.enemy==11 and not s.has("shortcut"))
	var seen = []
	for n in 200:
		r.start(0)
		r.s.curses = [1]
		r.s.traits[2] = 1
		r.offer_way()
		if r.s.way not in seen: seen.append(r.s.way)
		if r.s.way==8: assert(r.s.crypt.size()==2)
		if r.s.way==7: assert(r.s.has("sun"))
		r.accept_way(false)
		assert(not r.pending() and not r.s.has("sun") and not r.s.has("crypt"))
	for i in range(6,11): assert(i in seen)
	return true

func _initialize():
	seed(190)
	if loadouts() and abyss() and rooms():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
		print("PASS: 162 loadouts, first evolution, migration, bosses, tides and five encounters")
		quit()
	else: quit(1)
