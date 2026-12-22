extends "res://folio.gd"

const L = preload("res://lore.gd")
const D = preload("res://deck.gd")
const Run = preload("res://run.gd")
const Music = preload("res://music.gd")
const FONT = preload("res://art/Kurale-Regular.ttf")
const PRINTS = preload("res://art/prologue.png")
const ARENA = preload("res://art/arena.png")
const RITUAL = "Раз за ход отдайте союзника за 1@Мана и 2@Урон врагу. Обряд зажигает 1@Руна. От 3@Руна вы платите 2@Жизнь за ещё 1@Мана и 3@Урон."
const AWAKENING = "С 8 рунами нажмите на глаз для бесплатного дара раз за бой. Руны сохранятся. После пятой победы пробуждение даст второй дар за бой, а отказ даст 2 маны в начале боя. Бонус действует до конца забега."
const TAGS = [
	["Гибель","Призыв","Союзники","Павшие","Павшие","Жизнь","Павшие","Союзники"],
	["Жертва","Жертва","Лечение","Жертвы","Урон","Жертва","Урон","Лечение"],
	["Стая","Защита","Броня","Сила","Жизнь","Стая","Лечение","Защита"],
	["Защита","Урон","Защита","Сила","Сила","Усиление","Урон","Союзники"],
	["Гибель","Усиление","Лечение","Яд ×2","Яд","Яд","Яд","Яд"],
	["Лечение","Стойкость","Защита","Лечение","Сила","Защита","Лечение","Урон"],
	["Магия","Мана","Сила","Урон","Урон","Броня","Урон","Лечение"],
	["Усиление","Урон","Броня","Сила","Сила","Урон","Союзники","Урон"],
	["Лечение","Сила","Лечение","Урон","Лечение","Сила","Лечение","Лечение"]
]
var game = Run.new()
var save_path = Run.SAVE
var audio_path = "user://audio.cfg"
var s: Dictionary
var menu = true
var journal_page = -1
var selected_feat = 0
var gallery_page = 0
var gallery_card = -1
var swap_relic = -1
var bag_page = 0
var blessing_text = ""
const RIVALS = preload("res://art/heroes.png")
var phone = false
var practice = false
var saved_game
var detail = 0
var page = 0
var chosen = 0
var resume = false
var give_card = -1
var building = []
var deck_note = ""
var builder_page = 0
# Journal page of the God of Six Seals. Finale pages use 0 to 2+cults.
const SEALS_PAGE = 99
var book_parent = ""
var grid_parent = ""
var legacy_parent = ""
var pause_page = ""
var seal_cult = -1
var rule_index = false
var previous_page = 0
var legacy_tab = 0
var way_result = ""
var craft_card = -1
var craft_op = -1
var pick = -1
var focus = -1
var overlay = ""
var buttons = []
var hover = Vector2(-1,-1)
var tip_rect = Rect2()
var pinned_tip = ""
var tip_targets = {}
var hovered_tip = ""
var origin = Vector2.ZERO
var W: float
var H: float
var tall: bool
var clock = 0.0
var flash = 0.0
var attack_from = []
var impact = []
var impact_time = 0.0
var sound_on = true
var music_on = true
var music = Music.new()
var player = AudioStreamPlayer.new()
var tones = []

var sky = TextureRect.new()

const HALLS = [preload("res://art/halls0.png"),preload("res://art/halls1.png")]
const VOICES = [preload("res://art/call0.wav"),preload("res://art/call1.wav"),preload("res://art/call2.wav"),preload("res://art/call3.wav"),preload("res://art/call4.wav"),preload("res://art/call5.wav")]
var air = AudioStreamPlayer.new()
var effects = AudioStreamPlayer.new()

