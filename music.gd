extends Node

# Background music. The game names the track it wants; two decks crossfade to it.
const TRACKS = {
	"cover":preload("res://art/music/cover.ogg"),
	"road":preload("res://art/music/road.ogg"),
	"battle":preload("res://art/music/battle.ogg"),
	"boss":preload("res://art/music/boss.ogg"),
	"abyss":preload("res://art/music/abyss.ogg"),
	"finale":preload("res://art/music/finale.ogg"),
	"lost":preload("res://art/music/lost.ogg")
}
# Where a finished track jumps back to, in seconds. Printed by tools/music/prepare.py.
const LOOPS = {"cover":22.2447,"road":49.9229,"battle":56.9121,"boss":58.2124,"abyss":2.5310,"finale":48.2511}
# These alternate all through a run, so they go on from where they stopped.
const RESUMED = ["road","battle","abyss"]
const VOLUME = -6.0
const DUCK = -6.0
const FADE = 1.2

var decks = []
var current = 0
var duck = 0.0
var places = {}

static func track(menu,s):
	if menu or s.is_empty(): return "cover"
	match s.phase:
		"lost": return "lost"
		"choice","sealed","awake","free": return "finale"
		"battle":
			if s.depth>0: return "abyss"
			return "boss" if s.stage>=4 else "battle"
	return "road"

func _init():
	for id in LOOPS:
		TRACKS[id].loop = true
		TRACKS[id].loop_offset = LOOPS[id]
	for i in 2:
		var player = AudioStreamPlayer.new()
		add_child(player)
		decks.append({"player":player,"track":"","gain":0.0})

# Call every frame. An empty track fades to silence.
func step(delta,want,quiet=false):
	if want!=decks[current].track:
		var other = decks[1-current]
		if other.track==want: current = 1-current
		# A deck that is still heard finishes its fade first, so nothing clicks.
		elif other.track=="":
			current = 1-current
			begin(other,want)
	duck = move_toward(duck,DUCK if quiet else 0.0,delta*18)
	for i in 2:
		var deck = decks[i]
		if deck.track=="": continue
		var target = 1.0 if i==current and deck.track==want else 0.0
		deck.gain = move_toward(deck.gain,target,delta/FADE)
		if deck.gain<=0 and target==0: end(deck)
		else: deck.player.volume_db = VOLUME+duck+linear_to_db(maxf(0.0001,sin(deck.gain*PI/2)))

func begin(deck,id):
	deck.track = id
	deck.gain = 0.0
	if id=="": return
	deck.player.stream = TRACKS[id]
	deck.player.volume_db = -80
	var from = places.get(id,0.0)
	deck.player.play(from if from<TRACKS[id].get_length() else 0.0)

func end(deck):
	if deck.track in RESUMED: places[deck.track] = deck.player.get_playback_position()
	deck.player.stop()
	deck.track = ""

func hold(paused):
	for deck in decks: deck.player.stream_paused = paused

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED: hold(true)
	if what==NOTIFICATION_APPLICATION_RESUMED: hold(false)

func _exit_tree():
	for deck in decks: deck.player.stop()
