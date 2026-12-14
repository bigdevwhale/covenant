extends SceneTree

const Run = preload("res://run.gd")
const SAVE = "user://cards_test.save"

func setup(h):
	var r = Run.new()
	r.start(h)
	r.fight(0)
	r.s.hits = [4,0,4]
	r.s.enemy = 50
	r.s.hp = 18
	r.s.hand = [4,5,6]
	r.s.mana = 12
	return r

func _initialize():
	seed(8123)
	for h in 6:
		var r = setup(h)
		var s = r.s
		assert(r.L.CARDS[h].size()==8 and r.L.CARD_TALES[h].size()==8)
		s.fallen = 2
		s.ritual = true
		s.offerings = 2
		r.summon(0,0)
		r.summon(1,1)
		assert(s.field[0].atk==[3,2,1,3,1,3][h])
		assert(s.field[1].atk==[2,5,3,3,2,2][h])
		assert(s.field[1].hp==[7,2,5,4,7,7][h])
		assert(s.mana==(10 if h in [1,3] else 9))
		assert(s.enemy==(47 if h==1 else 50))
		assert(s.poison==(5 if h==4 else 0))
		if h==2 or h==3:
			var extra = setup(h)
			extra.s.hand = [0,4,5]
			for i in 3: extra.summon(i,i)
			if h==2: assert(extra.s.field[0].hp==3)
			else: assert(extra.s.field[0].atk==4)
		for id in [6,7]:
			s.hand = [id,0,1]
			var before = s.duplicate(true)
			r.summon(0,2)
			assert(s==before)
			assert(r.cast(0))
			var loss = [[4,3],[6,5],[0,3],[4,6],[0,8],[1,4]][h][id-6]
			var heal = [[0,0],[0,2],[2,0],[0,0],[0,0],[3,2]][h][id-6]
			assert(s.enemy==before.enemy-loss and s.hp==before.hp+heal)
			assert(s.hand[0]==null and s.mana==before.mana-r.card(id)[1])
			assert(s.hits==([2,0,2] if h==2 and id==7 else [4,0,4]))
			assert(s.poison==before.poison+(2 if h==4 and id==6 else 0))
			if h==0 and id==7: assert(s.field[1].atk==3 and s.field[0].hp==3)
			if h==2 and id==6: assert(s.field[1].hp==6)
			r.undo()
			assert(before==s)
		s.mana = 0
		assert(not r.cast(0) and not r.cast(1))
		for traded in [false,true]:
			r.start(h)
			if traded: r.s.pack = [0,1,1,2,2,3,3,4,5,5,6,7]
			r.fight(0)
			for cycle in 50:
				var cards = []
				for turn in 4:
					var magic = 0
					var cheap = false
					for id in r.s.hand:
						assert(id!=null)
						if Run.is_spell(id): magic += 1
						elif r.card(id)[1]==1: cheap = true
						cards.append(id)
					assert(magic<=1 and (magic==0 or cheap))
					r.deal()
				cards.sort()
				assert(cards==r.pack())
	print("PASS: new creatures, spell effects, undo, draw and trade")
	var r = setup(2)
	r.s.hp = 24
	r.s.hand = [6,7,0]
	var before = r.s.duplicate(true)
	assert(not r.cast(0) and r.s==before)
	r.s.enemy = 2
	assert(r.cast(1) and r.s.phase=="reward")
	assert(not r.cast(0))
	for left in 8:
		r = setup(1)
		r.s.levels = [2,0,1,0]
		r.s.hand = [3,0,1]
		r.s.pack = [0,0,1,1,2,2,3,3]
		r.s.deck = r.s.pack.slice(0,left)
		r.save_run(SAVE)
		var restored = Run.new()
		assert(restored.restore(SAVE))
		assert(restored.s.levels==[2,0,1,0,0,0] and restored.s.hand==r.s.hand)
		assert(restored.pack().count(3)==2 and restored.pack().size()==12)
		for i in 60:
			restored.deal()
			assert(restored.s.hand.filter(Run.is_spell).size()<=1)
		restored.save_run(SAVE)
		assert(r.restore(SAVE) and r.s==restored.s)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("PASS: blocked cast, lethal spell and old saves")
	quit()