func _ready():
	var palette = ShaderMaterial.new()
	palette.shader = preload("res://art/ink.gdshader")
	material = palette
	add_child(air)
	add_child(effects)
	add_child(music)
	air.stream = preload("res://art/vault.wav")
	air.volume_db = -12
	effects.volume_db = -5
	resized.connect(cancel_gesture)
	var grain = Image.create(256,256,false,Image.FORMAT_L8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 178
	for y in 256:
		for x in 256:
			var shade = rng.randf_range(0.65,1.0)
			grain.set_pixel(x,y,Color(shade,shade,shade))
	paper = ImageTexture.create_from_image(grain)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sky.texture = paper
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.show_behind_parent = true
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.material = ShaderMaterial.new()
	sky.material.shader = preload("res://art/vellum.gdshader")
	add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	music_on = music_on and sound_on
	if FileAccess.file_exists(audio_path):
		var settings = ConfigFile.new()
		if settings.load(audio_path)==OK:
			sound_on = sound_on and settings.get_value("audio","sound",true)
			# Without a choice of its own the music follows the sound.
			music_on = music_on and settings.get_value("audio","music",sound_on)
	resume = game.restore(save_path)
	if resume:
		s = game.s
		chosen = s.hero
		resume = s.phase in ["battle","road","reward","choice"] or s.phase in Run.ENDINGS
	add_child(player)
	for hz in [392,220,110,523]:
		var stream = AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = 22050
		var bytes = PackedByteArray()
		bytes.resize(22050)
		for i in 11025:
			var t = i/22050.0
			var wave = sin(TAU*hz*t)+0.4*sin(TAU*hz*1.505*t)+0.25*sin(TAU*hz*2.01*t)
			bytes.encode_s16(i*2,int(5400*wave*minf(1,t*120)*exp(-10*t)))
		stream.data = bytes
		tones.append(stream)
	queue_redraw()

func _process(delta):
	clock += delta
	card_motion.advance(clock)
	if overlay in ["gift","book_gift"]:
		if pinned_tip=="" and hovered_tip=="": gift_time += delta
	else: gift_time = 0.0
	music.step(delta,Music.track(menu,s) if music_on else "",overlay!="")
	# The hall's drone changes pitch with the foe and would clash with the music.
	if sound_on and not music_on and not menu and s.phase=="battle" and overlay=="":
		if not air.playing:
			air.pitch_scale = [1.0,0.84,0.74,1.19,1.12,0.68,1.26,0.61,0.76,1.15,0.91,1.07,0.79,1.22,0.65,0.88,1.04,1.29,0.54,0.72,1.08,1.32,1.17,0.78,1.27,0.53][s.foe]
			air.play()
	else:
		if air.playing: air.stop()
		if not sound_on: effects.stop()
	if held and clock-down_at>=0.5: hold_info()
	finish_time = maxf(0,finish_time-delta)
	blessing_time = maxf(0,blessing_time-delta)
	rite_time = maxf(0,rite_time-delta)
	flash = maxf(0,flash-delta)
	impact_time = maxf(0,impact_time-delta)
	queue_redraw()

func save_audio():
	var settings = ConfigFile.new()
	settings.set_value("audio","sound",sound_on)
	settings.set_value("audio","music",music_on)
	settings.save(audio_path)

func _exit_tree():
	air.stop()
	player.stop()
	effects.stop()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: cancel_gesture()
	if what==NOTIFICATION_APPLICATION_PAUSED:
		cancel_gesture()
		air.stop()
		player.stop()
		effects.stop()
	if what==NOTIFICATION_WM_MOUSE_EXIT: hover = Vector2(-1,-1)
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		back()

func back():
	cancel_gesture()
	if not pinned_tip.is_empty():
		pinned_tip = ""
		hover = Vector2(-1,-1)
		return
	if overlay=="help" and rule_index: rule_index = false
	elif overlay=="journal" and journal_page>=0: journal_page = -1
	elif overlay in ["gallery","feats"]: overlay = "journal"
	elif overlay=="book_gift": overlay = "book"
	elif overlay=="craft": overlay = "workshop"
	elif overlay!="": close_panel()
	elif pick>=0 or focus>=0: pick = -1; focus = -1
	elif not menu: overlay = "pause"
	elif page!=0: page = page-1 if page>0 else previous_page
	else: get_tree().quit()

func _input(e):
	if e.is_action_pressed("ui_cancel"):
		back()
	if e is InputEventMouseMotion:
		var point = e.position-origin
		if gesture_kind=="trade": trade_pointer = point
		elif gesture_kind=="seal" and not seal_rect.has_point(point): cancel_gesture()
		else: drag_motion(point)
	if e is InputEventMouseMotion and e.device!=InputEvent.DEVICE_ID_EMULATION:
		hover = e.position-origin
		if not pinned_tip.is_empty() and not tip_rect.has_point(hover) and not tip_targets.get(pinned_tip,[Rect2()])[0].has_point(hover): pinned_tip = ""
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		var pos = e.position-origin
		if e.canceled:
			cancel_gesture()
			return
		if e.pressed:
			cancel_gesture()
			if not menu and overlay=="" and s.phase=="battle":
				if card_motion.skip_deal(pos,hand_rects,clock): return
			if begin_special(pos): return
			if not press_icon(pos): click(pos)
		elif gesture_kind!="": end_special(pos)
		elif dragging>=0: release_card(pos)
		elif held:
			var b = held
			held = []
			if held_area.grow(9).has_point(pos):
				activate(b[1],b[2])
				buttons.clear()

func click(p):
	if blessing_time>0: blessing_time = 0; return
	if pinned_tip!="" and tip_rect.has_point(p):
		pinned_tip = ""
		hover = Vector2(-1,-1)
		return
	for b in buttons:
		var local = p
		if b.size()>3:
			var c = b[0].get_center()
			local = c+(p-c).rotated(-b[3])
		if b[0].has_point(local):
			if b[1]=="offer": return
			activate(b[1],b[2])
			buttons.clear()
			return
	pinned_tip = ""
	hover = Vector2(-1,-1)

func close_panel():
	if overlay!="" and overlay==pause_page:
		pause_page = ""
		overlay = "pause"
		return
	match overlay:
		"book":
			overlay = book_parent
			book_parent = ""
		"grid": overlay = grid_parent
		"legacy": overlay = legacy_parent
		_: overlay = ""

func activate(action, arg=0):
	if action=="invoke" and (menu or overlay!="awakening" or preview_runes!=8): return
	if not menu and s.phase=="battle" and s.faith==8 and action in ["cast","lane","strike","boost","offer","hold"]:
		notice_until = 0
	var teaching_goal = false
	if not menu and s.phase=="battle" and last_lesson() and action in ["lane","card","cast","hold","undo","boost","offer","strike"]:
		lesson_note = ""
	if not menu and s.phase=="battle" and overlay=="" and second_lesson():
		if action=="lesson_next":
			lesson_note = ""
			lesson_since = clock
			queue_redraw()
			return
		if not lesson_allows(action,arg): return
		teaching_goal = action in ["lane","cast"] and not lesson_ready()
	if action=="tip":
		pinned_tip = "" if pinned_tip==arg else arg
		hover = Vector2(-1,-1)
		queue_redraw()
		return
	pinned_tip = ""
	var tone = 0
	impact_time = 0
	rite_time = 0
	strike_combo = ""
	legend_flash = -1
	if overlay=="pause" and action in ["help","journal","curses","relics"]:
		pause_page = action
	elif action in ["menu","choose_again","start","continue","pause"]:
		pause_page = ""
	match action:
		"awakening":
			preview_runes = 1
			if not menu:
				for level in RUNE_EFFECTS:
					if level<=s.faith: preview_runes = level
			overlay = "awakening"
		"preview": preview_runes = arg
		"invoke":
			god_effect = game.invoke_god()
			if god_effect.is_empty(): return
			dealt = god_effect.damage
			overlay = ""
			pick = -1
			focus = -1
			tone = 3
			ritual("invoke",-1)
			if s.phase!="battle":
				attack_from = [false,true,false]
				finish_time = 0.69
			else:
				notice = s.message
				notice_until = clock+3.8
		"practice":
			saved_game = game
			practice = true
			game = Run.new()
			game.start(chosen)
			s = game.s
			menu = false
			activate("learn")
			return
		"gift": overlay = "book_gift" if overlay=="book" else "gift"
		"return_gift": back()
		"detail":
			rule_index = false
			detail = arg
		"contents": rule_index = not rule_index
		"seal_cult": seal_cult = arg if seal_cult!=arg else -1
		"book":
			grid_parent = overlay
			overlay = "grid"
		"inspect":
			book_parent = overlay if overlay in ["grid","prepare"] else ""
			overlay = "book"
			detail = arg
		"undo":
			notice_until = 0
			var old_hand = s.hand.duplicate()
			game.undo()
			card_motion.undo(old_hand,s.hand,clock,lanes)
			focus = -1
			pick = -1
		"battle_effects":
			detail = arg
			overlay = "battle_effects"
		"workshop": overlay = "workshop"
		"modify":
			craft_card = arg
			craft_op = -1
			overlay = "craft"
		"choose_craft": craft_op = arg
		"craft":
			if game.craft(craft_card,craft_op):
				overlay = ""
				tone = 3
		"exchange": game.encounter(arg==1)
		"cycle": game.cycle_trade(arg)
		"prepare":
			overlay = "prepare"
			give_card = -1
			building = game.pack().duplicate()
			deck_note = ""
		"deck_add":
			deck_note = ""
			if building.size()>=Run.DECK_SIZE: deck_note = "Колода полна · уберите карту знаком −"
			elif building.count(arg)>=(1 if arg==Run.SECRET else Run.MAX_COPIES): deck_note = "Больше копий нельзя"
			elif Run.is_spell(arg) and building.filter(Run.is_spell).size()>=Run.MAX_SPELLS: deck_note = "Не больше %d заклинаний"%Run.MAX_SPELLS
			else: building.append(arg)
		"deck_remove":
			deck_note = ""
			building.erase(arg)
		"deck_default":
			deck_note = ""
			building = (Run.STARTERS[s.legacy[1]] if s.legacy[1]>0 else Run.PACK).duplicate()
		"deck_apply":
			if game.set_pack(building):
				overlay = ""
				tone = 3
			else: deck_note = game.deck_error(building)
		"loot": game.take_loot(arg); tone = 3
		"legacy":
			legacy_parent = overlay
			legacy_tab = 0
			overlay = "legacy"
		"tab": legacy_tab = arg
		"inherit":
			game.set_legacy(legacy_tab,arg)
			give_card = -1
			tone = 3
		"tide": game.switch_tide()
		"trial": game.set_trial(arg)
		"swap":
			if give_card<0:
				if game.pack().count(arg)>1: give_card = arg
			elif give_card==arg: give_card = -1
			elif game.can_swap(give_card,arg):
				game.prepare(give_card,arg)
				give_card = -1
		"reset_pack":
			game.set_legacy(1,0)
			s.erase("pack")
			give_card = -1
			building = game.pack().duplicate()
		"journal":
			journal_page = -1
			overlay = "journal"
		"memory":
			journal_page = arg
			seal_cult = -1
		"feats":
			selected_feat = closest_feat()
			overlay = "feats"
		"feat": selected_feat = arg
		"gallery":
			gallery_page = chosen*2 if arg<0 else arg
			gallery_card = -1
			overlay = "gallery"
		"specimen": gallery_card = arg
		"secret": game.toggle_secret()
		"bag_page": bag_page = arg
		"builder_page": builder_page = arg
		"attune":
			if swap_relic==arg: swap_relic = -1
			elif swap_relic<0 or game.has_relic(swap_relic)==game.has_relic(arg):
				swap_relic = arg
				bag_page = (s.relics.size()-1)/3 if game.has_relic(arg) else 0
			else:
				if game.has_relic(arg): game.attune(swap_relic,arg)
				else: game.attune(arg,swap_relic)
				swap_relic = -1
				tone = 3
		"relics":
			swap_relic = -1
			bag_page = (s.relics.size()-1)/3 if s.depth>0 and s.relics.size()>Run.ACTIVE_LIMIT else 0
			overlay = "relics"
		"relic":
			game.take_relic(arg)
			tone = 3
		"way":
			var count = s.relics.size()
			way_result = ""
			if arg and s.way==7:
				way_result = "Солнце · весь отряд получил +3@Сила +3@Жизнь" if s.sun else "Яма · "+game.card(game.most_common())[0]+" получает +1@Сила +1@Жизнь"
			if arg and s.way==6: way_result = game.card(game.forge_target())[0]+" · "+L.FORMS[arg-1][0]+" · +2@Сила +2@Жизнь"
			if arg and s.way==10: way_result = "Снято проклятие «"+L.CURSES[s.curses.back()][0]+"»"
			game.accept_way(arg!=0,maxi(0,arg-1))
			if way_result!="": overlay = "way_result"
			if count<s.relics.size():
				swap_relic = -1
				bag_page = (s.relics.size()-1)/3
				overlay = "relics"
			tone = 3
		"pact","curses","beyond": overlay = action
		"curse":
			game.accept_curse()
			overlay = ""
			tone = 2
		"challenge","endless","divine":
			if action=="divine": game.face_god()
			elif action=="challenge": game.challenge()
			else: game.enter_endless()
			destination = 0
			treasure = -2
			overlay = ""
			tone = 3
		"confirm_offer": overlay = "sacrifice"
		"page":
			if arg==-1: previous_page = maxi(0,page)
			page = arg
		"skip":
			s.guide = false
			s.erase("mentor")
			lesson_note = ""
			notice_until = 0
		"learn":
			s.guide = true
			game.fight(0)
			tone = 1
		"hero": chosen = arg
		"new":
			if resume: overlay = "replace"
			else: activate("start"); return
		"start":
			destination = 0
			treasure = -2
			game.start(chosen)
			s = game.s
			menu = false
			overlay = ""
			tone = 3
		"continue":
			menu = false
			chosen = s.hero
			overlay = ""
		"menu","choose_again":
			if practice:
				game = saved_game
				practice = false
				s = game.s
			menu = true
			previous_page = 0
			page = -1 if action=="choose_again" else 0
			overlay = ""
		"pause","help","foe":
			rule_index = false
			overlay = action
			detail = arg
		"close": close_panel()
		"sound":
			sound_on = not sound_on
			save_audio()
			if not sound_on: effects.stop()
		"music":
			music_on = not music_on
			save_audio()
		"fight":
			game.fight(arg)
			tone = 1
			if not notice_seen and s.stage==0:
				notice_seen = true
				notice = "Существо — на круг. Заклинание — на поле."
				notice_until = clock+3.4
		"cast":
			var enemy_hp = s.enemy
			if not game.cast(arg): return
			card_motion.play(arg,clock,-1,s.hand[arg]!=null)
			dealt = enemy_hp-s.enemy
			pick = -1
			focus = -1
			ritual("cast",-1)
			tone = 3
			if s.phase!="battle":
				attack_from = [false,true,false]
				finish_time = 0.69
		"card":
			card_motion.arrivals.erase(arg)
			pick = arg if pick!=arg else -1
			focus = -1
		"hold":
			game.hold_card(arg)
			mark_slot = arg
			mark_time = clock
			tone = 1
		"lane":
			if pick>=0 and Run.is_spell(s.hand[pick]): return
			if s.field[arg]:
				focus = arg if focus!=arg else -1
				pick = -1
			elif pick>=0:
				var before = s.enemy
				game.summon(pick,arg)
				if s.field[arg]:
					card_motion.play(pick,clock,arg)
					ritual("summon",arg)
					if Run.legendary(s.field[arg].id):
						legend_flash = s.field[arg].id-Run.LEGEND
						if s.phase!="battle":
							dealt = before-s.enemy
							attack_from = [arg==0,arg==1,arg==2]
							finish_time = 0.69
					if sound_on:
						effects.stream = VOICES[Run.cult(s.field[arg].id,chosen)%VOICES.size()]
						effects.pitch_scale = 1.16-0.09*Run.slot_of(s.field[arg].id)
						effects.play()
				pick = -1
				tone = 1
			else:
				battle_notice("Сначала выберите карту в руке.",1.6)
		"offer":
			if focus<0 or not s.field[focus]: return
			var previous_faith = s.faith
			offered_id = s.field[focus].id
			ritual("offer",focus)
			game.offer(focus)
			if previous_faith<8 and s.faith==8 and s.phase=="battle":
				battle_notice("Открыт дар «%s». Коснитесь глаза вверху."%L.GOD_POWERS[s.hero][0],5.0)
			focus = -1
			tone = 2
			flash = 0.3
			overlay = ""
		"boost": ritual("boost",focus); game.boost(focus); focus = -1; tone = 3
		"strike":
			pick = -1
			focus = -1
			impact = []
			attack_from = []
			for i in 3:
				var a = s.field[i]
				attack_from.append(a!=null)
				var loss = game.incoming(i)
				impact.append(("−%d"%loss if a else "Вам  −%d"%loss) if loss else "")
			old_field = s.field.duplicate(true)
			strike_combo = game.combo_text()
			dealt = game.damage()
			suffered = game.exposed_damage()
			impact_time = 0.95
			var keep = s.hold if game.can_hold(s.get("hold",-1)) else -1
			var enemy_before = s.enemy
			game.strike()
			if s.phase!="battle": finish_time = 0.69
			else:
				start_deal(keep)
				if second_lesson():
					lesson_note = "Урон врагу — %d. Вы целы. Карты и мана обновились."%[enemy_before-s.enemy]
					lesson_since = clock
					for f in card_motion.arrivals.values(): f.start += 0.36
			if sound_on:
				effects.stream = preload("res://art/clash.wav")
				effects.pitch_scale = 1.0
				effects.play()
			tone = 2
			flash = 0.32
		"destination": destination = arg
		"treasure": treasure = arg if treasure!=arg else -2
		"reward","evolve":
			var branch = int(action=="evolve")
			blessing_text = "+1 / +1"
			if arg>=0 and s.traits[arg]!=3:
				blessing_text = L.TRAITS[Run.slot_of(arg)][branch][0]
			var evolves = arg>=0 and s.traits[arg] in [1,2]
			if evolves:
				game.reward(arg,int(game.has_trait(arg,0)),branch)
				blessing_text = L.FORMS[branch][0]+" · +2/+2"
			else: game.reward(arg,branch)
			if s.phase=="reward": return
			blessing_id = arg
			blessing_source = reward_positions.get(arg,Vector2(W/2,H/2))
			blessing_time = 0.85
			destination = 0
			treasure = -2
			tone = 3
		"end": game.ending(arg==1); tone = 3
	if teaching_goal and s.phase=="battle" and lesson_ready():
		lesson_note = CULT_LESSON[s.hero]
	if not menu and s.phase=="reward" and action in ["strike","cast","lane","offer","continue","invoke"]:
		reward_at = clock+finish_time-0.18
	if not menu and s.phase=="battle" and action in ["fight","learn","continue"]:
		clear_card_motion()
		lesson_note = ""
		if action!="fight": notice_until = 0
		lesson_since = clock
		start_deal()
	elif menu or s.phase!="battle":
		clear_card_motion()
	if not menu and not practice:
		resume = s.phase in ["battle","road","reward","choice"] or s.phase in Run.ENDINGS
		if action in ["craft","divine","hold","inherit","tide","attune","challenge","endless","curse","cast","exchange","way","cycle","trial","swap","reset_pack","deck_apply","loot","relic","undo","start","fight","lane","offer","boost","strike","reward","evolve","secret","end","learn","skip","invoke"]:
			game.save_run(save_path)
	if menu or s.phase!="battle":
		focus = -1
		pick = -1
	if sound_on:
		player.stream = tones[tone]
		player.play()
	else:
		player.stop()
	queue_redraw()

func label(t,x,y,fs=22,c=TEXT,limit=2000):
	if t is String and "@" in t:
		terms(t,x,y,minf(limit,W-24),fs*1.54,fs,c)
		return
	var sz = FONT.get_string_size(str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	if sz>limit: fs = maxi(10,int(fs*limit/sz))
	while fs>10 and FONT.get_string_size(str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>limit-1:
		fs -= 1
	var pos = Vector2(round(x-limit/2),round(y+(FONT.get_ascent(fs)-FONT.get_descent(fs))*0.5))
	if c!=NIGHT:
		draw_string(FONT,pos+Vector2(1,2),str(t),HORIZONTAL_ALIGNMENT_CENTER,limit,fs,Color("000000cf"))
	draw_string(FONT,pos,str(t),HORIZONTAL_ALIGNMENT_CENTER,limit,fs,c)

func text_width(t,fs):
	return FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x

func wrap_line(t,width,fs):
	var lines = []
	var line = ""
	for word in t.split(" "):
		var test = (line+" "+word).strip_edges()
		if line!="" and text_width(test,fs)>width:
			lines.append(line)
			line = word
		else: line = test
	lines.append(line)
	return lines

# A short last line is evened out by narrowing the paragraph, never by adding lines.
var wrap_cache = {}

func wrap_text(t,width,fs):
	var key = [t,width,fs]
	if wrap_cache.has(key): return wrap_cache[key]
	if wrap_cache.size()>500: wrap_cache.clear()
	var lines = []
	for paragraph in t.split("\n"):
		var best = wrap_line(paragraph,width,fs)
		var room = width
		while best.size()>1 and text_width(best[-1],fs)<width*0.4 and room>width*0.6:
			room -= width*0.03
			var tighter = wrap_line(paragraph,room,fs)
			if tighter.size()>best.size(): break
			best = tighter
		lines.append_array(best)
	wrap_cache[key] = lines
	return lines

func para(t,x,y,w,fs=21,c=TEXT):
	if "@" in t:
		terms(t,x,y,w,fs*3,fs,c)
		return
	var lines = wrap_text(t,w,fs)
	for i in lines.size():
		label(lines[i],x,y+(i-(lines.size()-1)*0.5)*fs*1.19,fs,c,w)

func hit(r, action, arg=0):
	if hand_angle!=0 and action=="card":
		buttons.append([r,action,arg,hand_angle])
		return r.has_point(pivot+(hover-pivot).rotated(-hand_angle))
	buttons.append([r,action,arg])
	return r.has_point(hover)

const TROPHIES = [14,15,2,2,3,5,6,8]
const TREASURE = ["", "Первому призванному за бой +1@Сила", "Вам +7@Лечение", "Всем новым существам +1@Жизнь", "+2@Руна к пробуждению", "+1@Мана в начале каждого боя", "Вам +9@Лечение", ""]
const BUTTON_SIGNS = {"practice":1,"book":4,"learn":0,"fight":1,"new":2,"start":2,"continue":1,"help":0,"legacy":7,"strike":1,"offer":6,"confirm_offer":6,"boost":5,"inspect":4,"pause":14}

# One line that may carry @stat tokens, without a leading badge.
func note_line(t,x,y,fs,col,width):
	if "@" in t: terms(t,x,y,width,fs*1.62,fs,col)
	else: label(t,x,y,fs,col,width)

func caption(icon,t,x,y,fs,col,width):
	if "@" in t:
		terms(t,x,y,width,fs*1.62,fs,col)
		return
	var radius = fs*0.79
	var room = width-radius*2.35
	var length = minf(room,FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x)
	badge(icon,Vector2(x-length/2-radius*0.26,y),radius)
	label(t,x+radius*1.17,y,fs,col,room)

func tip_target(key,area,message,priority=false):
	var over = area.has_point(hover)
	if priority: buttons.push_front([area,"tip",key])
	else: buttons.append([area,"tip",key])
	tip_targets[key] = [area,message]
	if over: hovered_tip = key
	return over or key==pinned_tip

func hint_bubble():
	tip_rect = Rect2()
	if not tip_targets.has(pinned_tip): pinned_tip = ""
	var key = hovered_tip if hovered_tip!="" else pinned_tip
	if not tip_targets.has(key): return
	var target = tip_targets[key][0]
	var msg = tip_targets[key][1]
	var fs = 28 if phone else 19
	var w = minf(W-46,FONT.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x+fs*2.0)
	var lines = 1
	var line = ""
	for word in msg.split(" "):
		var next = (line+" "+word).strip_edges()
		if FONT.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>w-24:
			lines += 1
			line = word
		else: line = next
	var h = fs*(lines*1.19+1)
	var x = clampf(target.get_center().x,w/2+18,W-w/2-18)
	var below = target.position.y<h+24
	var edge = target.end.y+13 if below else target.position.y-13
	if key.begins_with("inline_") and overlay=="" and not below:
		for other in tip_targets:
			if other.begins_with("inline_"): edge = minf(edge,tip_targets[other][0].position.y-13)
		if tip_targets.has("inline_ability"):
			edge = minf(edge,tip_targets.inline_ability[0].get_center().y-(83 if phone else 42))
	var y = edge+h*0.5 if below else edge-h*0.5
	var arrow = Vector2(target.get_center().x,edge)
	var color = Color(L.CULTS[chosen][2])
	tip_rect = Rect2(x-w/2,y-h/2,w,h)
	box(tip_rect,NIGHT,color,2)
	draw_colored_polygon(PackedVector2Array([arrow+Vector2(-10,0),arrow+Vector2(10,0),arrow+Vector2(0,-11 if below else 11)]),color)
	para(msg,x,y-1,w-24,fs,TEXT)

func attributes(x,y,price,strength,hp,fs,gap,key):
	for i in 3:
		var mid = x+(i-1)*gap
		var c = Vector2(mid-fs*0.67,y)
		var area = Rect2(mid-gap*0.48,y-fs,gap*0.96,2*fs)
		var hint = ["Мана нужна для призыва карты.","Сила определяет урон при атаке.","Когда жизнь падает до нуля, существо погибает."][i]
		if tip_target("stat%d_%d"%[key,i],area,hint):
			draw_arc(c,fs*0.77,0,TAU,32,GOLD,1.5,true)
		if i==0: gem(c.x,c.y,fs*0.56,BLUE)
		else: symbol("Сила" if i==1 else "Жизнь",c,fs*0.58,GOLD if i==1 else RED)
		label([price,strength,hp][i],mid+fs*0.58,y,fs,TEXT,gap-fs*1.2)

func chronicle(t,x,y,width,height,fs):
	var r = Rect2(x-width/2,y-height/2,width,height)
	var path = PackedVector2Array()
	for k in [1,-1]:
		for i in 61:
			var u = (i if k==1 else 60-i)/60.0
			path.append(Vector2(r.position.x+width*u,y-k*(height/2-3+sin(i*7.83*k)*2+sin(i*4.52)*2)))
	stain(path,NIGHT)
	for i in path.size(): path[i].y -= 4
	stain(path,STOCK)
	draw_colored_polygon(path,Color("f6efdf85"))
	for side in [-1,1]:
		var px = x+side*(width/2-11)
		draw_line(Vector2(px,y-height/2+8),Vector2(px,y+height/2-15),Color("80371a"),2,true)
		gem(px,y,6,SEAL)
	ink_lines(t,x,y-4,width-52,height-24,fs)

func ink_lines(t,x,y,width,height,fs,ink=NIGHT):
	if "@" in t:
		terms(t,x,y,width,height,fs,ink)
		return
	var lines = wrap_text(t,width,fs)
	while fs>13 and lines.size()*fs*1.17>height:
		fs -= 1
		lines = wrap_text(t,width,fs)
	for i in lines.size():
		var base = y+(i-(lines.size()-1)*0.5)*fs*1.17+(FONT.get_ascent(fs)-FONT.get_descent(fs))*0.5
		draw_string(FONT,Vector2(x-width/2,base),lines[i],HORIZONTAL_ALIGNMENT_CENTER,width,fs,ink)

# Primary is red and moves the game on. Picked marks the open tab or the chosen option.
func btn(t,x,y,w,action,arg=0,primary=false,enabled=true,h=50,picked=false):
	var r = Rect2(x-w/2,y-h/2,w,h)
	var over = enabled and hit(r,action,arg)
	var fs = (35 if primary else 31) if phone else (23 if primary else 20)
	if not phone and W>=1100 and h>=59: fs += 4
	if not phone and W>=1100 and h<59 and action in ["strike","undo","boost","confirm_offer","inspect"]: fs += 5
	var icon = BUTTON_SIGNS.get(action,-1)
	if action=="close" and t=="Продолжить": icon = 1
	if action=="sound": icon = 16 if sound_on else 17
	if action=="music": icon = 18 if music_on else 19
	if action=="reward": icon = 6 if arg<0 else 7
	if t=="Открыть книгу": icon = 0
	if action=="journal": icon = 15
	if action=="feats": icon = 14
	if action=="gallery" and arg==-1: icon = 4
	if action=="gift": icon = cult_badge(chosen)
	if action=="awakening": icon = 3
	if t=="Пропустить": icon = -1
	if action=="end": icon = 3 if arg==1 else 14
	if action=="exchange" and arg==1: icon = 4
	var room = w-FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	if room<h*(1.0 if action in ["sound","music"] else 1.24) or w<h*2.45: icon = -1
	var space = (room-(fs*1.95 if icon>=0 else 0.0))/h
	if not primary:
		var col = (TEXT if over else GOLD) if enabled else Color("ad9986")
		var face = r.grow(-3)
		var frame = cut(face,h*0.19)
		stain(cut(Rect2(face.position+Vector2(1,3),face.size),h*0.19),Color("050b16"))
		stain(frame,Color("354e6a") if over else (Color("4a2d1f") if picked else (INK if enabled else NIGHT)))
		rim(frame,GOLD if picked else (col if over else (LINE if enabled else Color("465467"))),2.6 if picked else 1.7)
		if icon>=0 and enabled: caption(icon,t,x,y,fs,col,w-h*0.61)
		else: label(t,x,y,fs,col,w-h*0.55)
		return
	gild(r,primary,enabled,over,space)
	var margin = h*1.56 if space>=1.6 else minf(w*0.28,h*0.75)
	if icon>=0 and enabled: caption(icon,t,x,y-1,fs,TEXT,w-margin)
	else: label(t,x,y-1,fs,TEXT if enabled else Color("ab9d94"),w-margin)

func tile(tex,n,r,cols=4,tint=Color.WHITE):
	var cell = tex.get_size()/Vector2(cols,2 if cols==3 else cols)
	var src = Vector2(n%cols,int(n/cols))*cell
	var crop = r.size*(minf(cell.x,cell.y)-12)/maxf(r.size.x,r.size.y)
	var offset = (cell-crop)/2
	if tex!=PRINTS and r.size.x>r.size.y*1.25: offset.y *= 0.46
	engraving(tex,Rect2(src+offset,crop),r,tint,0.27 if tex==PRINTS else 0.24)

const ALLIES = preload("res://art/allies.png")
const SPELLS = preload("res://art/spells.png")
const MAGIC = Color("c3adca")

func extra_art(tex,id):
	var cell = tex.get_size()/Vector2(4,3)
	var index = Run.cult(id,chosen)*2+Run.slot_of(id)%2
	return Rect2(Vector2(index%4,index/4)*cell,cell).grow(-5)

func card_figure(id,c,d,tint=Color.WHITE):
	var owner = Run.cult(id,chosen)
	var slot = Run.slot_of(id)
	if Run.legendary(id) or is_evolved(id):
		var rad = d*0.422
		var disk = oval(c,rad,rad)
		portrait(Rect2(c-Vector2.ONE*rad,Vector2.ONE*rad*2),disk,id,false,tint.a)
		rim(disk,GOLD,2)
		if is_evolved(id):
			draw_arc(c,rad*1.07,0,TAU,64,Color("ffe1ad"),1.4,true)
			star(c+Vector2.UP*rad,d*0.08,TEXT)
	elif card_sheet(id) and not Run.is_spell(id):
		# New creatures stand on the board as paper figures, like the older ones.
		var row = 3+owner if Run.is_extra(id) else owner-6
		var cell = CUTOUTS.get_size()/Vector2(6,12)
		var src = Rect2(Vector2(card_sheet(id)[1],row)*cell,cell)
		draw_texture_rect_region(CUTOUTS,Rect2(c-Vector2.ONE*d/2,Vector2.ONE*d),src,tint)
	elif card_sheet(id):
		var disk = oval(c,d*0.47,d*0.47)
		portrait(Rect2(c-Vector2.ONE*d/2,Vector2.ONE*d),disk,id,false,tint.a)
		rim(disk,Color(L.CULTS[owner][2]) if not Run.is_spell(id) else LINE,2)
	elif slot<4:
		figure(owner/3,4*(owner%3)+slot,c,d,tint)
	elif id==Run.SECRET:
		portrait(Rect2(c-Vector2.ONE*d/2,Vector2.ONE*d),oval(c,d*0.49,d*0.49),id,false,tint.a)
	elif Run.is_spell(id):
		var pts = oval(c,d*0.49,d*0.49)
		var src = extra_art(SPELLS,id)
		var uv = PackedVector2Array()
		for v in pts: uv.append((src.get_center()+(v-c)/d*src.size)/SPELLS.get_size())
		draw_colored_polygon(pts,tint,uv,SPELLS)
		rim(pts,LINE,2)
	else:
		draw_texture_rect_region(ALLIES,Rect2(c-Vector2.ONE*d/2,Vector2.ONE*d),extra_art(ALLIES,id),tint)

func mana_jewel(c,r,value):
	gem(c.x+1,c.y+3,r*1.15,NIGHT)
	var paper_tag = PackedVector2Array([c+Vector2.UP*r,c+Vector2.RIGHT*r,c+Vector2.DOWN*r,c+Vector2.LEFT*r])
	stain(paper_tag,STOCK)
	rim(paper_tag,TEXT,1.4)
	label(value,c.x,c.y-r*0.055,r*1.15,NIGHT)

func is_evolved(id):
	return not menu and overlay!="gallery" and not Run.is_spell(id) and game.evolved(id)

func card_data(id):
	if not menu or Run.is_extra(id) or Run.legendary(id): return game.card(id)
	return L.SECRET[chosen] if id==Run.SECRET else L.CARDS[chosen][id]

func ability_tag(id):
	if Run.legendary(id): return L.LEGENDS[id-Run.LEGEND][6]
	if id==Run.SECRET: return "Усиление"
	if Run.is_extra(id): return D.EXTRA_TAGS[Run.cult(id,chosen)][Run.extra_index(id)]
	return TAGS[Run.cult(id,chosen)][Run.slot_of(id)]

func beast(id,r,foe=false):
	var spell = not foe and Run.is_spell(id)
	var hue = Color(HALOS[id]) if foe else (MAGIC if spell else Color(L.CULTS[Run.cult(id,chosen)][2]))
	var d = minf(r.size.x,r.size.y)
	var path = cut(r,d*0.055)
	portrait(r,path,id,foe)
	rim(path,STOCK,clampf(d*0.031,2,6))
	rim(cut(r.grow(-2),d*0.048),Color(hue,0.7),1.25)

func card_plaque(r,id,y,h,size_name=0,rows=1):
	var color = MAGIC if Run.is_spell(id) else Color(L.CULTS[Run.cult(id,chosen)][2])
	var panel = Rect2(r.position.x+3,y-h/2,r.size.x-6,h)
	var shape = cut(panel,h*0.26)
	stain(shape,NIGHT.lerp(color,0.19))
	rim(shape,Color(color,0.76),1.5)
	var title = card_data(id)[0]
	if size_name==0: label(title,r.get_center().x,y,h*0.69,TEXT,r.size.x-24)
	else:
		var lines = wrap_line(title,r.size.x-18,size_name) if rows>1 else [title]
		for i in lines.size(): label(lines[i],r.get_center().x,y+(i-(lines.size()-1)*0.5)*size_name*1.02,size_name,TEXT,r.size.x-14)
	for side in [-1,1]:
		gem(r.get_center().x+side*(r.size.x/2-8),y,3.8,GOLD)

func _draw():
	text_row = 0
	tip_targets.clear()
	hovered_tip = ""
	W = minf(size.x,1440)
	phone = size.y>=1140
	H = minf(size.y-60,1440) if phone else minf(size.y,1320)
	origin = (size-Vector2(W,H))/2
	tall = H>W*1.18
	var stamp = str(page,chosen) if menu else str(s.phase,s.stage,s.has("event"),s.has("way"),s.has("draft"),s.depth)
	stamp += str(overlay,detail)
	if stamp!=scene_stamp:
		scene_stamp = stamp
		scene_age = clock
	var calm = menu or s.phase!="battle"
	var tint = Color("a6c4df")
	if not menu:
		match s.phase:
			"free","reward": tint = Color("ffe6a3")
			"sealed","choice": tint = Color("c2abff")
			"lost","awake": tint = Color("ff4344")
			"battle": tint = Color(L.CULTS[chosen][2])
			"road":
				if s.stage==2: tint = Color("90cdff")
				elif s.stage==4: tint = Color("ff5241")
	sky.material.set_shader_parameter("tint",tint)
	sky.material.set_shader_parameter("extent",size)
	sky.material.set_shader_parameter("ember",1.0 if calm else 0.24)
	binding(size,calm)
	draw_set_transform(origin)
	buttons.clear()
	if not menu and game.pending():
		if s.has("loot"): loot_draft()
		elif s.has("draft"): reliquary(true)
		elif s.has("event"): encounter()
		else: crossroads()
		control_icon("book",Vector2(52,48),30 if phone else 23)
		control_icon("pause",Vector2(W-52,48),30 if phone else 23)
	elif phone:
		mobile()
	elif menu:
		if page>=0: prologue()
		else: home()
	else:
		if s.phase in ["battle","road","reward"]: top()
		match s.phase:
			"road": road()
			"battle": battle()
			"reward": reward()
			_: ending()
	if not menu and s.phase=="battle" and overlay=="":
		crisis_border()
		if rite=="invoke" and rite_time>0: draw_god_power()
		draw_departures()
		if dragging>=0: moving_card()
	if finish_time>0 and not menu and s.phase!="battle":
		final_impact()
		buttons.clear()
		tip_targets.clear()
	if blessing_time>0 and not menu: blessing()
	if overlay!="":
		buttons.clear()
		tip_targets.clear()
		hovered_tip = ""
		draw_rect(Rect2(-origin,size),Color("060407ca"))
		if overlay in ["gift","book_gift"]: gift_popup()
		elif overlay=="way_result":
			var fs = 30 if phone else 22
			var w = minf(W-46,710)
			box(Rect2(W/2-w/2,H/2-fs*5,w,fs*10),INK,GOLD,2)
			ink_lines(way_result,W/2,H/2-fs*1.77,w-62,fs*4,fs*1.19,GOLD)
			btn("Продолжить",W/2,H/2+fs*2.35,w*0.76,"close",0,true,true,fs*3)
		elif overlay=="legacy": legacy_panel()
		elif overlay in ["grid","workshop"]: deck_grid()
		elif overlay=="craft": workshop_card()
		elif overlay=="battle_effects": battle_effects(detail)
		elif overlay in ["book","foe"]: archive()
		elif overlay=="journal": journal()
		elif overlay in ["gallery","feats"]: records()
		elif overlay=="beyond": beyond()
		elif overlay in ["pact","curses"]: curse_panel()
		elif overlay=="prepare": prepare_pack()
		elif overlay=="relics": reliquary(false)
		elif overlay=="sacrifice": sacrifice()
		elif overlay=="awakening": awakening_guide()
		else: popup()
	if clock-scene_age<0.16:
		draw_rect(Rect2(-origin,size),Color(0.06,0.03,0.02,0.26*(1-(clock-scene_age)/0.16)))
	hint_bubble()

func cover_weather(r):
	if page!=0: return
	var d = r.size.x
	for i in 26:
		var t = fposmod(clock*(0.045+0.009*(i%4))+i*0.618,1)
		var p = r.position+r.size*Vector2(0.13+0.74*fposmod(i*0.381,1)+0.03*sin(clock+i),0.19+t*0.76)
		gem(p.x,p.y,d*(0.002+i%3*0.001),Color(STOCK,0.73*sin(PI*t)))
	var flight = fmod(clock,15)/6
	if flight<1:
		for i in 3:
			var bird = r.position+r.size*Vector2(0.1+flight*0.63+0.04*i,0.28-flight*0.18+0.034*i)
			for k in [-1,1]:
				var wing = bird+Vector2(k,-0.46)*d*0.016
				draw_line(bird,wing,INK,2.4,true)
				draw_line(wing,wing+Vector2(k,sin(clock*7+i))*d*0.018,INK,2,true)

func cult_light(r,i):
	if chosen!=i: return
	var hue = Color(L.CULTS[i][2])
	glow(r.get_center(),r.size.y*0.8,hue,0.43)
	rim(arch(r.grow(3),0.24),Color(hue,0.75+0.24*sin(clock*3)),3)

const INK_RED = Color("761e14")

func codex(r):
	stain(cut(r,17),INK)
	for i in 4:
		var leaf = cut(r.grow(-3-i*3),16)
		stain(leaf,Color("c4c6c8"))
		rim(leaf,NIGHT,1.5)
	var paper = r.grow(-13)
	stain(cut(paper,20),STOCK)
	draw_colored_polygon(cut(paper,20),Color("eee5d7a6"))
	rim(cut(paper.grow(-9),15),Color("816d65"),1.4)
	var spine = paper.position.x+(7 if phone else paper.size.x*0.405)
	var dark = Color("48220cb0")
	var clear = Color("48220c00")
	for side in [-1,1]:
		var x = paper.get_center().x+side*(paper.size.x/2-9)
		if side>0 or not phone:
			wash(Rect2(spine-48 if side<0 else spine,paper.position.y,48,paper.size.y),clear if side<0 else dark,dark if side<0 else clear,true)
		for edge in [-1,1]:
			var y = r.get_center().y+edge*(paper.size.y/2-32)
			gem(x,y,7,INK_RED)
	var corner = paper.position+Vector2(53,0)
	var ribbon = PackedVector2Array([corner,corner+Vector2(38,0),corner+Vector2(38,86),corner+Vector2(19,67),corner+Vector2(0,86)])
	stain(ribbon,INK_RED)
	gem(corner.x+19,corner.y+32,9,GOLD)

func paper_link(t,x,y,w,action,arg=0,enabled=true):
	var over = enabled and hit(Rect2(x-w/2,y-(42 if phone else 30),w,84 if phone else 60),action,arg)
	var fs = 31 if phone else 21
	var color = INK_RED if enabled else Color("8c7057")
	ink_lines(t,x,y,w-12,fs*1.35,fs,color)
	if enabled:
		var dx = minf(w*0.45,FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x*0.51)
		draw_line(Vector2(x-dx,y+fs*0.72),Vector2(x+dx,y+fs*0.72),color,3 if over else 1,true)

const VOWS = preload("res://art/vows2.png")
const VOWS3 = preload("res://art/vows3.png")
const DECKS = [preload("res://art/deck0.png"),preload("res://art/deck1.png"),preload("res://art/deck2.png"),
	preload("res://art/deck3.png"),preload("res://art/deck4.png"),preload("res://art/deck5.png"),
	preload("res://art/deck6.png"),preload("res://art/deck7.png"),preload("res://art/deck8.png")]
const BASES = [preload("res://art/base6.png"),preload("res://art/base7.png"),preload("res://art/base8.png")]
# Cut-out figures of the creatures above: rows base6-8 then deck0-8, six columns.
const CUTOUTS = preload("res://art/figures9.png")

static func cult_badge(i):
	return i+8 if i<6 else 20+i-6

# The cult's portrait on the choice screen. The later cults live in their own sheet.
func cult_print(i,r,side):
	if i<6: full_print(VOWS,i,3,r,side)
	else: full_print(VOWS3,i-6,3,r,side)

func awake_print(i,r,side):
	if i<6: full_print(OMENS,i,3,r,side)
	else: full_print(VOWS3,i-3,3,r,side)

# Extra cards and the later cults draw from 3x3 sheets: [texture, cell] or [] for older art.
func card_sheet(id):
	if id==null or Run.legendary(id): return []
	var owner = Run.cult(id,chosen)
	if Run.is_extra(id): return [DECKS[owner],Run.extra_index(id)]
	if owner>=6: return [BASES[owner-6],Run.slot_of(id)]
	return []
const OMENS = preload("res://art/omens.png")
const FATES = preload("res://art/fates.png")
const TABLEAUX = preload("res://art/tableaux.png")

# Crop within a single atlas cell. Keep the horizon stable on wide displays.
func paper_crop(src,target_size,vertical_anchor):
	var crop = target_size*minf(src.size.x/target_size.x,src.size.y/target_size.y)
	return Rect2(src.position+(src.size-crop)*Vector2(0.5,vertical_anchor),crop)

func print_cell(tex,n,cols,r,tint=Color.WHITE):
	var cell = tex.get_size()/Vector2(cols,2)
	var src = Rect2(Vector2(n%cols,n/cols)*cell,cell).grow(-5)
	var anchor = 0.09 if tex in [VOWS,VOWS3,OMENS,TABLEAUX] else 0.32
	draw_texture_rect_region(tex,r,paper_crop(src,r.size,anchor),tint)

func wash(r,a,b,horizontal=false):
	var pts = PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	draw_polygon(pts,PackedColorArray([a,b,b,a] if horizontal else [a,a,b,b]))

func full_print(tex,id,cols,r,side):
	var shade = NIGHT
	draw_rect(Rect2(-origin,size),shade)
	print_cell(tex,id,cols,r)
	if side:
		wash(Rect2(r.end.x-r.size.x*0.33,r.position.y,r.size.x*0.33+1,r.size.y),Color(shade,0),shade,true)
	else:
		wash(Rect2(r.position.x,r.end.y-r.size.y*0.34,r.size.x,r.size.y*0.34+1),Color(shade,0),shade)

func home():
	var side = W>=H*0.86 and not phone
	var hue = Color(L.CULTS[chosen][2])
	var panel = clampf(W*0.52,405,704) if side else W
	var fs = 31 if phone else (25 if panel>535 else 20)
	var x = W-panel/2 if side else W/2
	var h = minf(H-26,822) if side else minf(H-105,clampf(H*0.68,757,868) if phone else 660)
	var y = (H-h)/2 if side else H-h-12
	var w = panel-44
	var art = Rect2(-origin.x,-origin.y,W-panel*0.87+origin.x,size.y) if side else Rect2(-origin.x,-origin.y,size.x,y+origin.y+h*0.15)
	cult_print(chosen,art,side)
	if side:
		draw_line(Vector2(W-panel+8,y+30),Vector2(W-panel+8,y+h-30),LINE,1,true)
		star(Vector2(W-panel+8,H/2),10,GOLD)
	glow(Vector2(x,y+h*0.14),w*0.6,hue,0.13)
	label(L.CULTS[chosen][0],x,y+h*0.063,fs*1.94,TEXT,w-12)
	label(L.CULTS[chosen][3],x,y+h*0.133,fs,hue,w-20)
	var count = L.CULTS.size()
	var gap = w/float(count)
	for i in count:
		var point = Vector2(x+gap*(i-(count-1)*0.5),y+h*0.232)
		var radius = minf(gap*0.41,h*0.052)
		var target = Vector2(gap*0.96,minf(gap*0.96,h*0.151))
		var over = hit(Rect2(point-target/2,target),"hero",i)
		var ink = Color(L.CULTS[i][2])
		if i==chosen or over:
			glow(point,radius*1.65,ink,0.78)
			draw_arc(point,radius+4,0,TAU,48,ink,3,true)
			gem(point.x,point.y+radius+7,6,ink)
		badge(cult_badge(i),point,radius*(1.0 if chosen==i else 0.84))
	cult_gift(Rect2(x-w/2,y+h*0.316,w,h*0.285),fs,hue)
	for i in 4:
		var cy = y+h*(0.662 if i<2 else 0.77)
		var cx = x+(i%2-0.5)*w*0.509
		btn(["Карты","Пример в бою","Пробуждение","Летопись"][i],cx,cy,w*0.5,["book","gift","awakening","journal"][i],0,false,true,h*0.099)
	btn("Принять завет",x,y+h*0.909,w,"new",0,true,true,h*0.132)
	var back_w = minf(art.size.x-32,fs*8.15)
	btn("К обложке",20+back_w/2,fs*1.93,back_w,"page",0,false,true,fs*2.7)

func encounter():
	var side = W>1000
	var fire = s.event[2]==0 and s.hp<24
	var w = minf(W*0.58,766) if side else W
	var x = W-w/2
	var fs = 30 if phone else (24 if side else 22)
	var height = minf(H-26,800) if side else minf(H-118,clampf(H*0.69,780,882) if phone else 634)
	var y = (H-height)*0.5 if side else H-height-10
	var art = Rect2(-origin.x,-origin.y,W-w*0.88+origin.x,size.y) if side else Rect2(-origin.x,-origin.y,size.x,y+origin.y+height*0.11)
	full_print(TABLEAUX,int(fire),2,art,side)
	var width = minf(w-48,height*0.96)
	var gap = width*0.258
	var cy = y+height*0.414
	var h = height*0.354
	var cw = minf(width*0.398,h*0.834)
	var foot = y+height*0.927
	var title_y = y+height*0.063
	label("Легендарный гость" if Run.legendary(s.event[1]) else ("Угли очага" if fire else "Лавка заклинателя"),x,title_y,fs*1.51,TEXT,width-65)
	rule(x,y+height*0.109,width*0.8)
	for i in 2:
		var cx = x+(i*2-1)*gap
		var left = i==0
		var amount = game.pack().count(s.event[i])
		var col = RED if left else GREEN
		label("Отдаёте 1 карту" if left else "Получаете 1 карту",cx,y+height*0.153,fs,col,width*0.465)
		var count = amount+(-1 if left else 1)
		var hint = "В колоде останется %d"%count if left else "В колоде станет %d"%count
		if count==0: hint = "Уйдёт последняя копия"
		elif not left and amount==0: hint = "Новая карта в колоде"
		label(hint,cx,y+height*0.206,fs-3,TEXT,width*0.467)
		btn("Другую из колоды" if left else "Другую из лавки",cx,y+height*0.655,width*0.474,"cycle",i,false,true,height*0.096)
	for i in 2:
		var id = s.event[i]
		var a = game.card(id)
		var p = Vector2(x+(i*2-1)*gap,cy)
		var r = Rect2(p-Vector2(cw,h)/2,Vector2(cw,h))
		if i==0: trade_rect = r
		else:
			trade_target = r
			if gesture_kind=="trade": glow(p,h*0.78,GOLD,0.88 if r.has_point(trade_pointer) else 0.4)
		hit(r,"inspect",id)
		stain(cut(Rect2(r.position+Vector2(7,11),r.size),12),Color("000000af"))
		box(r,INK,GOLD,2)
		var pic = r.grow(-6)
		pic.size.y -= fs*3.1
		beast(id,pic)
		card_plaque(r,id,r.end.y-fs*2.28,fs*1.43)
		var st = [a[2]+game.level_of(id),a[3]+game.level_of(id)+int(3 in s.history)]
		stat_pair(p.x,r.end.y-fs*0.9,st[0]+game.extra_attack(),st[1],fs)
		mana_jewel(r.position+Vector2.ONE*fs*1.21,fs*1.09,a[1])
	var mid = Vector2(x,cy)
	draw_circle(mid,width*0.046,INK)
	draw_arc(mid,width*0.046,0,TAU,36,LINE,2,true)
	label("→",x,cy,fs*1.52,GOLD,width*0.081)
	var bonus = "%d@Жизнь → %d"%[s.hp,mini(24,s.hp+4)] if fire else "+1@Мана в начале следующего боя"
	var band_rect = Rect2(x-width/2,y+height*0.72,width,height*0.105)
	box(band_rect,Color("16211a"),Color(GREEN,0.56))
	caption(2 if fire else 5,"За обмен · "+bonus,x,band_rect.get_center().y,fs-1,GREEN,width-32)
	btn("Мимо",x-width*0.372,foot,width*0.235,"exchange",0,false,true,height*0.12)
	btn("Мастерская",x-width*0.066,foot,width*0.354,"workshop",0,false,true,height*0.12)
	btn("Обменять",x+width*0.31,foot,width*0.353,"exchange",1,true,true,height*0.12)

	if gesture_kind=="trade" and trade_pointer.distance_to(gesture_start)>24:
		glow(trade_pointer,103,GOLD,0.48)
		card_figure(s.event[0],trade_pointer,143)

func gift_mark(id,c,r,color):
	draw_arc(c,r+3,0,TAU,40,color,1.2,true)
	if id is int: badge(id,c,r)
	else:
		draw_circle(c,r,Color.BLACK)
		symbol(id,c,r*0.77,color)

func cult_gift(rect,fs,hue):
	var gift = L.GIFTS[chosen]
	var x = rect.get_center().x
	var y = rect.position.y
	var h = rect.size.y
	var w = rect.size.x
	var pad = minf(fs,w*0.044)
	box(rect,Color(INK,0.97),hue,1.6)
	var level = gift[1]
	var difficulty = ["Легко","Средне","Сложно"][level-1]
	var dw = minf(w*0.31,fs*6.2)
	var dx = rect.end.x-pad-dw/2
	var cy = y+h*0.163
	var tag = Rect2(dx-dw/2,cy-h*0.098,dw,h*0.196)
	var hot = tip_target("difficulty",tag,"Сложность игры за этот культ · "+difficulty)
	var frame = cut(tag,h*0.039)
	stain(frame,hue.darkened(0.71))
	rim(frame,TEXT if hot else Color(hue,0.64),1.2)
	for j in 3:
		gem(tag.position.x+dw*(0.105+j*0.104),cy,dw*0.046,hue if j<level else Color("534449"))
	label(difficulty,dx+dw*0.154,cy,fs*0.86,TEXT,dw*0.59)
	var heading = w-2*pad-dw-fs*0.47
	label("Дар · "+gift[0],rect.position.x+pad+heading/2,cy,fs*1.17,GOLD,heading)
	rule(x,y+h*0.304,w-2.6*pad)
	var size_text = minf(h*0.135,fs)
	var radius = minf(h*0.074,fs*0.62)
	for i in 3:
		var step = gift[i+2]
		var row_y = y+h*(0.429+i*0.201)
		var center = Vector2(rect.position.x+pad+radius,row_y)
		var target = Rect2(center-Vector2.ONE*h*0.1,Vector2.ONE*h*0.2)
		var active = tip_target("gift%d"%i,target,step[2])
		var col = GOLD if i==0 else hue
		if active: glow(center,radius*1.7,col,0.65)
		gift_mark(step[0],center,radius,col)
		var left = center.x+radius+pad*0.69
		var text_width = rect.end.x-pad-left
		var line = L.GIFT_LINES[chosen][i]
		battle_line("cult%d"%i,line,left+text_width/2,row_y,text_width,h*0.194,size_text,hue if i==0 else TEXT,true)

func gift_popup():
	var x = W/2
	var y = H/2
	var h = 1016 if phone else 640
	var w = 670 if phone else minf(W-36,784)
	var gift = L.GIFTS[chosen]
	var hue = Color(L.CULTS[chosen][2])
	box(Rect2(x-w/2,y-h/2,w,h),INK,hue,2)
	caption(cult_badge(chosen),gift[0],x,y-h*0.42,43 if phone else 32,hue,w-60)
	var segment = fmod(gift_time*0.58,3.0)
	var step = int(segment)
	var progress = fmod(segment,1.0)
	var c = Vector2(x,y-h*0.222)
	var d = h*0.214
	var mark = gift[2+step]
	var alpha = 1.0
	if chosen==0: alpha = clampf(absf(segment-1)*1.6,0.07,1)
	if chosen==1: alpha = clampf(1-segment,0.08,1)
	if chosen==3:
		for side in [-1,1]:
			var ally = c+Vector2(side*d*0.92,0)
			figure(1,2 if side<0 else 1,ally,d*0.85)
			if step>0: label("+1",ally.x,ally.y+d*0.29,d*0.24,GOLD)
	sigil(c,d*0.53,Color(hue,0.49))
	glow(c,d*0.88,hue,0.3+0.28*sin(progress*PI))
	cult_figure(int(chosen==5),c,d,Color(Color.WHITE,alpha))
	var at = c+Vector2(d*0.41,d*(0.24-progress*0.3))
	gift_mark(mark[0],at,d*0.194,hue)
	if mark[1]!="": label(mark[1],at.x,at.y+d*0.23,d*0.226,TEXT)
	battle_line("example",L.GIFT_LINES[chosen][step],x,y-h*0.353,w-54,h*0.057,29 if phone else 21,GOLD)
	ink_lines(L.CULTS[chosen][4],x,y-h*0.025,w-68,h*0.156,30 if phone else 20,TEXT)
	caption(1,"Пример в бою",x,y+h*0.105,32 if phone else 21,GOLD,w-70)
	chronicle(gift[5],x,y+h*0.267,w-56,h*0.225,29 if phone else 20)
	btn("К картам" if overlay=="book_gift" else "К выбору культа",x,y+h*0.435,w*0.79,"return_gift",0,false,true,92 if phone else 56)

func hero_health(x,y,scale_factor):
	var c = Vector2(x,y-8*scale_factor)
	hero_center = c
	var radius = 54*scale_factor
	var fraction = float(s.hp)/Run.MAX_HP
	var edge = RED if fraction<=0.25 else GOLD
	var risk = game.exposed_damage()
	if fraction<=0.25: glow(c,radius*1.72,RED,0.5+0.38*pow(sin(clock*4),6))
	var pts = oval(c,radius,radius)
	var uv = PackedVector2Array()
	for v in pts:
		if s.legacy[0]!=Run.Leader.WANDERER:
			uv.append((Vector2(2.5,2.38)+(v-c)*0.334/radius)/4)
			continue
		var eye_line = Vector2(0.5,0.4)
		var zoom = 0.36
		uv.append((Vector2(chosen%3,chosen/3)+eye_line+(v-c)*zoom/radius)/Vector2(3,2))
	draw_circle(c,radius+4,INK)
	var avatar = VOWS
	if s.legacy[0]!=Run.Leader.WANDERER: avatar = ALT_FOES if s.legacy[0]==Run.Leader.AGATHA else SPIRITS
	draw_colored_polygon(pts,Color.WHITE,uv,avatar)
	rim(pts,edge,2.4)
	draw_arc(c,radius+4,0,TAU,64,LINE,1.3,true)
	var bar = Rect2(Vector2(x,y+47*scale_factor)-Vector2(76,6)*scale_factor,Vector2(152,12)*scale_factor)
	stain(cut(bar,5),Color("2c1015"))
	var fill = bar.grow(-1)
	fill.size.x *= clampf(fraction,0,1)
	if fill.size.x>0: stain(cut(fill,minf(4,fill.size.x/3)),Color("af4033"))
	rim(cut(bar,5),LINE,1.6)
	health_seal(c+Vector2(49,24)*scale_factor,33*scale_factor)
	var forecast_pos = c+Vector2(-83,4)*scale_factor
	if impact_time>0.45: return
	if impact_time>0 and suffered:
		floating(forecast_pos,"−%d"%suffered,1-impact_time/0.45,roundi(34*scale_factor),RED)
	elif not risk:
		draw_circle(forecast_pos,21*scale_factor,INK)
		symbol("Защита",forecast_pos,16*scale_factor,GREEN)
	elif risk:
		var tag = Rect2(forecast_pos-Vector2(37,21)*scale_factor,Vector2(74,42)*scale_factor)
		stain(clasp(tag),Color("961b13"))
		label("−%d"%risk,forecast_pos.x,forecast_pos.y,roundi(30*scale_factor),TEXT,tag.size.x-12)
		var loss = fill
		loss.size.x = minf(fill.size.x,(bar.size.x-4)*risk/Run.MAX_HP)
		loss.position.x = fill.end.x-loss.size.x
		draw_rect(loss,Color(1,0.7,0.42,0.24+0.16*sin(clock*4)))

	if not s.get("guide",false) and impact_time<=0:
		var msg = "В ответ вы потеряете %d жизни. Останется %d."%[risk,maxi(0,s.hp-risk)] if risk else "В этом ходу вы не получите урона."
		tip_target("forecast",Rect2(c-Vector2(114,48)*scale_factor,Vector2(200,121)*scale_factor),"Жизнь героя · %d из %d. "%[s.hp,Run.MAX_HP]+msg)

var held = []
var down_at = 0.0
var held_area = Rect2()
var held_from = Vector2.ZERO
var mana_seen = -1
var mana_before = 0
var mana_tick = 0.0
const ACTION_HINTS = {
	"book":"Вся колода. Нажмите карту, чтобы увидеть её способности и историю.",
	"pause":"Открыть меню и настройки звука.",
	"undo":"Отменить последнее действие этого хода.",
	"strike":"Атаковать и завершить ход. Число показывает общий урон врагу.",
	"help":"Открыть правила боя.",
	"music":"Включить или выключить музыку."
}

func press_icon(p):
	held = []
	if blessing_time>0 or (pinned_tip!="" and tip_rect.has_point(p)): return false
	for b in buttons:
		var local = p
		if b.size()>3: local = b[0].get_center()+(p-b[0].get_center()).rotated(-b[3])
		if not b[0].has_point(local): continue
		if not ACTION_HINTS.has(b[1]) and b[1] not in ["card","lane","treasure","swap","deck_add","loot"]: return false
		if b[1]=="loot" and b[2]<0: return false
		if b[1]=="lane" and not s.field[b[2]]: return false
		if b[1]=="treasure" and b[2]<0: return false
		if s.get("guide",false) and not menu and b[1]!="card": return false
		held = b
		down_at = clock
		held_area = b[0]
		held_from = p
		return true
	return false

func hold_info():
	var b = held
	held = []
	if b[1]=="card": activate("inspect",s.hand[b[2]])
	elif b[1]=="lane": activate("inspect",s.field[b[2]].id)
	elif b[1]=="treasure": activate("inspect",b[2])
	elif b[1] in ["swap","deck_add","loot"]:
		activate("inspect",b[2])
	else: activate("tip","control_"+b[1])

func control_hint(action,r):
	var key = "control_"+action
	tip_targets[key] = [r,ACTION_HINTS[action]]
	if r.has_point(hover): hovered_tip = key

func control_icon(action,c,r):
	var area = Rect2(c-Vector2.ONE*r*1.3,Vector2.ONE*r*2.6)
	var over = hit(area,action)
	control_hint(action,area)
	var col = TEXT if over else GOLD
	draw_circle(c,r+2,INK)
	draw_circle(c,r,Color("3a2216"))
	draw_circle(c,r*0.88,Color("190e0c"))
	draw_arc(c,r,0,TAU,48,col,2,true)
	if action=="book":
		for i in 3:
			var a = Rect2(c+Vector2(-0.56+0.15*i,-0.47-0.09*i)*r,Vector2(0.82,1.05)*r)
			stain(cut(a,3),INK)
			rim(cut(a,3),col,1.8)
			if i==2: star(a.get_center(),r*0.28,col)
	elif action=="pause":
		for i in 8:
			var v = Vector2.from_angle(i*PI/4)*r
			draw_line(c+v*0.44,c+v*0.71,col,r*0.24,true)
		draw_circle(c,r*0.57,col)
		draw_circle(c,r*0.31,INK)
	elif action=="music": badge(18 if music_on else 19,c,r*0.88)
	elif action=="undo":
		draw_arc(c+Vector2(0,0.12*r),r*0.48,-PI/2,PI*0.78,28,col,4,true)
		draw_colored_polygon(PackedVector2Array([c+r*Vector2(-0.68,-0.36),c+r*Vector2(0.07,-0.78),c+r*Vector2(0.07,0.06)]),col)
	else: label("?",c.x,c.y,int(r*1.44),col)

func attack_button(x,y,w,h):
	var r = Rect2(x-w/2,y-h/2,w,h)
	var over = hit(r,"strike")
	control_hint("strike",r)
	var damage = game.damage()
	if damage>=s.enemy:
		glow(r.get_center(),w*0.62,GOLD,0.55+0.23*sin(clock*4))
	var c = Vector2(x,y)
	var radius = h*(0.59 if over else 0.56)
	glow(c,radius*1.6,RED,0.46)
	for side in [-1,1]:
		var end = x+side*w*0.44
		draw_line(c,Vector2(end,y),GOLD,2,true)
		gem(end,y,h*0.11,GOLD)
	draw_circle(c,radius+4,Color("250b08"))
	draw_circle(c,radius,SEAL)
	draw_arc(c,radius,0,TAU,60,GOLD,2.4,true)
	draw_arc(c,radius*0.89,0,TAU,60,LINE,2,true)
	badge(1,c-Vector2(0,radius*0.36),radius*0.5)
	label(damage,x,y+radius*0.4,int(radius*0.77),TEXT,radius*1.34)

func mana_crystals(x,y,width):
	if mana_seen!=s.mana:
		mana_before = mana_seen
		mana_seen = s.mana
		mana_tick = clock
	var n = maxi(3+int(s.tide==Run.Tide.FLOOD)+int(Run.Curse.DEBT in s.curses)+int(s.faith>=8)+int(s.turn==1 and 5 in s.history),s.mana)
	var step = width/n
	var r = minf(step*0.52,39 if phone else 30)
	if n>5:
		var fs = 35 if phone else 25
		stat_icon("Мана",Vector2(x-fs*0.9,y),fs*0.72,BLUE)
		label(s.mana,x+fs*0.6,y,fs+4,TEXT,fs*1.6)
		tip_target("mana",Rect2(x-width/2,y-fs,width,fs*2),"Мана · %d. В начале хода запас обновится."%s.mana)
		return
	for i in n:
		var c = Vector2(x+(i-(n-1)*0.5)*step,y)
		var lit = i<s.mana
		var anim = clampf((clock-mana_tick)*4,0,1)
		var k = lerpf(float(i<mana_before),float(lit),anim)
		var top_v = c+Vector2.UP*r
		var left = c+Vector2.LEFT*r*0.74
		var right = c+Vector2.RIGHT*r*0.74
		var low = c+Vector2.DOWN*r
		var edge = PackedVector2Array([top_v,right,low,left])
		var mid = c+Vector2(-0.13,-0.16)*r
		if k>0: glow(c,r*1.42,BLUE,0.48*k)
		for j in 4:
			var ink = Color(["86b3cb","456b87","30455c","cedde1"][j])
			draw_colored_polygon(PackedVector2Array([edge[j],edge[(j+1)%4],mid]),Color("1a1f2c").lerp(ink,k))
		rim(edge,LINE.lerp(TEXT,k),1.8)
		if k>0: star(mid,r*(0.23+0.06*sin(clock*3+i)),Color(Color.WHITE,k))
	if not s.get("guide",false):
		tip_target("mana",Rect2(x-width/2,y-r-10,width,2*r+20),"Мана · %d. Один кристалл даёт 1 ману. "%s.mana+("Часы сохранят до 2 маны на следующий ход." if game.has_relic(Run.Relic.HOURGLASS) else "В начале хода запас обновится."))

func rune_eye(c,r,count,eye_only=false):
	var red = Color("cd6d51")
	var level = count/8.0
	var h = r*(0.16+level*0.57)
	for j in (0 if eye_only else 8):
		var side = -1 if j<4 else 1
		var n = 3-j if j<4 else j-4
		var pos = c+Vector2(side*(1.71+n*0.86),0.11*n-0.14)*r
		var col = red if j<count else Color("ad895b")
		if j<count: glow(pos,r*0.86,red,0.65)
		var d = r*0.43
		draw_line(pos-Vector2(0,d),pos+Vector2(0,d),col,2.4,true)
		for k in [-1,1]:
			var v = Vector2(k,0)*d*0.65
			var a = -1 if j%2==0 else 1
			var b = 0 if j%4<2 else -a
			draw_polyline(PackedVector2Array([pos+Vector2(0,d*a),pos+v,pos+Vector2(0,d*b)]),col,2.2,true)
		if j<count: gem(pos.x,pos.y,d*0.38,TEXT)
	for k in [-1,1]:
		var lid = PackedVector2Array()
		for j in 25:
			var t = j/12.0-1
			lid.append(c+Vector2(t*r*1.17,k*h*(1-t*t)))
		draw_polyline(lid,GOLD,2.8,true)
		for j in range(-2,3):
			var p = c+Vector2(j*r*0.36,k*h*(1-j*j*0.09))
			draw_line(p,p+Vector2(j*0.09,k*0.26)*r,LINE,2,true)
	if count:
		glow(c,r*1.3,red,level*0.65)
		draw_circle(c,h*0.88,red)
		draw_colored_polygon(oval(c,h*0.26,h*0.8),INK)
		draw_arc(c,h*0.8,PI,TAU,32,GOLD,2,true)
		draw_circle(c-Vector2.ONE*h*0.38,h*0.15,TEXT)

var preview_runes = 1

const FULL_RUNES = "Каждый ход +1@Мана. Враги бьют ещё на 1 сильнее."
const RUNE_EFFECTS = {
	0: "Победите в пяти боях без единой руны, чтобы открыть особый финал. Избегайте жертв и наград с рунами.",
	1: "Жертва обычно даёт 1@Мана, наносит 2@Урон и зажигает 1@Руна. Победа над Жрецом солнца даёт 2@Руна. Руны сохраняются между боями.",
	3: "Жертвы сильнее, но стоят здоровья. Обычно за 2@Жизнь вы получаете 2@Мана и наносите 5@Урон. Третья чаша отменяет плату за каждый третий обряд.",
	4: "Каждому союзнику +1@Сила. Три союзника нанесут на 3 урона больше. Со следующего хода каждый удар врага тоже сильнее на 1.",
	8: FULL_RUNES+" После пятой победы пробуждение даст второй дар за бой, отказ даст +2 маны в начале боя."
}

const GOD_PROMISES = [
	"Нема обещает вернуть умерших домой.",
	"Рагор обещает положить конец зиме.",
	"Ива обещает залечить раны земли.",
	"Вей обещает мир, где никто не ошибается.",
	"Мора обещает вернуть дыхание больным.",
	"Аур обещает вернуть солнце.",
	"Ольм обещает каждому его звезду.",
	"Горн обещает людям тела, которые не устают.",
	"Сангвина обещает вечную ночь без смерти."
]

func awakening_guide():
	buttons.clear()
	tip_targets.clear()
	hovered_tip = ""
	var x = W/2
	var fs = 31 if phone else 22
	var w = minf(W-36,686 if phone else 840)
	var h = minf(H-32,1060 if phone else 668)
	var y = (H-h)/2
	var paper_rect = Rect2(x-w/2,y,w,h)
	box(paper_rect,NIGHT,GOLD,2)
	var hero = chosen if menu else s.hero
	var gift = preview_runes==8
	var in_battle = gift and not menu and s.phase=="battle" and s.faith==8
	var subtitle = L.CULTS[hero][3] if menu or gift else "Зажжено  ·  %d@Руна из 8"%s.faith
	label(L.GOD_POWERS[hero][0] if gift else "Пробуждение бога",x,y+h*0.072,fs*1.48,GOLD,w-54)
	label(subtitle,x,y+h*0.143,fs,Color(L.CULTS[hero][2]),w-62)
	var c = Vector2(x,y+h*0.26)
	var r = minf(w/11.6,h*0.078)
	glow(c,r*2.35,RED,0.17+0.07*sin(clock*2))
	rune_eye(c,r,preview_runes)
	var intro = "8 рун откроют дар бога. Для шестого боя в том же забеге победите хотя бы одного врага с меткой «Элита» на развилке."
	if gift: intro = L.GOD_POWERS[hero][1]
	ink_lines(intro,x,y+h*0.406,w-68,h*0.166,fs,TEXT)
	var uses = "8 рун · бесплатно один раз за бой"
	if not menu and game.god_limit()==2:
		uses = "Дважды за бой · в разные ходы"
		if in_battle: uses = "Осталось %d из 2 · раз за ход"%game.god_left()
	label(uses if gift else "Сравните эффекты · выберите число рун",x,y+h*0.519,fs-2,GOLD,w-62)
	var levels = RUNE_EFFECTS.keys()
	var step = w*0.17
	var rad = fs*1.24
	for i in levels.size():
		var n = levels[i]
		var point = Vector2(x+(i-2)*step,y+h*0.602)
		var on = n==preview_runes
		var over = hit(Rect2(point-Vector2(step*0.48,rad*1.27),Vector2(step*0.96,rad*2.54)),"preview",n)
		if on or over: glow(point,rad*1.6,RED,0.54)
		draw_circle(point,rad,SEAL if on else INK)
		draw_arc(point,rad,0,TAU,48,GOLD if on or over else LINE,2,true)
		if on: draw_arc(point,rad-5,0,TAU,48,GOLD,1,true)
		label(n,point.x,point.y,fs*1.27,TEXT if on else GOLD)
	var description = RUNE_EFFECTS[preview_runes]
	var available = false
	if in_battle:
		var effect = game.god_power()
		available = effect.reason.is_empty()
		description = (effect.result if available else effect.reason)+"\n"+(FULL_RUNES if s.has("epilogue") else description)
	elif gift:
		description = GOD_PROMISES[hero]+" "+description
	chronicle(description,x,y+h*0.765,w-50,h*0.204,fs-1)
	if available:
		btn("Назад",x-w*0.274,y+h*0.93,w*0.354,"close",0,false,true,fs*2.78)
		btn("Применить дар",x+w*0.184,y+h*0.93,w*0.54,"invoke",0,true,true,fs*2.78)
	else:
		btn("Понятно",x,y+h*0.93,w*0.72,"close",0,false,true,fs*2.78)

func health_seal(c,r):
	draw_circle(c,r+3,INK)
	draw_circle(c,r,Color("560c16"))
	draw_circle(c,r*0.86,Color("ac1f24"))
	draw_arc(c,r,0,TAU,48,GOLD,2,true)
	draw_arc(c,r*0.87,PI,TAU,24,Color("ff8970"),2,true)
	if s.hp<=6:
		for k in [-1,1]:
			var p = c+Vector2(k*0.65,-0.73)*r
			draw_polyline(PackedVector2Array([p,p+Vector2(-k*0.17,0.26)*r,p+Vector2(k*0.08,0.42)*r,p+Vector2(-k*0.07,0.59)*r]),INK,2.4,true)
	label(maxi(0,s.hp),c.x,c.y-1,int(r*1.21),TEXT,r*1.75)

func chapter_name():
	if s.depth>0: return "Волна %d"%s.depth
	if s.stage==6: return "Шесть печатей"
	if s.stage==5: return "Тайный бой"
	return "Глава %d / 5"%(s.stage+1)

func top():
	var y = 49 if phone else 33
	var r = 35 if phone else 24
	var edge = 77 if phone else 54
	box(Rect2(-origin.x,0,size.x,y*2),Color("0d1625f5"),LINE)
	if s.phase=="battle":
		control_icon("book",Vector2(edge,y),r)
	else:
		control_icon("book",Vector2(edge-r*0.82,y),r*0.87)
		health_seal(Vector2(edge+r*1.13,y),r*0.94)
		tip_target("life",Rect2(edge+r*0.19,0,r*1.87,y*2),"Жизнь героя · %d из %d."%[maxi(0,s.hp),Run.MAX_HP])
	gothic_header(y)
	rune_eye(Vector2(W/2,y),r*1.12,s.faith)
	# The glyphs alone do not read as a counter, so name the count under the eye.
	var count_text = "Руны %d / 8"%s.faith
	var gift = s.phase=="battle" and s.faith==8
	var charged = gift and game.god_left()>0 and s.get("god_turn",0)!=s.turn
	if gift:
		count_text = "8 / 8  ·  Открыть дар" if charged else "8 / 8  ·  Дар использован"
		if game.god_limit()==2:
			count_text = "Дар бога · %d / 2"%game.god_left()
			if not charged and game.god_left(): count_text = "Дар на следующем ходу"
		if charged: glow(Vector2(W/2,y),r*2.1,GOLD,0.22+0.12*sin(clock*4))
	var count_fs = 24 if phone else 18
	var count_w = FONT.get_string_size(count_text,HORIZONTAL_ALIGNMENT_LEFT,-1,count_fs).x+count_fs*1.2
	var plaque = Rect2(W/2-count_w/2,y*2-r*0.32-count_fs*0.62,count_w,count_fs*1.24)
	stain(cut(plaque,count_fs*0.3),NIGHT)
	rim(cut(plaque,count_fs*0.3),GOLD if charged else Color(LINE,0.8),1)
	label(count_text,W/2,plaque.get_center().y,count_fs,GOLD if charged else (Color("ffb39c") if s.faith else TEXT),count_w)
	hit(Rect2(W/2-r*5.45,0,r*10.9,y*2),"awakening")
	if not phone:
		if W>=920: caption(0,chapter_name(),W*0.74,y,21,MUTED,160)
		control_icon("help",Vector2(W-edge-72,y),r)
	control_icon("pause",Vector2(W-edge,y),r)

const MAP = preload("res://art/atlasroad.png")
const PLACES = preload("res://art/places.png")
const VAULT = preload("res://art/sanctum.png")
var destination = 0
var treasure = -2 # No selection. The healing cup uses -1.
var blessing_time = 0.0
var blessing_id = -1
var blessing_source = Vector2.ZERO
var reward_positions = {}
var reward_at = -1.0

func scene_floor(tex,top,tint):
	var area = Rect2(-origin.x,top,size.x,H+origin.y-top)
	var src = paper_crop(Rect2(Vector2.ZERO,tex.get_size()),area.size,0.1)
	draw_texture_rect_region(tex,area,src,tint)

func path_dots(start,finish,selected):
	var color = Color("891913") if selected else Color("503620")
	for j in 17:
		var t = j/16.0
		var point = start.lerp(finish,t)+Vector2(sin(t*TAU)*19,0)
		draw_circle(point,5 if selected else 3.5,color)

func region_motes(area,region):
	var tint = Color(L.REGIONS[region][5])
	for i in 34:
		var t = fposmod(clock*(0.058+(i%6)*0.009)+i*0.618,1.0)
		var x = area.position.x+area.size.x*(0.05+0.9*fposmod(0.309*i,1.0))+13*sin(i+t*7)
		var p = Vector2(x,area.position.y+area.size.y*(t if region==2 else 1-t))
		var ink = Color(tint,sin(PI*t)*0.68)
		match region:
			0: draw_line(p,p+Vector2(3,10),ink,2,true)
			1: draw_arc(p,3+i%7,0,TAU,16,ink,1.4,true)
			2: star(p,3+i%7,ink)

func tide_line():
	if s.tide<0: return game.tide_text()
	return L.TIDES[s.tide][0]+" · "+L.TIDE_LINES[s.tide]

func road():
	if s.stage==0:
		scene_floor(ARENA,98 if phone else 67,Color("969eae"))
		if s.cleared: open_gates()
		elif phone: mobile_gate()
		else: gate()
		return
	var wide = W>=1030 and H<930
	var paths = game.paths()
	var active = paths[clampi(destination,0,paths.size()-1)]
	var foe = L.FOES[active]
	var fs = 29 if phone else (23 if wide else 20)
	var top_y = 100 if phone else 68
	var bottom = H-(390 if phone else 250) if not wide else H-12
	var traits = foe[3]
	if game.pressure()>0 and active not in Run.GATES: traits += "\n"+game.pressure_text()
	if phone:
		# Long rules push the map up instead of shrinking below a readable size.
		var rows = battle_layout(traits,(W-42)*0.72-16,INF,25)[1].size()
		bottom -= clampf(rows*37.5-146,0,120)
	var map_w = W*0.56 if wide else W
	var sheet = Rect2(-origin.x,top_y,map_w+origin.x+(0 if wide else origin.x),H+origin.y-top_y)
	var x = map_w/2
	draw_texture_rect(MAP,sheet,false)
	if s.region>=0:
		draw_rect(sheet,Color(L.REGIONS[s.region][5],0.27))
		region_motes(sheet,s.region)
	var fog = NIGHT
	if wide:
		wash(Rect2(map_w-115,top_y,115,H-top_y),Color(fog,0),fog,true)
	else:
		wash(Rect2(sheet.position.x,bottom-62,sheet.size.x,148),Color(fog,0),fog)
		draw_rect(Rect2(sheet.position.x,bottom+86,sheet.size.x,H+origin.y-bottom-86),fog)
	var title = ["","Три дороги","Забытые имена","Шесть подписей","Седьмой замок","Шестой бой","Шесть печатей"][s.stage]
	var story = L.TALE[s.stage] if s.stage<5 else "На изнанке последней печати шевелятся буквы. Верните своё имя и получите легендарное предложение перед первой волной."
	if s.depth>0:
		title = "Бездна · волна %d"%s.depth
		var goal = "Владыка Бездны" if s.depth%4==0 else "Босс на волне %d"%(s.depth+4-s.depth%4)
		story = "%s · +%d@Удар · Рекорд %d\n%s"%[goal,game.wave_strength(),s.record,tide_line()]
	elif s.tide>=0: story = "Буря · врагам +15%@Жизнь\n"+tide_line()
	elif s.legacy[2]==Run.Mode.CHASE: story = "Погоня · с четвёртого хода каждый ответ врага отнимает ещё 4@Жизнь."
	if s.depth>0 and s.region>=0:
		var region = L.REGIONS[s.region]
		title = "%s · волна %d"%[region[0],s.depth]
		story = region[1]+"\n"+tide_line()
	elif s.stage==6 and s.depth==0:
		story = "За последней дверью вас ждёт тот, чьё имя забыли все шесть культов. Победите его, чтобы вернуть солнце."
	var cx = (map_w+W)/2 if wide else x
	var width = W-map_w-22 if wide else W-42
	var title_y = top_y+fs*1.43
	if not wide: stain(clasp(Rect2(x-253,title_y-fs,506,fs*2)),INK)
	label(title,cx,title_y,fs+9,GOLD,width-24)
	var tale_h = 165 if wide else fs*4.9
	var tale_y = title_y+fs*1.27+tale_h/2
	if wide: ink_lines(story,cx,tale_y,width-28,tale_h-8,fs-3,TEXT)
	else: chronicle(story,cx,tale_y,width-16,tale_h,fs-2)
	var pt = top_y+15 if wide else tale_y+tale_h/2+4
	var room = bottom-pt
	var traveler = Vector2(x,bottom-room*(0.188 if s.depth>0 else 0.135))
	var step = (paths.find(active)-(paths.size()-1)*0.5)
	traveler.x += step*map_w*0.13
	traveler.y += sin(clock*2)*2
	var d = minf(room*0.365,map_w*0.254)
	for i in paths.size():
		var id = paths[i]
		var selected = active==id
		var p = Vector2(x+(i-(paths.size()-1)*0.5)*map_w*0.326,pt+room*(0.32 if i==1 else 0.438))
		path_dots(traveler,p,selected)
		var r = Rect2(p-Vector2.ONE*d/2,Vector2.ONE*d)
		var territory = Rect2(p.x-map_w*0.16,r.position.y,map_w*0.32,d+fs*2.1)
		var over = hit(territory,"destination",i)
		if selected or over:
			glow(p,d*0.76,Color("ffb034"),0.82)
		var cell = PLACES.get_size()/Vector2(4,2)
		if id>=Run.ELITE:
			beast(id,r,true)
			if Run.is_elite(id): ink_lines("Элита",p.x,r.position.y-fs*0.88,d,fs*1.35,fs+1,INK_RED)
		else: draw_texture_rect_region(PLACES,r,Rect2(Vector2(id%4,id/4)*cell,cell).grow(-2),Color.WHITE if selected else Color("cdc3af"))
		if selected and paths.size()>1:
			rim(cut(r.grow(3),d*0.11),INK,6)
			rim(cut(r.grow(3),d*0.11),GOLD,3)
			star(Vector2(p.x,r.position.y),fs*0.42,GOLD)
		var y = r.end.y+fs*0.65
		var w = map_w*0.318
		var ribbon = clasp(Rect2(p.x-w/2,y-fs*0.86,w,fs*1.72))
		stain(ribbon,SEAL if selected else INK)
		rim(ribbon,GOLD if selected else LINE,2)
		label(L.FOES[id][0],p.x,y,fs,TEXT,w-14)
		if paths.size()>1:
			var icon = 14 if Run.is_elite(id) else (7 if s.depth else TROPHIES[id])
			if s.depth>0 and (not Run.is_elite(id) or game.available_relics().is_empty()): icon = 7
			badge(icon,p+Vector2(d*0.39,-d*0.31),fs*1.05)
	if paths.size()>1 and (room>356 or s.depth==0):
		var prompt = "Босс · волна %d"%(s.depth+4-s.depth%4)
		var pw = minf(map_w*0.55,fs*11)
		if s.depth==0:
			prompt = "Для шестого боя  ·  элита %d/1  ·  руны %d/8"%[int(s.history.any(Run.is_elite)),s.faith]
			pw = minf(map_w*0.93,fs*21)
		var py = pt+fs*0.94
		var tag = Rect2(x-pw/2,py-fs*0.78,pw,fs*1.56)
		stain(clasp(tag),INK)
		rim(clasp(tag),LINE,1.3)
		label(prompt,x,py,fs-2,GOLD,pw-22)
	var radius = minf(room*0.103,fs*1.92)
	draw_colored_polygon(oval(traveler+Vector2.DOWN*radius*0.8,radius,0.27*radius),Color("2b160a88"))
	cult_figure(0,traveler,radius*2)
	if s.depth>0:
		var reserve = s.relics.size()-s.active.size()
		var bag = "Артефакты %d/%d"%[s.active.size(),Run.ACTIVE_LIMIT]
		if reserve: bag += " · Запас %d"%reserve
		if s.other_tide>=0:
			btn("Артефакты · %d"%s.active.size(),x-map_w*0.235,bottom-fs*1.32,map_w*0.446,"relics",0,false,not s.relics.is_empty(),fs*2.58)
			btn("Сменить · "+L.TIDES[s.other_tide][0],x+map_w*0.235,bottom-fs*1.32,map_w*0.456,"tide",0,false,true,fs*2.58)
		else: btn(bag,x,bottom-fs*1.32,map_w*0.77,"relics",0,false,not s.relics.is_empty(),fs*2.58)
	else: milestones(x,bottom-10,fs*1.1,maxi(5,s.stage+1),s.stage+1,6)
	var info_top = tale_y+tale_h/2+22 if wide else bottom+6
	var button_h = 95 if phone else 62
	var by = H-button_h/2-14
	var block = by-button_h/2-info_top
	var side = minf(width*0.28,block*0.73)
	var mid = info_top+block*0.405
	var tx = cx+side/2
	var tw = width-side-16
	var face = Vector2(cx-width/2+side/2,mid)
	beast(active,Rect2(face-Vector2.ONE*side/2,Vector2.ONE*side),true)
	hit(Rect2(cx-width/2,info_top,width,block*0.78),"foe",active)
	var hp = game.foe_life(active)
	if s.get("shortcut",false): hp = ceili(hp/2.0)
	label(foe[1]+"  ·  "+str(hp)+"@Жизнь",tx,info_top+fs*1.2 if phone else mid-block*0.21,fs+2,GOLD,tw)
	if phone:
		var from = info_top+fs*2.1
		var to = info_top+block*0.855-fs*0.9
		ink_lines(traits,tx,(from+to)/2,tw,to-from,fs-2,TEXT)
	else: ink_lines(traits,tx,mid+block*0.105,tw,block*0.43,fs-2,TEXT)
	if active==Run.LAST_GOD: caption(14,"Награда · тайный финал",cx,info_top+block*0.855,fs,GOLD,width-8)
	elif s.depth>0 and Run.is_elite(active):
		var prize = "Элита · +5@Лечение" if game.available_relics().is_empty() else "Элита · артефакт и +5@Лечение"
		caption(14,prize,cx,info_top+block*0.855,fs,GOLD,width-8)
	elif s.depth>0:
		caption(14,"После победы · лавка" if s.depth%4==0 else "Награда · дар или @Лечение",cx,info_top+block*0.855,fs,GOLD,width-8)
	elif Run.is_elite(active): caption(14,"Элита · артефакт и шаг к шестому бою" if not s.history.any(Run.is_elite) else "Элита · дополнительный артефакт",cx,info_top+block*0.855,fs,GOLD,width-8)
	elif active<TREASURE.size() and TREASURE[active]!="": caption(TROPHIES[active],TREASURE[active],cx,info_top+block*0.855,fs-1,GREEN,width-8)
	btn("В бой · "+foe[0],cx,by,width-16,"fight",active,true,true,button_h)

func reward():
	var top_y = 98 if phone else 67
	scene_floor(VAULT,top_y,Color("d2c3ab"))
	var fs = 30 if phone else (24 if W>=1100 else 21)
	var x = W/2
	var space = H-top_y
	var title_y = top_y+fs*1.48
	var header = Rect2(x-minf(W-24,850)/2,title_y-fs*1.25,minf(W-24,850),fs*4.38)
	stain(clasp(header),Color("120b05dc"))
	var choosing = treasure>=0 and s.traits[treasure] in [1,2]
	if choosing:
		var gift = L.TRAITS[Run.slot_of(treasure)][int(game.has_trait(treasure,0))]
		label("Выберите форму · +2@Сила +2@Жизнь",x,title_y,fs+8,GOLD,header.size.x-48)
		ink_lines("Обе формы · "+gift[0]+". "+L.BATTLE_TRAITS[Run.slot_of(treasure)][int(game.has_trait(treasure,0))],x,title_y+fs*1.78,header.size.x-58,fs*2.35,fs-2,TEXT)
	else:
		label("Первая победа" if s.get("mentor",false) and s.stage==0 else "Печать разбита",x,title_y,fs+12,GOLD)
		var echo = "Победа в Бездне  ·  Волна %d  ·  Рекорд %d"%[s.depth,s.record] if s.depth>0 else L.ECHOES[s.foe]
		if game.pressure_news()!="": echo += "\n"+game.pressure_news()
		para(echo,x,title_y+fs*1.78,header.size.x-90,fs-2)
	var stacked = W<920 and H>=900
	var gap = minf(W/(2.2 if stacked else 3.32),space*0.46)
	var w = gap*0.88
	var h = minf(w*1.42,space*(0.34 if stacked else 0.43))
	var cy = top_y+space*(0.382 if stacked else 0.461)
	var button_h = 98 if phone else 62
	var by = H-button_h/2-18
	reward_positions.clear()
	for i in 3:
		var id = s.options[i] if i<2 else -1
		var selected = treasure==id
		var center = Vector2(x+(i-(0.5 if stacked else 1))*gap,cy)
		if stacked and i==2: center = Vector2(x,top_y+space*0.66)
		# The choice should settle after the killing blow, not behind it.
		var elapsed = clock-reward_at
		var reveal = smoothstep(0.0,0.29,elapsed-i*0.055)
		center.y += (1.0-reveal)*h*0.16
		reward_positions[id] = center
		var enabled = id>=0 or s.hp<24
		var bounds = Vector2(w,h) if i<2 else Vector2(w,h*0.47)
		var r = Rect2(center-bounds/2,bounds)
		var angle = (i-0.5)*0.075 if i<2 and not selected else 0.0
		angle += (i-0.5)*0.27*(1.0-reveal) if i<2 else 0.0
		var over = enabled and r.has_point(center+(hover-center).rotated(-angle))
		var lift = 1.045 if selected else (1.025 if over else 1.0)
		lift *= 0.82+0.18*reveal
		if enabled: buttons.append([Rect2(center-bounds*lift/2,bounds*lift),"treasure",id,angle])
		draw_set_transform(origin+center-center.rotated(angle)*lift,angle,Vector2.ONE*lift)
		if selected or over:
			glow(center,w*0.94,GOLD,0.64)
		if i<2:
			stain(cut(Rect2(r.position+Vector2(7,11),r.size),22),Color("000000af"))
			box(r,INK,GOLD if selected else LINE,5 if selected else 2)
			var art = r.grow(-8)
			art.size.y -= fs*3.1
			beast(id,art)
			card_plaque(r,id,r.end.y-fs*2.27,fs*1.42)
			mana_jewel(r.position+Vector2.ONE*fs*1.22,fs*1.08,game.card(id)[1])
			term_transform = Transform2D(angle,Vector2.ONE*lift,0.0,center-center.rotated(angle)*lift)
			upgrade_stats(id,center.x,r.end.y-fs*0.88,fs-1,w-16)
			term_transform = Transform2D.IDENTITY
		else:
			var radius = minf(w*0.28,h*0.145)
			var cup = center-Vector2(0,fs*0.65+sin(clock*2)*4)
			glow(cup,radius*1.5,GOLD,0.45)
			var chalice = oval(cup,radius,radius)
			var uv = PackedVector2Array()
			for v in chalice: uv.append(Vector2(0.75,0.75)+(v-cup)*0.226/radius)
			draw_colored_polygon(chalice,Color.WHITE if enabled else Color("8d8377"),uv,TABLEAUX)
			draw_arc(cup,radius,0,TAU,64,GOLD if enabled else LINE,2,true)
			term_transform = Transform2D(0.0,Vector2.ONE*lift,0.0,center-center*lift)
			upgrade_stats(-1,center.x,center.y+radius+fs*0.12,fs,w+12)
			term_transform = Transform2D.IDENTITY
		draw_set_transform(origin)
	if treasure>=0 and s.traits[treasure]!=3:
		var step = minf(475,W*0.476)
		var rh = minf(space*0.244,216 if phone else 146)
		var bottom = H-16
		var head = bottom-rh
		# Without this line the two gift boxes read as decoration, not as the next step.
		if not choosing:
			caption(7,"Выберите дар для всех копий · "+game.card(treasure)[0],x,head-fs*0.85,fs,GOLD,minf(W-40,step*2))
		for branch in 2:
			var item = L.FORMS[branch] if choosing else L.TRAITS[Run.slot_of(treasure)][branch]
			var live = choosing or not game.has_trait(treasure,branch)
			var cx = x+(branch-0.5)*step
			var rect = Rect2(cx-step*0.485,head,step*0.97,rh)
			var hot = live and hit(rect,"reward" if branch==0 else "evolve",treasure)
			box(rect,Color("55251e" if hot else "241619"),GOLD if live else LINE,2)
			var text = "Изучено" if not live else item[0]
			label(text,cx,head+rh*0.218,fs*1.12,GOLD if live else MUTED,step-24)
			ink_lines(L.BATTLE_FORMS[branch] if choosing else L.BATTLE_TRAITS[Run.slot_of(treasure)][branch],cx,head+rh*0.635,step-32,rh*0.57,fs-1,TEXT if live else MUTED)
	elif treasure==-2:
		stain(clasp(Rect2(x-minf(W-20,720)/2,by-fs*1.78,minf(W-20,720),fs*3.1)),Color("100904ed"))
		label("Выберите карту или лечение" if s.hp<24 else "Выберите карту",x,by-fs*0.75,fs+5,GOLD,W-40)
		var guide_reward = s.get("mentor",false) and s.stage==0
		label("Затем выберите дар. Его получат все копии карты." if guide_reward else "Дар получат все копии карты",x,by+fs*0.64,fs-2,TEXT,W-38)
	else:
		var action = "Выпить из чаши" if treasure<0 else "Усилить все копии · "+game.card(treasure)[0]
		btn(action,x,by,minf(W-62,650),"reward",treasure,true,true,button_h)

func blessing():
	var t = 1-blessing_time/0.85
	var rise = 1.0-pow(1.0-minf(1.0,t*2.7),3)
	var c = blessing_source.lerp(Vector2(W/2,H*(0.53-t*0.09)),rise)
	var d = minf(W,H)*0.39*(0.55+0.45*rise+sin(PI*t)*0.06)
	var fade = minf(1,blessing_time*3)
	draw_rect(Rect2(-origin,size),Color(0.03,0.01,0,0.7*fade))
	glow(c,d,GOLD,fade)
	burst(c,d*0.71,(t-0.18)*1.5,GOLD)
	if blessing_id>=0:
		card_figure(blessing_id,c,d,Color(Color.WHITE,fade))
		if t>0.24: label(blessing_text,c.x,c.y+d*0.59,39,Color(GOLD,fade),W-30)
	else:
		symbol("Жизнь",c,d*0.38,Color(RED,fade))

func sixth_hint():
	if game.challenge_ready(): return "Выберите любой финал, затем нажмите «Дальше»." if s.phase=="choice" else "Нажмите «Дальше» и выберите «Шестой бой»."
	if s.history.any(Run.is_elite): return "В следующий раз соберите 8 рун к концу пятого боя. Жертва даёт 1 руну."
	if s.faith==8: return "В следующий раз победите одного врага с меткой «Элита» на развилке."
	return "В одном забеге победите врага с меткой «Элита» на развилке и соберите 8 рун к концу пятого боя."

func sixth_panel(x,bottom,w,fs):
	var ready = game.challenge_ready()
	var col = Color("bedca4") if ready else GOLD
	var frame = Rect2(x-w/2,bottom-fs*4.4,w,fs*4.4)
	box(frame,Color("101c2af5"),col,1.5)
	var state = "открыт" if ready else "закрыт"
	label("Шестой бой %s  ·  Элита %d/1  ·  Руны %d/8"%[state,int(s.history.any(Run.is_elite)),s.faith],x,frame.position.y+fs*0.94,fs,col,w-26)
	ink_lines(sixth_hint(),x,bottom-fs*1.35,w-34,fs*2.35,fs-2,TEXT)
	return frame.position.y-fs*0.4

func ending():
	var choice = s.phase=="choice"
	var title = {"choice":"Последний обет","awake":L.CULTS[chosen][3],"free":"Первое утро","lost":"Погасшая свеча","sealed":"Новая печать"}[s.phase]
	var body = {
		"choice":"Сестра спит у сердца. «Я могу вернуть вам солнце», — шепчет бог её голосом. Изнутри печати скребутся сотни маленьких зубов.",
		"awake":L.CULTS[chosen][5],
		"free":L.FINALES[0],
		"sealed":L.FINALES[1],
		"lost":"Последняя свеча погасла. Привратник прячет её в нишу с надписью «%s». Кто-то должен начать сначала."%L.FOES[s.foe][0]
	}[s.phase]
	var waves = s.phase=="lost" and s.depth>0
	if waves:
		title = "Бездна · волна %d"%s.depth
		body = "Бездна сомкнулась над последней свечой. Финал остался в летописи."
	elif s.phase=="lost" and s.stage==6:
		body = "Последнее небо померкло. Шесть испытаний пройдены навсегда. После следующего финала можно снова бросить вызов богу."
	elif s.phase=="lost" and s.stage==5:
		body = "Имя стёрто с печати, но сестра его помнит. Ваш финал сохранён в летописи."
	elif s.phase in Run.ENDINGS and Run.LAST_GOD in s.history:
		title = "Шесть солнц"
		body = L.LAST_END
	elif s.phase in Run.ENDINGS and Run.NAME_EATER in s.history:
		title = "Имя возвращено"
		body = "Сестра вслух произносит ваше имя. Из-под чёрного воска взлетает стая белых птиц. У входа в Бездну вас ждёт легендарное существо."
	var gained = []
	if not choice:
		for row in 3:
			for id in [1,2]:
				var item = L.LEGACY[row][id][0]
				if game.legacy_open(row,id) and item not in s.known_legacy: gained.append(["Герой","Колода","Режим"][row]+" «"+item+"»")
	var side = W>1000
	var w = W*0.49 if side else W
	var fs = 32 if phone else (24 if side else 21)
	var x = W-w/2
	var sh = fs*2.6 if waves else 0.0
	var ph = fs*(2.75+1.22*gained.size()) if gained else 0.0
	var extra = (sh+fs*0.4 if waves else 0.0)+(ph+fs*0.45 if gained else 0.0)
	var fifth = s.stage==4 and s.phase!="lost"
	if fifth: extra += fs*(7.5 if choice else 6.1)
	var top_y = H*0.248-extra*(0.62 if fifth else 0.5) if side else H-fs*14.3-extra
	top_y = maxf(fs*1.5,top_y)
	var art = Rect2(-origin.x,-origin.y,W-w*0.84+origin.x,size.y) if side else Rect2(-origin.x,-origin.y,size.x,top_y+origin.y+fs*2)
	if s.phase in Run.ENDINGS and Run.LAST_GOD in s.history: full_print(OMENS,5,3,art,side)
	elif s.phase=="awake": awake_print(chosen,art,side)
	else: full_print(FATES,["free","sealed","lost","choice"].find(s.phase),2,art,side)
	label(title,x,top_y,fs*1.65,GOLD,w-52)
	trim(x,top_y+fs*1.38,w*0.45)
	var by = H-fs*2.35
	var story_start = top_y+fs*2.15
	var story_end = by-fs*3.78
	if fifth:
		story_end = sixth_panel(x,by-fs*(5.2 if choice else 4.65),w-54,fs)
		if choice:
			label("Бонус до конца забега",x,by-fs*4.38,fs-2,GOLD,w-52)
			label("+2 маны в начале боя",x-w*0.22,by-fs*2.9,fs,TEXT,w*0.41)
			label("Дар дважды за бой",x+w*0.21,by-fs*2.9,fs,TEXT if s.faith==8 else MUTED,w*0.43)
		else:
			var bonus = "Дар бога дважды за бой, в разные ходы" if s.phase=="awake" else "+2 маны в начале каждого боя"
			label(bonus,x,by-fs*3.78,fs,GOLD,w-50)
	if waves:
		# Abyss result: two large figures instead of numbers inside a sentence.
		story_end -= sh+fs*0.4
		for i in 2:
			var cx = x+(i-0.5)*minf(w*0.42,300)
			label(str([s.depth-1,s.record][i]),cx,story_end+fs*0.4+sh*0.36,fs*1.7,GOLD,w*0.4)
			label(["волн пройдено","ваш рекорд"][i],cx,story_end+fs*0.4+sh*0.84,fs-4,MUTED,w*0.4)
		gem(x,story_end+fs*0.4+sh*0.5,fs*0.16)
	if gained:
		# New Legacy options get their own gold plaque under the story.
		var lines = gained.size()
		var pw = minf(w-56,620)
		var plaque = Rect2(x-pw/2,story_end-ph,pw,ph)
		story_end = plaque.position.y-fs*0.45
		box(plaque,Color("1a0f08e8"),Color(GOLD,0.85),2)
		label("Открыто в «Наследии»",x,plaque.position.y+fs*0.72,fs-3,GOLD,pw-30)
		for i in lines:
			label(gained[i],x,plaque.position.y+fs*(1.82+1.22*i),fs+1,GREEN,pw-30)
		label("Выберите у ворот перед новым путём",x,plaque.end.y-fs*0.72,fs-6,MUTED,pw-30)
	ink_lines(body,x,(story_start+story_end)/2,w-80,story_end-story_start,fs,TEXT)
	if choice:
		btn("Отказать",x-w*0.22,by,w*0.4,"end",0,true,true,fs*3.1)
		btn("Пробудить" if s.faith==8 else "Пробудить · 8 рун",x+w*0.21,by,w*0.45,"end",1,true,s.faith==8,fs*3.1)
	else:
		if s.phase!="lost":
			var record = "Финал сохранён в летописи"
			if s.get("discovery",false): record = "Открыто · "+L.SECRET[chosen][0]
			label(record,x,by-fs*(2.46 if fifth else 2.79),fs-3,GREEN,w-45)
		if s.phase=="lost":
			var last_foe = "%s · ход %d"%[L.FOES[s.foe][1],s.get("turn",1)]
			label(last_foe,x,by-fs*2.79,fs-1,GOLD,w-45)
			btn("Летопись",x-w*0.233,by,w*0.37,"journal",0,false,true,fs*3.1)
			btn("К выбору культа",x+w*0.188,by,w*0.45,"choose_again",0,true,true,fs*3.1)
		else:
			btn("К культам",x-w*0.234,by,w*0.39,"choose_again",0,false,true,fs*3.1)
			btn("Дальше" if fifth else ("За печатями" if game.can_face_god() else "В Бездну"),x+w*0.201,by,w*0.46,"beyond",0,true,true,fs*3.1)

func blood(bar):
	var inner = bar.grow(-3)
	inner.size.x *= float(s.enemy)/game.foe_life(s.foe)
	stain(cut(inner,minf(inner.size.x*0.25,inner.size.y*0.2)),Color("9e3024"))
	for x in [bar.position.x,bar.end.x]:
		gem(x,bar.get_center().y,bar.size.y*0.22,GOLD)

const FIGURES = [preload("res://art/march.png"),preload("res://art/host.png")]
const TABLE = preload("res://art/table.png")
const HALL_INDEX = [0,1,2,3,4,5,6,7,0,2,3,5,6,4,4,6,5,0,7,5,4,3,5,2,3,7]
const HALOS = ["bb805d","b76668","bc6046","94b4c3","d4ae69","ba8557","b9a2c2","b44639","8bcbc2","da724c","aec673","c698cc","aabb72","ffcd84","ffda80","cea5ef","e7ac71","ffedb9","ff6541","8bcac1","ffbc59","91c7fa","ff9856","86c79e","b6d6ff","ffe1a0"]
var old_field = []
var dealt = 0
var suffered = 0
var rite = ""
var rite_lane = -1
var rite_time = 0.0
var offered_id = -1
var strike_combo = ""
var legend_flash = -1
var hand_angle = 0.0
var pivot = Vector2.ZERO
var hero_center = Vector2.ZERO
var god_effect = {}

func draw_god_power():
	var t = 1.0-rite_time/0.78
	var origin_eye = Vector2(W/2,49 if phone else 33)
	var shade = Color(L.CULTS[s.hero][2]).lightened(0.18)
	var fs = 37 if phone else 30
	glow(origin_eye,fs*4,shade,1-t)
	var p = god_effect
	if p.damage:
		var foe = Vector2(W/2,origin_eye.y+lanes[0].position.y*0.52)
		god_ray(origin_eye,foe,t,shade,fs,"−%d"%p.damage)
	if p.heal: god_ray(origin_eye,hero_center,t,shade,fs,"+%d"%p.heal)
	for i in 3:
		var effect = ""
		if p.lane==i: effect = "Возвращение"
		elif p.ward[i]: effect = "−%d"%p.ward[i]
		elif p.life[i]: effect = "+%d / +%d"%[p.attack[i],p.life[i]]
		elif p.attack[i]: effect = "+%d"%p.attack[i]
		if effect: god_ray(origin_eye,lanes[i].get_center(),t,shade,fs,effect)

func god_ray(start,end,t,shade,fs,words):
	var pos = start.lerp(end,smoothstep(0.0,0.42,t))
	var tail = start.lerp(end,smoothstep(0.16,0.55,t))
	if t<0.55:
		draw_line(tail,pos,Color(shade,0.65),4,true)
		glow(pos,fs*1.6,shade,0.65)
		star(pos,fs*0.51,GOLD)
	if t>=0.38:
		var progress = (t-0.38)/0.62
		burst(end,fs*3,progress,shade)
		floating(end,words,progress,fs if words.length()<10 else fs*0.68,shade)

func ritual(kind,lane):
	rite = kind
	rite_lane = lane
	rite_time = 0.78

var light_texture = GradientTexture2D.new()

func glow(c,r,col,alpha):
	if not light_texture.gradient:
		var gradient = Gradient.new()
		gradient.offsets = PackedFloat32Array([0,0.42,1])
		gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.51),Color(1,1,1,0)])
		light_texture.width = 128
		light_texture.height = 128
		light_texture.fill = GradientTexture2D.FILL_RADIAL
		light_texture.fill_from = Vector2(0.5,0.5)
		light_texture.fill_to = Vector2(1,0.5)
		light_texture.gradient = gradient
	draw_texture_rect(light_texture,Rect2(c-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(col,alpha))

# The cult's mark on the road and in the guide: a cut-out for the first six, a portrait disc after.
func cult_figure(slot,c,d,tint=Color.WHITE):
	if chosen<6: figure(chosen/3,4*(chosen%3)+slot,c,d,tint)
	else: card_figure(slot,c,d*0.8,tint)

func figure(sheet,id,c,d,tint=Color.WHITE):
	var tex = FIGURES[sheet]
	var cell = tex.get_size()/4
	var src = Rect2(Vector2(id%4,id/4)*cell,cell).grow(-2)
	var rect = Rect2(c-Vector2.ONE*d/2,Vector2.ONE*d)
	draw_texture_rect_region(tex,rect,src,tint)

func foe_figure(c,d,alpha=1.0):
	if s.foe>=Run.ELITE:
		var r = d*0.44
		var disk = oval(c,r,r)
		portrait(Rect2(c-Vector2.ONE*r,Vector2.ONE*r*2),disk,s.foe,true,alpha)
		draw_arc(c,r,0,TAU,60,Color(GOLD,alpha),2,true)
	else:
		figure(s.foe/4,12+s.foe%4,c+Vector2(0,4),d,Color(Color("100609"),alpha*0.8))
		figure(s.foe/4,12+s.foe%4,c,d,Color(Color.WHITE,alpha))

func floating(p,value,t,fs,col):
	var c = p-Vector2(0,t*fs*1.6)
	var fade = clampf((1-t)*4,0,1)
	glow(c,fs*1.45,INK,fade)
	label(value,c.x,c.y,fs,Color(col,fade))

# A stained glass niche stays on the board when the figure lunges.
func battle_niche(r,hue,elite,highlight):
	var c = r.get_center()
	var d = minf(r.size.x,r.size.y)
	var line = GOLD if elite or highlight else hue.lerp(GOLD,0.44)
	var shape = arch(r,0.47)
	stain(shape,INK)
	var colors = PackedColorArray()
	for v in shape:
		var t = (v.y-r.position.y)/r.size.y
		colors.append(Color(hue,0.42*(1-t)+0.04))
	draw_polygon(shape,colors)
	var sun = c-Vector2(0,d*0.072)
	for j in 28:
		var a = j*TAU/28+0.03*sin(clock*1.6)
		var u = Vector2.from_angle(a)
		var v = Vector2.from_angle(a+TAU/28)
		var edge = 0.398 if j%2==0 else 0.367
		draw_colored_polygon(PackedVector2Array([sun,sun+u*d*edge,sun+v*d*edge]),Color(hue,0.26 if j%2==0 else 0.06))
		draw_line(sun+u*d*0.26,sun+u*d*edge,Color(line,0.75),1.25,true)
	for k in [0.26,0.34,0.405]:
		draw_arc(sun,d*k,0,TAU,52,Color(line,0.83),1.4,true)
	rim(shape,NIGHT,7)
	rim(shape,line,3 if highlight or elite else 2)
	rim(arch(r.grow(-5),0.47),Color(line,0.68),1.3)
	for side in [-1,1]:
		var p = c+Vector2(side*(r.size.x/2-2),-d*0.08)
		var rail = PackedVector2Array([p+Vector2(0,-d*0.23),p+Vector2(side*d*0.064,0),p+Vector2(0,d*0.37),p-Vector2(side*d*0.044,0)])
		stain(rail,Color("422318"))
		rim(rail,line,1.4)
		gem(p.x,p.y,d*0.061,line)
		gem(p.x,p.y,d*0.041,hue.darkened(0.44))
		star(p,d*0.027,TEXT)
		if elite:
			for j in 3:
				var tip = p+Vector2(side*d*(0.011+0.032*j),d*(0.035+j*0.046))
				var feather = PackedVector2Array([tip,tip+Vector2(side*d*0.053,-d*0.24),tip+Vector2(side*d*0.05,0),p+Vector2(0,d*0.31)])
				draw_colored_polygon(feather,Color("411922"))
				rim(feather,line,1.45)
			star(p+Vector2(0,-d*0.23),d*0.046,GOLD)

func battle_values(c,width,height,atk,hp,bright=false):
	for k in [-1,1]:
		var p = c+Vector2(k*width*0.247,0)
		var col = GOLD if k<0 else Color("df9885")
		var base = Color("6b4017") if k<0 else Color("8c1821")
		var sz = Vector2(width*0.472,height)
		var r = Rect2(p-sz/2,sz)
		var path = cut(r,height*0.29)
		stain(path,base)
		rim(path,Color("0b0506"),4)
		rim(path,TEXT if bright else col,1.55)
		var delta = sz.x*0.216
		symbol("Сила" if k<0 else "Жизнь",p-Vector2(delta,0),height*0.364,col)
		label(atk if k<0 else hp,p.x+delta*0.83,p.y,height*0.84,TEXT,sz.x*0.50)
	star(c,height*0.16,GOLD)

func foe_counter(panel,fs,poisoned):
	var c = panel.get_center()
	var t = str(s.poison) if poisoned else "Ход %d"%s.turn
	var r = fs*(0.68 if poisoned else 0.79)
	var gap = fs*0.31
	var room = panel.size.x-2*r-gap-fs*0.91
	var width = minf(room,FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x)
	var icon = c-Vector2((width+gap)/2,0)
	if poisoned:
		var frame = cut(panel,fs*0.42)
		stain(frame,Color("202b1c"))
		rim(frame,Color("91a078"),1.6)
		poison_vial(icon,r)
		if overlay=="foe": tip_target("book_poison",panel,BATTLE_TIPS["Яд"])
	else:
		hourglass(icon,r)
	label(t,c.x+r+gap/2,c.y,fs,Color("d4e4ba") if poisoned else GOLD,width+1)

func battlefield(top,row,h,span):
	var fade = 186 if phone else 65
	var area = Rect2(-origin.x,top,size.x,row+h-top+fade)
	var table = Rect2(-origin.x,area.end.y,size.x,size.y-origin.y-area.end.y)
	if table.size.y>0:
		var surface = paper_crop(Rect2(Vector2.ZERO,TABLE.get_size()),table.size,1.0)
		draw_texture_rect_region(TABLE,table,surface)
	lanes.clear()
	var scene = L.REGIONS[s.region][6] if s.region>=0 else HALL_INDEX[s.foe]
	var hall = HALLS[scene/4]
	var cell = hall.get_size()/2
	var src = Rect2(Vector2(scene%2,(scene%4)/2)*cell,cell).grow(-3)
	draw_texture_rect_region(hall,area,paper_crop(src,area.size,0.57))
	if s.region>=0:
		draw_rect(area,Color(L.REGIONS[s.region][5],0.091))
		region_motes(area,s.region)
	wash(Rect2(-origin.x,row+h-45,size.x,fade+45),Color(NIGHT,0),NIGHT)
	wash(Rect2(-origin.x,row+h+fade,size.x,90),NIGHT,Color(NIGHT,0))
	var hue = Color(L.CULTS[chosen][2])
	for side in [-1,1]:
		var light = Vector2(W/2+side*span*0.45,row+h*0.54)
		glow(light,h*0.87,hue,0.27)
	if s.faith:
		draw_rect(area,Color(0.9,0.04,0.01,s.faith*(0.017+0.006*sin(clock*2))))
	var cx = W/2
	var fs = 30 if phone else (26 if W>=1100 else 21)
	var bar_h = fs*1.19
	var d = (row-top)*(1.02 if s.foe in Run.BOSSES or s.foe in Run.ABYSS_BOSSES or s.foe in [Run.NAME_EATER,Run.LAST_GOD] else 0.958)
	var bar_w = minf(span*0.46,maxf(fs*7.9,d*1.04))
	var bar = Rect2(cx-bar_w/2,row-bar_h-5,bar_w,bar_h)
	var throne = Rect2(cx-d*0.46,top+7,d*0.92,row-top-bar_h*0.54-11)
	var c = Vector2(cx,top+d*0.51+sin(clock*2)*2)
	var aura = Color(HALOS[s.foe])
	var wing = minf(388,(span-d-24)/2)
	var dx = d/2+wing/2+8
	var foe = L.FOES[s.foe]
	var wind = clampf((impact_time-0.45)*2,0,1)
	var pulse = 0.5+0.5*sin(clock*3)
	glow(c,d*0.86,aura,0.48+pulse*0.18)
	if game.damage()>=s.enemy:
		glow(c,d*0.84,GOLD,0.42+0.29*pulse)
	for side in [-1,1]:
		var point = Vector2(cx+dx*side,c.y)
		var w = wing-(19 if phone else 9)
		if phone: point.x += side*5
		var bh = fs*(2.92 if phone and side<0 else 2.03)
		var panel = Rect2(point-Vector2(w,bh)/2,Vector2(w,bh))
		var path = cut(panel,fs*0.47)
		stain(path,Color(NIGHT,0.97))
		draw_colored_polygon(path,Color(aura,0.14))
		rim(path,GOLD if game.damage()>=s.enemy else LINE,1.5)
		rim(cut(panel.grow(-4),fs*0.38),Color(GOLD,0.42),1)
		if side<0:
			if phone:
				ink_lines(foe[1].replace(" ","\n") if foe[1].count(" ")==1 else foe[1],point.x,point.y,w-21,bh-7,fs-3,GOLD)
			else:
				label(foe[1],point.x,point.y,fs,GOLD,w-25)
			star(point-Vector2(0,bh/2),fs*0.38,GOLD)
		else:
			foe_counter(panel,fs,false)
			if not s.get("guide",false):
				var reminder = game.tide_text() if s.tide>=0 else "Нажмите скрещённые мечи для атаки и завершения хода."
				tip_target("turn",panel,"Ход %d. "%s.turn+reminder)
			if s.poison>0:
				var dims = Vector2(minf(w,fs*5.35),fs*1.65)
				var poison_panel = Rect2(point-Vector2(dims.x/2,bh/2+dims.y+fs*0.14),dims)
				foe_counter(poison_panel,fs,true)
				if not s.get("guide",false): tip_target("poison",poison_panel,"Яд добавит %d урона. После атаки останется %d."%[s.poison,game.next_poison()],true)
		gem(point.x,point.y+bh/2,fs*0.17,GOLD)
	hit(Rect2(cx-span/2,top,span,row-top),"foe")
	battle_niche(throne,aura,true,game.damage()>=s.enemy)
	c.y = throne.get_center().y+sin(clock*1.8)*2
	if wind>0:
		c.y += d*0.12*sin(wind*TAU)
		c.x += 6*sin(wind*33)*sin(wind*PI)
	foe_figure(c,throne.size.y)
	if rite=="cast" and rite_time>0 and rite_time<0.5:
		var t = 1-rite_time/0.5
		glow(c,d*0.8,hue,0.8*(1-t))
		draw_arc(c,d*(0.15+0.45*t),0,TAU,64,Color(hue,1-t),4,true)
	if flash>0: glow(c,d*0.56,RED,flash)
	box(bar,Color("1b0c13"),GOLD,2)
	blood(bar)
	var mid = bar.get_center()
	draw_line(bar.position+Vector2(9,5),Vector2(bar.end.x-9,bar.position.y+5),Color("ffc98c6e"),1.4,true)
	symbol("Жизнь",mid-Vector2(fs*2.41,0),fs*0.44,RED)
	label("%d / %d"%[s.enemy,game.foe_life(s.foe)],cx+fs*0.35,mid.y,fs-2,TEXT,bar.size.x-fs*2.25)
	if impact_time>0:
		for i in 3:
			var base = Vector2(cx+(i-1)*span/3,row+h*0.55)
			var forward = impact_time>0.7
			if not (attack_from[i] if forward else impact[i]!=""): continue
			var a = base if forward else c
			var b = c if forward else base
			var u = ((0.95 if forward else 0.7)-impact_time)*4
			if u>1.3: continue
			var pos = a.lerp(b,minf(1,u))
			var col = GOLD if forward else RED
			glow(pos,fs*1.52,col,0.7)
			burst(b,fs*2.85,(u-0.77)*2,col)
			draw_line(a.lerp(b,maxf(0,u-0.31)),pos,col,6,true)
			star(pos,25,col)
			if u>0.83:
				var v = Vector2(1,-1)*fs*1.6
				draw_line(b-v,b+v,TEXT,4,true)
		if dealt and impact_time<0.73:
			var progress = 1-impact_time/0.73
			if strike_combo:
				burst(c,d*0.73,progress,GOLD)
				draw_arc(c,d*(0.24+progress*0.54),0,TAU,56,Color(GOLD,1-progress),3,true)
			floating(c+Vector2(d*0.34,d*0.1),"−%d"%dealt,progress,fs+(25 if strike_combo else 16),GOLD if strike_combo else TEXT)

func legend_effect(c,d,t,kind):
	var fade = sin(PI*t)
	var tint = [Color("92baff"),Color("ffdf83"),Color("f599dc")][kind]
	glow(c,d*(0.6+t*0.52),tint,0.56*fade)
	match kind:
		0:
			# Wings of the night raven close around the reflected blow.
			for side in [-1,1]:
				for i in 8:
					var v = Vector2(side*(0.58+0.07*i),-1.0+i*0.14)
					var a = c+Vector2(side*0.22,0.05)*d
					var b = a+v.rotated(side*(t-0.58)*1.48)*d*fade*0.77
					var normal = (b-a).orthogonal()*0.10
					var mid = a.lerp(b,0.42)
					var feather = PackedVector2Array([a,mid+normal,b,mid-normal*0.45])
					stain(feather,Color("141832",fade))
					rim(feather,Color(tint,fade),1.6)
		1:
			for i in 20:
				var v = Vector2.from_angle(TAU*i/20+t*0.3)
				var a = c+v*d*(0.33+t*0.21)
				var b = a+v*d*fade*(0.39 if i%2 else 0.24)
				draw_line(a,b,Color(tint,fade),3.7,true)
				if i%2: star(b,d*0.069*fade,Color(TEXT,fade))
			draw_arc(c,d*(0.3+0.59*t),0,TAU,64,Color(tint,fade),3.5,true)
		2:
			for i in 8:
				var a = TAU*i/8+t*1.52
				var p = c+Vector2.from_angle(a)*d*(0.77-t*0.41)
				var delta = Vector2.from_angle(a)*d*0.12
				var path = PackedVector2Array([p+delta,p+delta.orthogonal()*0.64,p-delta,p-delta.orthogonal()*0.64])
				rim(path,Color(tint,fade),3.2)
				star(p,d*0.055*fade,Color(GOLD,fade))

func fighter(i,r,after,over=false):
	var unit = old_field[i] if impact_time>0.45 else s.field[i]
	var danger = s.hits[i]>0 and game.damage()<s.enemy and impact_time<=0.27
	lanes.append(r)
	var acting = dragging if dragging>=0 else pick
	var ready = acting>=0 and not Run.is_spell(s.hand[acting]) and game.card(s.hand[acting])[1]<=s.mana
	var marked = (focus==i and dragging<0) or (not unit and ready)
	var col = GOLD if marked or over else (RED if danger else LINE)
	if i==drag_lane: col = GREEN
	var cx = r.get_center().x
	var h = r.size.y
	var fs = 33 if phone else (28 if W>=1100 else 21)
	var y = r.position.y
	var d = minf(r.size.x*1.016,h-fs*(1.72 if danger else 1.12))
	var center = Vector2(cx,y+h*0.54+maxf(0,(fs*1.28 if danger else 0)+d*0.5-h*0.54))
	var base = center+Vector2.DOWN*d*0.30
	var ring = minf(r.size.x*0.41,h*0.51)
	if danger: glow(center,ring*1.25,RED,0.31+sin(clock*4)*0.1)
	var landing = card_motion.landing(i,clock)
	if unit and landing>=card_motion.ARRIVAL:
		draw_colored_polygon(oval(base+Vector2(7,4),ring*0.92,ring*0.32),Color("050303cf"))
		var frozen = s.frost==i and impact_time<=0.45
		var hue = BLUE if frozen else Color(L.CULTS[Run.cult(unit.id,chosen)][2])
		var title_h = fs*1.06 if h>=fs*7.5 else 0.0
		var bottom = r.end.y-5-title_h
		var height = bottom-y-fs*1.47
		var frame_w = minf(r.size.x*0.83,height*1.18)
		var frame = Rect2(cx-frame_w/2,bottom-height,frame_w,height-fs*0.44)
		d = minf(frame.size.y,frame_w)*1.02
		center = frame.get_center()-Vector2(0,fs*0.05)
		if marked or over: glow(center,d*0.85,hue,0.82)
		battle_niche(frame,hue,false,marked or over or unit.up)
		var beat = clock*(1.55+Run.slot_of(unit.id)*0.27)+i*2
		var pos = center+Vector2(1.7*cos(beat),sin(beat)*(2.2+Run.slot_of(unit.id)))
		if landing<1.0:
			var unfold = smoothstep(card_motion.ARRIVAL,1.0,landing)
			pos.y += d*0.14*(1.0-unfold)
			d *= 0.55+0.45*unfold
		if rite_time>0 and rite_lane==i and rite=="boost":
			d *= 1.0+0.15*sin(PI*clampf((0.78-rite_time)/0.31,0,1))
		if impact_time>0.7:
			var leap = sin((impact_time-0.7)*4*PI)
			pos += Vector2((1-i)*0.25,-0.43)*d*leap
		if impact_time>0.18 and impact_time<0.45 and impact[i]!="": pos.x += sin(impact_time*58)*5
		if unit.up: glow(pos,d*0.64,GOLD,0.38)
		card_figure(unit.id,pos+Vector2(5,8),d,Color("080302a9"))
		card_figure(unit.id,pos,d,Color("92b9ce") if frozen else Color.WHITE)
		if frozen: sigil(pos,d*0.44,BLUE)
		if impact_time>0 and impact[i]!="": burst(pos,d*0.78,(0.51-impact_time)*3.1,RED)
		if unit.up:
			var seal = frame.position+Vector2(frame.size.x*0.14,frame.size.y*0.24)
			draw_circle(seal,fs*0.51,INK)
			draw_arc(seal,fs*0.51,0,TAU,24,GOLD,1.8,true)
			star(seal,fs*0.42,GOLD)
		battle_values(Vector2(cx,bottom-fs*0.56),minf(r.size.x-3,maxf(frame_w*1.12,fs*5.7)),fs*1.16,game.power(unit),unit.hp,marked)
		if title_h:
			var plate = Rect2(cx-r.size.x*0.47,bottom+1,r.size.x*0.94,title_h)
			stain(cut(plate,9),Color("130e13eb"))
			label(game.card(unit.id)[0],cx,plate.get_center().y,fs-3,hue,plate.size.x-12)
	else:
		altar(center,ring,RED if danger and drag_lane!=i else col,marked or danger)
		label("+" if marked else ["I","II","III"][i],cx,center.y,fs*1.4,col)
		if marked: glow(center,fs*1.65,col,0.42+sin(clock*4)*0.19)
	if not unit and s.foe==Run.NAME_EATER and s.frost==i:
		sigil(center,minf(ring*0.69,h*0.245),BLUE)
		label("Без силы",cx,y+h*0.892,fs-4,BLUE,r.size.x-12)
	if danger:
		var text = str(game.incoming(i))
		var breach = s.get("breach",-1)==i
		if breach:
			if not unit: text += " · Пробой"
			elif game.hero_hit(i): text += " · Вам −%d"%game.hero_hit(i)
			elif not after[i]: text += " · Гибель"
			elif after[i].revived and not unit.revived: text += " · Восстанет"
			else: text += " · Щит"
		elif unit and not after[i]: text += " · Гибель"
		elif unit and after[i].revived and not unit.revived: text += " · Восстанет"
		var w = minf(r.size.x-4,fs*(2.45 if text.length()<3 else 8))
		var p = Vector2(cx,y+fs*0.66)
		var flag = Rect2(p-Vector2(w/2,fs*0.65),Vector2(w,fs*1.3))
		stain(clasp(flag),Color("901d12"))
		if breach: rim(clasp(flag),GOLD,2)
		if not s.get("guide",false) and pick<0:
			var hint = "Пустое место. Вы получите %d урона."%game.unguarded(i)
			if unit:
				if not after[i]: hint = "Союзник погибнет."
				elif after[i].revived and not unit.revived: hint = "Союзник примет удар и восстанет с 1 жизнью."
				else: hint = "После удара у союзника останется %d жизни."%after[i].hp
			if breach:
				hint += " Пробой передаёт вам до 3 урона сверх здоровья защитника. Усиление останавливает пробой."
			tip_target("intent%d"%i,flag.grow(4),hint,true)
		label(text,cx,p.y,fs,TEXT,w-17)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-10,fs*0.59),p+Vector2(0,fs*0.97),p+Vector2(10,fs*0.59)]),RED)
	if rite_time>0 and rite_lane==i:
		var t = maxf(0.025,1-rite_time/0.78)
		if rite=="offer" and offered_id>=0 and t<0.65:
			var lift = smoothstep(0.0,0.65,t)
			card_figure(offered_id,center+Vector2.UP*h*0.34*lift,d*(1.0-0.64*lift),Color(Color.WHITE,1.0-lift))
			burst(center,ring,t,RED)
		if legend_flash>=0: legend_effect(center,d,t,legend_flash)
		var ink = Color(L.CULTS[chosen][2]) if rite=="summon" else (GOLD if rite=="boost" else RED)
		glow(center,ring,ink,1-t)
		rim(oval(base,ring*t,ring*t*0.38),Color(ink,1-t),3)
	if impact_time>0 and impact_time<0.45 and impact[i]!="":
		var t = 1-impact_time/0.45
		if old_field[i] and not unit and t<0.72:
			var fall = smoothstep(0.0,0.72,t)
			card_figure(old_field[i].id,center+Vector2.DOWN*h*0.21*fall,d*(1.0-0.45*fall),Color(Color.WHITE,1.0-fall))
		if old_field[i]: floating(center,impact[i],t,fs+12,RED)

