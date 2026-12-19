extends SceneTree
const Run = preload("res://run.gd")
const Sim = preload("res://tests/sim.gd")
class Fixed extends "res://run.gd":
	func adapt(): pass

func _initialize():
	for h in 6:
		for mode in [0,1]:
			var line = "%d mode %d" % [h,mode]
			for fixed in [true,false]:
				seed(5338+h*10+mode)
				var wins = 0
				var final = 0
				for n in 300:
					var r = Fixed.new() if fixed else Run.new()
					r.start(h)
					var s = r.s
					while s.phase=="road":
						if s.has("event"): r.encounter(false)
						if s.has("draft"): r.take_relic(s.draft[0])
						if s.has("way"): r.accept_way(false)
						r.fight(r.paths().slice(0,2).pick_random())
						while s.phase=="battle":
							Sim.play_turn(r,mode)
						if s.phase=="reward":
							r.reward(-1 if s.hp<10 else s.options.min())
							r.take_loot(-1)
					final += r.pressure()
					if s.phase=="choice": wins += 1
				line += "   %s wins %d%% p %.2f" % ["fixed" if fixed else "adapt",wins/3,final/300.0]
			print(line)
	quit()
