extends SceneTree
const Run = preload("res://run.gd")

func win(r,lost):
	var s = r.s
	s.hp = s.fight_hp-lost
	s.enemy = 0
	r.check()
	assert(s.phase=="reward")
	r.reward(s.options[0])
	r.take_loot(-1)
	s.phase = "road"
	for key in ["draft","event","way","shop","bounty"]: s.erase(key)

func _initialize():
	var r = Run.new()
	r.start(0)
	var s = r.s
	var gate_life = r.foe_life(Run.Foe.GATEKEEPER)
	var base_life = r.foe_life(Run.Foe.RAVEN_KNIGHT)
	# Gates never move the onslaught.
	r.fight(r.paths()[0])
	win(r,0)
	assert(r.pressure()==0)
	# A flawless campaign win raises it and foes grow.
	r.fight(Run.Foe.RAVEN_KNIGHT)
	win(r,1)
	assert(r.pressure()==1 and s.pressure_shift==1)
	assert(r.pressure_news().begins_with("Враги заметили"))
	assert(r.foe_life(Run.Foe.RAVEN_KNIGHT)==ceili(base_life*1.1))
	assert(r.foe_life(Run.Foe.GATEKEEPER)==gate_life)
	# A middling win keeps it, a costly one lowers it.
	s.stage = 2
	r.fight(r.paths()[0])
	win(r,3)
	assert(r.pressure()==1 and r.pressure_news()=="")
	s.stage = 2
	r.fight(r.paths()[0])
	win(r,6)
	assert(r.pressure()==0 and r.pressure_news()=="Враги ослабили натиск. Натиск снят.")
	# Ending on low health lowers it too, even after a cheap fight.
	s.pressure = 2
	s.stage = 2
	s.hp = 13
	r.fight(r.paths()[0])
	win(r,0)
	assert(r.pressure()==1)
	# It caps at four and adds hits from step three.
	s.pressure = 4
	s.hp = 24
	s.stage = 2
	r.fight(r.paths()[0])
	var plain = s.foe
	assert(r.pressure_hit()==2)
	win(r,0)
	assert(r.pressure()==4)
	s.pressure = 0
	s.stage = 2
	r.fight(plain)
	var calm = s.hits.max()
	s.phase = "road"
	s.pressure = 4
	s.stage = 2
	r.fight(plain)
	assert(s.hits.max()==calm+2)
	print("pressure ok")
	quit()
