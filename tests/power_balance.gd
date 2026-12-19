extends SceneTree

# Godot --headless --path . -s tests/power_balance.gd -- 1000
# Append "adjacent" to test a centre-favouring Puppeteer separately.
# Paired five-fight campaigns. Both arms earn the same passive rune bonuses.
const Sim = preload("res://tests/sim.gd")
const SCENARIOS = ["no_offers","standard","elite","two_offers"]

class Trial extends "res://run.gd":
	var base_seed: int
	var scenario: int
	var active: bool
	var adjacent = false
	var first_eight = 0
	var first_used = 0
	var uses = 0
	var turns = 0

	# The simulator never undoes moves.
	func remember():
		pass

	func awaken(n):
		super.awaken(n)
		if not first_eight and s.phase=="battle" and s.enemy>0 and s.faith==8:
			first_eight = s.stage+1

	# Keep the draw, reward and route streams separate. An earlier kill in
	# one arm should not change the path or reshuffle every subsequent battle.
	func deal(carry=0,kept=null):
		if not first_eight and s.faith==8: first_eight = s.stage+1
		seed(base_seed+s.stage*1000+s.turn)
		super.deal(carry,kept)

	func offer_reward():
		seed(base_seed+s.stage*1000+500)
		super.offer_reward()

	func offer(i):
		if scenario==3 and s.offerings>=2: return
		super.offer(i)

	func summon(index,lane):
		# Prefer the centre on ties. With allies already on the side lanes,
		# trade up to 3 points of incoming damage per new adjacency.
		if adjacent and lane!=1 and not s.field[1]:
			var neighbours = 3-s.field.count(null)
			if s.hits[1]+3*neighbours>=s.hits[lane]: lane = 1
		super.summon(index,lane)

	func try_power():
		if s.phase!="battle" or s.faith<8 or s.get("god_used",false): return
		assert(first_eight>0)
		if not active: return
		if invoke_god():
			if not first_used: first_used = s.stage+1
			uses += 1

	func strike(preview=false):
		if not preview and s.phase=="battle":
			try_power()
			if s.phase!="battle": return
		super.strike(preview)

	func campaign(hero,index,policy,with_power,prefer_adjacent=false):
		adjacent = prefer_adjacent
		scenario = policy
		active = with_power
		base_seed = 863138+index*10000
		seed(base_seed)
		start(hero)
		while s.phase=="road":
			seed(base_seed+s.stage*1000+600)
			while pending():
				if s.has("draft"): take_relic(s.draft[0])
				elif s.has("event"): encounter(false)
				else: accept_way(false)
			seed(base_seed+s.stage*1000+700)
			var routes = paths()
			fight(routes.back() if policy==2 else routes.slice(0,2).pick_random())
			assert(s.phase=="battle")
			while s.phase=="battle":
				turns += 1
				assert(s.turn<100)
				# Nema needs an empty lane before the bot fills the field.
				if hero==0: try_power()
				Sim.play_turn(self,0 if policy==0 else 1)
			if s.phase=="reward":
				seed(base_seed+s.stage*1000+800)
				reward(-1 if s.hp<10 else s.options.min())
				take_loot(-1)
		assert(s.phase in ["choice","lost"])
		return [int(s.phase=="choice"),s.stage+1,s.faith,first_eight,first_used,uses,turns,s.hp]

func _initialize():
	var args = OS.get_cmdline_user_args()
	var count = int(args[0]) if args else 100
	var adjacent = "adjacent" in args
	var folder = "res://build/power-balance/"
	DirAccess.make_dir_recursive_absolute(folder)
	var file = FileAccess.open(folder+("adjacent.csv" if adjacent else "paired.csv"),FileAccess.WRITE)
	assert(file!=null and count>0)
	file.store_line("policy,hero,index,active,win,stage,faith,first_eight,first_used,uses,turns,hp")
	for policy in SCENARIOS.size():
		for hero in 6:
			if adjacent and hero!=3: continue
			var wins = [0,0]
			var reached = 0
			var used = 0
			var saved = 0
			var lost = 0
			for index in count:
				var off = Trial.new().campaign(hero,index,policy,false,adjacent)
				var on = Trial.new().campaign(hero,index,policy,true,adjacent) if policy else off
				assert(off[3]==on[3])
				if not on[5]: assert(off==on)
				for arm in (2 if policy else 1):
					var row = on if arm else off
					file.store_csv_line(PackedStringArray([SCENARIOS[policy],hero,index,arm]+row))
				wins[0] += off[0]
				wins[1] += on[0]
				reached += int(off[3]>0)
				used += int(on[5]>0)
				saved += int(on[0]>off[0])
				lost += int(on[0]<off[0])
			file.flush()
			print(SCENARIOS[policy]," hero ",hero," / ",count," wins ",wins," 8 in battle ",reached," used ",used," gained ",saved," lost ",lost)
	file.close()
	print("PASS: paired campaigns")
	quit()
