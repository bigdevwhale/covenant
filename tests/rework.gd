extends SceneTree

const Run = preload("res://run.gd")
const L = Run.L
const SAVE = "user://rework-check.bin"

func battle(hero=0,foe=0):
	var r = Run.new()
	r.start(hero)
	if foe>=Run.ELITE:
		r.s.stage = 1+(foe-8)/2
		r.s.elites[r.s.stage-1] = foe
	elif foe==7: r.s.stage = 4
	r.fight(foe)
	assert(r.s.phase=="battle")
	r.s.mana = 12
	r.s.hits = [7,0,0]
	return r

func same_after_save(r):
	r.save_run(SAVE)
	var copy = Run.new()
	assert(copy.restore(SAVE) and copy.s==r.s)
	return true

func elite():
	for id in range(8,14):
		var r = battle(1,id)
		var s = r.s
		assert(id in r.paths() and r.paths().size()==3)
		s.hand = [0,1,6]
		r.summon(0,0)
		r.summon(1,2)
		if id==13: assert(r.unguarded(0)==10 and r.unguarded(1)==0)
		if id==12:
			assert(r.exposed_damage()==3)
			r.cast(2)
			assert(r.exposed_damage()==0)
			r.undo()
		var predicted = r.exposed_damage()
		assert(predicted=={8:1,9:0,10:2,11:0,12:3,13:0}[id])
		var field = r.forecast()
		r.strike()
		assert(field==s.field and s.hp==24-predicted)
		if id in [9,13]: assert(0 not in s.hits)
		if id==11: assert(s.frost==2 and r.power(s.field[2])==0)
		s.enemy = 0
		r.check()
		r.reward(s.options[0],1)
		r.take_loot(-1)
		assert(s.has("bounty") and s.draft.size()==3 and same_after_save(r))
		r.accept_way(false)
		r.encounter(false)
		assert(s.has("event") or s.has("way"))
		r.take_relic(s.draft[1])
		assert(not s.has("bounty") and r.pending())
		if s.has("event"):
			r.encounter(false)
			assert(s.relics[0] not in s.draft)
			r.take_relic(s.draft[0])
		else: r.accept_way(false)
		assert(not r.pending())
	return true

func powers():
	for id in 6:
		var r = battle()
		var s = r.s
		s.traits[id] = 3
		s.hp = 10
		s.hand = [0,id,1]
		if id in [2,3]: r.summon(0,1)
		var before = s.duplicate(true)
		r.summon(1,0)
		r.undo()
		assert(s==before)
		r.summon(1,0)
		match id:
			0: assert(s.enemy==18 and s.field[0].hp==6)
			1:
				r.boost(0)
				assert(s.hp==12)
				r.strike()
				assert(s.enemy==11)
			2: assert(s.field[1].atk==4 and s.field[1].hp==5)
			3: assert(s.enemy==19 and s.mana==9)
			4: assert(s.hp==12 and s.poison==2)
			5:
				assert(s.hits[0]==5)
				r.boost(0)
				r.strike()
				assert(s.field[0].atk==7)
	var r = battle()
	r.s.options = [0,1]
	for b in [1,0,0]:
		r.s.phase = "reward"
		r.reward(0,b)
		r.take_loot(-1)
	assert(r.s.traits[0]==3 and r.s.levels[0]==3)
	return true

func bonds():
	var seen = []
	for pair in L.BONDS:
		var r = battle()
		r.s.relics = [pair[0]]
		assert(not r.bonded(pair[0]))
		r.draft_relics()
		r.s.relics.append(pair[1])
		for id in pair.slice(0,2):
			assert(r.bonded(id) and id not in seen)
			seen.append(id)
	assert(seen.size()==L.RELICS.size())
	var r = battle(1)
	r.s.relics = [0,6,7,8]
	r.s.hand = [0,1,2]
	r.summon(0,0)
	r.summon(1,1)
	assert(r.offering_damage()==14)
	r.offer(0)
	assert(r.s.enemy==7 and r.s.field[1].hp==10)
	return true

func progression():
	var run = Run.new()
	for h in 6:
		run.start(h)
		run.toggle_secret()
		assert(run.pack()==Run.PACK)
		run.s.stage = 4
		run.fight(run.s.boss)
		var s = run.s
		s.enemy = 1
		s.hand = [0,0,0]
		s.progress = L.GOALS[h]
		s.faith = 8
		run.summon(0,1)
		run.strike()
		assert(s.phase=="choice" and h in s.unlocked)
		run.ending(true)
		assert(h+2 in s.finales)
		run.start(h)
		run.toggle_secret()
		assert(8 in run.pack() and 6 not in run.pack())
		run.prepare(0,1)
		assert(8 in run.pack())
		run.fight(0)
		s = run.s
		s.hand = [0,0,8]
		run.summon(0,0)
		run.summon(1,1)
		s.fallen = 2
		s.hp = 12
		s.ritual = true
		var before = s.duplicate(true)
		assert(run.cast(2))
		match h:
			0: assert(s.field[0].atk==4)
			1: assert(s.enemy==17 and s.hp==16)
			2: assert(s.field[0].hp==5)
			3: assert(s.field[0].atk==5)
			4: assert(s.enemy==17 and s.poison==5)
			5: assert(s.enemy==19 and s.hits.max()==2)
		run.undo()
		assert(before==s and same_after_save(run))
	for f in [0,1]:
		run.start(0)
		run.s.faith = f
		run.s.phase = "choice"
		run.ending(false)
	assert(run.s.finales.size()==8 and run.s.unlocked.size()==6 and same_after_save(run))
	var old = battle()
	for key in ["finales","unlocked","progress","elites","traits"]: old.s.erase(key)
	old.save_run(SAVE)
	assert(run.restore(SAVE) and run.s.traits.size()==6 and run.s.elites.size()==3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	return true

func _initialize():
	seed(515)
	if elite() and powers() and bonds() and progression():
		print("PASS: elite battles and rewards, traits, bonds, challenges, secret spells, archives and migration")
		quit()
	else: quit(1)