var finish_time = 0.0

func final_impact():
	var t = 1-finish_time/0.69
	var pos = Vector2(W/2,H*(0.39+t*t*0.17))
	var d = minf(W,H)*0.52
	var shade = RED if s.phase=="lost" else GOLD
	draw_rect(Rect2(-origin,size),Color(0.03,0.01,0.015,1-t*t))
	glow(pos,d*0.78,shade,1-t)
	foe_figure(pos,d,1-t*t)
	for i in 3:
		if not attack_from[i]: continue
		var point = pos+Vector2((i-1)*W*0.32,H*0.5)*(1-clampf(t*3,0,1))
		star(point,28,Color(GOLD,1-t))
	burst(pos,d,(t-0.27)/0.73,shade)
	if legend_flash>=0: legend_effect(pos,d,t,legend_flash)
	if strike_combo: label(strike_combo,pos.x,pos.y+d*0.61,36,Color(GOLD,1-t*t),W-52)
	if t>0.27 and dealt>0: floating(pos,"−%d"%dealt,t,48,TEXT)

var dragging = -1
var drag_point = Vector2.ZERO
var drag_lane = -1
var card_motion = preload("res://card_motion.gd").new()
var mark_slot = -1
var mark_time = -1.0
var hand_lift = {}
var hand_sizes = {}
var hand_x = {}
var hand_layout = Vector2.ZERO
var hand_clock = 0.0
var lanes = []
var hand_rects = {}
var notice = ""
var notice_until = 0.0
var notice_seen = false

