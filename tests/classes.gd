extends SceneTree

const Run = preload("res://run.gd")
const L = preload("res://lore.gd")
const D = preload("res://deck.gd")
const SAVE = "user://classes_test.save"

func battle(hero):
	var r = Run.new()
	r.start(hero)
	r.fight(0)
	r.s.enemy = 500
	r.s.hp = 12
	r.s.mana = 9
	r.s.hits = [4,0,4]
	return r

func data():
	var n = Run.CULT_COUNT
	for table in [L.CULTS,L.GIFT_LINES,L.GIFTS,L.GOD_POWERS,L.CARDS,L.BATTLE_CARDS,L.SECRET,L.TASKS,L.GOALS,L.CARD_TALES,D.EXTRA,D.BATTLE_EXTRA,D.EXTRA_TAGS,D.EXTRA_TALES]:
		assert(table.size()==n)
	var names = []
	for hero in n:
		assert(L.CARDS[hero].size()==8 and L.BATTLE_CARDS[hero].size()==9 and L.CARD_TALES[hero].size()==8)
		for i in Run.EXTRA_SIZE:
			var card = D.EXTRA[hero][i]
			assert(card.size()==(6 if i<6 else 5) and card[1] in [1,2,3])
			if i<6: assert(card[5] in range(6) and card[2]>=0 and card[3]>0)
			assert(Run.is_spell(Run.extra(hero,i))==(i>=6))
			assert(Run.cult(Run.extra(hero,i),0)==hero and Run.extra_index(Run.extra(hero,i))==i)
			assert(D.BATTLE_EXTRA[hero][i]!="" and D.EXTRA_TAGS[hero][i]!="" and D.EXTRA_TALES[hero][i]!="")
		for card in L.CARDS[hero]+D.EXTRA[hero]:
			assert(card[0] not in names)
			names.append(card[0])
	assert(Run.LEGEND==63 and Run.legendary(63) and not Run.legendary(45))
	assert(Run.collection_size()==Run.CREATURE_COUNT*n*2+L.LEGENDS.size())
	return true

# Every new creature and spell resolves without errors in a live fight, and undo restores it.
func every_card():
	for hero in Run.CULT_COUNT:
		for id in Run.own_cards(hero,true):
			var r = battle(hero)
			var s = r.s
			s.field[1] = {"id":0,"atk":2,"hp":3,"revived":false,"up":true}
			s.grave = {"id":1,"atk":3,"hp":3,"revived":false,"up":false}
			s.fallen = 2
			s.offerings = 1
			s.casts = 2
			s.poison = 4
			s.hand = [id,0,1]
			var before = s.duplicate(true)
			if Run.is_spell(id):
				var summary = r.spell_summary(id)
				if summary=="": continue
				assert(r.cast(0))
			else:
				r.summon(0,0)
				assert(s.field[0] and s.field[0].id==id)
				r.boost(0)
				assert(s.field[0].up)
			r.strike()
			r.undo()
			if s.phase=="battle" and s.turn==1: assert(s==before)
	return true

func effects():
	# Astrologer: spells feed the squad and hit harder.
	var r = battle(6)
	var s = r.s
	s.hand = [0,6,1]
	r.summon(0,0)
	var atk = s.field[0].atk
	var enemy = s.enemy
	assert(r.cast(1))
	assert(s.field[0].atk==atk+2 and enemy-s.enemy==8 and s.progress==1)
	# Smith: boosting pays out, the copper beetle boosts for free.
	r = battle(7)
	s = r.s
	s.hand = [0,1,2]
	r.summon(0,0)
	s.mana = 0
	enemy = s.enemy
	r.boost(0)
	assert(s.field[0].up and s.field[0].atk==1+2+1 and enemy-s.enemy==2 and s.progress==1)
	# Vampire: the squad's attack heals, more at low health.
	r = battle(8)
	s = r.s
	s.hits = [0,0,0]
	s.hand = [0,4,1]
	s.hp = 8
	r.summon(0,0)
	var hp = s.hp
	r.strike()
	assert(s.hp==hp+2+1)
	# Necromancer extra: Raise the Dead returns the last fallen ally.
	r = battle(0)
	s = r.s
	s.field = [null,null,null]
	s.hand = [Run.extra(0,8),0,1]
	assert(r.spell_summary(Run.extra(0,8))=="")
	s.grave = {"id":3,"atk":6,"hp":0,"revived":false,"up":false}
	assert(r.cast(0) and s.field.filter(func(u): return u and u.id==3 and u.hp==3).size()==1)
	# Angel extra: the shield bearer takes one less from every blow.
	r = battle(5)
	s = r.s
	s.field[0] = {"id":Run.extra(5,1),"atk":2,"hp":6,"revived":false,"up":false}
	assert(r.incoming(0)==s.hits[0]-1)
	# Demon extra: the Vessel lights one more rune.
	r = battle(1)
	s = r.s
	s.field[0] = {"id":Run.extra(1,4),"atk":0,"hp":4,"revived":false,"up":false}
	r.offer(0)
	assert(s.faith==2)
	return true

