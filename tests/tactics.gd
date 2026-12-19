extends SceneTree

# Godot --headless --path . -s tests/tactics.gd -- 200
# Same routes, hands and rewards by stage/turn, even if a fight ends earlier.
const Sim = preload("res://tests/sim.gd")

class Trial extends "res://run.gd":
	var base: int
	var powers: bool

	func remember():
		pass

	func deal(carry=0,kept=null):
		seed(base+s.stage*1000+s.turn)
		super.deal(carry,kept)

	func offer_reward():
		seed(base+s.stage*1000+500)
		super.offer_reward()

	func strike(preview=false):
		if powers and not preview and s.faith==8 and god_left()>0: invoke_god()
		if s.phase=="battle": super.strike(preview)

	# Only cover targeted lanes, cheapest first. No boosts, magic, holds or sacrifices.
	func block():
		for lane in 3:
			if not s.hits[lane] or s.field[lane]: continue
			var best = -1
			for i in s.hand.size():
				var id = s.hand[i]
				if id==null or is_spell(id) or card(id)[1]>s.mana: continue
				if best<0 or card(id)[1]<card(s.hand[best])[1]: best = i
			if best>=0: summon(best,lane)
			if s.phase!="battle": return
		strike()

	func campaign(hero,index,policy):
		base = 92124+index*10000+hero*10000000
		powers = policy=="elite_sign_power"
		seed(base)
		start(hero)
		while s.phase=="road":
			seed(base+s.stage*1000+600)
			while pending():
				if s.has("draft"): take_relic(s.draft[0])
				elif s.has("event"):
					if "sign" in policy: craft(0 if s.signs.is_empty() else 1,Craft.SIGN)
					else: encounter(false)
				else: accept_way(false)
			seed(base+s.stage*1000+700)
			var routes = paths()
			var target = routes.slice(0,2).pick_random()
			if routes.size()==3 and "safe" in policy: target = routes[1]
			if s.stage==1 and "elite" in policy: target = routes.back()
			fight(target)
			assert(s.phase=="battle")
			while s.phase=="battle":
				assert(s.turn<100)
				if powers and hero==0 and s.faith==8 and god_left()>0: invoke_god()
				if policy=="block": block()
				elif policy=="guard": Sim.play_turn(self,3)
				else: Sim.play_turn(self,int(policy=="ritual" or "elite" in policy))
			if s.phase=="reward":
				seed(base+s.stage*1000+800)
				reward(-1 if s.hp<10 else s.options.min())
				take_loot(-1)
		assert(s.phase in ["choice","lost"])
		return s.phase=="choice"

func _initialize():
	var args = OS.get_cmdline_user_args()
	var count = int(args[0]) if args else 100
	for policy in ["guard","elite_sign_power","block","standard","sign","safe","safe_sign","ritual","elite"]:
		var wins = []
		wins.resize(Sim.L.CULTS.size())
		wins.fill(0)
		var sixth = 0
		for hero in Sim.L.CULTS.size():
			for index in count:
				var r = Trial.new()
				if r.campaign(hero,index,policy):
					wins[hero] += 1
					r.ending(false)
					sixth += int(r.can_challenge())
		var total = wins.reduce(func(a,b): return a+b)
		print("%s %s / %d = %.1f%%   %s   sixth %d"%[policy,total,wins.size()*count,100.0*total/(wins.size()*count),wins,sixth])
	quit()