func clear_card_motion():
	card_motion.clear()
	hand_lift.clear()
	hand_sizes.clear()
	hand_x.clear()
	hand_rects.clear()
	mark_slot = -1

func start_deal(keep=-1):
	card_motion.deal(s.hand,clock,keep)
	hand_layout = size
	hand_x.clear()
	hand_sizes.clear()
	hand_lift.clear()
	mark_slot = -1

func cancel_gesture():
	gesture_kind = ""
	held = []
	dragging = -1
	drag_lane = -1

const SPELL_DROP = 3

func spell_area():
	var top_y = 98 if phone else 67
	return Rect2(14,top_y,W-28,lanes[0].end.y-top_y)

func drop_target(point):
	if dragging<0 or lanes.is_empty() or game.card(s.hand[dragging])[1]>s.mana: return -1
	if Run.is_spell(s.hand[dragging]):
		return SPELL_DROP if spell_area().has_point(point) and not game.spell_summary(s.hand[dragging]).is_empty() else -1
	for i in lanes.size():
		if s.get("guide",false) and i!=1: continue
		if second_lesson() and i!=lesson_lane() and not lesson_ready(): continue
		if lanes[i].grow_individual(4,4,4,20).has_point(point) and s.field[i]==null: return i
	return -1

func drag_motion(point):
	if dragging<0 and held and held_from.distance_to(point)>24:
		if held[1]=="card":
			dragging = held[2]
			card_motion.arrivals.erase(dragging)
			pinned_tip = ""
		held = []
	if dragging>=0:
		drag_point = point
		drag_lane = drop_target(point)

func release_card(point):
	var slot = dragging
	var lane = drop_target(point)
	var pose = dragged_pose(slot,point)
	card_motion.poses[slot] = pose
	cancel_gesture()
	if lane==SPELL_DROP:
		activate("cast",slot)
		buttons.clear()
	elif lane>=0:
		pick = slot
		focus = -1
		activate("lane",lane)
		buttons.clear()
	if lane>=0: return
	card_motion.receive(slot,pose,clock,0.2)
	if second_lesson() and not lesson_ready() and not Run.is_spell(s.hand[slot]):
		lesson_note = "Найдите красное число. Прикройте круг под ним." if not s.field[lesson_lane()] else "Вы уже под защитой. Попробуйте заклинание."
		return
	if game.card(s.hand[slot])[1]>s.mana:
		battle_notice("Не хватает маны")
	elif Run.is_spell(s.hand[slot]):
		if game.spell_summary(s.hand[slot]).is_empty():
			battle_notice("Сейчас заклинание не даст эффекта")
	elif not null in s.field:
		battle_notice("Все места заняты")

func battle_notice(words,seconds=1.4):
	if second_lesson() or last_lesson():
		lesson_note = words
	else:
		notice = words
		notice_until = clock+seconds

func dragged_pose(slot,point):
	var r = hand_rects[slot]
	var c = point-Vector2(0,82 if phone else 57)
	c = c.clamp(Vector2(82,88),Vector2(W-82,H-82))
	var tilt = clampf((c.x-r.get_center().x)/W,-0.5,0.5)*0.23
	return {"id":s.hand[slot],"center":c,"size":r.size,"angle":tilt,"scale":Vector2.ONE*0.78,"back":false}

func moving_card():
	var pose = dragged_pose(dragging,drag_point)
	var id = pose.id
	var c = pose.center
	var r = hand_rects[dragging]
	var col = GOLD if drag_lane>=0 else (RED if game.card(id)[1]>s.mana else TEXT)
	draw_line(r.get_center(),c,Color(col,0.46),3,true)
	glow(c,116,col,0.4)
	var d = 146 if phone else 111
	draw_flying_card(pose)
	if Run.is_spell(id):
		rim(cut(spell_area(),20),GOLD if drag_lane==SPELL_DROP else MAGIC,3)
	elif drag_lane>=0: rim(oval(lanes[drag_lane].get_center(),d*0.68,d*0.27),GOLD,3)

func draw_flying_card(pose):
	var r = Rect2(-pose.size*0.5,pose.size)
	draw_set_transform(origin+pose.center,pose.angle,pose.scale)
	stain(cut(Rect2(r.position+Vector2(5,12),r.size),13),Color("040916a0"))
	if pose.back:
		box(r,INK,STOCK,3)
		rim(cut(r.grow(-9),11),LINE,2)
		var radius = minf(r.size.x,r.size.y)*0.24
		for i in 16:
			var ray = Vector2.from_angle(i*TAU/16)
			draw_line(ray*radius,ray*radius*(1.38 if i%2 else 1.57),GOLD,2,true)
		draw_circle(Vector2.ZERO,radius,STOCK)
		draw_circle(Vector2.ZERO,radius*0.88,NIGHT)
		star(Vector2.ZERO,radius*0.55,SEAL)
	else:
		box(r,INK,MAGIC if Run.is_spell(pose.id) else STOCK,3)
		draw_card_front(r,pose.id,false)
	draw_set_transform(origin)

func draw_departures():
	for f in card_motion.departures:
		var t = card_motion.progress(f,clock)
		var pose = f.from.duplicate()
		if f.kind=="discard":
			var end = Vector2(-pose.size.x*0.55,H+pose.size.y*0.35)
			pose.center = pose.center.lerp(end,t*t)+Vector2.UP*sin(PI*t)*34
			pose.angle -= t*0.65
			pose.scale *= 1.0-0.42*t
		else:
			var spell = f.kind=="spell"
			var target = Vector2(W/2,lanes[1].position.y*0.57) if spell else lanes[f.lane].get_center()
			var travel = clampf(t/card_motion.ARRIVAL,0,1)
			var arc = sin(travel*PI)
			var finish = smoothstep(0.6,1.0,t)
			pose.center = pose.center.lerp(target,smoothstep(0.0,1.0,travel))
			pose.center += Vector2((target.x-W/2)*0.12,-pose.size.y*0.28)*arc
			pose.angle = lerpf(pose.angle,0.0,travel)+arc*(0.14 if spell else -0.09)
			pose.scale *= (1.0+0.12*arc)*(1.0-finish)
			var color = MAGIC if spell else GOLD
			glow(pose.center,pose.size.x*0.72,color,0.46*arc)
			burst(target,pose.size.x*0.69,finish,color)
		if pose.scale.y>0.04: draw_flying_card(pose)

# Every name in the hand shares one size. If a long one would shrink the row, names take two lines.
var hand_name = 0
var hand_name_rows = 1

func fit_names(width):
	var base = 29 if phone else 19
	var names = []
	for id in s.hand:
		if id!=null: names.append(card_data(id)[0])
	hand_name_rows = 1
	hand_name = base
	for t in names:
		while hand_name>10 and text_width(t,hand_name)>width: hand_name -= 1
	if hand_name>=base*0.88: return
	hand_name_rows = 2
	hand_name = int(base*0.88)
	for t in names:
		for word in t.split(" "):
			while hand_name>10 and text_width(word,hand_name)>width: hand_name -= 1

func hand_row(y,stride,height,room=-1.0):
	var count = s.hand.size()-s.hand.count(null)
	# Four cards (a held card plus a fresh hand) shrink only as far as the row needs.
	if room<0: room = stride*3.0
	if count>3 and count*stride>room:
		var scale_factor = room/(count*stride)
		y += height*(1-scale_factor)*0.5
		stride *= scale_factor
		height *= scale_factor
	fit_names(stride-28)
	if count==0 and not guided_turn():
		var mid = y+height*0.5
		var fs = 30 if phone else 23
		var w = minf(stride*2.7,580)
		trim(W/2,mid-fs*1.94,w*0.53)
		label("В руке нет карт",W/2,mid-fs*0.66,fs+3,GOLD,w)
		var next = "Усильте союзника или атакуйте" if s.mana>0 and s.field.any(func(u): return u and not u.up) else "Нажмите на мечи, чтобы завершить ход"
		if not last_lesson():
			label(next,W/2,mid+fs*0.74,fs-2,TEXT,w)
		trim(W/2,mid+fs*1.98,w*0.53)
	var n = 0
	var dt = maxf(0,clock-hand_clock)
	hand_clock = clock
	if hand_layout!=size:
		hand_layout = size
		clear_card_motion()
	hand_rects.clear()
	for i in s.hand.size():
		var id = s.hand[i]
		if id==null:
			hand_x.erase(i)
			hand_lift.erase(i)
			hand_sizes.erase(i)
			card_motion.poses.erase(i)
			continue
		var target = W/2+(n-(count-1)*0.5)*stride
		var current = lerpf(hand_x.get(i,target),target,1-exp(-dt*17))
		hand_x[i] = target if absf(current-target)<0.6 else current
		var dimensions = Vector2(stride-10,height)
		var current_size = hand_sizes.get(i,dimensions).lerp(dimensions,1-exp(-dt*17))
		hand_sizes[i] = dimensions if current_size.distance_to(dimensions)<0.6 else current_size
		var r = Rect2(Vector2(hand_x[i],y+height/2)-hand_sizes[i]/2,hand_sizes[i])
		hand_rects[i] = r
		if dragging!=i: hand_card(r,i,id,n-(count-1)*0.5,dt)
		n += 1

