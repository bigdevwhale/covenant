extends SceneTree
## Raw 1080x1900 screens for the Google Play pictures; tools/play.py captions them.
##   godot --path . --audio-driver Dummy --resolution 432x760 -s tests/store_shots.gd
## Writes build/store/<name>.png. Rendered offscreen, so the size does not depend on the monitor.

const Run = preload("res://run.gd")

var m
var r
var s
var view: SubViewport
var dir = ProjectSettings.globalize_path("res://build/store/")

func _initialize():
	DirAccess.make_dir_recursive_absolute(dir)
	view = SubViewport.new()
	view.size = Vector2i(1080,1900)
	# The game lays itself out 720 units wide, like on a phone.
	view.size_2d_override = Vector2i(720,1267)
	view.size_2d_override_stretch = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	m = load("res://main.tscn").instantiate()
	m.save_path = "user://store-shots-%d.bin"%OS.get_process_id()
	m.audio_path = "user://store-shots-%d.cfg"%OS.get_process_id()
	m.sound_on = false
	view.add_child(m)
	create_timer(50).timeout.connect(quit.bind(1))
	go.call_deferred()

func start(hero):
	m.menu = false
	m.overlay = ""
	m.focus = -1
	m.pick = -1
	m.chosen = hero
	m.game = Run.new()
	r = m.game
	r.start(hero)
	m.s = r.s
	s = r.s

func shot(id,window=""):
	m.overlay = window
	m.hover = Vector2(-1,-1)
	m.hand_x.clear()
	for i in 2: await process_frame
	m.scene_age = m.clock-1
	m.mana_tick = m.clock-1
	await create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(dir+id+".png")
	print("shot ",id)

func go():
	seed(230)
	start(0)
	m.menu = true
	m.resume = false
	m.page = 0
	await shot("cover")
	m.page = -1
	for i in [0,6,8]:
		m.chosen = i
		await shot("cult%d"%i)
	for hero in [0,2,8]:
		start(hero)
		s.stage = 1
		r.fight(1)
		s.mana = 12
		s.hand = [0,1,3]
		for lane in 3: r.summon(lane,lane)
		s.hand = [2,7,4]
		s.hits = [0,4,4]
		s.faith = 3
		s.mana = 3
		r.previous = {}
		await shot("battle%d"%hero)
	start(0)
	s.stage = 1
	await shot("map")
	s.stage = 2
	await shot("map2")
	m.detail = 5
	await shot("card","book")
	start(3)
	s.stage = 4
	s.foe = s.boss
	s.turn = 7
	s.faith = 8
	for phase in ["choice","awake"]:
		s.phase = phase
		await shot(phase)
	start(2)
	s.stage = 4
	r.fight(s.boss)
	s.mana = 12
	s.hand = [0,1,3]
	for lane in 3: r.summon(lane,lane)
	s.hand = [2,7,4]
	s.mana = 3
	r.previous = {}
	await shot("boss")
	start(6)
	s.stage = 1
	await shot("deck","grid")
	for f in [m.save_path,m.audio_path]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	quit()
