extends SceneTree
const Run = preload("res://run.gd")
const Sim = preload("res://tests/sim.gd")

func _initialize():
	seed(139)
	for policy in 3:
		var losses = [0,0,0,0,0]
		var wins = 0
		var reached = 0
		var finished = 0
		for h in Run.CULT_COUNT:
			for n in 100:
				var r = Run.new()
				r.start(h)
				var s = r.s
				while s.phase=="road":
					while r.pending():
						if s.has("draft"): r.take_relic(s.draft[0])
						elif s.has("event"): r.encounter(false)
						else: r.accept_way(false)
					var routes = r.paths()
					var id = routes.back() if policy==1 else routes.slice(0,2).pick_random()
					r.fight(id)
					assert(s.phase=="battle")
					if s.stage==4: reached += 1
					while s.phase=="battle":
						Sim.play_turn(r,2 if policy==2 else 0)
						assert(s.turn<100)
					if s.phase=="reward":
						r.reward(-1 if s.hp<10 else s.options.min())
						r.take_loot(-1)
					elif s.phase=="lost": losses[s.stage] += 1
				if s.phase=="choice":
					wins += 1
					finished += int(s.hero in s.unlocked)
		print(["standard","elite","no boosts"][policy]," / 600    losses ",losses," reached ",reached," wins ",wins," challenges ",finished)
	quit()