func powers():
	for hero in [6,7,8]:
		var r = battle(hero)
		var s = r.s
		s.faith = 8
		s.casts = 3
		s.field[0] = {"id":0,"atk":2,"hp":3,"revived":false,"up":false}
		var p = r.god_power()
		assert(p.reason=="" and p.result!="")
		var enemy = s.enemy
		r.invoke_god()
		match hero:
			6: assert(enemy-s.enemy==10)
			7: assert(s.field[0].up and enemy-s.enemy>=4)
			8: assert(enemy-s.enemy==6 and s.hp==18)
	return true

func builder():
	var r = Run.new()
	r.start(6)
	var s = r.s
	assert(r.deck_error(r.pack())=="" and r.can_build())
	var deck = [0,0,4,4,1,2,3,Run.extra(6,1),Run.extra(6,3),6,Run.extra(6,6),Run.extra(6,7)]
	assert(r.deck_error(deck)=="" and r.set_pack(deck) and r.pack()==deck)
	assert(Run.extra(6,1) in s.profile.cards)
	assert(r.deck_error(deck.slice(0,11))!="")
	assert(r.deck_error([0,0,0,0,4,4,1,2,3,6,7,7])!="")
	assert(r.deck_error([0,0,4,4,1,2,3,6,7,Run.extra(6,6),Run.extra(6,7),Run.extra(6,8)])!="")
	assert(r.deck_error([1,1,1,2,2,2,3,3,3,6,7,7])!="")
	assert(r.deck_error([0,0,4,4,1,2,3,Run.extra(2,0),6,7,7,6])!="")
	assert(r.deck_error([0,0,4,4,1,2,3,3,6,7,Run.SECRET,Run.SECRET])!="")
	# Locked after the first fight.
	r.fight(0)
	s.enemy = 0
	r.check()
	r.reward(s.options[0])
	assert(s.has("loot") and r.pending() and not r.can_build())
	for id in s.loot:
		assert(id in Run.own_cards(6,false) and id!=Run.SECRET)
	var size = r.pack().size()
	var taken = s.loot[0]
	r.take_loot(taken)
	assert(r.pack().size()==size+1 and taken in r.pack() and not s.has("loot"))
	return true

func shop():
	for hero in Run.CULT_COUNT:
		var r = Run.new()
		r.start(hero)
		r.open_shop()
		var s = r.s
		for id in s.visitors:
			assert(Run.legendary(id) or (Run.is_extra(id) and Run.cult(id,hero)==hero))
		assert(r.can_swap(s.event[0],s.event[1]))
		r.encounter(true)
		assert(not s.has("event") and s.has("draft"))
	return true

func migration():
	var r = Run.new()
	r.start(2)
	var s = r.s
	s.erase("cards_v")
	s.pack = [0,0,45,1,1,2,2,3,4,5,6,7]
	s.levels = [1,0,0,0,0,0]
	s.levels.resize(48)
	s.levels.fill(0)
	s.levels[45] = 3
	s.traits = s.levels.duplicate()
	s.traits[45] = 1
	s.signs = {45:1}
	s.profile.cards = [9,46]
	r.save_run(SAVE)
	var other = Run.new()
	assert(other.restore(SAVE))
	var t = other.s
	assert(63 in t.pack and 45 not in t.pack and t.levels[63]==3 and t.levels[45]==0 and t.traits[63]==1)
	assert(t.signs.has(63) and 64 in t.profile.cards and t.levels.size()==Run.ID_LIMIT)
	assert(other.card(63)[0]==L.LEGENDS[0][0])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	return true

func seals():
	var r = Run.new()
	r.start(8)
	var s = r.s
	s.unlocked = [0,1,2,6,7,8]
	s.stage = 4
	s.phase = "free"
	assert(r.can_face_god())
	s.unlocked = [0,1,2,6,7]
	assert(not r.can_face_god())
	return true

func _initialize():
	assert(data() and every_card() and effects() and powers())
	assert(builder() and shop() and migration() and seals())
	print("PASS: nine cults, 162 cards, deck builder, loot, cult shop, new gods and save migration")
	quit()
