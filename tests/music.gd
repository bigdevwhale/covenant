extends SceneTree

# Track choice, crossfades and the two audio settings.
const Music = preload("res://music.gd")
var path = "user://test-audio-%d.cfg"%OS.get_process_id()
var failed = false

func check(ok,text):
	if not ok:
		failed = true
		printerr("FAIL ",text)

func state(phase,stage=0,depth=0): return {"phase":phase,"stage":stage,"depth":depth}

func boot(sound=true):
	var m = load("res://main.tscn").instantiate()
	m.save_path = "user://test-music-%d.bin"%OS.get_process_id()
	m.audio_path = path
	m.sound_on = sound
	root.add_child(m)
	return m

func write(values):
	var file = ConfigFile.new()
	for key in values: file.set_value("audio",key,values[key])
	file.save(path)

func audible(m): return m.decks.filter(func(d): return d.track!="")

func _initialize(): go.call_deferred()

func go():
	for row in [
		["cover",true,state("battle",4)],["cover",true,{}],["road",false,state("road")],["road",false,state("reward",4)],
		["battle",false,state("battle")],["battle",false,state("battle",3)],["boss",false,state("battle",4)],
		["boss",false,state("battle",5)],["boss",false,state("battle",6)],["abyss",false,state("battle",4,2)],
		["finale",false,state("choice",4)],["finale",false,state("sealed",4)],["finale",false,state("awake",4)],
		["finale",false,state("free",4)],["lost",false,state("lost",2)]]:
		check(Music.track(row[1],row[2])==row[0],str(row))
	var m = Music.new()
	for id in Music.TRACKS: check(Music.TRACKS[id].loop==(id!="lost"),id+" loop")
	root.add_child(m)
	for id in Music.LOOPS: check(Music.LOOPS[id]<Music.TRACKS[id].get_length()-10,id+" loop point")
	for i in 100: m.step(0.05,"road")
	check(audible(m).size()==1 and m.decks[m.current].player.playing,"road plays alone")
	var deck = m.current
	for i in 50: m.step(0.05,"road",i%2==0)
	check(m.current==deck and m.decks[deck].gain==1.0,"same track goes on")
	# Rapid changes: both decks stay in use and no loud deck is cut.
	var before = m.decks.map(func(d): return d.gain)
	for i in 200:
		m.step(0.05,["road","battle","boss","cover"][i/3%4])
		for k in 2:
			check(absf(m.decks[k].gain-before[k])<0.05,"gain jump")
			before[k] = m.decks[k].gain
	for i in 100: m.step(0.05,"lost")
	check(audible(m).size()==1 and m.decks[m.current].track=="lost","settles on the last track")
	m.hold(true)
	check(m.decks[m.current].player.stream_paused,"paused in background")
	m.hold(false)
	for i in 100: m.step(0.05,"")
	check(audible(m).is_empty() and not m.decks[0].player.playing and not m.decks[1].player.playing,"off is silent")
	m.free()
	# Settings.
	var g = boot()
	check(g.sound_on and g.music_on,"default on")
	g.activate("music")
	check(g.sound_on and not g.music_on,"music off alone")
	g.free()
	g = boot()
	check(g.sound_on and not g.music_on,"music off is kept")
	g.activate("sound")
	g.activate("music")
	g.free()
	g = boot()
	check(not g.sound_on and g.music_on,"sound off keeps music")
	g.free()
	write({"sound":false})
	g = boot()
	check(not g.sound_on and not g.music_on,"old muted setting mutes music")
	g.free()
	write({"sound":true,"music":true})
	g = boot(false)
	check(not g.music_on,"silent tests stay silent")
	g.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if not failed: print("PASS music")
	quit(int(failed))
