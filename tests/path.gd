extends SceneTree

const Run = preload("res://run.gd")
const R = Run.Relic
const SAVE = "user://path_roundtrip_test.bin"

func setup(relics=[],foe=0):
	var r = Run.new()
	r.start(3)
	r.s.relics = relics
	r.s.stage = (foe+1)/2
	if foe==7: r.s.boss = foe
	r.fight(foe)
	r.s.hand = [0,4,3]
	r.s.enemy = 80
	r.s.mana = 12
	r.s.hits = [8,0,0]
	return r

func relics() -> bool:
	assert(R.size()==Run.L.RELICS.size())
	var r = setup([R.ASH,R.THORN,R.SHROUD,R.CLOAK])
	r.s.hp = 10
	r.s.hits = [8,8,0]
	r.summon(0,0)
	assert(r.exposed_damage()==2)
	r.strike()
	assert(r.s.enemy==75 and r.s.hp==8)
	r = setup([R.CUP,R.BLOOD,R.BREAD,R.SCALES])
	r.s.offerings = 2
	r.s.hp = 8
	r.awaken(4)
	r.summon(0,0)
	r.summon(1,2)
	r.offer(0)
	assert(r.s.hp==10 and r.s.mana==13 and r.s.enemy==72 and r.s.field[2].atk==4)
	r = setup([R.ECHO,R.TONGUE,R.STAR,R.TOOTH])
	r.s.hand = [6,6,0]
	assert(r.spell_effect(6).damage==10)
	r.cast(0)
	assert(r.s.enemy==70 and r.s.mana==12 and r.spell_effect(6).damage==10)
	r.undo()
	assert(r.s.casts==0 and r.spell_effect(6).damage==10)
	r.strike()
	assert(r.s.poison==2 and r.s.enemy==78)
	r = setup([R.RING,R.BONES,R.THREAD,R.COAL])
	r.summon(0,0)
	assert(r.s.field[0].atk==4 and r.s.field[0].hp==7 and r.s.enemy==78)
	r.summon(1,1)
	assert(r.s.field[0].atk==8 and r.s.field[1].hp==2)
	r = setup([R.CROWN,R.MIRROR,R.WOLF,R.OATH])
	r.s.hp = 12
	r.summon(2,1)
	assert(r.s.mana==10 and r.damage()==28)
	r = setup([R.HAMMER,R.WREATH,R.BANNER,R.EARTH])
	r.summon(0,0)
	r.summon(1,2)
	r.boost(0)
	assert(r.s.enemy==77 and r.s.field[2].hp==4)
	r.summon(2,1)
	var total = 0
	for unit in r.s.field: total += unit.atk
	assert(r.damage()==total+5)
	r.strike()
	assert(r.s.field[2].hp==5)
	r = setup([R.KEY,R.COIN])
	r.strike()
	assert(r.s.mana==4)
	r.strike()
	assert(r.s.mana==5)

	return true

func enemies() -> bool:
	var r = setup([],1)
	r.strike()
	assert(r.s.mana==2)
	r = setup([],2)
	r.s.turn = 3
	r.deal()
	assert(r.s.hits.count(0)==1)
	r = setup([],3)
	r.summon(0,1)
	r.strike()
	assert(r.s.frost==1 and r.damage()==0 and r.s.hits.count(0)==0)
	r.offer(1)
	assert(r.s.frost==-1)
	r.undo()
	assert(r.damage()==0)
	r = setup([],4)
	r.s.enemy = 20
	r.strike()
	assert(r.s.enemy==25)
	r.s.hand = [6,0,0]
	r.cast(0)
	r.strike()
	assert(r.s.enemy==23)
	r = setup([],5)
	r.summon(2,0)
	assert(r.damage()==1)
	r = setup([],6)
	r.s.enemy = 40
	r.summon(0,0)
	r.strike()
	assert(r.s.enemy==40 and r.s.hp==23)
	r = setup([],7)
	r.s.enemy = 45
	r.deal()
	assert(r.s.hits.max()==9)

	return true

func path() -> bool:
	var r = Run.new()
	r.start(0)
	r.set_trial(2)
	assert(r.s.trial==0)
	r.prepare(0,3)
	r.prepare(0,3)
	r.prepare(0,3)
	assert(r.pack().count(3)==3 and r.pack().count(0)==1)
	for stage in 5:
		r.fight(r.paths()[0])
		assert(r.s.phase=="battle")
		r.s.enemy = 0
		r.check()
		if stage==4: break
		r.reward(r.s.options[0])
		r.take_loot(-1)
		if r.s.has("event"):
			r.cycle_trade(0)
			r.cycle_trade(1)
			r.encounter(true)
			assert(r.s.draft.size()==3 and r.pack().size()==12)
		assert(r.pending())
		r.save_run(SAVE)
		var other = Run.new()
		assert(other.restore(SAVE) and other.s==r.s)
		r.fight(Run.L.ROUTES[stage+1][0])
		assert(r.s.phase=="road")
		if r.s.has("draft"): r.take_relic(r.s.draft[1])
		else: r.accept_way(false)
	assert(r.s.visited[0]!=r.s.visited[1] and r.s.relics.size()==2)
	r.ending(false)
	r.save_run(SAVE)
	var loaded = Run.new()
	assert(loaded.restore(SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	loaded.start(4)
	loaded.set_trial(1)
	assert(loaded.s.trial==1 and loaded.foe_life(0)==21 and loaded.foe_life(7)==161)
	loaded.set_trial(2)
	loaded.s.stage = 4
	loaded.s.boss = 7
	loaded.fight(7)
	assert(loaded.s.hits.max()==9 and loaded.s.enemy==175)
	for i in Run.L.WAYS.size():
		r.start(0)
		r.s.way = i
		if i==6: r.s.traits[0] = 1
		if i==8: r.s.crypt = r.hidden_pairs()[0].slice(0,2)
		if i==10: r.s.curses = [0]
		r.s.hp = 10
		r.accept_way(true)
		assert(not r.pending())
		match i:
			0,5: assert(r.s.relics.size()==1)
			1: assert(r.s.levels[0]==2)
			2:
				r.fight(0)
				assert(r.s.mana==5 and not r.s.has("advance"))
			3: assert(r.s.hp==22)
			4: assert(r.s.levels.count(1)==6)
			6: assert(r.evolved(0))
			7: assert(r.s.levels[0]==1)
			8: assert(r.bonded(r.s.relics[0]))
			9: assert(r.s.shortcut)
			10: assert(r.s.curses.is_empty())

	return true

func _initialize():
	seed(2783)
	if not (relics() and enemies() and path()):
		quit(1)
		return
	print("PASS: 30 relics, guardian rules, events, deck changes, difficulty and saves")
	quit()
