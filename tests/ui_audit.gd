extends SceneTree

# Reproducible UI gallery, including states that are hard to reach in a single run.
const Run = preload("res://run.gd")
var m
var r
var s
var out_dir
var count = 0
var failed = false

func _initialize():
	m = load("res://main.tscn").instantiate()
	m.save_path = "user://ux-audit-%d.bin"%OS.get_process_id()
	m.sound_on = false
	root.add_child(m)
	go.call_deferred()

func prepare_output():
	out_dir = "res://build/ux/%d/"%root.size.x
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))

func start(hero=0):
	m.menu = false
	m.overlay = ""
	m.focus = -1
	m.pick = -1
	m.treasure = -2
	m.destination = 0
	m.notice_until = 0
	m.chosen = hero
	m.pinned_tip = ""
	m.game = Run.new()
	r = m.game
	r.start(hero)
	m.s = r.s
	s = r.s

func capture(id,window=""):
	m.overlay = window
	m.hover = Vector2(-1,-1)
	m.hand_x.clear()
	for i in 2: await process_frame
	m.scene_age = m.clock-1
	m.mana_tick = m.clock-1
	await process_frame
	await RenderingServer.frame_post_draw
	var screen = Rect2(-m.origin,m.size)
	for b in m.buttons:
		if not screen.has_point(b[0].get_center()):
			failed = true
			push_error("Off screen: %s %s"%[id,b[1]])
	if root.get_texture().get_image().save_jpg(out_dir+id+".jpg",0.9)!=OK:
		push_error("Cannot write "+id)
		failed = true
	count += 1

