extends RefCounted

# All positions are in the battle canvas, without the window offset.
# A slot, not a card id, identifies a copy for the duration of a hand.
const PLAY_TIME = 0.32
const SPELL_TIME = 0.43
const ARRIVAL = 0.74

var poses = {}
var arrivals = {}
var departures = []
var last_play = {}

func clear():
	poses.clear()
	arrivals.clear()
	departures.clear()
	last_play = {}

func deal(hand,now,keep=-1):
	var old = poses
	poses = {}
	arrivals.clear()
	departures.clear()
	last_play = {}
	for slot in old:
		if slot != keep:
			_depart(old[slot],now+0.035*slot,0.28,"discard")
	var delay = 0.04 if old.is_empty() else 0.32
	var index = 0
	for slot in hand.size():
		if hand[slot] == null: continue
		if slot == 0 and old.has(keep):
			receive(slot,old[keep],now,0.38)
		else:
			arrivals[slot] = {"id":hand[slot],"start":now+delay+index*0.085,"duration":0.41,"from":{}}
			index += 1

func receive(slot,pose,now,duration=0.24):
	arrivals[slot] = {"id":pose.id,"start":now,"duration":duration,"from":pose}

func _depart(pose,now,duration,kind,lane=-1):
	var flight = {"from":pose,"start":now,"duration":duration,"kind":kind,"lane":lane}
	departures.append(flight)
	return flight

func play(slot,now,lane=-1,repeat=false):
	if not poses.has(slot): return
	var pose = poses[slot]
	poses.erase(slot)
	arrivals.erase(slot)
	last_play = _depart(pose,now,PLAY_TIME if lane>=0 else SPELL_TIME,
		"summon" if lane>=0 else "spell",lane)
	if repeat:
		arrivals[slot] = {"id":pose.id,"start":now+0.22,"duration":0.33,"from":{}}

func undo(previous_hand,hand,now,lanes):
	departures.clear()
	arrivals.clear()
	for slot in hand.size():
		if hand[slot]==null or previous_hand[slot]!=null: continue
		if last_play.is_empty() or last_play.from.id!=hand[slot]: continue
		var pose = last_play.from.duplicate()
		if last_play.lane>=0:
			pose.center = lanes[last_play.lane].get_center()
		else:
			pose.center = lanes[1].get_center()-Vector2.DOWN*lanes[1].size.y
		pose.scale = Vector2.ONE*0.42
		pose.angle = -0.15
		receive(slot,pose,now)
	last_play = {}

func progress(flight,now):
	return clampf((now-flight.start)/flight.duration,0,1)

# A tap on an unseen card finishes the deal without selecting the card
# that replaced the discarded one.
func skip_deal(point,slots,now):
	for slot in arrivals.keys():
		var f = arrivals[slot]
		if not f.from.is_empty() or progress(f,now)>=0.6: continue
		if slots.get(slot,Rect2()).has_point(point):
			arrivals.clear()
			departures = departures.filter(func(d): return d.kind!="discard")
			return true
	return false

func advance(now):
	for i in range(departures.size()-1,-1,-1):
		var f = departures[i]
		if now>=f.start+f.duration: departures.remove_at(i)
	for slot in arrivals.keys():
		var f = arrivals[slot]
		if now>=f.start+f.duration: arrivals.erase(slot)

func landing(lane,now):
	for f in departures:
		if f.lane==lane and f.kind=="summon": return progress(f,now)
	return 1.0

func pose_for_hand(slot,id,r,angle,now,extent):
	var pose = {"id":id,"center":r.get_center(),"size":r.size,"angle":angle,
		"scale":Vector2.ONE,"back":false}
	poses[slot] = pose
	if not arrivals.has(slot): return pose
	var f = arrivals[slot]
	if f.id!=id:
		arrivals.erase(slot)
		return pose
	var t = progress(f,now)
	var p = 1.0-pow(1.0-t,3)
	var arc = sin(t*PI)
	if f.from.is_empty():
		var deck = extent+Vector2(-r.size.x*0.28,r.size.y*0.32)
		pose.center = deck.lerp(pose.center,p)+Vector2.UP*arc*r.size.y*0.19
		pose.angle = lerpf(0.47,angle,p)-arc*0.12
		var turn = cos(PI*smoothstep(0.12,0.76,t))
		pose.back = turn>0.0
		pose.scale = Vector2(maxf(0.022,absf(turn)),1.0)*(0.42+0.58*p+0.045*arc)
	else:
		var start = f.from
		pose.center = start.center.lerp(pose.center,p)+Vector2.UP*arc*r.size.y*0.09
		pose.angle = lerpf(start.angle,angle,p)
		pose.scale = (start.scale*start.size/r.size).lerp(Vector2.ONE,p)
	return pose