func crisis_border():
	if game.damage()>=s.enemy: return
	var risk = game.exposed_damage()
	var lethal = risk>=s.hp
	if not lethal and s.hp>6 and s.hp-risk>3: return
	var pulse = pow(0.5+0.5*sin(clock*4.6),3)
	var shade = Color("bf4d41") if lethal else Color("b51115")
	var depth = minf(size.x,size.y)*(0.125 if lethal else 0.085)
	var outer = Color(shade,(0.39 if lethal else 0.19)+0.14*pulse)
	var clear = Color(shade,0)
	var rect = Rect2(-origin,size)
	var corners = [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
	for i in 4:
		var a = corners[i]
		var b = corners[(i+1)%4]
		var delta = (b-a).normalized().rotated(PI/2)*depth
		draw_polygon(PackedVector2Array([a,b,b+delta,a+delta]),PackedColorArray([outer,outer,clear,clear]))

func burst(c,r,t,col):
	if t<=0 or t>=1: return
	glow(c,r*(0.45+t),col,0.79*(1-t))
	for j in 14:
		var v = Vector2.from_angle(j*2.4)*r*(0.6+0.37*sin(j*7.0))
		var p = c+v*(1-pow(1-t,3))+Vector2.DOWN*r*0.32*t*t
		draw_line(p-v*(1-t)*0.24,p,Color(col,1-t),3,true)

func gothic_header(y):
	var x = W/2
	var plate = clasp(Rect2(x-y*1.2,1,y*2.4,y*2-2))
	stain(plate,INK)
	rim(plate,LINE,2)
	stain(clasp(Rect2(x-y*1.12,5,y*2.24,y*2-10)),NIGHT)
	for side in [-1,1]:
		for k in [-1,1]:
			var p = Vector2(x+side*y*0.92,y+k*y*0.68)
			var end = Vector2(x+side*y*4.16,y+k*y*0.87)
			draw_line(p,end,Color("6b4929"),2.6,true)
			draw_line(p+Vector2.UP,end+Vector2.UP,GOLD,0.9,true)
			gem(end.x,end.y,y*0.095,GOLD)
		for j in 5:
			var p = Vector2(x+side*y*(1.38+0.56*j),y*0.14)
			draw_line(p,p+Vector2(0,y*0.16),LINE,1,true)
			gem(p.x,p.y+y*0.16,y*0.065,LINE)
func hand_card(r,i,id,offset,dt):
	var selected = pick==i
	var lift = 7 if phone else 4
	if not s.get("guide",false): r.position.y += (abs(offset)-1)*lift*1.24
	var up = 1.0 if selected else (0.62 if dragging<0 and overlay=="" and hand_rects[i].has_point(hover) else 0.0)
	hand_lift[i] = lerpf(hand_lift.get(i,0.0),up,1.0-exp(-dt*21))
	r.position.y -= hand_lift[i]*lift*1.65
	if mark_slot==i and clock-mark_time<0.24:
		r.position.y -= sin((clock-mark_time)*PI/0.24)*lift*1.7
	pivot = r.get_center()
	hand_angle = 0.0 if s.get("guide",false) else offset*(0.067 if phone else 0.052)*(1.0-hand_lift[i])
	var pose = card_motion.pose_for_hand(i,id,r,hand_angle,clock,Vector2(W,H))
	# Keep the landing slot available to fast players and the tutorial.
	var hot = hit(r,"card",i)
	if card_motion.arrivals.has(i):
		draw_flying_card(pose)
		hand_angle = 0.0
		return
	draw_set_transform(origin+pivot-pivot.rotated(hand_angle),hand_angle)
	if selected: glow(pivot,r.size.y*0.82,GOLD,0.45)
	stain(cut(Rect2(r.position+Vector2(2,5),r.size),13),Color("090604bd"))
	box(r,INK,GOLD if selected or hot else (MAGIC if Run.is_spell(id) else LINE),4 if selected else 2)
	draw_card_front(r,id,true)
	hold_mark(r,i)
	draw_set_transform(origin)
	hand_angle = 0.0

func draw_card_front(r,id,interactive):
	var price = game.card(id)[1]
	var st = [0,0] if Run.is_spell(id) else game.stats(id)
	card_face(r,id,st[0]+game.extra_attack(),st[1],price,interactive)
	if not Run.is_spell(id) and s.traits[id]: star(Vector2(r.end.x-17,r.position.y+18),13,GOLD)
	if interactive and price>s.mana: stain(cut(r,14),Color("08060472"))

# Bookmark on the card's top edge: tap to keep the card for the next turn.
func hold_mark(r,i):
	var last_turn = i==0 and s.get("held",false)
	var marked = s.get("hold",-1)==i
	if not last_turn and not game.can_hold(i): return
	var fs = 30 if phone else 21
	var w = fs*1.45
	var c = Vector2(r.end.x-w*1.15,r.position.y-fs*0.35)
	var ribbon = PackedVector2Array([c+Vector2(-w/2,0),c+Vector2(w/2,0),c+Vector2(w/2,fs*2.3),c+Vector2(0,fs*1.75),c+Vector2(-w/2,fs*2.3)])
	if last_turn:
		# Gold ribbon and frame: this card came from last turn and must be used or lost.
		rim(cut(r.grow(-3),13),Color(GOLD,0.85),2.4)
		stain(ribbon,Color("8a6a32"))
		rim(ribbon,GOLD,1.4)
		star(c+Vector2(0,fs*0.85),fs*0.32,TEXT)
		return
	if marked:
		rim(cut(r.grow(-3),13),Color("d2503f"),3)
	# Until the player first uses a bookmark, they glow to draw the eye.
	var show_bookmark = bookmark_lesson() if second_lesson() else not s.profile.get("hold_taught",false)
	if not marked and show_bookmark:
		glow(c+Vector2(0,fs*1.1),fs*1.7,GOLD,0.3+0.25*sin(clock*4))
	# Unmarked bookmarks must read on any art: parchment fill, gold edge, a notch mark.
	stain(ribbon,Color("c8392f") if marked else Color("e3cfa4"))
	rim(ribbon,GOLD if marked else Color("7a4a22"),2.2)
	if marked: star(c+Vector2(0,fs*0.85),fs*0.34,TEXT)
	else:
		var m = c+Vector2(0,fs*0.85)
		draw_line(m-Vector2(fs*0.28,0),m+Vector2(fs*0.28,0),Color("7a2a1e"),fs*0.12,true)
		draw_line(m-Vector2(0,fs*0.28),m+Vector2(0,fs*0.28),Color("7a2a1e"),fs*0.12,true)
	if s.get("guide",false) or overlay!="": return
	var centre = c+Vector2(0,fs*1.1)
	var touch = pivot+(centre-pivot).rotated(hand_angle)
	var area = Rect2(touch-Vector2(w*1.2,fs*1.5),Vector2(w*2.4,fs*3))
	# Above the card itself, below stat and ability tips.
	var below = buttons.find_custom(func(b): return b[1]=="card" and b[2]==i)
	buttons.insert(below if below>=0 else 0,[area,"hold",i])
	if area.has_point(hover):
		rim(ribbon,TEXT,2)
		tip_targets["hold_%d"%i] = [area,"Отложить карту: в следующем ходу она придёт четвёртой. Отложить можно одну карту, и только на один ход."]
		hovered_tip = "hold_%d"%i

func battle_hint(x,y,w):
	var hint = ""
	var free_turn = last_lesson()
	if dragging>=0:
		if game.card(s.hand[dragging])[1]>s.mana: hint = "Не хватает @Мана"
		elif Run.is_spell(s.hand[dragging]):
			var summary = spell_preview(game.spell_effect(s.hand[dragging])).trim_prefix("Сейчас ")
			hint = ("Отпустите  ·  " if drag_lane==SPELL_DROP else "На поле  ·  ")+summary if summary else "Сейчас нет эффекта"
		elif not null in s.field: hint = "Все места заняты"
		elif drag_lane>=0: hint = "Отпустите для призыва"
		else: hint = "Перенесите на свободный круг"
	elif free_turn and game.damage()>=s.enemy:
		hint = "Урон %d, у врага %d жизни. Нажмите на мечи, чтобы победить."%[game.damage(),s.enemy]
	elif game.damage()>=s.enemy: hint = "Победный удар"
	elif game.exposed_damage()>=s.hp:
		var open_target = range(3).any(func(i): return not s.field[i] and game.unguarded(i)>0)
		hint = "Ответ врага смертелен"
		if open_target and game.drain()<s.hp: hint += " · закройте места под ударом"
		elif s.get("breach",-1)>=0 and s.field[s.breach] and game.hero_hit(s.breach) and s.mana: hint += " · усильте защитника от пробоя"
	elif clock<notice_until: hint = notice
	elif free_turn:
		if not lesson_note.is_empty(): hint = lesson_note
		elif not game.previous.is_empty(): hint = "Стрелка отменяет последнее действие до атаки."
		elif game.exposed_damage()>0: hint = "Прикройте круг под ударом или добейте врага первым."
		elif s.held: hint = "Карта с закладкой вернулась. Сыграйте её в этот ход."
		else: hint = "Призовите ещё одно существо или усильте союзника."
	elif rite_time>0 and rite!="summon": hint = s.message
	elif s.get("breach",-1)>=0 and s.hits[s.breach]>0:
		var lane = s.breach
		hint = "Пробой %s · "%["I","II","III"][lane]
		if not s.field[lane]: hint += "до 3 урона сквозь защитника. Поможет усиление"
		elif not game.hero_hit(lane): hint += "защитник примет весь удар"
		else:
			hint += "вам −%d здоровья"%game.hero_hit(lane)
			if s.mana: hint += " · усильте защитника"
		if s.foe!=Run.Foe.EXECUTIONER: hint += ("\n" if phone else "  ·  ")+game.enemy_intent()
	elif s.get("mentor",false) and s.stage==1 and s.turn<=2 and not s.ritual:
		if s.field.count(null)==3: hint = "8 рун откроют путь к финалу культа. Коснитесь глаза, чтобы узнать цену."
		else: hint = "Коснитесь союзника и выберите «В жертву», чтобы увидеть условия. Обряд добровольный."
	else:
		hint = game.enemy_intent()
		if game.chased(): hint = "Погоня −4@Жизнь" + (" · "+hint if hint else "")
		elif hint=="" and s.tide>=0: hint = tide_line()
		var note = ""
		if game.can_hold(s.get("hold",-1)): note = "Отложена · %s"%game.card(s.hand[s.hold])[0]
		elif s.get("held",false) and s.hand[0]!=null: note = "%s с прошлого хода · сыграйте сейчас"%game.card(s.hand[0])[0]
		elif not s.profile.get("hold_taught",false) and range(s.hand.size()).any(func(i): return game.can_hold(i)):
			note = "Закладка на карте откладывает её на следующий ход"
		if note: hint = (hint+("\n" if phone else "  ·  ") if hint else "")+note
	var combo = strike_combo if impact_time>0 else game.combo_text()
	if combo and dragging<0:
		if phone:
			label(combo,x,y-34,32,GOLD,w)
			y += 10
		else: hint = combo+"  ·  "+hint
	if hint!="":
		var color = GREEN if drag_lane>=0 else (RED if game.exposed_damage()>=s.hp else (GOLD if game.damage()>=s.enemy else TEXT))
		if free_turn and dragging<0 and not combo:
			mentor_panel(hint)
			return
		if phone: ink_lines(hint,x,y,w,66 if combo else 91,29,color)
		else: label(hint,x,y,22,color,w)
	else: trim(x,y,minf(360,w*0.5))

func battle():
	var after = game.forecast()
	var extra = H-720
	var x = W/2
	var span = W-40
	var w = span/3
	var spread = W>=1030 and H<930
	# Wide screens give the guardian more of the empty height above the lanes.
	var top_h = (152 if spread else 110)+extra*0.27
	var h = (162 if spread else 151)+extra*0.29
	var row = 67+top_h+55
	var hand = row+h+(73 if spread else 63)+extra*0.06
	var teaching = guided_turn() or last_lesson()
	if teaching: row = mini(row,hand-h-101)
	var stride = minf((W-464)/3,(H-hand-14)*1.09) if spread else w
	battlefield(67,row,h,span)
	for i in 3:
		var cx = x+(i-1)*w
		var r = Rect2(cx-w/2+5,row,w-10,h)
		fighter(i,r,after,hit(r,"lane",i))
	hand_row(hand,stride,H-hand-14 if spread else h,maxf(stride*3,W-2*((W-3*stride)*0.265+150)) if spread else -1.0)
	var cy = (row+h+hand)/2
	if guided_turn():
		lesson()
	elif dragging>=0:
		battle_hint(x,cy,span-30)
	elif focus>=0:
		var u = s.field[focus]
		var bonus = "+%d/+%d"%[game.boost_attack(),game.boost_life(u)]
		var fs = 23 if spread else 20
		seal_button("Уже усилен" if u.up else "Усилить %s  ·  1 мана"%bonus,Vector2(x-w,cy),w*0.94,fs,"boost",0,5,BLUE,s.mana>0 and not u.up)
		seal_button("История и эффект",Vector2(x,cy),w*0.94,fs,"inspect",u.id,4,GOLD)
		seal_button("Жертва принята" if s.ritual else "В жертву",Vector2(x+w,cy),w*0.94,fs,"confirm_offer",0,6,RED,not s.ritual)
	else:
		if pick>=0:
			card_info(s.hand[pick],x,cy+2,span-26)
		else:
			battle_hint(x,cy,span-30)
	if spread:
		var margin = (W-3*stride)/2
		var left = margin*0.53
		var right = W-left
		var mid = (H+hand)/2
		if teaching: hero_health(left,mid-42,1.08)
		else: hero_health(left,mid-52,1.3)
		mana_crystals(left,mid+64,minf(margin-32,270))
		var bw = minf(328,margin-22)
		if not game.previous.is_empty(): control_icon("undo",Vector2(right,mid-56),28)
		attack_button(right,mid+(0 if game.previous.is_empty() else 34),minf(bw,240),88)
	else:
		var foot = (hand+h+H)/2
		hero_health(x,foot,minf(1.0,(H-hand-h-12)/124.0))
		var undo = not game.previous.is_empty()
		mana_crystals(x-w-(31 if undo else 0),foot,minf(224,w-(80 if undo else 20)))
		if undo: control_icon("undo",Vector2(x-w*0.66,foot),24)
		attack_button(x+w,foot,minf(w-20,235),68)
	lesson_targets()

func effect_tag(r,id,interactive):
	var tag = ability_tag(id)
	var radius = 30 if phone else (23 if W>1100 else 18)
	var c = r.end-Vector2.ONE*(radius+3)
	if game.belongs(id,4,0): c.y = r.position.y+radius+3
	var active = false
	if interactive and not s.get("guide",false) and overlay=="":
		var touch = pivot+(c-pivot).rotated(hand_angle)
		var area = Rect2(touch-Vector2.ONE*radius*1.32,Vector2.ONE*radius*2.64)
		var key = "ability_%d_%d"%[id,clampi(int(c.x*3/W),0,2)]
		active = tip_target(key,area,game.description(id),true)
	draw_circle(c,radius,INK)
	draw_arc(c,radius,0,TAU,32,TEXT if active else GOLD,3 if active else 1.5,true)
	symbol(tag,c,radius*0.68,GOLD)

const BATTLE_TIPS = {
	"Сила":"Сила определяет, сколько урона союзник наносит при атаке.",
	"Жизнь":"Здоровье. При нуле существо погибает, а герой или враг проигрывает бой.",
	"Лечение":"Лечение восстанавливает потерянное здоровье. У героя максимум 24.",
	"Мана":"Мана нужна для призыва, заклинаний и усиления. Запас обновляется каждый ход.",
	"Урон":"Урон уменьшает здоровье цели. Чтобы победить, снизьте здоровье врага до нуля.",
	"Яд":"Яд на враге добавляет урон к вашей атаке. Обычно после атаки часть яда исчезает.",
	"Броня":"Защита уменьшает силу удара врага на указанное число.",
	"Руна":"Жертва зажигает одну руну. С 8 рунами нажмите на глаз для дара бога. Дар доступен раз за бой, после пробуждения дважды.",
	"Жертва":"Жертва убирает союзника с поля, даёт ману, ранит врага и зажигает руну. Доступна раз за ход.",
	"Магия":"Заклинание срабатывает сразу и не занимает место на поле.",
	"Гибель":"Гибель от удара врага. Добровольная жертва сюда не входит.",
	"Союзники":"Полный отряд занимает все три места на поле.",
	"Удар":"Пустое место оставляет вас без защиты. Пробой передаёт вам до 3 урона сверх здоровья защитника. Усиление останавливает пробой."
}

func battle_copy(id):
	return Run.battle_text(id,chosen if menu else s.hero)

func battle_bonuses(id):
	var slot = Run.slot_of(id)
	var rows = []
	for branch in 2:
		if game.has_trait(id,branch):
			rows.append([L.TRAITS[slot][branch][0],L.BATTLE_TRAITS[slot][branch]])
	if id in s.signs:
		var sign_id = s.signs[id]
		var spent = s.phase=="battle" and not game.sign_ready(id)
		rows.append([L.SIGNS[sign_id][0],"Знак уже сработал в этом бою" if spent else L.BATTLE_SIGNS[sign_id]])
	var form = game.form_of(id)
	if form>=0: rows.append([L.FORMS[form][0],L.BATTLE_FORMS[form]])
	return rows

func battle_effects(id):
	var rows = [[game.card(id)[0],battle_copy(id)]]+battle_bonuses(id)
	var fs = 29 if phone else 21
	var row = 153 if phone else 104
	var height = row*rows.size()+fs*5
	var w = minf(W-36,840)
	var x = W/2
	var top = (H-height)/2
	box(Rect2(x-w/2,top,w,height),INK,GOLD,2)
	for i in rows.size():
		var y = top+fs*0.55+i*row
		if i: trim(x,y,w*0.64)
		label(rows[i][0],x,y+fs*1.05,fs+3,GOLD,w-32)
		battle_line("effect%d"%i,rows[i][1],x,y+row*0.66,w-40,row*0.61,fs)
	btn("К бою",x,top+height-fs*2,w*0.67,"close",0,true,true,fs*2.7)

func spell_preview(e):
	var parts = []
	if e.damage: parts.append("%d@Урон"%e.damage)
	if e.heal: parts.append("+%d@Лечение"%e.heal)
	if e.guard: parts.append("−%d@Броня"%e.guard)
	if e.poison: parts.append("+%d@Яд"%e.poison)
	if e.attack or e.life: parts.append("Союзникам")
	if e.attack: parts.append("+%d@Сила"%e.attack)
	if e.life: parts.append("+%d@Жизнь"%e.life)
	return "Сейчас "+" ".join(parts) if parts else ""

# A value and its @stat stay together when text wraps. Keep the written explanations
# separate so opening a tooltip never requires knowing another symbol.
var text_row = 0
var term_transform = Transform2D.IDENTITY
var battle_lines = {}

func terms(t,x,y,width,height,fs,ink):
	text_row += 1
	battle_line("text%d"%text_row,t,x,y,width,height,fs,ink)

# Lines of one paragraph: [width, [[offset, width, text, stat, lead], ...]].
func flow_words(words,width,fs):
	var lines = [[0.0,[]]]
	var gap = fs*0.25
	for word in words:
		var w = text_width(word[0],fs)
		if word[1]!="": w += fs*(1.85 if word[0] else 1.53)
		var suffix = text_width(word[2],fs) if word[2] else 0.0
		var line = lines.back()
		if line[0]>0 and line[0]+gap+w+suffix>width:
			line = [0.0,[]]
			lines.append(line)
		if line[0]>0: line[0] += gap
		line[1].append([line[0],w,word[0],word[1],word[3]])
		line[0] += w
		if suffix:
			line[1].append([line[0],suffix,word[2],"",false])
			line[0] += suffix
	return lines

# When a rule starts with its trigger, the card page paints that part in rule_ink.
const RULE_LEADS = ["При призыве под удар","При призыве","При гибели от удара","После гибели от удара","При усилении","При жертве",
	"Первый призыв за бой","После заклинания","За пережитый удар","Удары по нему","Каждый удар по нему","Эволюция"]
var rule_ink = null

var layout_cache = {}

func battle_layout(t,width,height,size_max):
	var key = [t,width,height,size_max]
	if not layout_cache.has(key):
		if layout_cache.size()>500: layout_cache.clear()
		layout_cache[key] = fit_layout(t,width,height,size_max)
	return layout_cache[key]

func fit_layout(t,width,height,size_max):
	var paragraphs = []
	for paragraph in t.split("\n"):
		var lead = 0
		for phrase in RULE_LEADS:
			if paragraph.begins_with(phrase):
				lead = phrase.split(" ").size()
				break
		var words = []
		for word in paragraph.split(" ",false):
			var split = word.split("@")
			var kind = split[1] if split.size()>1 else ""
			var punctuation = ""
			if kind and kind[-1] in [".",",","!","?"]:
				punctuation = kind[-1]
				kind = kind.left(-1)
			words.append([split[0],kind,punctuation,words.size()<lead])
		paragraphs.append(words)
	var fs = maxi(10,int(size_max))
	while true:
		var lines = []
		var longest = 0.0
		for words in paragraphs:
			var best = flow_words(words,width,fs)
			var room = width
			while best.size()>1 and best[-1][0]<width*0.4 and room>width*0.6:
				room -= width*0.03
				var tighter = flow_words(words,room,fs)
				if tighter.size()>best.size(): break
				best = tighter
			lines.append_array(best)
		for line in lines: longest = maxf(longest,line[0])
		if (lines.size()*fs*1.5<=height and longest<=width) or fs==10: return [fs,lines]
		fs -= 1
	return []

func battle_line(scope,t,x,y,width,height,fs,ink=TEXT,align_left=false):
	var key = [t,width,height,fs]
	if not battle_lines.has(scope) or battle_lines[scope][0]!=key:
		battle_lines[scope] = [key,battle_layout(t,width,height,fs)]
	var layout = battle_lines[scope][1]
	fs = layout[0]
	var lines = layout[1]
	var index = 0
	for i in lines.size():
		var cy = y+(i-(lines.size()-1)*0.5)*fs*1.5
		var left = x-(width if align_left else lines[i][0])/2
		for item in lines[i][1]:
			var cx = left+item[0]+item[1]/2
			var kind = item[3]
			if not kind:
				if ink.get_luminance()<0.18:
					var baseline = cy+(FONT.get_ascent(fs)-FONT.get_descent(fs))*0.5
					draw_string(FONT,Vector2(round(left+item[0]),round(baseline)),item[2],HORIZONTAL_ALIGNMENT_LEFT,-1,fs,ink)
				else: label(item[2],cx,cy,fs,rule_ink if rule_ink!=null and item[4] else ink,item[1]+4)
				continue
			var col = stat_ink(kind)
			var rect = Rect2(left+item[0],cy-fs*0.67,item[1],fs*1.34)
			var touch = rect.grow_individual(fs*0.11,fs*0.08,fs*0.11,fs*0.08)
			if lines.size()==1:
				var extra = (minf(height,60 if phone else 42)-touch.size.y)/2
				touch = touch.grow_individual(0,extra,0,extra)
			if term_transform!=Transform2D.IDENTITY:
				touch = Rect2(term_transform*touch.get_center()-touch.size/2,touch.size)
			var prefix = "inline" if scope in ["unit","ally","spell","preview"] or scope.begins_with("effect") else "term"
			var active = tip_target("%s_%s_%d_%s"%[prefix,scope,index,kind],touch,BATTLE_TIPS[kind],true)
			index += 1
			var path = cut(rect,fs*0.23)
			stain(path,Color("160e0e"))
			draw_colored_polygon(path,Color(col,0.26 if active else 0.09))
			rim(path,TEXT if active else Color(col,0.75),2 if active else 1.2)
			var c = Vector2(rect.position.x+fs*0.77,cy)
			stat_icon(kind,c,fs*0.55,col)
			if item[2]: label(item[2],cx+fs*0.64,cy,fs,col,item[1]-fs*1.6)

func spell_info(id,x,y,width):
	var summary = spell_preview(game.spell_effect(id))
	var enabled = game.card(id)[1]<=s.mana and not summary.is_empty()
	var action = "Применить" if enabled else ("Мало маны" if game.card(id)[1]>s.mana else "Нет эффекта")
	if phone:
		battle_line("spell",battle_copy(id),x,y-45,width-22,53,28)
		battle_line("preview",summary,x,y+7,width-26,47,30,MAGIC)
		seal_button("История",Vector2(186,y+75),268,31,"inspect",id,4,MAGIC)
		btn(action,466,y+75,278,"cast",pick,true,enabled,78)
	else:
		var w = minf(232,width*0.28)
		var book_w = minf(165,width*0.19)
		seal_button("История",Vector2(x-(width-book_w)*0.5,y-2),book_w-8,19,"inspect",id,4,MAGIC)
		var tx = x+(book_w-w)/2
		battle_line("spell",battle_copy(id),tx,y-17,width-w-book_w-12,28,18)
		battle_line("preview",summary,tx,y+10,width-w-book_w-12,26,17,MAGIC)
		hit(Rect2(x-width/2+book_w,y-29,width-w-book_w,55),"inspect",id)
		btn(action,x+(width-w)*0.5,y-2,w,"cast",pick,true,enabled,49)

func card_info(id,x,y,width):
	if Run.is_spell(id):
		spell_info(id,x,y,width)
		return
	var card = game.card(id)
	var fs = 29 if phone else (20 if W>1100 else 17)
	var title = card[0]
	if game.form_of(id)>=0: title += " · "+L.FORMS[game.form_of(id)][0]
	elif Run.legendary(id): title += " · Легенда"
	elif s.traits[id]: title += " · Дар"
	if card[1]>s.mana: title += "  ·  Мало @Мана"
	elif not null in s.field: title += "  ·  Нет мест"
	else: title += "  ·  Выберите место"
	var area_w = minf(width,1190)
	var count = battle_bonuses(id).size()
	if not phone and count:
		var space = minf(area_w*0.24,200)
		seal_button("Эффекты +%d"%count,Vector2(x+(area_w-space)/2,y-2),space-8,20,"battle_effects",id,5,MAGIC)
		x -= space/2
		area_w -= space
	var edge = x-area_w/2
	var icon = Vector2(edge+fs*1.1,y)
	var info_rect = Rect2(edge,y-(71 if phone else 30),area_w,130 if phone else 57)
	var active = tip_target("inline_ability",Rect2(icon-Vector2.ONE*fs,Vector2.ONE*fs*2),game.description(id),true)
	draw_circle(icon,fs,TEXT if active else GOLD)
	draw_circle(icon,fs-2,INK)
	symbol(ability_tag(id),icon,fs*0.71,GOLD)
	var tx = x+fs*1.1
	var room = area_w-fs*2.5
	var title_y = y-(52 if phone else 18)
	label(title,tx,title_y,fs,GOLD,room)
	battle_line("unit",battle_copy(id),tx,y+(6 if phone else 7),room,85 if phone else 33,28 if phone else 20)
	hit(Rect2(tx-room/2,title_y-fs*0.5,room,fs),"inspect",id)
	hit(info_rect,"inspect",id)

func stat_pair(x,y,atk,hp,fs):
	symbol("Сила",Vector2(x-1.96*fs,y),fs*0.55,GOLD)
	label(atk,x-fs,y,fs,TEXT)
	symbol("Жизнь",Vector2(x+0.58*fs,y),fs*0.52,RED)
	label(hp,x+1.6*fs,y,fs,TEXT)

func card_footer(id,x,y,atk,hp,fs,width):
	if Run.is_spell(id):
		var ribbon = Rect2(x-width*0.445,y-fs*0.53,width*0.89,fs*1.06)
		stain(cut(ribbon,fs*0.32),Color("482454"))
		rim(cut(ribbon,fs*0.32),MAGIC,1.5)
		label("Заклинание",x,y,fs-3,TEXT,width-27)
	else: battle_values(Vector2(x,y),width-13,fs*1.06,atk,hp)

func card_face(r,id,atk,hp,cost,interactive):
	var pic = r.grow(-5)
	var fs = 34 if phone else 22
	# Extra plaque height for two-line names.
	var extra = maxf(0,hand_name*2.2-fs*1.27) if hand_name_rows>1 else 0.0
	pic.size.y -= fs*(2.92 if phone else 2.53)+extra
	beast(id,pic)
	effect_tag(pic,id,interactive)
	mana_jewel(r.position+Vector2.ONE*fs*1.19,fs*1.04,cost)
	card_plaque(r,id,r.end.y-fs*(2.15 if phone else 1.94)-extra/2,fs*1.27+extra,hand_name,hand_name_rows)
	card_footer(id,r.get_center().x,r.end.y-fs*0.76,atk,hp,fs,r.size.x)

const PORTRAITS = [preload("res://art/portraits0.png"),preload("res://art/portraits1.png"),preload("res://art/portraits2.png")]
const GUARDIANS = preload("res://art/guardians.png")
const FOE_SKILLS = ["Слепой удар","Кража маны","Кровавая расплата","Ледяные оковы",
	"Солнечная молитва","Каменная броня","Последний вздох","Ярость затмения","Прах","Пламя","Удушье","Нити","Мор","Приговор",
	"Золотая завеса","Обет молчания","Заводной кулак","Последний вдох","Безымянная печать","Два берега","Долг солнцу","Ледяной трон","Костёр","Тина","Отражение","Три веления"]
const SPIRITS = preload("res://art/spirits.png")
const ALT_FOES = preload("res://art/angels.png")

func portrait(r,path,id,foe,alpha=1.0):
	var spell = not foe and Run.is_spell(id)
	var owner = Run.cult(id,chosen)
	var tex = GUARDIANS if foe else (SPELLS if spell else PORTRAITS[mini(owner,5)/2])
	var cell = tex.get_size()/(Vector2(2,4) if foe else Vector2(4,3))
	var index = id if foe else (owner*2+id%2 if spell else (owner%2)*6+Run.slot_of(id))
	var cols = 2 if foe else 4
	if not foe and Run.legendary(id):
		tex = ALT_FOES if id==Run.LEGEND+1 else SPIRITS
		cols = 4
		cell = tex.get_size()/4
		index = [13,8,14][id-Run.LEGEND]
	elif not foe and is_evolved(id) and Run.slot_of(id)<4:
		tex = SPIRITS if owner<3 else ALT_FOES
		cols = 4
		cell = tex.get_size()/4
		index = (owner%3)*4+Run.slot_of(id)
	elif foe and id==Run.LAST_GOD:
		tex = OMENS
		cols = 3
		cell = tex.get_size()/Vector2(3,2)
		index = 5
	elif foe and id in [22,23,24]:
		tex = SPIRITS if id==22 else ALT_FOES
		cols = 4
		cell = tex.get_size()/4
		index = [7,6,0][id-22]
	elif foe and id in Run.ABYSS_BOSSES:
		tex = ALT_FOES if id==20 else SPIRITS
		cols = 4
		cell = tex.get_size()/4
		index = 15 if id==21 else 12
	elif foe and id>=14:
		tex = ALT_FOES
		cols = 4
		cell = tex.get_size()/4
		index = [13,14,2,11,15][id-14]
	elif (foe and Run.is_elite(id)) or (not foe and id==Run.SECRET):
		tex = RIVALS if foe else OMENS
		cols = 3
		cell = tex.get_size()/Vector2(3,2)
		index = id-8 if foe else chosen
	var sheet = [] if foe else card_sheet(id)
	if sheet:
		tex = sheet[0]
		cols = 3
		cell = tex.get_size()/3
		index = sheet[1]
	var src = Rect2(Vector2(index%cols,index/cols)*cell,cell).grow(-7)
	var crop = r.size*minf(src.size.x/r.size.x,src.size.y/r.size.y)
	var uv = PackedVector2Array()
	# Keep faces and crowns in the frame on wide cards.
	var anchor = src.get_center()
	if not spell:
		var bias = 0.26 if r.size.x>r.size.y*1.5 else 0.07
		anchor.y = src.position.y+crop.y/2+(src.size.y-crop.y)*bias
	for v in path: uv.append((anchor+(v-r.get_center())/r.size*crop)/tex.get_size())
	var evolved = not foe and is_evolved(id)
	var guardian = evolved and game.form_of(id)==Run.Form.GUARDIAN
	var tint = Color("a8e7ff" if guardian else "ffe0aa") if evolved else Color.WHITE
	draw_colored_polygon(path,Color(tint,alpha),uv,tex)
	if evolved:
		var c = r.get_center()
		var radius = minf(r.size.x,r.size.y)*0.43
		if guardian:
			draw_arc(c,radius,0,TAU,64,Color(BLUE,alpha),3,true)
			for side in [-1,1]: star(c+Vector2.RIGHT*side*radius,radius*0.14,Color(TEXT,alpha))
			return
		draw_arc(c,radius,PI,TAU,48,Color(GOLD,alpha*0.9),2.3,true)
		for i in 11:
			var ray = Vector2.from_angle(PI+PI*i/10)
			var end = radius*(1.145 if i%2 else 1.08)
			draw_line(c+ray*radius,c+ray*end,Color(GOLD,alpha),2,true)
		star(c+Vector2.UP*radius,radius*0.145,Color(TEXT,alpha))

func archive_art(r,id,foe):
	var c = r.get_center()
	var d = minf(r.size.x,r.size.y)
	portrait(r,cut(r,20),id,foe)
	if not foe and Run.is_spell(id):
		draw_arc(c,d*0.43,0,TAU,92,Color(MAGIC,0.8),2,true)
		for i in 12:
			var p = c+Vector2.from_angle(clock*0.067+i*TAU/12)*d*0.43
			star(p,d*0.024,MAGIC)
	var ink = NIGHT
	wash(Rect2(r.position.x,r.position.y+r.size.y*0.63,r.size.x,r.size.y*0.37+1),Color(ink,0),ink)

func archive_health(x,y,w,fs,id):
	var max_hp = game.foe_life(id)
	var hp = s.enemy if s.phase=="battle" else max_hp
	var bar = Rect2(x-w/2,y-fs*0.78,w,fs*1.56)
	tip_target("foe_hp",bar,"Здоровье врага. При нуле вы побеждаете.")
	var outline = cut(bar,fs*0.62)
	stain(outline,Color("32121a"))
	rim(outline,GOLD,2)
	var fill = bar.grow(-4)
	fill.size.x *= clampf(float(hp)/max_hp,0,1)
	if fill.size.x>0:
		var shape = cut(fill,minf(fs*0.46,fill.size.x/3))
		stain(shape,Color("932f2d"))
		var colors = PackedColorArray()
		for p in shape: colors.append(Color("c98c5c58").lerp(Color("37070b8a"),(p.y-fill.position.y)/fill.size.y))
		draw_polygon(shape,colors)
	for side in [-1,1]:
		var px = x+side*w*0.5
		gem(px,y,fs*0.36,LINE)
		gem(px,y,fs*0.23,GOLD)
	var health = "%d / %d"%[hp,max_hp]
	var text_width = minf(w-fs*2.35,FONT.get_string_size(health,HORIZONTAL_ALIGNMENT_LEFT,-1,fs*1.08).x)
	symbol("Жизнь",Vector2(x-text_width/2-fs*0.46,y),fs*0.5,Color("ffb49d"))
	label(health,x+fs*0.61,y,fs*1.08,TEXT,w-fs*2.35)

func archive_targets(x,y,w,fs):
	var lethal = game.damage()>=s.enemy
	var title = "Враг не успеет ответить" if lethal else "Цели врага  ·  ход %d"%s.turn
	label(title,x,y-fs,fs*0.82,GOLD,w)
	for i in 3:
		var hit_value = 0 if lethal else game.incoming(i)
		var mid = Vector2(x+(i-1)*w*0.312,y+fs*0.47)
		var area = Rect2(mid-Vector2(w*0.14,fs*0.64),Vector2(w*0.28,fs*1.28))
		var shape = cut(area,fs*0.33)
		stain(shape,Color("9b201a") if hit_value else Color("241b1e"))
		rim(shape,RED if hit_value else LINE,1.4)
		var name_slot = ["I","II","III"][i]
		if hit_value:
			label(name_slot,mid.x-w*0.083,mid.y,fs*0.8,GOLD)
			stat_icon("Удар",mid,fs*0.46,TEXT)
			tip_target("target%d"%i,area,BATTLE_TIPS["Удар"])
			label(hit_value,mid.x+w*0.077,mid.y,fs,TEXT,w*0.088)
		else: label(name_slot,mid.x,mid.y,fs*0.84,MUTED)

func seal_button(t,center,w,fs,action,arg,icon,hue,enabled=true):
	var h = fs*2.38
	var bounds = Rect2(center-Vector2(w,h)/2,Vector2(w,h))
	var over = enabled and hit(bounds,action,arg)
	if not enabled: hue = Color("7c7169")
	var radius = minf(h*0.49,w*0.126)
	var seal = Vector2(bounds.position.x+radius+2,center.y)
	var face = bounds.grow_individual(-radius, -h*0.09, -2, -h*0.09)
	var edge = (TEXT if over else GOLD.lerp(hue,0.44)) if enabled else hue
	var path = cut(face,h*0.21)
	rim(path,Color("090607"),5)
	stain(path,hue.darkened(0.52 if over else 0.67))
	var tones = PackedColorArray()
	for p in path:
		tones.append(Color(hue,0.16).lerp(Color("0e0914c8"),(p.y-face.position.y)/face.size.y))
	draw_polygon(path,tones)
	rim(path,edge,1.8)
	rim(cut(face.grow(-4),h*0.17),Color(edge,0.42))
	gem(face.end.x-h*0.13,center.y,h*0.055,edge)
	draw_circle(seal,radius,Color("170f11"),true,-1,true)
	draw_arc(seal,radius,0,TAU,48,edge,2,true)
	badge(icon,seal,radius*0.86)
	if not enabled: draw_circle(seal,radius*0.91,Color("10091298"))
	for k in [-1,1]:
		gem(seal.x,seal.y+k*radius*0.94,radius*0.12,edge)
	var left = seal.x+radius*1.12
	var right = face.end.x-h*0.235
	label(t,(left+right)/2,center.y,fs,TEXT if enabled else MUTED,right-left)

func last_card():
	return Run.SECRET if chosen in game.s.get("unlocked",[]) else 7

func book_neighbor(id,direction):
	var cards = range(last_card()+1)
	for i in Run.EXTRA_SIZE: cards.append(Run.extra(chosen,i))
	if not menu:
		for guest_id in game.creatures()+s.get("visitors",[])+s.get("loot",[]):
			if guest_id>=Run.CARD_COUNT and guest_id not in cards: cards.append(guest_id)
	var index = cards.find(id)+direction
	return cards[index] if index>=0 and index<cards.size() else -1

func archive_step(t,center,w,fs,id,direction):
	var target = book_neighbor(id,direction)
	var enabled = target>=0
	var h = fs*2.36
	var bounds = Rect2(center-Vector2(w,h)/2,Vector2(w,h))
	var over = enabled and hit(bounds,"detail",target)
	var edge = (TEXT if over else GOLD) if enabled else Color("806e61")
	var frame = cut(bounds.grow(-3),h*0.21)
	stain(frame,Color("354e6a") if over else (INK if enabled else NIGHT))
	rim(frame,edge,1.4)
	var offset = minf(fs*0.78,w*0.14)
	var arrow = center+Vector2(direction*(w/2-offset),0)
	var pts = PackedVector2Array()
	for p in [Vector2(-0.4,-0.83),Vector2(0.45,0),Vector2(-0.4,0.83),Vector2(-0.08,0)]:
		pts.append(arrow+p*Vector2(direction,1)*offset*0.78)
	draw_colored_polygon(pts,edge)
	label(t,center.x-direction*offset*0.56,center.y,fs*0.94,edge,w-offset*2.65)

func archive():
	var foe = overlay=="foe"
	var id = s.foe if foe and s.phase=="battle" else detail
	var spell = not foe and Run.is_spell(id)
	var data = L.FOES[id] if foe else card_data(id)
	var hue = Color(HALOS[id]).lerp(GOLD,0.42) if foe else (MAGIC if spell else Color(L.CULTS[Run.cult(id,chosen)][2]))
	var title = data[1] if foe else data[0]
	var copies = 0 if foe else (Run.PACK if menu else game.pack()).count(id)
	var active = book_parent!="grid" and not menu and not foe and not spell and s.phase=="battle" and focus>=0 and s.field[focus] and s.field[focus].id==id
	var sub = data[0] if foe else "%s  ·  В колоде ×%d"%[L.CULTS[Run.cult(id,chosen)][0],copies]
	if not foe and Run.legendary(id): sub = "Легенда  ·  В колоде ×%d"%copies
	if active: sub = "На поле  ·  место "+["I","II","III"][focus]
	if not foe and is_evolved(id): sub += "  ·  Эволюция"
	if not menu and not foe and id in s.signs: sub += "  ·  "+L.SIGNS[s.signs[id]][0]
	var tall_card = H>W*1.23
	var w = minf(W-36,724 if tall_card else 1160)
	var h = minf(H-36,1360 if tall_card else 816)
	var r = Rect2((W-w)/2,(H-h)/2,w,h)
	var fs = clampf(h*0.025,24,32) if tall_card else (24 if w>=910 else 20)
	var side = w if tall_card else w*0.462
	var effect = data[3] if foe else battle_copy(id)
	if not foe and not menu and not spell:
		# One effect per line: upgraded cards stack up to five rules.
		for bonus in battle_bonuses(id): effect += "\n"+bonus[1]
		if game.evolved(id): effect += "\nЭволюция +2@Сила +2@Жизнь"
	var rule_count = effect.count("\n")+1
	var art_h = h*(0.393 if rule_count<4 else 0.325) if tall_card else h*0.587
	if foe and not tall_card and s.phase!="battle": art_h = h*0.717
	var art = Rect2(r.position+Vector2(9,9),Vector2(side-18,art_h))
	var cx = art.get_center().x
	var tx = cx if tall_card else r.position.x+(w+side)/2
	var tw = (w if tall_card else w-side)-fs*2.24
	var border = cut(r,26)
	stain(border,NIGHT)
	archive_art(art,id,foe)
	rim(border,LINE,2.4)
	rim(cut(r.grow(-6),21),Color(GOLD,0.79),1.4)
	for sx in [-1,1]:
		for sy in [-1,1]:
			var corner = r.get_center()+Vector2(sx,sy)*(r.size/2-Vector2.ONE*21)
			gem(corner.x,corner.y,9,GOLD)
			gem(corner.x,corner.y,6,hue.darkened(0.55))
			star(corner,4,TEXT)
	if not tall_card:
		var split = r.position.x+side
		draw_line(Vector2(split,r.position.y+28),Vector2(split,r.end.y-28),LINE,1.2,true)
		star(Vector2(split,H/2),fs*0.47,GOLD)
	var ribbon_width = fs*2.34
	var ribbon = art.position+Vector2(fs*1.12,-2)
	var pennant = PackedVector2Array([ribbon,ribbon+Vector2(ribbon_width,0),ribbon+Vector2(ribbon_width,fs*2.62),ribbon+Vector2(ribbon_width*0.5,fs*3.22),ribbon+Vector2(0,fs*2.62)])
	stain(pennant,Color("70101a") if foe else hue.darkened(0.72))
	rim(pennant,GOLD,1.6)
	badge(1 if foe else (5 if spell else cult_badge(Run.cult(id,chosen))),ribbon+Vector2(ribbon_width/2,fs*1.34),fs*0.89)
	var title_y = art.end.y-fs*0.57
	label(title,cx,title_y,fs*1.65,TEXT,side-fs*2.15)
	label(sub,cx,title_y+fs*1.48,fs*0.91,hue,side-fs*2.12)
	var stats_y = title_y+fs*3.36
	var sw = side-fs*3.18
	if foe:
		if s.phase=="battle" and s.poison>0:
			var poison_w = minf(sw*0.36,fs*5.4)
			var reserved = poison_w+fs*0.53
			archive_health(cx-reserved/2,stats_y,sw-reserved,fs,id)
			foe_counter(Rect2(cx+sw/2-poison_w,stats_y-fs*0.78,poison_w,fs*1.56),minf(fs,poison_w/4.7),true)
		else:
			archive_health(cx,stats_y,sw,fs,id)
	elif spell:
		band(Rect2(cx-sw/2,stats_y-fs*0.89,sw,fs*1.78),Color("35203f"))
		caption(5,"Заклинание · %d@Мана"%data[1],cx,stats_y,fs,MAGIC,sw-fs)
	else:
		var level = 0 if menu else game.level_of(id)
		var gap = sw/3.0
		for i in 3:
			var spot = Rect2(cx+(i-1.465)*gap,stats_y-fs*0.85,gap*0.93,fs*1.7)
			var tone = [BLUE,GOLD,RED][i]
			stain(cut(spot,fs*0.4),tone.darkened(0.78))
			rim(cut(spot,fs*0.4),tone,1.6)
		var atk = game.power(s.field[focus]) if active else data[2]+level+(0 if menu else game.extra_attack())
		var hp = s.field[focus].hp if active else data[3]+level+int(not menu and 3 in s.history)
		attributes(cx,stats_y,data[1],atk,hp,fs*1.08,gap,id)
	var footer = r.end.y-fs*2.14
	var content_top = stats_y+fs*1.6 if tall_card else r.position.y+fs*1.55
	var bottom = footer-fs*(1.85 if foe or not tall_card else 4.65)
	var area = bottom-content_top
	var targets = foe and s.phase=="battle"
	var skill_h = area*(0.36 if targets and tall_card else 0.46)
	if not menu and not foe and not spell and id<s.traits.size() and (s.traits[id] or id in s.signs): skill_h = area*(0.74 if id in s.signs else 0.66)
	var skill_rect = Rect2(tx-tw/2,content_top,tw,skill_h)
	var shape = cut(skill_rect,fs*0.56)
	stain(shape,Color("25171a"))
	draw_colored_polygon(shape,Color(hue,0.068))
	rim(shape,Color(hue,0.76),1.5)
	var skill = FOE_SKILLS[id] if foe else ("Тайное заклинание" if id==Run.SECRET else ability_tag(id))
	if not menu and not foe and not spell and id<s.traits.size() and s.traits[id]:
		for branch in 2:
			if game.has_trait(id,branch): skill += " · "+L.TRAITS[Run.slot_of(id)][branch][0]
	var skill_y = content_top+(fs*1.15 if rule_count>1 else skill_h*(0.238 if tall_card else 0.285))
	label(skill,tx,skill_y,fs*1.03,hue,tw-fs*1.5)
	for k in [-1,1]: star(Vector2(tx+k*tw*0.441,skill_y),fs*0.235,hue)
	rule_ink = null if foe else hue.lerp(TEXT,0.25)
	if rule_count>1:
		var from = skill_y+fs*0.9
		var to = content_top+skill_h-fs*0.45
		ink_lines(effect,tx,(from+to)/2,tw-fs*1.16,to-from,fs,TEXT)
	else: ink_lines(effect,tx,content_top+skill_h*0.654,tw-fs*1.16,skill_h*0.576,fs,TEXT)
	rule_ink = null
	var story_y = content_top+skill_h
	if targets and not tall_card:
		archive_targets(cx,(stats_y+fs+r.end.y)*0.5,sw,fs)
	elif targets:
		var row_h = area*0.247
		archive_targets(tx,story_y+row_h*0.56,tw,minf(fs,row_h*0.31))
		story_y += row_h
	var space = bottom-story_y
	rule(tx,story_y+space*0.117,tw*0.67)
	var tale
	if foe: tale = L.GUARDIAN_TALES[id]
	elif Run.legendary(id): tale = data[5]
	elif id==Run.SECRET: tale = L.TASKS[chosen]
	else: tale = Run.card_tale(id,chosen)
	ink_lines(tale,tx,story_y+space*0.6,tw-fs*0.38,space*0.77,fs*0.933,Color("e1c8a9"))
	if foe:
		btn("Закрыть",tx,footer,tw*0.76,"close",0,false,true,fs*2.93)
	else:
		var links_y = footer-fs*2.99 if tall_card else (stats_y+r.end.y)*0.5
		var link_gap = side*0.23
		seal_button("Ваш дар" if id>=Run.CARD_COUNT and Run.cult(id,chosen)!=chosen else "Дар культа",Vector2(cx-link_gap,links_y),side*0.44,fs,"gift",0,cult_badge(chosen),Color(L.CULTS[chosen][2]))
		seal_button("Существа" if spell else "Заклинания",Vector2(cx+link_gap,links_y),side*0.44,fs,"detail",0 if spell else Run.CREATURE_COUNT,4 if spell else 5,BLUE if spell else MAGIC)
		var gap = tw*0.36
		archive_step("Назад",Vector2(tx-gap,footer),tw*0.28,fs,id,-1)
		archive_step("Далее",Vector2(tx+gap,footer),tw*0.28,fs,id,1)
		btn("К колоде" if book_parent=="grid" else "Закрыть",tx,footer,tw*0.4,"close",0,false,true,fs*2.86)

func rules_page(rect,fs):
	var info = [
		["Цель боя","Снизьте @Жизнь врага до нуля. Ваши существа атакуют вместе и бьют первыми. Если враг выживет, он ударит по красным местам."],
		["Призыв","Перетащите карту на круг или выберите карту и место касанием. Синий кристалл @Мана показывает цену карты. Каждый ход рука и мана обновляются. Закладка на карте откладывает её: в следующем ходу она придёт четвёртой."],
		["Защита","Союзник принимает обычный удар целиком. При пробое вы теряете до 3@Жизнь, если урон выше здоровья союзника. Усильте его, чтобы он принял весь удар."],
		["Усиление","Нажмите на союзника и выберите усиление. За 1@Мана он получает +2@Сила и +2@Жизнь. Усилить его можно один раз."],
		["Жертва",RITUAL+" Удерживайте печать и отпустите её, когда круг замкнётся."],
		["Пробуждение",AWAKENING],
		["Колода и сложность","Нажмите на стопку карт слева вверху, чтобы увидеть всю колоду. У ворот откройте «Наследие» для выбора героя, колоды и режима. В лавке меняйте лишние копии на гостей. Натиск растёт после лёгких побед и спадает после тяжёлых боёв."],
		["Артефакты","В кампании действуют все артефакты, в Бездне только шесть. Чтобы заменить один, нажмите «Артефакты» на карте, выберите запасной и укажите, какой снять. Для бонуса пары нужны оба."],
		["Заклинания","Магия и жертва за ход дают критический удар на @Сила сильнейшего союзника. Магия и два призыва дают «Хор» и +4@Урон, если осталось хотя бы два союзника. Бонусы складываются."],
		["Дары и элита","Второй дар даёт всем копиям +2@Сила +2@Жизнь и выбор формы. Мститель наносит @Урон при гибели, Хранитель смягчает удары. Одолейте хотя бы одного элитного врага и завершите путь с 8@Руна, чтобы открыть шестой бой."],
		["Летопись","Откройте летопись на обложке или в паузе. Здесь хранятся достижения, статистика, коллекция и испытание культа. За победу с выполненным испытанием откроется заклинание. Выберите его у ворот в настройках колоды."]
	]
	codex(rect)
	var x = rect.get_center().x
	var w = rect.size.x
	var h = rect.size.y
	if rule_index:
		label("Как играть",x,rect.position.y+h*0.079,fs*1.6,INK_RED,w-75)
		var columns = 1 if phone else 2
		var rows = ceili(float(info.size())/columns)
		var step = h*0.716/rows
		var span = (w-92)/columns
		for i in info.size():
			var cx = x+(i%columns-(columns-1)*0.5)*span
			var cy = rect.position.y+h*0.141+(i/columns+0.5)*step
			var zone = Rect2(cx-span*0.475,cy-step*0.469,span*0.95,step*0.938)
			var over = hit(zone,"detail",i)
			if i==detail or over:
				stain(cut(zone,9),Color("8e322229"))
				rim(cut(zone,9),INK_RED,1.3)
			var number_x = zone.position.x+fs
			label(i+1,number_x,cy,fs-2,INK_RED,fs*1.6)
			label(info[i][0],cx+fs,cy,fs+1,Color("3d1a11"),zone.size.x-fs*2.7)
		btn("К странице %d"%(detail+1),x,rect.end.y-h*0.077,w*0.65,"contents",0,true,true,h*0.082)
		return
	var tx = x if phone else x+w*0.185
	var tw = w-103 if phone else w*0.545
	var cy = rect.position.y+h*0.288 if phone else rect.get_center().y-fs*2
	var c = Vector2(x if phone else x-w*0.278,cy)
	var d = 267 if phone else minf(w*0.295,286)
	var title_y = rect.position.y+h*0.09
	ink_lines(info[detail][0],tx,title_y,tw-62,h*0.079,fs*1.41,INK_RED)
	aureole(c,d*0.54)
	var area = Rect2(c-Vector2.ONE*d/2,Vector2.ONE*d)
	match detail:
		0: beast(0,area,true)
		4: print_cell(TABLEAUX,2,2,area)
		5:
			draw_circle(c,d*0.44,INK)
			rune_eye(c,d*0.085,8)
		7: relic_seal(c,d,14,GOLD,10)
		9: beast(9,area,true)
		10: print_cell(FATES,1,2,area)
		_: beast([0,0,1,3,0,0,5,0,6,0,0][detail],area)
	badge([1,4,2,5,6,3,4,14,5,1,0][detail],c+Vector2(d*0.33,d*0.35),d*0.19)
	var y = rect.position.y+h*(0.596 if phone else 0.427)
	ink_lines(info[detail][1],tx,y,tw,h*(0.269 if phone else 0.406),fs+2)
	var by = rect.end.y-fs*2.85
	var iy = rect.position.y+h*(0.808 if phone else 0.718)
	var index_area = Rect2(tx-tw*0.455,iy-fs*1.14,tw*0.91,fs*2.28)
	var lit = hit(index_area,"contents")
	var frame = cut(index_area,fs*0.35)
	stain(frame,Color("a64e3438" if lit else "ac682116"))
	rim(frame,INK_RED,1.5)
	label("Оглавление   ·   %d / %d"%[detail+1,info.size()],tx,iy,fs,INK_RED,index_area.size.x-20)
	var step = minf(215,w*0.29)
	paper_link("Назад",x-step,by,step-10,"detail",detail-1,detail>0)
	paper_link("Далее",x+step,by,step-10,"detail",detail+1,detail+1<info.size())
	btn("Закрыть",x,by,step-8,"close",0,false,true,fs*2.88)

func popup():
	var x = W/2
	var y = H/2
	var fs = 31 if phone else 22
	var w = minf(W-36,684 if phone else 980)
	var h = minf(H-38,1040 if phone else 658)
	if overlay=="help":
		rules_page(Rect2(x-w/2,y-h/2,w,h),fs)
	elif overlay=="replace":
		w = minf(w,686)
		box(Rect2(x-w/2,y-fs*9.5,w,fs*19),INK,GOLD,2)
		caption(2,"Заменить забег?",x,y-fs*7,fs*1.36,GOLD,w-60)
		chronicle("%s\nЭтот забег завершится. Открытия сохранятся. Новый культ — %s."%[resume_line(),L.CULTS[chosen][0]],x,y-fs*2,w-70,fs*6,fs)
		btn("Заменить и начать",x,y+fs*3.1,w*0.81,"start",0,true,true,fs*3)
		btn("Отмена",x,y+fs*7,w*0.81,"close",0,false,true,fs*3)
	else:
		var side = W>1000
		w = W*0.5 if side else W
		x = W-w/2
		var base = H*(0.11 if phone else 0.15) if side else H-fs*23
		var art = Rect2(-origin.x,-origin.y,W-w*0.87+origin.x,size.y) if side else Rect2(-origin.x,-origin.y,size.x,base+origin.y+fs*2)
		cult_print(chosen,art,side)
		label("Тренировка" if practice else chapter_name(),x,base,fs*1.64,TEXT,w-58)
		if s.region>=0: ink_lines(L.REGIONS[s.region][1]+" "+tide_line(),x,base+fs*1.95,w-42,fs*2.4,fs-2,GOLD)
		elif s.tide>=0 or s.depth>0: ink_lines(tide_line(),x,base+fs*1.95,w-42,fs*2.3,fs-2,GOLD)
		else: milestones(x,base+fs*1.83,fs*1.72,maxi(5,s.stage+1),s.stage+1,fs*0.31)
		var dy = (H-base-fs*3)/6
		var start = base+fs*3+dy*0.58
		btn("Продолжить",x,start,w*0.77,"close",0,true,true,fs*3.21)
		btn("Как играть",x-w*0.198,start+dy,w*0.38,"help",0,false,true,fs*3)
		btn("Колода",x+w*0.198,start+dy,w*0.38,"book",0,false,true,fs*3)
		btn("Звук" if sound_on else "Без звука",x-w*0.198,start+2*dy,w*0.38,"sound",0,false,true,fs*3)
		btn("Музыка" if music_on else "Без музыки",x+w*0.198,start+2*dy,w*0.38,"music",0,false,true,fs*3)
		btn("Наследие",x,start+3*dy,w*0.77,"legacy",0,false,true,fs*3)
		if practice: btn("Завершить тренировку",x,start+4*dy,w*0.76,"menu",0,false,true,fs*3)
		else:
			btn("На обложку",x-w*0.198,start+4*dy,w*0.38,"menu",0,false,true,fs*3)
			btn("Летопись",x+w*0.198,start+4*dy,w*0.38,"journal",0,false,true,fs*3)
		if not practice and s.curses:
			btn("Проклятия · %d"%s.curses.size(),x-w*0.198,start+5*dy,w*0.38,"curses",0,false,true,fs*2.7)
			btn("Артефакты · %d"%s.relics.size(),x+w*0.198,start+5*dy,w*0.38,"relics",0,false,not s.relics.is_empty(),fs*2.7)
		elif not practice and s.relics:
			btn("Артефакты · %d"%s.relics.size(),x,start+5*dy,w*0.76,"relics",0,false,true,fs*2.7)
		else: caption(15,"Забег не изменится" if practice else "Путь сохранён",x,start+5*dy,fs-3,MUTED,w-78)

const CHAPTERS = [
	["ЗАВЕТ",""],
	["Похороны","Дед говорил, что в день похорон бога вся деревня шла по его щеке. К вечеру дошли до уха.\n\nТам и услышали, как он дышит."],
	["Свеча","С тех пор солнце так и не взошло. Из костей богов полезли твари. Одну из них ваша сестра приручила огарком свечи.\n\nВчера они обе исчезли."],
	["Письмо","У порога лежит письмо. На сургуче след маленького зуба.\n\n«Я в обители. Тут бьётся сердце. Оно обещает вернуть солнце. Позови тех, кто ещё помнит твоё имя»."]]

func resume_line():
	var where = chapter_name()
	if s.phase=="choice": where = "Последний обет"
	elif s.phase in Run.ENDINGS: where = "После финала"
	elif s.phase=="reward": where = "Выбор награды"
	elif s.has("draft"): where = "Артефакты"
	elif s.has("event"): where = "Лавка"
	elif s.has("way"): where = "Встреча"
	return "%s · %s · %d/%d ♥"%[L.CULTS[s.hero][0],where,s.hp,Run.MAX_HP]

func prologue():
	var stack = W<930 and H>840
	var side = minf(610,H-560) if stack else minf(H-96,W*0.46)
	var pic = Rect2((W-side)/2,36,side,side) if stack else Rect2(W*0.26-side/2,(H-side)/2,side,side)
	tile(PRINTS,page,pic,2)
	cover_weather(pic)
	control_icon("music",Vector2(W-52,48),30 if phone else 23)
	var cx = W/2 if stack else W*0.749
	var cy = (pic.end.y+H)/2 if stack else H*0.5
	var room = W-76 if stack else W*0.43
	var fs = mini(28,int(room/19))
	var button_w = minf(360,room-14)
	if page==0:
		btn("Учебный бой",cx-button_w*0.251,cy+151,button_w*0.498,"practice",0,false,true,58)
		btn("Летопись",cx+button_w*0.251,cy+151,button_w*0.498,"journal",0,false,true,58)
		aureole(Vector2(cx,cy-234),48)
		draw_circle(Vector2(cx,cy-234),32,SEAL)
		draw_circle(Vector2(cx+6,cy-238),27,INK)
		label("З А В Е Т",cx,cy-124,105,GOLD,room)
		trim(cx,cy-44,room*0.75)
		label(resume_line() if resume else "Книга мёртвых богов",cx,cy-4,27,GOLD,room)
		if resume:
			btn("Продолжить",cx,cy+74,button_w,"continue",0,true,true,61)
			btn("Новый путь",cx,cy+225,button_w,"page",1,false,true,58)
		else:
			btn("Открыть книгу",cx,cy+74,button_w,"page",1,true,true,62)
			btn("Пропустить пролог",cx,cy+225,button_w,"page",-1,false,true,58)
	else:
		label(["","I","II","III"][page],cx,cy-221,25,RED)
		label(CHAPTERS[page][0],cx,cy-169,47,TEXT,room)
		trim(cx,cy-120,room*0.65)
		chronicle(CHAPTERS[page][1],cx,cy+6,room,220,maxi(20,fs))
		btn("Дальше" if page<3 else "Выбрать культ",cx,cy+168,button_w,"page",page+1 if page<3 else -1,true,true,58)
		if page<3: btn("Пропустить",cx,cy+236,button_w,"page",-1)
		else: btn("Назад",cx,cy+236,button_w,"page",2)

func open_gates():
	var paths = game.paths()
	var current = clampi(destination,0,paths.size()-1)
	var id = paths[current]
	var x = W/2
	var fs = 31 if phone else 22
	var top_y = 108 if phone else 76
	var h = minf(H-top_y-15,1240 if phone else 815)
	var y = top_y+(H-top_y-15-h)/2
	var w = minf(W-40,1020)
	var step = w/3
	var panel = Rect2(x-w/2,y,w,h)
	box(panel,Color("0d1625df"),LINE,2)
	label("Выберите хранителя ворот",x,y+h*0.063,fs*1.52,GOLD,w-60)
	var boss_line = Rect2(x-w*0.36,y+h*0.092,w*0.72,h*0.081)
	var over_boss = hit(boss_line,"foe",s.boss)
	caption(0,"В конце пути · "+L.FOES[s.boss][1],x,boss_line.get_center().y,fs,TEXT if over_boss else GOLD,boss_line.size.x)
	var d = minf(step*0.84,h*0.277)
	for i in paths.size():
		var foe = paths[i]
		var center = Vector2(x+step*(i-1),y+h*0.327)
		var portrait_size = Vector2(d,h*0.252 if phone else d)
		var r = Rect2(center-portrait_size/2,portrait_size)
		var active = i==current
		var over = hit(Rect2(center.x-step/2,y+h*0.17,step,h*0.39),"destination",i)
		if active or over: glow(center,d*0.82,GOLD,0.64)
		beast(foe,r,true)
		if active: rim(cut(r.grow(5),d*0.13),GOLD,3)
		else: stain(cut(r,d*0.105),Color("08030c62"))
		var title = L.FOES[foe][1]
		if phone: title = title.replace(" ","\n")
		para(title,center.x,y+h*0.511,step-18,fs,GOLD if active else MUTED)
		if active: star(Vector2(center.x,y+h*0.565),fs*0.44,GOLD)
	var bonus = ["Можно пройти обучение","+1 мана в начале следующего боя","+2 к пробуждению"][current]
	hit(Rect2(panel.position.x,y+h*0.58,w,h*0.18),"foe",id)
	ink_lines("%d@Жизнь  ·  "%game.foe_life(id)+L.FOES[id][3],x,y+h*0.635,w-54,h*0.11,fs,TEXT)
	label(bonus,x,y+h*0.738,fs,GREEN,w-62)
	gate_options(x,y+h*0.826,w*0.89,h*0.098)
	if id==0:
		btn("С обучением",x-w*0.224,y+h*0.932,w*0.437,"learn",0,false,true,h*0.104)
		btn("В бой",x+w*0.224,y+h*0.932,w*0.437,"fight",0,true,true,h*0.104)
	else:
		btn("В бой · "+L.FOES[id][0],x,y+h*0.932,w*0.89,"fight",id,true,true,h*0.104)

func gate():
	var x = W/2
	var cy = H*0.54
	var rise = minf(150,(H-720)*0.32)
	var side = 172+rise
	var y = cy-276-rise
	caption(14,"Врата обители",x,y+12,35,GOLD,605)
	aureole(Vector2(x,y+55+side*0.5),side*0.579)
	figure(0,12,Vector2(x,y+55+side/2),side)
	hit(Rect2(x-side/2,y+55,side,side),"foe",0)
	chronicle("У ворот на снегу — следы сестры. Рядом тянется цепочка волчьих лап. Слепой привратник загораживает проход.",x,cy+94+rise*0.18,minf(W-72,780),106,22)
	gate_options(x,cy+174+rise*0.4,522,50)
	btn("Бой с обучением",x-151,cy+242+rise*0.65,294,"learn",0,true,true,62)
	btn("Без подсказок",x+155,cy+242+rise*0.65,268,"fight",0,false,true,62)

const MENTOR = preload("res://art/wolf.png")
var lesson_since = 0.0
# Explanations stay until the player advances or acts. Only the glow is timed.
var lesson_note = ""
var mentor_line = ""
var mentor_at = 0.0

func second_lesson():
	return s.get("mentor",false) and s.stage==0 and s.turn==2

func last_lesson():
	return s.get("mentor",false) and s.stage==0 and s.turn==3

func lesson_step():
	var u = s.field[1]
	if u: return 4 if u.up else (3 if focus==1 else 2)
	return 1 if pick==0 or dragging==0 else 0

func guided_turn():
	return s.get("guide",false) or second_lesson()

# The narrator and the actions share the space between the lanes and the hand.
func mentor_panel(words,actions=[]):
	if words!=mentor_line:
		mentor_line = words
		mentor_at = clock
	var reveal = smoothstep(0.0,0.2,clock-mentor_at)
	var can_skip = guided_turn()
	var undo = phone and can_skip and not game.previous.is_empty()
	var w = W-(28 if phone else 50)
	var h = (214 if can_skip else 120) if phone else 82
	var y = lanes[0].end.y+5
	var rect = Rect2((W-w)/2,y,w,h)
	var side = (99 if can_skip else 83) if phone else 65
	var c = Vector2(rect.position.x+side/2+12,y+h/2)
	var left = c.x+side/2+12
	var right = rect.end.x-12
	var mid = y+h/2
	var fs = 30 if phone else 22
	var text_h = h-12
	var text_y = mid
	var title = "Ход %d / 3"%s.turn
	box(rect,Color("101c2bf9"),LINE,2)
	glow(c,side*0.81,BLUE,0.26)
	draw_texture_rect(MENTOR,Rect2(c-Vector2.ONE*side/2,Vector2.ONE*side),false)
	if phone:
		var head = y+(34 if can_skip else 22)
		label("Белый волк   ·   "+title,(left+right)/2-(100 if can_skip else 0),head,26,GOLD,right-left-(212 if can_skip else 0))
		if can_skip: btn("Пропустить",right-96,head+3,192,"skip",0,false,true,58)
		var lower = rect.end.y-10
		if actions:
			var end = right-(86 if undo else 0)
			var stride = (end-left)/actions.size()
			for i in actions.size():
				var a = actions[i]
				btn(a[0],left+stride*(i+0.5),lower-36,stride-6,a[1],a[2],a[1]!="inspect",true,72)
			lower -= 72
		if undo:
			control_icon("undo",Vector2(right-37,rect.end.y-43),31)
			if not actions: right -= 84
		var text_top = head+(29 if can_skip else 17)
		text_y = (text_top+lower)/2
		text_h = lower-text_top
	else:
		var width = 142 if can_skip else 109
		label(title,left+width/2,mid-(22 if can_skip else 0),19,GOLD,width)
		if can_skip: btn("Пропустить",left+width/2,mid+14,width,"skip",0,false,true,43)
		left += width+12
		for i in range(actions.size()-1,-1,-1):
			var a = actions[i]
			var bw = minf(215 if a[1]!="inspect" else 134,w*0.21)
			btn(a[0],right-bw/2,mid,bw,a[1],a[2],a[1]!="inspect",true,53)
			right -= bw+8
	ink_lines(words,(left+right)/2,text_y+(1-reveal)*3,right-left,text_h,fs,Color(TEXT,0.38+0.62*reveal))

func lesson():
	if second_lesson():
		second_lesson_panel()
		return
	match lesson_step():
		0: mentor_panel("Выберите карту «%s». Цена в ромбе — 2 маны."%game.card(1)[0])
		1: mentor_panel("Враг бьёт в центр на 4. Поставьте туда защитника.")
		2: mentor_panel("Союзник примет удар. Коснитесь его, чтобы усилить.")
		3:
			var u = s.field[1]
			mentor_panel("За 1 ману союзнику +%d к силе и +%d к жизни."%[game.boost_attack(),game.boost_life(u)],[["Усилить","boost",0]])
		4: mentor_panel("Вы бьёте первым. Нажмите на мечи, чтобы нанести %d урона."%game.damage())

func lesson_targets():
	if second_lesson():
		if impact_time>0:
			buttons = buttons.filter(func(b): return b[1] in ["pause","help","book","lesson_next","skip"])
		elif clock-lesson_since>=4.2 and lesson_note.is_empty() and dragging<0:
			highlight_lesson_target()
		return
	if not s.get("guide",false): return
	var step = lesson_step()
	var target = ["card","lane","lane","boost","strike"][step]
	var arg = [0,1,1,0,0][step]
	var allowed = []
	for b in buttons:
		if b[1]==target and b[2]==arg:
			allowed.append(b)
			rim(clasp(b[0]) if step>=3 else cut(b[0],17),Color(GOLD,0.8+0.19*sin(clock*5)),4)
		elif b[1] in ["skip","pause","help","book","awakening"] or (step==1 and b[1]=="card" and b[2]==0):
			allowed.append(b)
		elif b[1] in ["lane","card","strike"]:
			draw_rect(b[0],Color("0b11195c"))
	buttons = allowed


func lesson_lane():
	return s.hits.find(s.hits.max())

func lesson_ready():
	return s.magic and s.field[lesson_lane()]!=null

func bookmark_lesson():
	return lesson_note.is_empty() and lesson_ready() and not game.can_hold(s.hold) and pick<0 and focus<0 and dragging<0

const CULT_LESSON = [
	"Первый союзник, павший от удара, вернётся с 1 жизнью.",
	"Ваш культ усиливает жертвы. У ворот можно обойтись без них.",
	"После ответа врага выжившие получат +1 к силе и жизни.",
	"Куклы усиливают друг друга, когда встают рядом.",
	"Каждый призыв добавляет 2 яда. При атаке яд ранит врага.",
	"За каждый удар по союзнику враг сам теряет 2 жизни.",
	"Каждое заклинание даёт союзникам +1 к силе и ранит врага.",
	"Усиление даёт больше, чем обычно, и ранит врага.",
	"Атака отряда лечит вас. На краю гибели сильнее."
]

func lesson_allows(action,arg):
	# A player may cast first or defend first.
	if action not in ["lane","strike","boost","cast","hold","undo","card"]: return true
	var problem = ""
	var lane = lesson_lane()
	if action=="lane" and pick>=0 and not Run.is_spell(s.hand[pick]) and not s.field[arg] and arg!=lane and not lesson_ready():
		problem = "Найдите красное число над пустым кругом." if not s.field[lane] else "Вы уже под защитой. Попробуйте заклинание."
	elif action=="strike" and not s.field[lane]:
		problem = "Удар пройдёт по вам. Прикройте круг под красным числом."
	elif action=="strike" and not s.magic:
		problem = "Попробуйте заклинание до атаки. Оно не занимает места на поле."
	if problem:
		lesson_note = problem
		return false
	lesson_since = clock
	lesson_note = ""
	return true

func second_lesson_panel():
	if not lesson_note.is_empty() and dragging<0:
		mentor_panel(lesson_note,[["Дальше","lesson_next",0]])
		return
	var actions = []
	var defending = s.field[lesson_lane()]!=null
	var slot = dragging if dragging>=0 else pick
	var words = "Перетащите защитника на круг под красным числом."
	if slot>=0:
		var id = s.hand[slot]
		if dragging<0: actions.append(["История","inspect",id])
		if game.card(id)[1]>s.mana:
			words = "На эту карту не хватает маны."
		elif Run.is_spell(id):
			words = game.spell_summary(id)
			if words.is_empty(): words = "Сейчас заклинание не даст эффекта."
			elif dragging<0: actions.append(["Применить","cast",slot])
			else: words = "Отпустите на поле. "+words
		elif drag_lane>=0:
			words = "Отпустите карту, чтобы призвать союзника."
		elif not defending:
			words = "Поставьте защитника под красное число."
		elif not s.magic:
			words = "Защита на месте. Выберите фиолетовую карту."
		else:
			words = "Выберите свободный круг для призыва."
	elif focus>=0:
		var u = s.field[focus]
		actions.append(["История","inspect",u.id])
		if lesson_ready() and not u.up and s.mana>0:
			words = "За 1 ману добавьте %d к силе и %d к жизни."%[game.boost_attack(),game.boost_life(u)]
			actions.append(["Усилить","boost",0])
		else: words = game.card(u.id)[4]
	elif defending and not s.magic:
		words = "Сыграйте фиолетовое заклинание. Оно не занимает места на поле."
	elif lesson_ready():
		if game.can_hold(s.hold):
			words = "Карта вернётся в следующем ходу. Нажмите на мечи."
		elif bookmark_lesson() and s.hand.count(null)<s.hand.size():
			words = "Закладка сохранит карту на ход. Нажмите на мечи, когда будете готовы."
		else:
			words = "Отряд готов. Нажмите на мечи для атаки."
	mentor_panel(words,actions)

func highlight_lesson_target():
	var target = "lane"
	var arg = lesson_lane()
	if pick>=0 and Run.is_spell(s.hand[pick]):
		target = "cast"
		arg = pick
	elif lesson_ready():
		if pick>=0 or focus>=0: return
		target = "strike"
		arg = 0
	elif s.field[arg]:
		target = "card"
		arg = s.hand.find_custom(func(id): return id!=null and Run.is_spell(id))
	for b in buttons:
		if b[1]==target and b[2]==arg:
			rim(cut(b[0],16),Color(GOLD,0.62+0.35*sin(clock*4)),4)


# Вертикальная раскладка. Ширина холста 720, кнопка 90 ≈ 49 dp на Mi 9.
func mobile():
	if menu:
		if page>=0: mobile_cover()
		else: home()
		return
	if s.phase in ["battle","road","reward"]: top()
	match s.phase:
		"battle": mobile_battle()
		"road": road()
		"reward": reward()
		_: ending()

func mobile_cover():
	var side = minf(636,H-(690 if page else 650))
	var pic = Rect2(360-side/2,26,side,side)
	tile(PRINTS,page,pic,2)
	cover_weather(pic)
	control_icon("music",Vector2(W-52,48),30)
	var space = H-side
	if page==0:
		label("З А В Е Т",360,side+space*0.165,102,GOLD)
		trim(360,side+space*0.261,435)
		label("Книга мёртвых богов",360,side+space*0.32,36,GOLD)
		label(resume_line() if resume else "Выберите культ и пройдите пять боёв",360,(side+space*0.32+H-358)*0.5,29,TEXT,630)
		btn("Продолжить" if resume else "Открыть книгу",360,H-303,624,"continue" if resume else "page",1 if not resume else 0,true,true,110)
		btn("Учебный бой",202,H-178,308,"practice",0,false,true,100)
		btn("Летопись",518,H-178,308,"journal",0,false,true,100)
		btn("Новый путь" if resume else "Пропустить пролог",360,H-59,624,"page",1 if resume else -1,false,true,96)
	else:
		label(CHAPTERS[page][0],360,side+73,54,GOLD)
		milestones(360,side+127,53,3,page,8)
		chronicle(CHAPTERS[page][1],360,(side+H-82)/2,662,H-side-394,32)
		btn("Дальше" if page<3 else "Выбрать культ",360,H-177,620,"page",page+1 if page<3 else -1,true,true,106)
		btn("Пропустить" if page<3 else "Назад",360,H-58,620,"page",-1 if page<3 else 2,false,true,92)

func mobile_gate():
	caption(14,"Врата обители",360,174,46,GOLD,646)
	var side = minf(462,H-882)
	aureole(Vector2(360,243+side*0.5),side*0.569)
	figure(0,12,Vector2(360,243+side/2),side)
	hit(Rect2(360-side/2,243,side,side),"foe",0)
	chronicle("На снегу следы сестры. Рядом тянется цепочка волчьих лап. Слепой привратник загораживает проход.",360,(304+side+H-390)/2,656,188,30)
	gate_options(360,H-320,632,86)
	btn("Бой с обучением",360,H-178,632,"learn",0,true,true,112)
	btn("Без подсказок",360,H-56,632,"fight",0,false,true,92)
	return

func upgrade_stats(id,x,y,fs,width):
	if id<0:
		caption(2,"@Жизнь полна" if s.hp==24 else "%d@Жизнь → %d"%[s.hp,mini(24,s.hp+game.cup_healing())],x,y,fs,MUTED if s.hp==24 else GREEN,width)
		return
	if s.traits[id]!=3:
		var name_text = "Выбрано" if treasure==id else "Выбрать дар"
		if s.traits[id]!=0: name_text = "Эволюция +2@Сила +2@Жизнь"
		label(name_text,x,y,fs,GOLD if treasure==id else GREEN,width-14)
		return
	var a = game.card(id)
	var atk = a[2]+game.level_of(id)+game.extra_attack()
	var hp = a[3]+game.level_of(id)+int(3 in s.history)
	for i in 2:
		var value = atk if i==0 else hp
		var mid = x+(i-0.5)*width/2
		var kind = "Сила" if i==0 else "Жизнь"
		label("%d@%s → %d"%[value,kind,value+1],mid,y,fs,GREEN,width*0.48)

func mobile_battle():
	var after = game.forecast()
	var lesson_now = guided_turn()
	var row = minf(406,300+(H-1080)*0.31)
	var h = (H-row-380)/2
	var cy = row+h+(94 if lesson_now else 73)
	var hand = row+h+(252 if lesson_now else 200)
	battlefield(98,row,h,702)
	for i in 3:
		var x = 126+i*234
		var r = Rect2(x-111,row,222,h)
		hit(r,"lane",i)
		fighter(i,r,after)
	hand_row(hand,234,h-10 if lesson_now else h+42)
	if not lesson_now and not game.previous.is_empty(): control_icon("undo",Vector2(648,hand-44),31)
	if not lesson_now and (pick>=0 or focus>=0) and not (pick>=0 and Run.is_spell(s.hand[pick])):
		var id = s.hand[pick] if pick>=0 else s.field[focus].id
		var point = Vector2(360,hand-42)
		var count = battle_bonuses(id).size()
		if count:
			seal_button("Эффекты +%d"%count,Vector2(174,point.y),272,27,"battle_effects",id,5,MAGIC)
			point.x = 456
		else:
			for k in [-1,1]: trim(point.x+k*184,point.y,110)
		seal_button("История",point,233,27,"inspect",id,4,GOLD)
	if lesson_now:
		lesson()
	elif dragging>=0:
		battle_hint(360,cy,646)
	elif focus>=0:
		var u = s.field[focus]
		battle_line("ally",battle_copy(u.id),360,cy-48,662,48,27,GOLD)
		hit(Rect2(24,cy-72,672,50),"inspect",u.id)
		btn("Уже усилен" if u.up else "+%d/+%d за 1 ману"%[game.boost_attack(),game.boost_life(u)],211,cy+13,390,"boost",0,true,s.mana>0 and not u.up,77)
		seal_button("В жертву",Vector2(560,cy+13),282,31,"confirm_offer",0,6,RED,not s.ritual)
	elif pick>=0:
		card_info(s.hand[pick],360,cy,688)
	else:
		battle_hint(360,cy,646)
	mana_crystals(121,H-67,215)
	hero_health(360,H-68,1.0)
	attack_button(586,H-67,221,99)
	lesson_targets()


var gesture_kind = ""
var gesture_start = Vector2.ZERO
var seal_time = 0.0
var seal_rect = Rect2()
var trade_rect = Rect2()
var trade_target = Rect2()
var trade_pointer = Vector2.ZERO
var scene_stamp = ""
var scene_age = 0.0
var gift_time = 0.0

func begin_special(p):
	if blessing_time>0 or finish_time>0: return false
	if overlay=="sacrifice" and seal_rect.has_point(p):
		gesture_kind = "seal"
		seal_time = clock
	elif overlay=="" and not menu and s.has("event") and not s.has("draft") and trade_rect.has_point(p):
		gesture_kind = "trade"
		trade_pointer = p
	elif (menu and page==-1 and overlay=="") or overlay=="book" or (overlay=="help" and not rule_index):
		for b in buttons:
			if b[0].has_point(p): return false
		gesture_kind = "swipe"
	else: return false
	gesture_start = p
	return true

func end_special(p):
	var mode = gesture_kind
	gesture_kind = ""
	var delta = p-gesture_start
	if mode in ["seal","trade"]: buttons.clear()
	if mode=="seal":
		if seal_rect.has_point(p) and clock-seal_time>=0.72: activate("offer")
	elif mode=="trade":
		if delta.length()<24: activate("inspect",s.event[0])
		elif trade_target.has_point(p): activate("exchange",1)
	elif mode=="swipe":
		if absf(delta.x)>70 and absf(delta.x)>absf(delta.y)*1.3:
			var change = 1 if delta.x<0 else -1
			if overlay=="": activate("hero",posmod(chosen+change,6))
			elif overlay=="book":
				var next = book_neighbor(detail,change)
				if next>=0: activate("detail",next)
			else: activate("detail",clampi(detail+change,0,10))
		elif delta.length()<20: click(p)

func sacrifice():
	var x = W/2
	var id = s.field[focus].id
	var fs = 30 if phone else 22
	var cost = game.blood_cost()
	var wide = W>=1030
	var d = minf(W,H)*0.84 if wide else minf(W,H*0.51)
	var c = Vector2(W*0.26,H/2) if wide else Vector2(x,H*0.285)
	draw_rect(Rect2(-origin,size),Color("0d0707f5"))
	var rect = Rect2(c-Vector2.ONE*d/2,Vector2.ONE*d)
	print_cell(TABLEAUX,2,2,rect)
	for k in [0,1]:
		var color = Color("0d0707")
		var blank = Color(color,0)
		var edge = Vector2(d*0.14,d) if k else Vector2(d,d*0.14)
		wash(Rect2(rect.position,edge),color,blank,k==1)
		wash(Rect2(rect.end-edge,edge),blank,color,k==1)
	var hold = clampf((clock-seal_time)/0.72,0,1) if gesture_kind=="seal" else 0.0
	glow(c,d*0.46,RED,0.22+hold*0.58)
	card_figure(id,c,d*0.54)
	var tx = W*0.735 if wide else x
	var w = W*0.46 if wide else W-52
	var y = H*0.18 if wide else c.y+d*0.41
	label(game.card(id)[0],tx,y,fs*1.52,GOLD,w)
	var n = game.offering_mana(id)
	caption(5,"Вам +%d@Мана"%n,tx-w*0.22,y+fs*2.15,fs,BLUE,w*0.44)
	caption(1,"Врагу %d@Урон"%game.offering_damage(),tx+w*0.22,y+fs*2.15,fs,RED,w*0.44)
	var change = "Пробуждение · %d@Руна → %d"%[s.faith,mini(8,s.faith+1)]
	if s.faith==3: change += " · Обе стороны бьют сильнее"
	if s.faith==7: change += " · Дар бога, +1@Мана, врагу +1@Удар"
	label(change,tx,y+fs*4,fs,GOLD,w-12)
	var note = "Союзник покинет поле."
	var life = mini(24,s.hp-cost+int(chosen==1)+2*int(game.has_relic(Run.Relic.BREAD)))
	if s.hp<=cost: note = "Нужно больше 2@Жизнь"
	elif life!=s.hp: note = "%d@Жизнь → %d"%[s.hp,life]
	elif game.great_offering(): note = "Третья чаша · жертва без потери @Жизнь."
	if game.bonded(Run.Relic.SCALES): note += " Союзникам +2@Сила +4@Жизнь."
	elif game.has_relic(Run.Relic.SCALES): note += " Союзникам +2@Сила."
	if s.region==1: note += " Врагу +3@Яд."
	if s.foe==2: note += " Палачу +2@Удар."
	if game.has_relic(Run.Relic.VEIL) and s.hits[focus]: note += " Удар здесь отменится."
	# A bare "24 → 22" reads cleaner without a full stop; extra effects follow after a separator.
	if note.contains(" → ") and note.contains("."): note = note.replace(" Союзникам"," · Союзникам").replace(" Врагу"," · Врагу").replace(" Палачу"," · Палачу").replace(" Удар здесь"," · Удар здесь")
	para(note,tx,y+fs*5.7,w-22,fs-2,RED if cost else MUTED)
	var seal = Vector2(tx,(y+fs*7+H-fs*4.4)*0.5)
	var r = minf(fs*2.09,(H-y-fs*10.8)*0.42)
	seal_rect = Rect2()
	if s.hp>cost:
		seal_rect = Rect2(seal-Vector2(r*1.45,r*1.2),Vector2(r*2.9,r*2.4))
		hit(seal_rect,"offer")
	glow(seal,r*1.58,RED,0.6)
	draw_circle(seal,r,SEAL if s.hp>cost else INK)
	draw_arc(seal,r*0.84,0,TAU,48,GOLD,2,true)
	symbol("Жертва",seal,r*0.56,GOLD)
	if hold>0: draw_arc(seal,r+6,-PI/2,-PI/2+TAU*hold,60,TEXT,5,true)
	label("Отпустите печать" if hold>=1 else ("Удерживайте печать до заполнения круга" if s.hp>cost else "Жертва недоступна"),tx,seal.y+r+fs*1.12,fs-2,TEXT,w)
	btn("Вернуться",tx,H-fs*1.58,w*0.64,"close",0,false,true,fs*2.5)



func gate_options(x,y,w,h):
	btn("Колода · "+L.TRIALS[s.trial][0],x-w*0.215,y,w*0.557,"prepare",0,false,true,h)
	var name_text = "Наследие"
	if s.legacy!=[0,0,0]: name_text += " · "+str(3-s.legacy.count(0))
	btn(name_text,x+w*0.289,y,w*0.414,"legacy",0,false,true,h)

func legacy_panel():
	var w = minf(W-36,940)
	var h = minf(H-38,1230 if phone else 760)
	var x = W/2
	var y = (H-h)/2
	var fs = 30 if phone else 22
	var row = legacy_tab
	var can_edit = not practice and s.phase=="road" and s.stage==0 and not game.pending()
	box(Rect2(x-w/2,y,w,h),Color("0d1625fc"),GOLD,2)
	label("Наследие",x,y+h*0.057,fs*1.52,GOLD,w-60)
	var summary = []
	for i in 3:
		summary.append(L.LEGACY[i][s.legacy[i]][0])
		btn(["Герой","Колода","Режим"][i],x+(i-1)*w*0.314,y+h*0.197,w*0.304,"tab",i,false,true,h*0.087,i==row)
	label("  ·  ".join(summary),x,y+h*0.121,fs,TEXT,w-42)
	var goals = game.legacy_goals()
	for i in 3:
		var item = L.LEGACY[row][i]
		var unlocked = game.legacy_open(row,i)
		var picked = s.legacy[row]==i
		var cy = y+h*(0.342+0.183*i)
		var rect = Rect2(x-w*0.47,cy-h*0.087,w*0.94,h*0.174)
		var lit = can_edit and unlocked and hit(rect,"inherit",i)
		var color = GOLD if picked or lit else (TEXT if unlocked else MUTED)
		box(rect,Color("3b211a") if picked or lit else Color("21151b"),GOLD if picked else LINE,2)
		var d = minf(w*0.191,h*0.142)
		var pos = Vector2(rect.position.x+15+d*0.5,cy)
		var face = Rect2(pos-Vector2.ONE*d/2,Vector2.ONE*d)
		if row==0:
			if i==0: tile(VOWS,chosen,face,3)
			else: tile(ALT_FOES if i==1 else SPIRITS,10,face,4)
			rim(cut(face,4),color,1.7)
		elif row==1: beast([0,5,3][i],face)
		else: badge([0,6,3][i],pos,d*0.41)
		if not unlocked: draw_rect(face,Color("08040980"))
		var tx = x+d*0.53
		var tw = rect.size.x-d-55
		var title = item[0]
		if picked: title += " · Выбрано"
		if row==2 and i in s.profile.modes: title += " · Пройдено"
		label(title,tx,cy-h*0.055,fs*1.06,color,tw)
		var effect = item[1]
		if row==1 and i==1: effect = "«%s» ×2 с +1@Сила +1@Жизнь. После ворот +1@Мана на старте боя."%game.card(5)[0]
		if row==1 and i==2: effect = "«%s» ×3 и «%s» ×2 с +1@Сила +1@Жизнь. После ворот +1@Мана на старте."%[game.card(4)[0],game.card(3)[0]]
		ink_lines(effect,tx,cy+h*(0.019 if unlocked else 0.001),tw,h*(0.104 if unlocked else 0.071),fs-2,TEXT)
		if not unlocked:
			var goal = goals[row][i-1]
			label("%s · %d/%d"%[goal[0],goal[1],goal[2]],tx,cy+h*0.059,fs-2,GOLD,tw)
	var tip = "Выбор доступен у ворот до первого боя."
	if can_edit:
		tip = "Нажмите на открытый вариант, чтобы выбрать."
		if row==1: tip = "Смена колоды сбросит ручные замены."
	label(tip,x,y+h*0.834,fs-2,MUTED,w-42)
	btn("Все карты",x-w*0.229,y+h*0.92,w*0.443,"book",0,false,true,h*0.098)
	btn("Готово",x+w*0.229,y+h*0.92,w*0.443,"close",0,false,true,h*0.098)

func workshop_card():
	var id = craft_card
	var card = game.card(id)
	var count = game.pack().count(id)
	var w = minf(W-36,878)
	var h = minf(H-38,1190 if phone else 754)
	var fs = 30 if phone else 22
	var x = W/2
	var y = (H-h)/2
	var d = minf(w*0.251,h*0.193)
	box(Rect2(x-w/2,y,w,h),Color("0d1625fc"),GOLD,2)
	beast(id,Rect2(x-w*0.45,y+h*0.123-d*0.5,d,d))
	var tx = x+d*0.53
	label(card[0],tx,y+h*0.076,fs*1.41,GOLD,w-d-85)
	label("В колоде · %d"%count,tx,y+h*0.145,fs,TEXT,w-d-75)
	label("Вместо обмена",tx,y+h*0.202,fs-2,MUTED,w-d-74)
	var sign_data = L.SIGNS[s.sign]
	for op in 3:
		var enabled = game.craft_error(id,op)==""
		var cy = y+h*(0.332+op*0.162)
		var r = Rect2(x-w*0.461,cy-h*0.075,w*0.922,h*0.15)
		var lit = (enabled and hit(r,"choose_craft",op)) or craft_op==op
		var col = [RED,BLUE,GOLD][op] if enabled else MUTED
		box(r,Color("42251c") if lit else Color("21171a"),GOLD if lit else LINE,2)
		badge([8,4,14][op],Vector2(x-w*0.365,cy),minf(w*0.069,h*0.055))
		var title = ["Убрать одну карту","Создать копию","Знак «"+sign_data[0]+"»"][op]
		var effect = ["Останется копий · %d"%(count-1),"Станет копий · %d"%(count+1),L.BATTLE_SIGNS[s.sign]][op]
		label(title,x+w*0.066,cy-h*0.031,fs*1.09,col,w*0.744)
		ink_lines(effect if enabled else game.craft_error(id,op),x+w*0.066,cy+h*0.031,w*0.726,h*0.066,fs-1,TEXT if enabled else MUTED)
	var note = "У всех копий один общий заряд на бой. Знак остаётся до конца забега." if craft_op==2 else "Можно выбрать одно действие за визит."
	if craft_op in [0,1]: note = "Размер колоды после выбора · %d"%(game.pack().size()+craft_op*2-1)
	ink_lines(note,x,y+h*0.795,w-62,h*0.099,fs-1,GOLD)
	btn("К картам",x-w*0.232,y+h*0.914,w*0.43,"workshop",0,false,true,h*0.114)
	btn(["Удалить копию","Создать копию","Нанести знак","Применить"][craft_op],x+w*0.232,y+h*0.914,w*0.43,"craft",0,true,craft_op>=0,h*0.114)

func deck_grid():
	var cards = (Run.PACK if menu else game.pack()).duplicate()
	cards.sort_custom(func(a,b):
		if Run.is_spell(a)!=Run.is_spell(b): return not Run.is_spell(a)
		if card_data(a)[1]!=card_data(b)[1]: return card_data(a)[1]<card_data(b)[1]
		return a<b)
	var cols = 3 if phone or H>W*1.12 else (6 if W>=H*1.44 else 4)
	var rows = ceili(float(cards.size())/cols)
	var fs = 30 if phone else 22
	var x = W/2
	var h = minf(H-26,1470 if phone else 1100)
	var w = minf(W-24,cols*minf(254,h*0.99/rows)+32)
	var y = (H-h)/2
	var head = fs*3.47
	var foot = fs*3.52
	var cw = (w-24)/cols
	var ch = (h-head-foot)/rows
	box(Rect2(x-w/2,y,w,h),Color("0d1625fc"),GOLD,2)
	var editing = overlay=="workshop"
	var title = "Мастерская" if editing else ("Стартовая колода" if menu else "Ваша колода")
	label(title+"  ·  %d"%cards.size(),x,y+fs*1.02,fs*1.32,GOLD,w-32)
	var magic = cards.filter(Run.is_spell).size()
	var hint = "Существа %d   ·   Заклинания %d"%[cards.size()-magic,magic]
	if editing: hint = "Выберите карту · одно действие вместо обмена"
	label(hint,x,y+fs*2.52,fs-2,MUTED,w-36)
	for i in cards.size():
		var id = cards[i]
		var data = card_data(id)
		var spell = Run.is_spell(id)
		var c = Vector2(x+cw*(i%cols-(cols-1)*0.5),y+head+ch*(i/cols+0.5))
		var rect = Rect2(c-Vector2(cw,ch)/2,Vector2(cw,ch)).grow(-4)
		var over = hit(rect,"modify" if editing else "inspect",id)
		var hue = MAGIC if spell else (GOLD if is_evolved(id) else Color(L.CULTS[Run.cult(id,chosen)][2]))
		var f = minf(fs,minf(ch*0.14,cw*0.154))
		var face = rect.grow(-4)
		face.size.y -= f*2.48
		var frame = cut(rect,10)
		stain(frame,Color("42291e") if over else Color("24171a"))
		rim(frame,GOLD if over else hue,2.4 if over or is_evolved(id) else 1.4)
		portrait(face,cut(face,8),id,false)
		mana_jewel(face.position+Vector2.ONE*f*0.89,f*0.81,data[1])
		if not menu and id in s.signs:
			badge(14,Vector2(face.position.x+f*0.85,face.end.y-f*0.89),f*0.74)
		if not menu and not spell and s.traits[id]:
			var p = Vector2(face.end.x-f*0.87,face.position.y+f*0.89)
			draw_circle(p,f*0.75,INK)
			star(p,f*0.65,BLUE if game.form_of(id)==Run.Form.GUARDIAN else GOLD)
		label(data[0],c.x,face.end.y+f*0.63,f,TEXT,rect.size.x-9)
		var stat_y = face.end.y+f*1.86
		if spell:
			label("Тайное" if id==Run.SECRET else "Заклинание",c.x,stat_y,f-2,MAGIC,rect.size.x-9)
		else:
			var atk = data[2] if menu else data[2]+game.level_of(id)+game.extra_attack()
			var hp = data[3] if menu else data[3]+game.level_of(id)+int(3 in s.history)
			for k in 2:
				var mid = c.x+(k-0.5)*cw*0.45
				symbol("Сила" if k==0 else "Жизнь",Vector2(mid-f*0.65,stat_y),f*0.46,GOLD if k==0 else RED)
				label(str(atk if k==0 else hp),mid+f*0.46,stat_y,f,TEXT,cw*0.22)
	if editing:
		btn("Вернуться в лавку",x,y+h-foot*0.49,w*0.7,"close",0,false,true,fs*2.76)
		return
	btn("Книга карт",x-w*0.235,y+h-foot*0.49,w*0.45,"inspect",0,false,true,fs*2.76)
	btn("Закрыть",x+w*0.235,y+h-foot*0.49,w*0.45,"close",0,false,true,fs*2.76)

# The deck builder before the first fight: every card of the cult, 0-3 copies each.
func prepare_pack():
	var w = minf(1180,W-24)
	var h = minf(H-24,1360 if phone else 860)
	var x = W/2
	var y = (H-h)/2
	var fs = 28 if phone else 20
	var hue = Color(L.CULTS[chosen][2])
	box(Rect2(x-w/2,y,w,h),NIGHT,GOLD,2)
	var pool = Run.own_cards(chosen,chosen in s.unlocked)
	var spells = building.filter(Run.is_spell).size()
	caption(cult_badge(chosen),"Колода · %d / %d"%[building.size(),Run.DECK_SIZE],x,y+fs*1.5,fs*1.4,GOLD,w-72)
	var rule_text = "Существа %d · Заклинания %d из %d · Удержите для осмотра"%[building.size()-spells,spells,Run.MAX_SPELLS]
	if deck_note!="": rule_text = deck_note
	label(rule_text,x,y+fs*3.15,fs-1,RED if deck_note!="" else MUTED,w-40)
	var cols = 3 if W<H*1.05 else 6
	var per_page = cols*(3 if cols==6 else 4)
	var pages = ceili(float(pool.size())/per_page)
	builder_page = clampi(builder_page,0,pages-1)
	var shown = pool.slice(builder_page*per_page,(builder_page+1)*per_page)
	var top = y+fs*4.3
	var area_h = h*(0.6 if pages==1 else 0.56)
	var rows = ceili(float(per_page)/cols)
	var cw = (w-28)/cols
	var ch = area_h/rows
	for i in shown.size():
		var id = shown[i]
		var data = game.card(id)
		var n = building.count(id)
		var spell = Run.is_spell(id)
		var c = Vector2(x+cw*(i%cols-(cols-1)*0.5),top+ch*(i/cols+0.5))
		var rect = Rect2(c-Vector2(cw,ch)/2,Vector2(cw,ch)).grow(-4)
		var f = minf(fs,minf(ch*0.15,cw*0.12))
		var face = Rect2(rect.position+Vector2(5,5),Vector2(rect.size.x-10,rect.size.y-f*2.6))
		# The minus sits on the card: register it first so it wins the tap.
		var minus = Rect2(face.end.x-f*2.3,face.end.y-f*2.3,f*2.1,f*2.1)
		if n: hit(minus,"deck_remove",id)
		var over = hit(rect,"deck_add",id)
		var frame = cut(rect,10)
		stain(frame,Color("42291e") if over else (Color("2b1d1c") if n else Color("181014")))
		rim(frame,GOLD if n else (MAGIC if spell else hue),2.4 if n else 1.2)
		portrait(face,cut(face,8),id,false,1.0 if n else 0.62)
		mana_jewel(face.position+Vector2.ONE*f*0.95,f*0.85,data[1])
		label(data[0],c.x,face.end.y+f*0.72,f,GOLD if n else TEXT,rect.size.x-12)
		var stat = "Заклинание" if spell else "%d@Сила  %d@Жизнь"%[data[2],data[3]]
		if id==Run.SECRET: stat = "Тайное"
		note_line(stat,c.x,face.end.y+f*1.85,f-3,MAGIC if spell else MUTED,rect.size.x-12)
		if n:
			var tag = Vector2(face.end.x-f*1.1,face.position.y+f*1.1)
			draw_circle(tag,f*1.05,INK)
			draw_arc(tag,f*1.05,0,TAU,32,GOLD,2,true)
			label("×%d"%n,tag.x,tag.y,f*1.05,GOLD,f*2)
			draw_circle(minus.get_center(),f*0.98,Color("3a1612"))
			draw_arc(minus.get_center(),f*0.98,0,TAU,32,RED,2,true)
			label("−",minus.get_center().x,minus.get_center().y,f*1.4,TEXT,f*2)
	var below = top+area_h
	if pages>1:
		btn("‹",x-w*0.3,below+fs*1.4,w*0.18,"builder_page",builder_page-1,false,builder_page>0,fs*2.3)
		label("%d / %d"%[builder_page+1,pages],x,below+fs*1.4,fs,TEXT,w*0.2)
		btn("›",x+w*0.3,below+fs*1.4,w*0.18,"builder_page",builder_page+1,false,builder_page<pages-1,fs*2.3)
		below += fs*2.8
	var cw3 = (w-60)/3
	for i in 3:
		btn(L.TRIALS[i][0],x+(i-1)*cw3,below+fs*1.5,cw3-6,"trial",i,false,i==0 or s.cleared,fs*2.4,i==s.trial)
	var desc = L.TRIALS[s.trial][1] if s.cleared else "Другие уровни сложности откроются после первой победы."
	ink_lines(desc,x,below+fs*3.9,w-64,fs*2.4,fs-1,TEXT)
	var error = game.deck_error(building)
	var ready = error==""
	if not ready and deck_note=="": label(error,x,y+h-fs*4.6,fs-1,RED,w-40)
	btn("Стандартная",x-w*0.33,y+h-fs*1.8,w*0.3,"deck_default",0,false,true,fs*2.6)
	btn("Отмена",x,y+h-fs*1.8,w*0.3,"close",0,false,true,fs*2.6)
	btn("Готово",x+w*0.33,y+h-fs*1.8,w*0.3,"deck_apply",0,true,ready,fs*2.6)

# After a won fight: one of three cards of your own cult joins the deck.
func loot_draft():
	scene_floor(VAULT,0,Color("987653"))
	draw_rect(Rect2(-origin,size),Color("0c04076e"))
	var fs = 30 if phone else (23 if W>=1100 else 20)
	var x = W/2
	var tall = H>W*1.08
	var h = minf(H-26,1400 if tall else 820)
	var w = minf(W-28,1200)
	var y = (H-h)/2
	stain(clasp(Rect2(x-w*0.471,y+h*0.009,w*0.942,h*0.13)),Color("0d1625f2"))
	label("Находка культа",x,y+h*0.055,fs*1.54,GOLD,w-170)
	label("Возьмите карту в колоду или пройдите мимо · колода %d / %d"%[game.pack().size(),Run.MAX_PACK],x,y+h*0.108,fs-1,TEXT,w-76)
	var n = s.loot.size()
	for i in n:
		var id = s.loot[i]
		var a = game.card(id)
		var have = game.pack().count(id)
		var note = "Новая карта" if have==0 else "В колоде ×%d"%have
		if not Run.is_spell(id): note = "%d@Сила %d@Жизнь · "%[a[2]+game.level_of(id),a[3]+game.level_of(id)]+note
		if tall:
			# One row per card: art on the left, rules on the right.
			var rh = h*0.235
			var r = Rect2(x-w/2+8,y+h*0.16+i*(rh+h*0.012),w-16,rh)
			var over = hit(r,"loot",id)
			stain(cut(r,14),Color("0d1625f7"))
			rim(cut(r,14),GOLD if over else LINE,2.6 if over else 1.6)
			var d = rh-16
			var pic = Rect2(r.position+Vector2(8,8),Vector2(d*0.86,d))
			beast(id,pic)
			mana_jewel(pic.position+Vector2.ONE*fs*0.9,fs*0.85,a[1])
			var tx = pic.end.x+(r.end.x-pic.end.x)/2
			var tw = r.end.x-pic.end.x-24
			label(a[0],tx,r.position.y+rh*0.16,fs*1.15,GOLD,tw)
			note_line(note,tx,r.position.y+rh*0.36,fs-3,GREEN if have==0 else MUTED,tw)
			battle_line("loot%d"%i,battle_copy(id),tx,r.position.y+rh*0.7,tw,rh*0.5,fs-2)
			continue
		var cw = minf(w/n-18,h*0.66/1.48)
		var chh = cw*1.48
		var p = Vector2(x+(i-(n-1)*0.5)*(cw+18),y+h*0.53)
		var r = Rect2(p-Vector2(cw,chh)/2,Vector2(cw,chh))
		var over = hit(r,"loot",id)
		if over: glow(p,cw*0.9,GOLD,0.5)
		stain(cut(Rect2(r.position+Vector2(7,11),r.size),12),Color("000000af"))
		box(r,INK,GOLD if over else LINE,3 if over else 2)
		var pic = r.grow(-6)
		pic.size.y -= fs*5.2
		beast(id,pic)
		card_plaque(r,id,pic.end.y+fs*0.9,fs*1.43)
		mana_jewel(r.position+Vector2.ONE*fs*1.21,fs*1.09,a[1])
		note_line(note,p.x,pic.end.y+fs*2.1,fs-3,GREEN if have==0 else MUTED,cw-12)
		battle_line("loot%d"%i,battle_copy(id),p.x,r.end.y-fs*1.5,cw-18,fs*2.4,fs-3)
	btn("Пройти мимо",x,y+h-fs*2.2,minf(w*0.5,520),"loot",-1,false,true,fs*2.8)

func relic_seal(c,d,icon,hue,seed_id):
	glow(c,d*0.89,hue,0.44+0.07*sin(clock*2+seed_id))
	draw_circle(c,d*0.5,Color("140b0a"))
	aureole(c,d*0.48)
	sigil(c,d*0.37,hue)
	badge(icon,c,d*0.29)
	for i in (seed_id%3)+1:
		var v = c+Vector2.from_angle(PI*0.5+(i-(seed_id%3)/2.0)*0.4)*d*0.44
		gem(v.x,v.y,d*0.072,INK)
		gem(v.x,v.y,d*0.049,hue)

# Main effect and (where relevant) a second stat for each artefact in lore order.
const RELIC_STATS = [
	[["Урон","+2"]],[["Мана","+1"],["Жертва","3-я"]],[["Яд","+2"]],
	[["Магия","×2"]],[["Мана","+1"]],[["Урон","+3"]],
	[["Урон","+3"]],[["Лечение","+2"]],[["Сила","+2"]],
	[["Урон","+1"]],[["Сила","+2"],["Жизнь","+3"]],[["Мана","+2"]],
	[["Сила","+2"]],[["Жизнь","+2"]],[["Урон","+5"]],
	[["Урон","+5"]],[["Урон","+2"]],[["Сила","+4"],["Мана","+1"]],
	[["Урон","+3"]],[["Жизнь","+2"]],[["Лечение","+4"]],
	[["Броня","−2"]],[["Мана","+1"]],[["Урон","+2"]],
	[["Урон","+4"]],[["Жизнь","+1"]],[["Мана","до 2"]],
	[["Магия","повтор"]],[["Броня","100%"]],[["Сила","×2"]]
]

func stat_ink(kind):
	match kind:
		"Мана": return Color("8ed7ff")
		"Сила": return GOLD
		"Урон","Жертва": return Color("ff9170")
		"Удар": return Color("ff8d8d")
		"Руна": return Color("ffe189")
		"Гибель","Союзники": return TEXT
		"Яд": return Color("c2d783")
		"Жизнь","Лечение": return Color("ffaca6")
		"Броня": return Color("a6e2d3")
	return MAGIC

func stat_icon(kind,c,r,ink):
	match kind:
		"Руна":
			draw_polyline(PackedVector2Array([c+Vector2.UP*r,c+Vector2.RIGHT*r*0.63,c+Vector2.DOWN*r,c+Vector2.LEFT*r*0.63,c+Vector2.UP*r]),ink,r*0.17,true)
			draw_line(c+Vector2.UP*r,c+Vector2.DOWN*r,ink,r*0.16,true)
		"Удар":
			draw_colored_polygon(PackedVector2Array([c+Vector2(-0.88,-0.86)*r,c+Vector2(0.88,-0.86)*r,c+Vector2(0.7,0.28)*r,c+Vector2(0,1)*r,c+Vector2(-0.7,0.28)*r]),ink)
			draw_line(c-Vector2.DOWN*r*0.62,c+Vector2.DOWN*r*0.18,INK,r*0.23,true)
			draw_circle(c+Vector2.DOWN*r*0.48,r*0.13,INK)
		"Лечение":
			symbol("Жизнь",c,r,ink)
			draw_line(c-Vector2.RIGHT*r*0.38,c+Vector2.RIGHT*r*0.38,INK,r*0.2,true)
			draw_line(c-Vector2.DOWN*r*0.38,c+Vector2.DOWN*r*0.38,INK,r*0.2,true)
		"Мана":
			var path = PackedVector2Array([c+Vector2.UP*r,c+Vector2.RIGHT*r*0.78,c+Vector2.DOWN*r,c+Vector2.LEFT*r*0.78])
			draw_colored_polygon(path,ink.darkened(0.27))
			rim(path,ink,1.8)
			draw_colored_polygon(PackedVector2Array([path[0],path[3],c,path[1]]),ink)
			draw_line(path[0],c,Color.WHITE,1.8,true)
		"Урон":
			var bolt = PackedVector2Array()
			for v in [Vector2(0.1,-1),Vector2(-0.74,0.18),Vector2(-0.1,0.18),Vector2(-0.4,1),Vector2(0.82,-0.27),Vector2(0.16,-0.27),Vector2(0.51,-1)]:
				bolt.append(c+v*r)
			draw_colored_polygon(bolt,ink)
		_: symbol(kind,c,r,ink)

func effect_badges(id,x,y,w,fs,compact=false):
	var stats = RELIC_STATS[id]
	var gap = minf(w/stats.size(),fs*(4.9 if compact else 5.2))
	for i in stats.size():
		var kind = stats[i][0]
		var col = stat_ink(kind)
		var cx = x+(i-(stats.size()-1)*0.5)*gap
		var r = Rect2(cx-gap*0.473,y-fs*0.7,gap*0.946,fs*1.4)
		var lit = tip_target("relic_%d_%d"%[id,i],r.grow(2),BATTLE_TIPS[kind],true)
		var path = cut(r,fs*0.29)
		stain(path,NIGHT)
		draw_colored_polygon(path,Color(col,0.24 if lit else 0.08))
		rim(path,TEXT if lit else Color(col,0.61),1.25)
		stat_icon(kind,Vector2(r.position.x+fs*0.84,y),fs*0.54,col)
		var text = stats[i][1]
		label(text,cx+fs*0.59,y,fs,col,r.size.x-fs*1.66)

func pair_note(id):
	var partner = game.linked(id)
	if not game.has_relic(partner): return "Пара · "+L.RELICS[partner][0]
	var link = L.BONDS.filter(func(b): return b[0]==id or b[1]==id)[0]
	return link[2]+" · "+link[3]

func relic_draft():
	scene_floor(VAULT,0,Color("987653"))
	draw_rect(Rect2(-origin,size),Color("0c04076e"))
	var tall = H>W*1.08
	var fs = 30 if phone else (23 if W>=1100 else 20)
	var h = minf(H-26,1470 if tall else 852)
	var w = minf(W-28,820 if tall else 1450)
	var x = W/2
	var y = (H-h)/2
	var full = s.depth>0 and s.active.size()>=Run.ACTIVE_LIMIT
	var head = "Награда элиты" if s.has("bounty") else "Выберите артефакт"
	var tip = "Выберите один · собирайте пары для бонуса"
	if full: tip = "В запас · активируйте на карте"
	stain(clasp(Rect2(x-w*0.471,y+h*0.009,w*0.942,h*0.151)),Color("0d1625f2"))
	label(head,x,y+h*0.06,fs*1.54,GOLD,w-170)
	label(tip,x,y+h*0.122,fs-1,TEXT,w-76)
	var n = s.draft.size()
	var step = h*0.266 if tall else minf(w/n,h*0.64)
	for i in n:
		var id = s.draft[i]
		var item = L.RELICS[id]
		var paired = game.has_relic(game.linked(id))
		var ink = stat_ink(RELIC_STATS[id][0][0])
		var pos = Vector2(x,y+h*0.575)
		if tall: pos.y += (i-(n-1)*0.5)*step
		else: pos.x += (i-(n-1)*0.5)*step
		var dims = Vector2(w*0.956,step*0.948) if tall else Vector2(step*0.95,h*0.772)
		var r = Rect2(pos-dims/2,dims)
		var lit = hit(r,"relic",id)
		var edge = GOLD if paired or lit else ink.lerp(LINE,0.4)
		var shape = cut(r,fs*0.96)
		stain(shape,Color("0d1625f7"))
		draw_colored_polygon(shape,Color(ink,0.16 if lit else 0.045))
		rim(shape,edge,2.7 if paired or lit else 1.65)
		rim(cut(r.grow(-6),fs*0.81),Color(edge,0.45),1.3)
		for side in [-1,1]:
			star(pos+Vector2(side*(dims.x*0.5-12),0),fs*0.30,edge)
		var d = minf(dims.x*0.27,dims.y*0.55) if tall else minf(dims.x*0.59,dims.y*0.268)
		var disc = r.position+Vector2(dims.x*0.178,dims.y*0.398) if tall else r.position+Vector2(dims.x*0.5,dims.y*0.168)
		glow(disc,d*(0.62+0.034*sin(clock*2+i)),ink,0.38)
		relic_seal(disc,d,item[2],ink,id)
		var tx = pos.x+dims.x*0.135 if tall else pos.x
		var tw = dims.x*(0.626 if tall else 0.888)
		var top = r.position.y
		var rh = dims.y
		label(item[0],tx,top+rh*(0.158 if tall else 0.36),fs*1.22,GOLD,tw)
		effect_badges(id,tx,top+rh*(0.342 if tall else 0.46),tw,minf(fs+1,tw/(5.3*RELIC_STATS[id].size())))
		ink_lines(item[1],tx,top+rh*(0.577 if tall else 0.63),tw,rh*(0.28 if tall else 0.219),fs,TEXT)
		rule(pos.x,top+rh*0.765,dims.x*0.82)
		var note = pair_note(id)
		if paired:
			# The pair bonus is the reason to pick this relic: give it a lit band and full-size text.
			note = "Пара · "+L.BONDS.filter(func(b): return b[0]==id or b[1]==id)[0][3]
			if full: note = "В запас · "+note
			var band_rect = Rect2(pos.x-dims.x*0.44,top+rh*0.79,dims.x*0.88,rh*0.15)
			stain(cut(band_rect,fs*0.4),Color(GOLD,0.13))
			rim(cut(band_rect,fs*0.4),Color(GOLD,0.55),1.2)
			ink_lines(note,pos.x,band_rect.get_center().y,band_rect.size.x-fs,band_rect.size.y,fs-1,GOLD)
		else:
			ink_lines(note,pos.x,top+rh*0.864,dims.x-50,rh*0.169,fs-2,MUTED)

func reliquary(draft):
	if draft:
		relic_draft()
		return
	var pages = ceili(s.relics.size()/3.0)
	var ordered = s.relics
	if s.depth>0:
		ordered = s.active+s.relics.filter(func(id): return id not in s.active)
	var pool = ordered.slice(bag_page*3,bag_page*3+3)
	var x = W/2
	var w = minf(W-44,940)
	var h = minf(H-42,1190 if phone else 754)
	var y = (H-h)/2
	var fs = 30 if phone else 22
	var panel = Rect2(x-w/2,y,w,h)
	box(panel,Color("0d1625e9"),LINE,2)
	var edit = s.depth>0 and s.phase=="road" and not game.pending() and s.relics.size()>Run.ACTIVE_LIMIT
	var title = "Ваши артефакты"
	var tip = "Страница %d из %d"%[bag_page+1,pages]
	if s.depth>0:
		title = "Активны %d/%d  ·  Стр. %d/%d"%[s.active.size(),Run.ACTIVE_LIMIT,bag_page+1,pages]
		tip = "Замена доступна между боями"
		if edit:
			tip = "Нажмите на активный и на запасной"
			if swap_relic>=0:
				tip = L.RELICS[swap_relic][0]+" → "+("выберите запасной" if game.has_relic(swap_relic) else "выберите активный")
	label(title,x,y+h*0.081,fs*1.37,GOLD,w-60)
	label(tip,x,y+h*0.159,fs-1,MUTED,w-50)
	var step = h*minf(0.26,0.64/maxi(1,pool.size()))
	for i in pool.size():
		var id = pool[i]
		var item = L.RELICS[id]
		var cy = y+h*0.212+(i+0.5)*step
		var r = Rect2(x-w/2+21,cy-step*0.46,w-42,step*0.92)
		var hue = stat_ink(RELIC_STATS[id][0][0])
		var lit = edit and (hit(r,"attune",id) or swap_relic==id)
		box(r,Color("49291e") if lit else Color("231619"),hue if lit else LINE,2)
		var d = minf(w*0.185,step*0.518)
		var sx = r.position.x+w*0.143
		var tx = x+w*0.135
		var tw = w*0.615
		relic_seal(Vector2(sx,cy-step*0.095),d,item[2],hue,id)
		effect_badges(id,sx,cy+step*0.279,w*0.25,minf(fs-2,w*0.25/(RELIC_STATS[id].size()*3.72)),true)
		var active = game.bonded(id)
		var note = pair_note(id) if active else "Пара · "+L.RELICS[game.linked(id)][0]
		if active: rim(cut(r.grow(-4),12),GOLD,1.6)
		var name_text = item[0]
		if s.depth>0:
			name_text += " · Активен" if game.has_relic(id) else " · Запас"
			if not game.has_relic(id): hue = MUTED
		label(name_text,tx,cy-step*0.3,fs*1.11,hue,tw)
		ink_lines(item[1],tx,cy-step*0.035,tw,step*0.318,fs,TEXT)
		ink_lines(note,tx,cy+step*0.263,tw,step*0.245,fs-2,GOLD if active else MUTED)
	if pages>1:
		btn("Назад",x-w*0.336,y+h*0.919,w*0.278,"bag_page",bag_page-1,false,bag_page>0,h*0.093)
		btn("Далее",x+w*0.336,y+h*0.919,w*0.278,"bag_page",bag_page+1,false,bag_page+1<pages,h*0.093)
	btn("Закрыть",x,y+h*0.919,w*0.38,"close",0,false,true,h*0.093)

# Both albums use the same eight-cell layout. On wide screens the selected
# entry stays on the left so the grid can use four columns.
func closest_feat():
	var goals = Run.achievements(game.s)
	var best = 0
	var most = -1.0
	for i in goals.size():
		var ratio = float(goals[i][2])/goals[i][3]
		if ratio<1 and ratio>most:
			best = i
			most = ratio
	return best

func album_art(r,i,feats):
	if not feats:
		if i>=8: print_cell(VOWS3,i-5,3,r)
		else: print_cell(FATES if i<2 else OMENS,i if i<2 else i-2,2 if i<2 else 3,r)
		return
	match i:
		0: print_cell(FATES,3,2,r)
		2: print_cell(OMENS,2,3,r)
		3: print_cell(OMENS,5,3,r)
		6: print_cell(TABLEAUX,0,2,r)
		_:
			var foe = {1:Run.ELITE,4:21,5:19,7:Run.NAME_EATER}[i]
			var corners = PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
			portrait(r,corners,foe,true)

func album_mark(c,d,done):
	var edge = GOLD if done else Color("d5b993")
	draw_circle(c,d+2,Color("110b0a"))
	draw_circle(c,d,Color("375139") if done else Color("20191a"))
	draw_arc(c,d,0,TAU,32,edge,2,true)
	if done:
		draw_polyline(PackedVector2Array([c+Vector2(-0.53,0)*d,c+Vector2(-0.14,0.41)*d,c+Vector2(0.55,-0.39)*d]),TEXT,d*0.21,true)
	else:
		draw_arc(c+Vector2.UP*d*0.08,d*0.32,PI,TAU,16,edge,d*0.13,true)
		draw_rect(Rect2(c+Vector2(-0.46,-0.12)*d,Vector2(0.92,0.62)*d),edge)
		draw_circle(c+Vector2.DOWN*d*0.15,d*0.11,INK)

func album_progress(r,ratio,done):
	draw_rect(r.grow(1),Color("10090d"))
	draw_rect(r,Color("624638"))
	r.size.x *= clampf(ratio,0,1)
	if r.size.x>0:
		draw_rect(r,GREEN if done else GOLD)
		star(Vector2(r.end.x,r.get_center().y),r.size.y*1.35,TEXT)

func album_entry(r,i,goals,fs):
	var feats = not goals.is_empty()
	var done = goals[i][2]>=goals[i][3] if feats else i in game.s.get("finales",[])
	var active = feats and selected_feat==i
	var over = hit(r,"feat" if feats else "memory",i)
	var title = goals[i][0] if feats else (["Первое утро","Новая печать"][i] if i<2 else L.CULTS[i-2][0])
	var c = r.get_center()
	var h = r.size.y
	var w = r.size.x
	album_art(r,i,feats)
	if not done and not active: draw_rect(r,Color("15111c55" if feats else "100e185e"))
	var shadow = Color("100a0d")
	var base = minf(h*0.42,fs*1.6)
	var fade = minf(h-base,fs*2.35)
	wash(Rect2(r.position.x,r.end.y-base-fade,w,fade),Color(shadow,0),Color(shadow,0.84))
	wash(Rect2(r.position.x,r.end.y-base,w,base),Color(shadow,0.84),shadow)
	var edge = GOLD if active or over else (Color("dcac64") if done else Color("86664e"))
	draw_rect(r,edge,false,3 if active else 1.6,true)
	var d = minf(h*0.145,fs*0.76)
	if not feats or done: album_mark(r.position+Vector2.ONE*(d+8),d,done)
	if feats:
		var state = "Готово" if done else "%d / %d"%[goals[i][2],goals[i][3]]
		var chip = Rect2(r.end.x-minf(w*0.55,fs*3.86),r.position.y,minf(w*0.55,fs*3.86),fs*1.23)
		stain(cut(chip,5),Color("151016ee"))
		label(state,chip.get_center().x,chip.get_center().y,fs*0.86,GREEN if done else TEXT,chip.size.x-10)
		album_progress(Rect2(r.position.x+12,r.end.y-12,w-24,clampf(h*0.032,3,6)),float(goals[i][2])/goals[i][3],done)
	if active or over:
		rim(cut(r.grow(-5),10),GOLD,1.5)
		for k in [-1,1]: gem(c.x+k*(w/2-5),c.y,6)
	label(title,c.x,r.end.y-(fs*0.78+(9 if feats else 0)),fs*1.08,TEXT if not done else GOLD,w-20)

func album_seals(r,fs):
	var data = game.s
	var cleared = data.get("unlocked",[])
	var lit = hit(r,"memory",SEALS_PAGE)
	var c = r.get_center()
	var w = r.size.x
	var title = "Шесть солнц" if data.get("victory",false) else "Печати бога · %d/%d"%[mini(cleared.size(),Run.SEALS),Run.SEALS]
	box(r,Color("47291e") if lit else Color("291b1c"),GOLD if lit else LINE,2)
	label(title,c.x-w*0.263,c.y,fs*1.03,GOLD,w*0.435)
	var count = L.CULTS.size()
	var step = w*0.462/count
	var d = minf(r.size.y*0.326,step*0.43)
	for j in count:
		var spot = Vector2(c.x+step*0.3+j*step,c.y)
		badge(cult_badge(j),spot,d)
		if j in cleared:
			draw_arc(spot,d+2,0,TAU,32,GOLD,2,true)
			star(spot+Vector2.DOWN*d,d*0.42,GOLD)
		else: draw_circle(spot,d,Color("100d147d"))
	var end = Vector2(r.end.x-w*0.039,c.y)
	draw_polyline(PackedVector2Array([end+Vector2(-6,-9),end+Vector2(3,0),end+Vector2(-6,9)]),GOLD,2,true)

func feat_clue(i,p):
	match i:
		0: return "Руны от встреч и побед не мешают."
		1: return "Выбирайте элиту на всех трёх развилках."
		2:
			if p.forms.is_empty(): return "Дайте существу второй дар."
			return "Осталась форма · "+L.FORMS[1 if 0 in p.forms else 0][0]
		3:
			for n in L.CULTS.size():
				if n not in p.cult_wins: return "Ещё без победы · "+L.CULTS[n][0]
		4:
			for id in Run.ABYSS_BOSSES:
				if id not in p.hunted: return "Ещё не побеждён · "+L.FOES[id][1]
		5: return "Лучший результат · %d"%game.s.get("record",0)
		6: return "Ищите гостей и легенды в лавке."
		7: return "В одном забеге победите элиту на развилке и закончите пятый бой с 8@Руна."
	return ""

func album_detail(r,goals,fs,wide):
	var feats = not goals.is_empty()
	var data = game.s
	var bg = Color("201518")
	var area = r
	var text_area = r
	draw_rect(r,bg)
	if wide:
		area.size.y *= 0.53 if feats else 0.40
		text_area.position.y += area.size.y-6
		text_area.size.y = r.end.y-text_area.position.y
	else:
		area.size.x *= 0.34
		text_area.position.x += area.size.x-4
		text_area.size.x = r.end.x-text_area.position.x
	if feats: album_art(area,selected_feat,true)
	else: print_cell(VOWS,chosen,3,area)
	var fade = area
	if wide: fade.position.y += area.size.y*0.61; fade.size.y *= 0.39
	else: fade.position.x += area.size.x*0.69; fade.size.x *= 0.31
	wash(fade,Color(bg,0),bg,not wide)
	draw_rect(r,LINE,false,1.6,true)
	var x = text_area.get_center().x
	var y = text_area.position.y
	var h = text_area.size.y
	var w = text_area.size.x-22
	if feats:
		var row = goals[selected_feat]
		var done = row[2]>=row[3]
		var note = "Достижение получено" if done else feat_clue(selected_feat,data.get("profile",Run.PROFILE))
		caption([14,1,7,3,8,6,4,0][selected_feat],row[0],x,y+h*0.155,fs*1.31,GOLD,w)
		ink_lines(row[1],x,y+h*0.45,w,h*0.31,fs+1,TEXT)
		ink_lines(note,x,y+h*0.765,w,h*0.255,fs-1,GREEN if done else GOLD)
		album_progress(Rect2(x-w*0.41,y+h*0.94,w*0.82,5),float(row[2])/row[3],done)
	else:
		var unlocked = chosen in data.get("unlocked",[])
		if unlocked:
			var note_w = area.size.x*(0.86 if wide else 0.96)
			var note_x = area.get_center().x
			var note_y = area.end.y-fs*0.89
			box(Rect2(note_x-note_w/2,note_y-fs*0.69,note_w,fs*1.38),Color("0d1625e8"),LINE)
			label("Выбор у ворот",note_x,note_y,fs*0.87,GOLD,note_w-10)
		var state = "Пройдено" if unlocked else "Испытание"
		if not menu and not unlocked:
			var current = data.hp if chosen==5 else data.progress
			state = "%d/%d"%[mini(current,L.GOALS[chosen]),L.GOALS[chosen]]
		caption(cult_badge(chosen),L.CULTS[chosen][0]+" · "+state,x,y+h*0.13,fs*1.12,GOLD,w)
		ink_lines(L.TASKS[chosen],x,y+h*0.365,w,h*0.31,fs,TEXT)
		var spell = ("Открыто · " if unlocked else "Награда · ")+L.SECRET[chosen][0]
		label(spell,x,y+h*0.628,fs,GREEN,w)
		ink_lines(L.BATTLE_CARDS[chosen][Run.SECRET],x,y+h*0.833,w,h*0.27,fs-1,TEXT)

func album(feats):
	var wide = W>H*1.15
	var w = minf(W-28,1330 if wide else 830)
	var h = minf(H-26,1370)
	var x = W/2
	var y = (H-h)/2
	var fs = mini(30 if phone else 24,int(h/(27 if wide else 38.0)))
	var data = game.s
	var goals = Run.achievements(data) if feats else []
	var count = goals.filter(func(row): return row[2]>=row[3]).size() if feats else data.get("finales",[]).size()+int(data.get("victory",false))
	var pad = 20 if phone else 16
	var left = x-w/2+pad
	var width = w-2*pad
	var gap = 12 if phone else 9
	var head = fs*2.7
	var foot = fs*3.3
	box(Rect2(x-w/2,y,w,h),NIGHT,GOLD,2)
	var title = "Достижения" if feats else "Летопись · Финалы"
	var total = 8 if feats else 2+L.CULTS.size()
	caption(14 if feats else 15,title+"  ·  %d / %d"%[count,total+int(not feats)],x,y+head*0.56,fs*1.48,GOLD,width-24)
	var line = y+head+fs*0.86
	if feats:
		var p = data.get("profile",Run.PROFILE)
		var stats = [["Забеги",p.runs],["Финалы",p.wins],["Поражения",p.losses],["Элита",p.elites],["Волны",p.waves]]
		for j in stats.size():
			var cx = left+width*(j+0.5)/stats.size()
			if j: gem(left+width*j/stats.size(),line,3,LINE)
			label(stats[j][0],cx,line-fs*0.51,fs*(0.99 if wide else 0.87),MUTED,width/5-12)
			label(stats[j][1],cx,line+fs*0.51,fs*1.09,TEXT,width/5-12)
	else:
		var sixth = "пройден" if data.get("sixth_win",false) else ("открыт" if not menu and game.can_challenge() else "не пройден")
		label("Бездна · рекорд %d     ◆     VI бой · %s"%[data.get("record",0),sixth],x,line-fs*0.32,fs,MUTED,width-18)
	var top_y = line+fs*(1.45 if feats else 0.68)
	var bottom = y+h-foot-pad
	var detail_box = Rect2(left,top_y,width,bottom-top_y)
	var grid = detail_box
	if wide:
		detail_box.size.x = width*0.328
		grid.position.x += detail_box.size.x+gap
		grid.size.x -= detail_box.size.x+gap
	else:
		detail_box.size.y *= 0.237 if feats else 0.294
		grid.position.y += detail_box.size.y+gap
		grid.size.y -= detail_box.size.y+gap
	album_detail(detail_box,goals,fs,wide)
	var banner = grid
	banner.size.y = fs*(1.61 if feats else 2.48)
	if feats: label("Выберите достижение",banner.get_center().x,banner.get_center().y,fs-1,GOLD,banner.size.x)
	else: album_seals(banner,fs)
	grid.position.y += banner.size.y+gap
	grid.size.y -= banner.size.y+gap
	var cols = 4 if grid.size.x>=grid.size.y*1.35 else 2
	var step = (grid.size+Vector2.ONE*gap)/Vector2(cols,ceili(float(total)/cols))
	for i in total:
		var cell = Rect2(grid.position+Vector2(i%cols,i/cols)*step,step-Vector2.ONE*gap)
		album_entry(cell,i,goals,fs)
	var by = bottom+gap+foot*0.46
	if feats:
		btn("К летописи",x,by,minf(width*0.79,544),"journal",0,false,true,foot*0.89)
	else:
		var span = minf(width,962)
		btn("Достижения",x-span*0.329,by,span*0.34,"feats",0,false,true,foot*0.89)
		btn("Коллекция",x+span*0.012,by,span*0.323,"gallery",-1,false,true,foot*0.89)
		btn("Закрыть",x+span*0.34,by,span*0.313,"close",0,false,true,foot*0.89)

func journal():
	if journal_page<0:
		album(false)
		return
	var w = minf(W-36,880)
	var h = minf(H-38,1180 if phone else 744)
	var x = W/2
	var y = (H-h)/2
	var fs = 30 if phone else 22
	var data = game.s
	var found = data.get("finales",[])
	box(Rect2(x-w/2,y,w,h),NIGHT,GOLD,2)
	if journal_page==SEALS_PAGE:
		print_cell(OMENS,5,3,Rect2(x-w*0.39,y+h*0.04,w*0.78,h*0.34))
		var won = data.get("victory",false)
		label("Шесть солнц" if won else "Бог шести печатей",x,y+h*0.44,fs*1.4,GOLD,w-60)
		var note = L.LAST_END if won else "Пройдите испытания любых шести культов и после финала нажмите «Дальше». Выберите культ ниже, чтобы узнать его условие."
		if seal_cult>=0:
			var state = "Печать снята" if seal_cult in data.get("unlocked",[]) else "Испытание"
			note = state+" · "+L.CULTS[seal_cult][0]+"\n"+L.TASKS[seal_cult]
		ink_lines(note,x,y+h*0.582,w-64,h*0.204,fs-1,TEXT)
		for i in L.CULTS.size():
			var done = i in data.get("unlocked",[])
			var r = Rect2(x+w*((i%3-1)*0.31-0.15),y+h*(0.68+0.064*(i/3)),w*0.30,h*0.057)
			var active = hit(r,"seal_cult",i) or seal_cult==i
			box(r,Color("3d251a") if active else (Color("213022") if done else INK),GOLD if active else (GREEN if done else LINE),2)
			if done: star(Vector2(r.position.x+fs*0.58,r.get_center().y),fs*0.32,GOLD)
			label(L.CULTS[i][0],r.get_center().x+(fs*0.31 if done else 0),r.get_center().y,fs-2,GOLD if active else (GREEN if done else TEXT),r.size.x-(fs*1.3 if done else 14))
		btn("К летописи",x,y+h*0.919,w*0.7,"memory",-1,false,true,h*0.096)
		return
	var id = journal_page
	var known = id in found
	var art_w = minf(w-70,h*0.73)
	var r = Rect2(x-art_w/2,y+h*0.04,art_w,h*0.41)
	album_art(r,id,false)
	draw_rect(r,LINE,false,2,true)
	var title = ["Первое утро","Новая печать"][id] if id<2 else L.CULTS[id-2][3]
	var story = L.FINALES[id] if id<2 else L.CULTS[id-2][5]
	if not known:
		album_mark(Vector2(x,r.end.y),fs,false)
		title = "Финал закрыт"
		if id<2:
			story = "Победите в пятом бою без рун и откажите богу." if id==0 else "Победите в пятом бою хотя бы с одной руной и откажите богу."
		else:
			title = L.CULTS[id-2][0]+" · финал закрыт"
			story = "Выберите этот культ. Завершите пятый бой с 8@Руна и пробудите бога."
	label(title,x,y+h*0.535,fs*1.38,GOLD,w-60)
	ink_lines(story,x,y+h*0.704,w-74,h*0.24,fs,TEXT)
	btn("К летописи",x,y+h*0.917,w*0.72,"memory",-1,false,true,h*0.105)

func records():
	if overlay=="feats":
		album(true)
		return
	var w = minf(W-36,940)
	var h = minf(H-38,1180 if phone else 744)
	var x = W/2
	var y = (H-h)/2
	var fs = 30 if phone else 22
	var p = game.s.get("profile",Run.PROFILE)
	box(Rect2(x-w/2,y,w,h),NIGHT,GOLD,2)
	var last_page = 2*L.CULTS.size()
	var legends = gallery_page==last_page
	var owner = gallery_page/2
	var name_text = "Легенды" if legends else L.CULTS[owner][0]+(" · новые" if gallery_page%2 else "")
	label("Коллекция · %d / %d"%[p.cards.size(),Run.collection_size()],x,y+h*0.064,fs*1.38,GOLD,w-40)
	label(name_text+"  ·  Страница %d из %d"%[gallery_page+1,last_page+1],x,y+h*0.137,fs+1,TEXT,w-35)
	var selected = gallery_card
	var count = L.LEGENDS.size() if legends else Run.CREATURE_COUNT
	for i in count:
		var id = Run.LEGEND+i if legends else (Run.extra(owner,i) if gallery_page%2 else Run.guest(owner,i))
		var known = id in p.cards
		if selected<0 and known: selected = id
		var cx = x+(i%3-1)*w*0.30
		var cy = y+h*(0.401 if legends else 0.277+0.251*(i/3))
		var d = minf(w*0.266,h*(0.32 if legends else 0.185))
		var area = Rect2(cx-d/2,cy-d/2,d,d)
		if known:
			beast(id,area)
			if hit(area.grow(6),"specimen",id) or selected==id: rim(cut(area.grow(4),d*0.105),GOLD,3)
		else:
			box(area,Color("23161a"),LINE,1.5)
			sigil(area.get_center(),d*0.36,LINE)
			var source = "Легендарный обмен в лавке" if legends else "Возьмите это существо в колоду культа «%s»."%L.CULTS[owner][0]
			var lit = tip_target("locked%d"%id,area,source)
			badge(14,Vector2(cx,cy),d*0.223)
			if lit: rim(cut(area,12),GOLD,2)
		var card = game.card(id)
		label(card[0] if known else "Закрыто",cx,area.end.y+h*0.029,fs-1,GOLD if selected==id else MUTED,w*0.283)
	rule(x,y+h*0.682,w*0.78)
	if selected>=0:
		var data = game.card(selected)
		label("%s · %d@Мана %d@Сила %d@Жизнь"%[data[0],data[1],data[2],data[3]],x,y+h*0.728,fs,GOLD,w-56)
		ink_lines(Run.battle_text(selected,chosen),x,y+h*0.798,w-64,h*0.093,fs-1,TEXT)
	else:
		var tip = "Получите легендарное существо в лавке." if legends else "Соберите колоду этого культа или найдите карту после боя."
		ink_lines(tip,x,y+h*0.768,w-74,h*0.14,fs,TEXT)
	btn("Назад",x-w*0.335,y+h*0.919,w*0.27,"gallery",gallery_page-1,false,gallery_page>0,h*0.095)
	btn("К летописи",x,y+h*0.919,w*0.38,"journal",0,false,true,h*0.095)
	btn("Далее",x+w*0.335,y+h*0.919,w*0.27,"gallery",gallery_page+1,false,gallery_page<last_page,h*0.095)

func crossroads():
	var id = s.way
	var item = L.WAYS[id]
	var side = W>=1030
	var w = W*0.54 if side else W
	var x = W-w/2
	var fs = 31 if phone else 22
	var y = H*(0.16 if side else (0.39 if phone else 0.26))
	var h = H-y
	var scene = Rect2(-origin.x,-origin.y,W-w*0.83+origin.x,size.y) if side else Rect2(-origin.x,-origin.y,size.x,y+origin.y+fs*2)
	full_print(OMENS,[0,5,3,2,1,4,2,1,0,3,4][id],3,scene,side)
	label(item[0],x,y,fs*1.54,GOLD,w-116)
	var story = item[1]
	var reward_text = item[2]
	match id:
		1: reward_text = game.card(game.most_common())[0]+" · все копии +2@Сила +2@Жизнь"
		6:
			story = "Мститель при гибели от удара наносит @Урон, равный своей @Сила. Хранитель ослабляет каждый удар по себе на 3@Броня. Обе формы дают второй дар и +2@Сила +2@Жизнь."
			reward_text = "Эволюция · "+game.card(game.forge_target())[0]
		7:
			story = "Палач бросит кости. Солнце даст всем +3@Сила +3@Жизнь. Яма даст +1@Сила +1@Жизнь только существу «"+game.card(game.most_common())[0]+"»."
			reward_text = "Шансы равны · 50 на 50"
		8: story += " Внутри — «%s» и «%s»."%[L.RELICS[s.crypt[0]][0],L.RELICS[s.crypt[1]][0]]
		10: reward_text = "Снять · "+L.CURSES[s.curses.back()][0]
	chronicle(story,x,y+h*0.22,w-56,h*0.258,fs)
	caption(item[5],reward_text,x,y+h*0.465,fs+1,GREEN,w-50)
	var cost = "%d@Жизнь → %d"%[s.hp,s.hp-item[3]] if item[3] else "пробуждение %d@Руна → %d"%[s.faith,s.faith+item[4]]
	var valid = s.hp>item[3] and s.faith+item[4]<=8
	if not valid:
		cost = "Нужно больше %d@Жизнь · у вас %d"%[item[3],s.hp] if s.hp<=item[3] else "Места для рун · нужно %d, свободно %d"%[item[4],8-s.faith]
	label("Цена · "+cost if valid else cost,x,y+h*0.601,fs+3,RED,w-32)
	if id==6:
		for i in 2: btn(L.FORMS[i][0],x+w*(i-0.5)*0.43,y+h*0.746,w*0.418,"way",i+1,true,valid,h*0.137)
	else: btn("Бросить кости" if id==7 else "Принять",x,y+h*0.746,w*0.76,"way",1,true,valid,h*0.137)
	if s.has("pact"):
		btn("Проклятие",x-w*0.207,y+h*0.912,w*0.393,"pact",0,false,true,h*0.123)
		btn("Мимо",x+w*0.207,y+h*0.912,w*0.393,"way",0,false,true,h*0.123)
	else:
		btn("Пройти мимо",x,y+h*0.912,w*0.73,"way",0,false,true,h*0.123)

func beyond():
	var x = W/2
	var w = minf(W-40,898)
	var h = minf(H-42,1140 if phone else 722)
	var y = (H-h)/2
	var fs = 30 if phone else 22
	var secret = game.can_challenge()
	var won = Run.NAME_EATER in s.history
	box(Rect2(x-w/2,y,w,h),Color("0d1625fa"),GOLD,2)
	caption(14,"За последней страницей",x,y+h*0.076,fs*1.41,GOLD,w-60)
	label("Финал сохранён  ·  Здоровье восстановится",x,y+h*0.154,fs-1,GREEN,w-62)
	rule(x,y+h*0.2,w*0.74)
	var d = minf(w*0.224,h*0.182)
	var c = Vector2(x-w*0.312,y+h*0.329)
	beast(Run.NAME_EATER,Rect2(c-Vector2.ONE*d/2,Vector2.ONE*d),true)
	var note = sixth_hint() if s.stage==4 else "После вызова Богу шести печатей путь к Пожирателю имён закрыт."
	if secret: note = "Пожиратель имён. Победите, чтобы обменять карту на легенду перед первой волной. Поражение завершит путь."
	if won: note = "Вы вернули своё имя. Перед первой волной вас ждёт легендарная карта в лавке."
	ink_lines(note,x+w*0.121,c.y,w*0.584,h*0.202,fs,TEXT)
	btn("Шестой бой" if secret else ("Печать снята" if won else "Шестой бой закрыт"),x,y+h*0.491,w*0.826,"challenge",0,secret,secret,h*0.106)
	if game.can_face_god():
		btn("Бог шести печатей",x,y+h*0.62,w*0.826,"divine",0,true,true,h*0.104)
		label("После победы откроется тайный финал",x,y+h*0.703,fs-2,GOLD,w-60)
	else:
		var note_god = "Все печати сняты" if won and s.stage==6 else "Испытания культов · %d/6"%s.unlocked.size()
		if Run.LAST_GOD in s.history: note_god = "Шесть солнц · финал открыт"
		ink_lines(note_god+"\nБездна · 6 активных артефактов. Новый край каждые 4 волны. Рекорд · %d."%s.record,x,y+h*0.646,w-72,h*0.17,fs,TEXT)
	btn("В Бездну · бесконечный путь",x,y+h*0.803,w*0.83,"endless",0,true,true,h*0.11)
	btn("Назад",x,y+h*0.924,w*0.65,"close",0,false,true,h*0.093)

func curse_panel():
	var offer = overlay=="pact"
	var x = W/2
	var w = minf(W-38,860)
	var h = minf(H-48,1080 if phone else 690)
	var y = (H-h)/2
	var fs = 30 if phone else 22
	box(Rect2(x-w/2,y,w,h),Color("0d1625fc"),Color("c48672"),2)
	caption(6,"Цена проклятия" if offer else "Проклятия",x,y+h*0.083,fs*1.53,GOLD,w-76)
	ink_lines("Заменяет награду встречи. Действует до конца пути, в том числе в Бездне." if offer else "Действуют до конца пути",x,y+h*0.187,w-74,h*0.119,fs-1,MUTED)
	var ids = [s.pact] if offer else s.curses
	var step = minf(h*0.355,h*0.585/ids.size())
	if offer:
		var c = Vector2(x,y+h*0.342)
		glow(c,h*0.13,SEAL,0.82)
		sigil(c,h*0.073,GOLD)
		badge([6,5,8][s.pact],c,h*0.05)
	for i in ids.size():
		var entry = L.CURSES[ids[i]]
		var cy = y+h*0.586 if offer else y+h*0.271+(i+0.5)*step
		var gap = step*(0.276 if offer else 0.306)
		label(entry[0],x,cy-gap,fs*(1.34 if offer else 1.15),GOLD,w-60)
		ink_lines(entry[1],x,cy,w-60,gap*0.97,fs,GREEN)
		ink_lines(entry[2],x,cy+gap,w-60,gap*0.97,fs,RED)
		if i<ids.size()-1: rule(x,cy+step*0.5,w*0.61)
	if offer: btn("Принять проклятие",x,y+h*0.812,w*0.81,"curse",0,true,true,h*0.102)
	btn("К встрече" if offer else "Закрыть",x,y+h*0.926,w*0.68,"close",0,false,true,h*0.092)