func go():
	prepare_output()
	seed(230)
	start()
	m.menu = true
	m.resume = false
	for i in 4:
		m.page = i
		await capture("page%d"%i)
	m.page = 0
	m.resume = true
	s.stage = 2
	s.hp = 14
	await capture("resume")
	m.page = -1
	m.chosen = 3
	await capture("replace","replace")
	for i in 6:
		m.chosen = i
		await capture("cult%d"%i)
		await capture("gift%d"%i,"gift")
	m.chosen = 2
	m.pinned_tip = "term_cult1_0_Сила"
	await capture("tip")
	m.pinned_tip = ""
	for n in [1,3,4,8]:
		m.preview_runes = n
		await capture("rune%d"%n,"awakening")
	m.rule_index = true
	await capture("index","help")
	m.rule_index = false
	for i in 11:
		m.detail = i
		await capture("rule%d"%i,"help")
	m.detail = 0
	await capture("starter","grid")
	start()
	m.resume = false
	await capture("gate")
	await capture("prepare","prepare")
	m.give_card = 0
	await capture("swap","prepare")
	m.give_card = -1
	s.cleared = true
	s.unlocked = [0,2]
	s.finales = [0,2]
	s.profile.elites = 3
	s.profile.forms = [0]
	s.record = 9
	await capture("keeper")
	await capture("secret","prepare")
	for i in 3:
		m.legacy_tab = i
		await capture("legacy%d"%i,"legacy")
	await capture("journal","journal")
	m.journal_page = 8
	await capture("seals","journal")
	m.seal_cult = 3
	await capture("task","journal")
	m.seal_cult = -1
	m.journal_page = 0
	await capture("memory","journal")
	for i in range(1,8):
		m.journal_page = i
		await capture("memory%d"%i,"journal")
	m.journal_page = -1
	await capture("feats","feats")
	for i in range(7):
		m.gallery_page = i
		if i in [2,3,4,5]:
			for j in 6: r.discover(Run.guest(i,j))
		r.discover(Run.LEGEND+1)
		await capture("collection%d"%i,"gallery")
	start()
	s.guide = true
	r.fight(0)
	await capture("learn1")
	m.pick = 0
	await capture("learn2")
	m.pick = -1
	r.summon(0,1)
	await capture("learn3")
	m.focus = 1
	await capture("learn4")
	m.focus = -1
	r.boost(1)
	await capture("learn5")
	r.strike()
	m.preview_runes = 1
	await capture("learn6")
	m.practice = true
	await capture("practice","pause")
	m.practice = false
	start()
	s.stage = 1
	await capture("map")
	m.destination = 2
	await capture("elite")
	m.detail = s.elites[0]
	await capture("enemy","foe")
	m.destination = 0
	r.fight(1)
	s.hand = [0,1,7]
	s.hits = [0,4,4]
	await capture("battle")
	r.summon(0,1)
	r.hold_card(2)
	await capture("hold")
	r.undo()
	var saved = [s.hand.duplicate(),s.held,s.hold]
	s.hand = [7,0,1,3]
	s.held = true
	s.hold = 3
	await capture("held")
	s.hand = saved[0]
	s.held = saved[1]
	s.hold = -1
	await capture("pause","pause")
	m.pick = 1
	await capture("picked")
	m.pick = -1
	r.summon(0,1)
	m.focus = 1
	await capture("ally")
	s.faith = 3
	await capture("sacrifice","sacrifice")
	m.focus = -1
	m.pick = 2
	await capture("spell")
	m.pick = -1
	s.hp = 2
	await capture("danger")
	s.hand = [null,null,null]
	s.hp = 15
	await capture("empty")
	s.poison = 4
	await capture("intent","foe")
	s.traits[1] = 3
	s.signs[1] = 2
	s.forms[1] = 0
	s.levels[1] = 2
	s.hand = [1,3,7]
	m.detail = 1
	await capture("effects","battle_effects")
	await capture("deck","grid")
	await capture("card","book")
	await capture("bookgift","book_gift")
	m.detail = 7
	await capture("magic","book")
	s.enemy = 0
	r.check()
	s.options = [0,1]
	await capture("reward")
	m.treasure = -1
	await capture("cup")
	m.treasure = 0
	await capture("giftchoice")
	s.traits[0] = 1
	await capture("evolution")
	m.treasure = -2
	start(1)
	s.stage = 1
	r.open_shop()
	s.event = [1,4,1]
	await capture("shop")
	s.hp = 13
	s.event[2] = 0
	await capture("fire")
	s.event[1] = Run.LEGEND
	await capture("legend")
	await capture("workshop","workshop")
	m.craft_card = 0
	for op in 3:
		m.craft_op = op
		await capture("craft%d"%op,"craft")
	m.overlay = ""
	r.encounter(false)
	s.relics = [14]
	s.draft = [10,4,0]
	await capture("draft")
	r.take_relic(10)
	await capture("bag","relics")
	s.traits[1] = 1
	s.crypt = [0,6]
	s.curses = [0,1,2]
	for i in 11:
		s.way = i
		await capture("way%d"%i)
	s.pact = 0
	await capture("pact","pact")
	await capture("inventory","pause")
	s.faith = 8
	s.way = 1
	await capture("limit")
	s.way = 7
	s.hp = 5
	await capture("price")
	s.hp = 13
	await capture("curses","curses")
	m.way_result = "Солнце · весь отряд получил +3@Сила +3@Жизнь"
	await capture("result","way_result")
	start()
	s.stage = 4
	await capture("last")
	s.stage = 2
	await capture("chapter3")
	s.stage = 3
	await capture("chapter4")
	s.stage = 4
	s.foe = s.boss
	s.turn = 7
	s.phase = "choice"
	s.faith = 3
	await capture("locked")
	s.phase = "sealed"
	await capture("gates","beyond")
	s.faith = 8
	for phase in ["lost","choice","free","sealed","awake"]:
		s.phase = phase
		if phase=="free": s.faith=0
		if phase=="sealed": s.faith=3
		if phase=="awake": s.faith=8
		await capture(phase)
	s.cleared = true
	s.profile.elites = maxi(3,s.profile.elites)
	s.known_legacy = []
	await capture("unlocked")
	s.known_legacy = r.unlocked_legacy()
	s.history = [0,8,3,5,s.boss]
	await capture("beyond","beyond")
	s.unlocked = range(6)
	await capture("divine","beyond")
	r.challenge()
	await capture("sixth")
	r.fight(18)
	await capture("sixthfight")
	s.enemy = 0
	r.check()
	await capture("returned")
	r.face_god()
	await capture("godroad")
	r.fight(25)
	await capture("god")
	s.enemy = 0
	r.check()
	await capture("sun")
	m.journal_page = 8
	await capture("epilogue","journal")
	m.journal_page = -1
	start(3)
	s.stage = 4
	s.phase = "free"
	s.relics = range(8)
	s.itinerary = [0,1,2]
	r.enter_endless()
	for dep in [1,5,9,13]:
		while s.depth<dep: r.next_wave()
		await capture("wave%d"%dep)
	s.depth = 11
	r.next_wave()
	await capture("waveboss")
	m.bag_page = 2
	await capture("reserve","relics")
	m.bag_page = 0
	m.swap_relic = 7
	await capture("attune","relics")
	m.swap_relic = -1
	r.fight(s.wave_paths[0])
	await capture("abyss")
	s.hp = 0
	s.record = s.depth-1
	r.check()
	await capture("defeat")
	if FileAccess.file_exists(m.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(m.save_path))
	if failed:
		quit(1)
		return
	print("PASS: %d UI states at "%count,root.size)
	quit()
