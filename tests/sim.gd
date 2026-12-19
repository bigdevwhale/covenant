extends SceneTree

const Run = preload("res://run.gd")
const L = preload("res://lore.gd")
func _initialize():
	seed(5338)
	for h in Run.CULT_COUNT:
		for mode in 3:
			var wins = 0
			var woke = 0
			var hp = 0
			for n in 100:
				var r = Run.new()
				r.start(h)
				var s = r.s
				while s.phase=="road":
					if s.has("event"): r.encounter(false)
					if s.has("draft"): r.take_relic(s.draft[0])
					if s.has("way"): r.accept_way(false)
					r.fight(r.paths().slice(0,2).pick_random())
					while s.phase=="battle":
						play_turn(r,mode)
					if s.phase=="reward":
						r.reward(-1 if s.hp<10 else s.options.min())
						r.take_loot(-1)
				if s.phase=="choice":
					wins += 1
					hp += s.hp
					r.ending(s.faith==8)
					woke += int(s.phase=="awake")
			print(h," mode ",mode," wins ",wins," woke ",woke," hp ",hp/maxi(1,wins))
	quit()

static func play_turn(r,mode):
	var s = r.s
	# A long fight means the foe out-heals the squad: spells break that first.
	if s.turn>30:
		for i in s.hand.size():
			if Run.is_spell(s.hand[i]): r.cast(i)
			if s.phase!="battle": return
	for attempt in 6:
		if s.phase!="battle": return
		if mode==1 and not s.ritual and s.faith<8:
			for i in 3:
				if s.field[i] and (s.hits[i]==0 or s.field[i].hp<=s.hits[i]):
					r.offer(i)
					break
		if s.phase!="battle": return
		var lane = -1
		for i in 3:
			if not s.field[i] and (lane==-1 or s.hits[lane]<s.hits[i]):
				lane = i
		# Mode 3 spends cheap cards on ordinary hits first, then looks
		# for a sturdy defender or a boost on the piercing hit.
		if mode==3 and s.breach>=0:
			for i in 3:
				if not s.field[i] and s.hits[i] and i!=s.breach:
					lane = i
					break
			if (lane<0 or s.hits[lane]==0) and r.hero_hit(s.breach)>=2:
				r.boost(s.breach)
				if s.phase!="battle": return
		var best = -1
		for i in s.hand.size():
			if s.hand[i]!=null and not Run.is_spell(s.hand[i]) and r.card(s.hand[i])[1]<=s.mana:
				if best==-1 or r.card(s.hand[i])[1]<r.card(s.hand[best])[1]:
					best = i
		if mode==3 and lane>=0 and lane==s.breach and best>=0 and r.card(s.hand[best])[1]==s.mana:
			for i in s.hand.size():
				var id = s.hand[i]
				if id!=null and not Run.is_spell(id) and r.card(id)[1]<=s.mana and r.stats(id)[1]>r.stats(s.hand[best])[1]:
					best = i
		if lane==-1 or best==-1: break
		if mode==2: lane = s.field.find(null)
		r.summon(best,lane)
	if s.phase!="battle": return
	for i in s.hand.size():
		if Run.is_spell(s.hand[i]): r.cast(i)
		if s.phase!="battle": return
	for i in 3:
		if s.field[i] and mode!=2: r.boost(i)
	# All but mode 2 set aside the cheapest creature left for the next turn.
	if mode!=2:
		var keep = -1
		for i in s.hand.size():
			var id = s.hand[i]
			if r.can_hold(i) and not Run.is_spell(id) and (keep==-1 or r.card(id)[1]<r.card(s.hand[keep])[1]): keep = i
		r.hold_card(keep)
	r.strike()
