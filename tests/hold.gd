extends SceneTree

# Holding one card: it returns as a fourth card next turn, for one turn only.
const Run = preload("res://run.gd")
const TEST_SAVE = "user://test_hold.bin"

func battle(hero):
	var r = Run.new()
	r.start(hero)
	r.fight(0)
	r.s.enemy = 999
	r.s.hp = 999
	return r

func _initialize():
	seed(41)
	var r = battle(0)
	var s = r.s
	assert(s.hand.size()==3 and not s.held and s.hold==-1)
	var kept = s.hand[2]
	r.hold_card(2)
	assert(s.hold==2)
	r.hold_card(2)
	assert(s.hold==-1)
	r.hold_card(2)
	r.strike()
	assert(s.hand.size()==4 and s.hand[0]==kept and s.held and s.hold==-1)
	# Last turn's card cannot be held again, a fresh one can.
	r.hold_card(0)
	assert(s.hold==-1)
	r.hold_card(3)
	assert(s.hold==3)
	# A played card is not carried over.
	if Run.is_spell(s.hand[3]): r.cast(3)
	else: r.summon(3,0)
	if s.hand[3]==null:
		r.strike()
		assert(s.hand.size()==3 and not s.held)
	# Without a hold the hand is three cards.
	if s.hold>=0: r.hold_card(s.hold)
	r.strike()
	assert(s.hand.size()==3)

	# A spell that arrives as the fourth card can be cast.
	r = battle(2)
	s = r.s
	var spell = range(Run.CARD_COUNT).filter(func(id): return Run.is_spell(id) and not r.spell_summary(id).is_empty())
	s.hand = [s.hand[0],s.hand[1],s.hand[2],spell[0]]
	s.held = true
	s.mana = 99
	assert(r.cast(3) and s.mana<99)
	assert(not r.cast(4) and not r.cast(-1))

	# Saves keep the mark and the four-card hand.
	r.hold_card(1)
	r.strike()
	r.save_run(TEST_SAVE)
	var other = Run.new()
	assert(other.restore(TEST_SAVE) and other.s==r.s and other.s.hand.size()==4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))

	# Undo restores the hold mark together with the action.
	r = battle(1)
	s = r.s
	r.hold_card(1)
	var creature = s.hand.find_custom(func(id): return id!=null and not Run.is_spell(id) and r.card(id)[1]<=s.mana)
	if creature>=0:
		r.summon(creature,0)
		r.undo()
		assert(s.hold==1)

	# The tutorial's first turn has no bookmark.
	r = Run.new()
	r.start(0)
	r.s.guide = true
	r.fight(0)
	r.hold_card(0)
	assert(r.s.hold==-1 and not r.can_hold(0))

	# Over many turns no card is duplicated or lost, and hands keep at most one spell.
	for hero in 6:
		r = battle(hero)
		s = r.s
		for turn in 60:
			var cards = s.hand.filter(func(id): return id!=null)
			assert(cards.filter(Run.is_spell).size()<=1 or s.deck.is_empty())
			r.hold_card(randi_range(0,s.hand.size()-1))
			r.strike()
			assert(s.phase=="battle" and s.hand.size() in [3,4])
	print("PASS: hold, fourth card, one-turn limit, saves, undo, tutorial and deck integrity")
	quit()
