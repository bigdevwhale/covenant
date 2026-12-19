extends SceneTree

const Run = preload("res://run.gd")
const SAVE = "user://depth-test.save"

func restored(r):
	r.save_run(SAVE)
	var clone = Run.new()
	assert(clone.restore(SAVE))
	return clone

func endless():
	var r = Run.new()
	r.start(3)
	r.s.stage = 4
	r.s.phase = "free"
	r.enter_endless()
	return r

func relics():
	var r = endless()
	var s = r.s
	for i in 6: r.collect_relic(i)
	var partner = r.linked(0)
	assert(partner>=6)
	r.collect_relic(partner)
	assert(not r.has_relic(partner) and not r.bonded(0))
	assert(partner not in r.available_relics())
	r.attune(partner,1)
	assert(s.active.size()==6 and r.bonded(0) and not r.has_relic(1))
	r.attune(29,0)
	assert(restored(r).s==s)
	r.fight(r.paths()[0])
	r.attune(1,partner)
	assert(r.bonded(0))
	for key in ["active","profile","sacrificed","forms","tide"]: s.erase(key)
	s.traits[1] = 3
	s.levels[1] = 2
	var old = restored(r)
	assert(old.s.active==range(6) and old.s.tide==-1 and old.s.phase=="battle")
	assert(old.s.profile.runs==1 and old.form_of(1)==Run.Form.AVENGER and old.level_of(1)==2)
	assert(restored(old).s==old.s)
	return true

func tides():
	var r = endless()
	var s = r.s
	var last = -1
	var boss = -1
	var seen = []
	for wave in range(1,61):
		if wave>1: r.next_wave()
		if wave<3: assert(s.tide==-1)
		elif wave%2: assert(s.tide!=last and s.tide>=0)
		else: assert(s.tide==last)
		last = s.tide
		if last>=0 and last not in seen: seen.append(last)
		if wave%4==0:
			assert(r.paths()[0] in Run.ABYSS_BOSSES and r.paths()[0]!=boss)
			boss = r.paths()[0]
	assert(seen.size()==Run.L.TIDES.size() and restored(r).s==s)
	r = endless()
	s = r.s
	s.wave_paths = [1]
	r.fight(1)
	var hit = s.hits.max()
	s.tide = Run.Tide.FLOOD
	r.deal()
	assert(s.hits.max()==hit+1 and s.mana==4)
	s.hand = [0,6,6]
	s.tide = Run.Tide.ZENITH
	r.summon(0,1)
	assert(r.power(s.field[1])==s.field[1].atk+5)
	var base = r.spell_effect(6).damage
	s.tide = Run.Tide.STORM
	assert(r.spell_effect(6).damage==base+7)
	r.cast(1)
	assert(r.spell_effect(6).damage==base)
	var blood = r.offering_damage()
	s.tide = Run.Tide.RAIN
	var before = s.duplicate(true)
	r.offer(1)
	assert(s.enemy==before.enemy-blood-8 and s.sacrificed)
	r.undo()
	assert(s==before)
	return true

func bosses():
	var r = endless()
	var s = r.s
	s.wave_paths = [19]
	r.fight(19)
	s.hand = [0,0,0]
	r.summon(0,0)
	assert(r.damage()==0 and s.hits[1]==0)
	r.summon(1,2)
	assert(r.damage()==r.power(s.field[0])+r.power(s.field[2]))
	s.foe = 20
	s.mana = 5
	assert(r.drain()==6)
	s.mana = 1
	assert(r.drain()==2)
	s.foe = 21
	s.field[2].atk = 20
	r.deal()
	assert(s.frost==2 and s.hits[2]==0 and r.power(s.field[2])==0)
	s.turn = 3
	r.deal()
	assert(s.hits.min()>0)
	r.offer(2)
	assert(s.frost==-1)
	s.enemy = 0
	r.check()
	r.check()
	assert(s.profile.hunted==[21] and s.profile.waves==1)
	return true

func forms():
	for form in 2:
		var r = Run.new()
		r.start(3)
		var s = r.s
		s.phase = "reward"
		s.options = [0,1]
		s.traits[0] = 1
		r.reward(0,1,form)
		r.take_loot(-1)
		assert(r.form_of(0)==form and s.profile.forms==[form] and r.level_of(0)==2)
		r.encounter(false)
		r.take_relic(s.draft[0])
		s.relics.clear()
		r.fight(1)
		s.hand = [0,0,1]
		s.hits = [0,0,0]
		r.summon(0,0)
		var unit = s.field[0]
		s.hits[0] = unit.hp
		var dealt = r.damage()
		var old = s.duplicate(true)
		var after = r.forecast()
		assert(s==old)
		r.strike()
		assert(after==s.field)
		if form==Run.Form.GUARDIAN:
			assert(s.field[0].hp==3 and s.enemy==old.enemy-dealt)
		else:
			assert(not s.field[0] and s.enemy==old.enemy-2*dealt)
		assert(restored(r).s==s)
	return true

func profile():
	var r = Run.new()
	assert(Run.achievements({}).size()==8)
	for hero in 6:
		r.start(hero)
		r.s.stage = 4
		r.s.history = [0,8,10,12]
		r.fight(r.s.boss)
		r.s.enemy = 0
		r.check()
		r.ending(false)
	var p = r.s.profile
	assert(p.runs==6 and p.wins==6 and p.cards.size()==36 and p.cult_wins.size()==6)
	assert(p.feats==[0,1])
	r.enter_endless()
	r.open_shop(true)
	r.encounter(true)
	assert(p.cards.size()==37)
	r.start(1)
	r.fight(0)
	r.s.hp = 0
	r.check()
	r.check()
	assert(r.s.profile.losses==1 and r.s.profile.wins==6)
	assert(restored(r).s==r.s)
	return true

func _initialize():
	seed(180)
	if relics() and tides() and bosses() and forms() and profile():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
		print("PASS: reserve, migration, wave rules, Abyss bosses, both forms, collection and lifetime stats")
		quit()
	else: quit(1)
