extends RefCounted

const L = preload("res://lore.gd")
const D = preload("res://deck.gd")
const MAX_HP = 24
const SAVE = "user://covenant_v1.save"

const CREATURE_COUNT = 6
const CARD_COUNT = 9
const SECRET = 8
const ELITE = 8
const BOSSES = [7,14,15]
const NAME_EATER = 18
const ABYSS_BOSSES = [19,20,21]
const LAST_GOD = 25
const MIN_PACK = 9
const MAX_PACK = 18
const DECK_SIZE = 12
const MAX_COPIES = 3
const MAX_SPELLS = 4
const CULT_COUNT = 9
# Wins with this many cults open the God of Six Seals.
const SEALS = 6
# Extra cult cards: six creatures and three spells per cult. IDs are absolute.
const EXTRA = 100
const EXTRA_SIZE = 9
const ID_LIMIT = EXTRA + EXTRA_SIZE*CULT_COUNT
# Legends moved from 45 when three cults joined. Old saves are remapped on load.
const OLD_LEGEND = 45
enum Craft { REMOVE, COPY, SIGN }
const ACTIVE_LIMIT = 6
enum Tide { ZENITH, FLOOD, STORM, RAIN, WINGS, FORGE, SNAKES, GLASS }
enum Form { AVENGER, GUARDIAN }
const LEGEND = CARD_COUNT + CREATURE_COUNT*CULT_COUNT
const ENDINGS = ["sealed","awake","free"]
enum Curse { HARVEST, DEBT, HUNGER }

static func legendary(id):
	return id>=LEGEND and id<LEGEND+L.LEGENDS.size()

# Foe IDs follow L.FOES and are stored in saves.
enum Foe { GATEKEEPER, RAVEN_KNIGHT, EXECUTIONER, ICE_WIDOW, SUN_PRIEST, STONE_KING, WEEPING_SISTER, HOLLOW_GOD, DUST_PRINCE, SCARLET_HORN, THORN_MAIDEN, PUPPET_COUNT, PLAGUE_BARON, DAWN_JUDGE, GOLDEN_TONGUE, SILENT_MOTHER, BRASS_WARDEN, MUTE_CHOIR, NAME_EATER, BRIDGE_WARDEN, SUN_USURER, ICE_QUEEN, SPARK_SHEPHERD, MIRE_WEAVER, DOUBLE, LAST_GOD }
const GATES = [Foe.GATEKEEPER,Foe.BRASS_WARDEN,Foe.MUTE_CHOIR]
const PACK = [0,0,0,1,1,2,2,3,4,5,6,7]
const STARTERS = [PACK, [0,0,1,1,2,2,3,4,5,5,6,7], [0,0,1,2,3,3,4,4,4,5,6,7]]
enum Leader { WANDERER, AGATHA, MIRON }
enum Mode { PATH, CHASE, TEMPEST }

static func is_extra(id):
	return id!=null and id>=EXTRA and id<ID_LIMIT

static func extra_index(id):
	return (id-EXTRA)%EXTRA_SIZE

static func extra(cult_id,index):
	return EXTRA + cult_id*EXTRA_SIZE + index

static func is_spell(id):
	if is_extra(id): return extra_index(id)>=CREATURE_COUNT
	return id!=null and id>=CREATURE_COUNT and id<CARD_COUNT

# Every card of one cult as the deck builder lists it. Native IDs stand for the hero's own cult.
static func cult_cards(secret=false):
	var cards = range(CARD_COUNT-1)
	if secret: cards.append(SECRET)
	return cards

static func own_cards(hero,secret=false):
	var cards = cult_cards(secret)
	for i in EXTRA_SIZE: cards.append(extra(hero,i))
	return cards

# Effect code: cult and position. Natives use 0-8, extras 9-17.
static func code(id,hero):
	if is_extra(id): return "%d.%d"%[cult(id,hero),CARD_COUNT+extra_index(id)]
	return "%d.%d"%[cult(id,hero),slot_of(id)]

static func battle_text(id,hero):
	if legendary(id): return L.BATTLE_LEGENDS[id-LEGEND]
	if is_extra(id): return D.BATTLE_EXTRA[cult(id,hero)][extra_index(id)]
	return L.BATTLE_CARDS[cult(id,hero)][slot_of(id)]

static func card_tale(id,hero):
	if is_extra(id): return D.EXTRA_TALES[cult(id,hero)][extra_index(id)]
	return L.CARD_TALES[cult(id,hero)][slot_of(id)]

# Native cards keep their save IDs. Guests encode their cult and creature slot.
static func guest(cult_id,slot):
	return CARD_COUNT + cult_id*CREATURE_COUNT + slot

static func cult(id,hero):
	if is_extra(id): return (id-EXTRA)/EXTRA_SIZE
	return hero if id<CARD_COUNT or legendary(id) else (id-CARD_COUNT)/CREATURE_COUNT

# The upgrade row of a creature. Extra creatures borrow one of the six rows.
static func slot_of(id):
	if legendary(id): return [5,2,3][id-LEGEND]
	if is_extra(id):
		var index = extra_index(id)
		return D.EXTRA[(id-EXTRA)/EXTRA_SIZE][index][5] if index<CREATURE_COUNT else index
	return id if id<CARD_COUNT else (id-CARD_COUNT)%CREATURE_COUNT

static func is_elite(id):
	return id>=ELITE and id<14

func belongs(id,owner,slot):
	return not legendary(id) and not is_extra(id) and cult(id,s.hero)==owner and slot_of(id)==slot

func code_of(id):
	return code(id,s.hero)

func on_field(key):
	var count = 0
	for u in s.field:
		if u and code_of(u.id)==key: count += 1
	return count

func boosted():
	return s.field.filter(func(u): return u!=null and u.up).size()

func creatures():
	var result = []
	for id in pack():
		if not is_spell(id) and id not in result: result.append(id)
	result.sort()
	return result

enum Relic { ASH, CUP, TOOTH, ECHO, STAR, TONGUE, BLOOD, BREAD, SCALES, THORN, RING,
	KEY, THREAD, BONES, WOLF, BANNER, COAL, CROWN, HAMMER, WREATH, SHROUD, CLOAK,
	COIN, OATH, MIRROR, EARTH, HOURGLASS, SCROLL, VEIL, THRONE }

var s: Dictionary
var previous = {}

func remember():
	if not s.get("guide",false):
		previous = s.duplicate(true)

func undo():
	if previous.is_empty() or s.phase!="battle": return
	s.assign(previous)
	previous = {}

func pack():
	return s.get("pack",default_pack(s.get("hero",0)))

static func default_pack(_hero):
	return PACK

func has_relic(id):
	return id in s.relics and (s.depth==0 or id in s.active)

func collect_relic(id):
	s.relics.append(id)
	if s.depth>0 and s.active.size()<ACTIVE_LIMIT: s.active.append(id)

func attune(stored,equipped):
	if s.phase!="road" or s.depth<=0 or pending(): return
	if stored not in s.relics or stored in s.active or equipped not in s.active: return
	s.active[s.active.find(equipped)] = stored

func form_of(id):
	return s.forms.get(id,-1)

func tide_text():
	if s.tide<0: return "Смена правил на третьей волне."
	return " · ".join(L.TIDES[s.tide])

func linked(id):
	for pair in L.BONDS:
		if id==pair[0]: return pair[1]
		if id==pair[1]: return pair[0]
	return -1

func bonded(id):
	return has_relic(id) and has_relic(linked(id))

func paths():
	if s.depth>0: return s.wave_paths.duplicate()
	if s.stage==6: return [LAST_GOD]
	if s.stage==5: return [NAME_EATER]
	if s.stage==0 and s.cleared: return GATES.duplicate()
	if s.stage==4: return [s.boss]
	var result = L.ROUTES[s.stage].duplicate()
	if s.stage in [1,2,3]: result.append(s.elites[s.stage-1])
	return result

func level_of(id):
	return s.levels[id] if id<s.levels.size() else 0

func evolved(id):
	return id>=0 and id<s.traits.size() and s.traits[id]==3

func extra_attack():
	return int(s.faith>=4)+2*int(Curse.HARVEST in s.curses)

func has_trait(id,branch):
	if id>=s.traits.size(): return false
	return (s.traits[id] & (1<<branch))!=0

func description(id):
	var info = card(id)[4]
	if not is_spell(id):
		for branch in 2:
			if has_trait(id,branch): info += " "+L.TRAITS[slot_of(id)][branch][1]
	if id in s.signs: info += " "+" · ".join(L.SIGNS[s.signs[id]])
	if evolved(id):
		info += " Эволюция · +2/+2."
		if form_of(id)>=0: info += " "+" · ".join(L.FORMS[form_of(id)])
	return info

func legacy_goals():
	var p = s.profile
	return [
		[["Победить в кампании",int(s.cleared),1],["Победить владыку Бездны",int(not p.hunted.is_empty()),1]],
		[["Открыть форму",p.forms.size(),1],["Победить элиту",p.elites,3]],
		[["Пройти игру разными культами",p.cult_wins.size(),2],["Пройти волн за один забег",s.record,8]]
	]

func legacy_open(row,id):
	if row not in [0,1,2] or id not in [0,1,2]: return false
	if id==0: return true
	var goal = legacy_goals()[row][id-1]
	return goal[1]>=goal[2]

func unlocked_legacy():
	var names = []
	for row in 3:
		for id in [1,2]:
			if legacy_open(row,id): names.append(L.LEGACY[row][id][0])
	return names

func set_legacy(row,id):
	if s.phase!="road" or s.stage!=0 or pending() or not legacy_open(row,id): return
	if row==1 and s.legacy[row]!=id:
		var secret = SECRET in pack()
		s.pack = STARTERS[id].duplicate()
		if secret: s.pack[s.pack.find(6)] = SECRET
		for i in [3,4,5]: s.levels[i] = int((id==1 and i==5) or (id==2 and i in [3,4]))
	s.legacy[row] = id

func deck_error(cards):
	if cards.size()!=DECK_SIZE: return "В колоде должно быть %d карт"%DECK_SIZE
	for id in cards:
		if id not in own_cards(s.hero,s.hero in s.unlocked) and not legendary(id) and id not in pack(): return "Чужая карта"
		if cards.count(id)>MAX_COPIES: return "Не больше %d копий"%MAX_COPIES
	if cards.count(SECRET)>1: return "Тайное заклинание только одно"
	var spells = cards.filter(is_spell).size()
	if spells<1: return "Нужно хотя бы одно заклинание"
	if spells>MAX_SPELLS: return "Не больше %d заклинаний"%MAX_SPELLS
	var cheap = cards.filter(func(id): return not is_spell(id) and card(id)[1]==1).size()
	if cheap<2: return "Нужны два существа за 1@Мана"
	var kinds = []
	for id in cards:
		if not is_spell(id) and id not in kinds: kinds.append(id)
	if kinds.size()<2: return "Нужны два вида существ"
	return ""

func can_build():
	return s.phase=="road" and s.stage==0 and not pending() and not s.get("guide",false)

func set_pack(cards):
	if not can_build() or deck_error(cards)!="": return false
	s.pack = cards.duplicate()
	for id in cards: discover(id)
	return true

func toggle_secret():
	if s.phase!="road" or s.stage!=0 or s.hero not in s.unlocked: return
	var cards = pack().duplicate()
	var index = cards.find(SECRET if SECRET in cards else 6)
	cards[index] = 6 if SECRET in cards else SECRET
	s.pack = cards

# Campaign foes after the gates: base difficulty, tuned with tests/sim.gd.
const CAMPAIGN_LIFE = 125
const CAMPAIGN_HIT = 1

# Onslaught adapts the run to the player. An easy win raises it, a hard one lowers it.
# Each step gives foes after the gates +PRESSURE_LIFE% life. Steps 3 and 4 add +1 hit each.
const MAX_PRESSURE = 4
const PRESSURE_LIFE = 10
const EASY_WIN = 1
const HARD_WIN = 5
const LOW_HP = 14

func pressure():
	return s.get("pressure",0)

func pressure_hit():
	return maxi(0,pressure()-2)

func adapt():
	if s.foe in GATES or s.get("guide",false) or not s.has("fight_hp"): return
	var lost = s.fight_hp-s.hp
	var before = pressure()
	if lost>=HARD_WIN or s.hp<=LOW_HP: s.pressure = maxi(0,before-1)
	elif lost<=EASY_WIN: s.pressure = mini(MAX_PRESSURE,before+1)
	s.pressure_shift = pressure()-before

func pressure_text():
	var text = "Натиск %d из %d · врагам +%d%%@Жизнь" % [pressure(),MAX_PRESSURE,PRESSURE_LIFE*pressure()]
	if pressure_hit(): text += " +%d@Удар" % pressure_hit()
	return text

func pressure_news():
	var shift = s.get("pressure_shift",0)
	if shift>0: return "Враги заметили вашу силу. "+pressure_text()
	if shift<0: return "Враги ослабили натиск. "+(pressure_text() if pressure() else "Натиск снят.")
	return ""

func foe_life(id):
	var life = L.FOES[id][2]
	if s.depth==0 and id not in GATES: life = ceili(life*CAMPAIGN_LIFE/100.0)
	if s.legacy[2]==Mode.TEMPEST and s.depth==0 and id not in GATES: life = ceili(life*1.15)
	if s.depth>0:
		life = maxi(life,80)+s.depth*9+10*((s.depth-1)/4)
	if id not in GATES: life = ceili(life*(100+PRESSURE_LIFE*pressure())/100.0)
	return ceili(life * ([100,115,125][s.trial] if id not in GATES else 100) / 100.0)

func unguarded(lane):
	return maxi(0,s.hits[lane]+3*int(s.foe==Foe.DAWN_JUDGE and s.hits[lane]>0)-2*int(has_relic(Relic.CLOAK))-3*int(bonded(Relic.CLOAK)))

func great_offering():
	return has_relic(Relic.CUP) and s.offerings%3==2

func blood_cost():
	if great_offering(): return 0
	return 2 if s.faith>=3 else 0

func drain():
	return enemy_drain()+2*int(Curse.HARVEST in s.curses)+4*int(chased())

func chased():
	return s.legacy[2]==Mode.CHASE and s.foe not in GATES and s.turn>=4

func divine_demand():
	return (s.turn-1)%3

func defiant():
	match divine_demand():
		0: return s.field[1]==null
		1: return not s.magic
		_: return not s.ritual

func enemy_drain():
	if s.foe==LAST_GOD: return 4*int(defiant())
	if s.foe==Foe.MIRE_WEAVER and s.turn%2==0 and not s.field[1]: return 2
	if s.foe==Foe.BRIDGE_WARDEN and s.second_phase and not s.field[1]: return 3
	if s.foe==Foe.SUN_USURER: return (3 if s.second_phase else 2)*mini(3,s.mana)
	if s.foe==NAME_EATER and s.frost>=0 and not s.field[s.frost]: return 3
	if s.foe==Foe.SILENT_MOTHER and not (s.magic or s.ritual): return 3
	if s.foe==Foe.THORN_MAIDEN and not s.field[1]: return 2
	if s.foe==Foe.PLAGUE_BARON and not s.magic: return 3
	if s.foe==Foe.HOLLOW_GOD: return 1 + int(s.faith>=4)
	return int(s.foe==Foe.WEEPING_SISTER)

func forecast():
	var preview = new()
	preview.s = s.duplicate(true)
	preview.strike(true)
	return preview.s.field


func new_elites():
	return [8+randi_range(0,1),10+randi_range(0,1),12+randi_range(0,1)]

const PROFILE = {
	"modes":[], "runs":0, "wins":0, "losses":0, "elites":0, "waves":0,
	"cards":[], "cult_wins":[], "hunted":[], "forms":[], "feats":[]
}

func discover(id):
	if id==null or is_spell(id): return
	var key = guest(s.hero,id) if id<CREATURE_COUNT else id
	if key not in s.profile.cards: s.profile.cards.append(key)

func register_run():
	s.profile.runs += 1
	for id in pack(): discover(id)

func record_win():
	s.profile.wins += 1
	if s.legacy[2] not in s.profile.modes: s.profile.modes.append(s.legacy[2])
	if s.hero not in s.profile.cult_wins: s.profile.cult_wins.append(s.hero)
	if not s.sacrificed and 0 not in s.profile.feats: s.profile.feats.append(0)
	if s.history.filter(is_elite).size()>=3 and 1 not in s.profile.feats: s.profile.feats.append(1)

static func achievements(data):
	var p = data.get("profile",PROFILE)
	return [
		["Милосердие","Пройти кампанию без жертв.",int(0 in p.feats),1],
		["Охотник","Победить три элиты и босса за кампанию.",int(1 in p.feats),1],
		["Два облика","Открыть обе формы эволюции.",p.forms.size(),2],
		["Шесть печатей","Победить за шесть разных культов.",mini(p.cult_wins.size(),SEALS),SEALS],
		["Истребитель","Победить всех владык Бездны.",p.hunted.size(),ABYSS_BOSSES.size()],
		["Глубина","Пройти 12 волн за один забег.",mini(data.get("record",0),12),12],
		["Собиратель","Открыть всех существ.",p.cards.size(),collection_size()],
		["Забытое имя","Победить Пожирателя имён.",int(data.get("sixth_win",false)),1]
	]

static func collection_size():
	return LEGEND+L.LEGENDS.size()-CARD_COUNT+CREATURE_COUNT*CULT_COUNT

func start(hero):
	previous = {}
	var cleared = s.get("cleared",false)
	var bosses = BOSSES.duplicate()
	bosses.erase(s.get("boss",-1))
	s = {
		"finales":s.get("finales",[]), "unlocked":s.get("unlocked",[]),
		"victory":s.get("victory",false), "signs":{}, "region":-1,
		"legacy":[0,0,0], "other_tide":-1, "second_phase":false,
		"profile":s.get("profile",PROFILE.duplicate(true)), "sacrificed":false,
		"forms":{}, "active":[], "tide":-1,
		"depth":0, "record":s.get("record",0), "curses":[], "sixth_win":s.get("sixth_win",false),
		"progress":0, "traits":blank(), "elites":new_elites(), "cards_v":2,
		"boss":bosses.pick_random(), "cleared":cleared, "trial":0, "relics":[], "visited":[], "hero":hero, "stage":0, "phase":"road", "hp":MAX_HP, "faith":0,
		"levels":blank(), "history":[], "message":"", "foe":0,
	}
	register_run()
	s.known_legacy = unlocked_legacy()

static func blank():
	var values = []
	values.resize(ID_LIMIT)
	values.fill(0)
	return values

# Legends moved when three cults joined. Rename them everywhere a run keeps card IDs.
static func renumber(id):
	return id+LEGEND-OLD_LEGEND if id is int and id>=OLD_LEGEND and id<OLD_LEGEND+L.LEGENDS.size() else id

static func upgrade_cards(data):
	if data.get("cards_v",1)>=2: return
	data.cards_v = 2
	for key in ["pack","deck","hand","options","visitors","event"]:
		if data.has(key) and data[key] is Array:
			data[key] = data[key].map(func(id): return renumber(id))
	for key in ["signs","forms"]:
		if data.has(key):
			var moved = {}
			for id in data[key]: moved[renumber(id)] = data[key][id]
			data[key] = moved
	if data.has("used_signs"): data.used_signs = data.used_signs.map(func(id): return renumber(id))
	if data.has("field"):
		for u in data.field:
			if u: u.id = renumber(u.id)
	if data.has("last_fallen"): data.last_fallen.id = renumber(data.last_fallen.id)
	if data.has("profile"): data.profile.cards = data.profile.cards.map(func(id): return renumber(id))
	for key in ["levels","traits"]:
		var values = blank()
		for id in mini(data[key].size(),ID_LIMIT): values[renumber(id)] = data[key][id]
		data[key] = values

func save_run(path=SAVE):
	var f = FileAccess.open(path,FileAccess.WRITE)
	if f:
		f.store_var(s)

func restore(path=SAVE):
	var f = FileAccess.open(path,FileAccess.READ)
	if not f:
		return false
	var data = f.get_var()
	if data is Dictionary and data.has("phase") and data.has("hero"):
		# Older runs had four creatures. Keep queued cards in order and finish on a full hand.
		if data.levels.size()==4:
			data.levels.append_array([0,0])
			if data.has("pack"): data.pack.append_array([4,5,6,7])
			if data.phase=="battle":
				for i in posmod(-data.deck.size(),3): data.deck.push_front(4+i)
		data.merge({"cleared":data.phase in ["sealed","awake","free","choice"],"trial":0,"relics":[],"visited":[]})
		if not data.has("elites"): data.elites = new_elites()
		data.merge({"boss":7,"progress":0,"traits":[0,0,0,0,0,0],"finales":[],"unlocked":[]})
		if not data.has("depth"):
			for id in data.traits.size():
				if data.traits[id]==3: data.levels[id] += 2
		data.merge({"depth":0,"record":0,"curses":[],"sixth_win":false})
		data.merge({"active":data.relics.slice(0,ACTIVE_LIMIT) if data.depth>0 else [],"tide":-1})
		if not data.has("forms"):
			data.forms = {}
			for id in data.traits.size():
				if data.traits[id]==3: data.forms[id] = Form.AVENGER
		if data.phase in ENDINGS:
			var finale = ending_id(data.phase,data.hero)
			if finale not in data.finales: data.finales.append(finale)
		if data.phase=="battle":
			data.merge({"frost":-1,"casts":0,"magic":false,"deaths":0})
			# Old saves may be waiting at the retired rune popup with a random hand.
			if data.get("guide",false) and data.turn>1: data.guide = false
		data.merge({"legacy":[0,0,0], "other_tide":-1, "second_phase":false})
		data.merge({"victory":false,"signs":{},"region":-1})
		if data.has("event") and not data.has("sign"): data.sign = data.event[1]%L.SIGNS.size()
		upgrade_cards(data)
		s = data
		if not s.has("profile"):
			s.profile = PROFILE.duplicate(true)
			# Old saves lack a complete sacrifice history. Only award verified feats.
			s.sacrificed = s.stage>0 or s.phase!="road"
			register_run()
			if s.phase in ENDINGS or s.phase=="choice" or s.stage==5 or s.depth>0: record_win()
			if s.phase=="lost": s.profile.losses += 1
			s.profile.elites = s.history.filter(is_elite).size()
			s.profile.waves = maxi(0,s.depth-int(s.phase!="reward"))
			if s.forms: s.profile.forms.append(Form.AVENGER)
		s.profile.merge({"modes":[]})
		if not s.has("known_legacy"): s.known_legacy = unlocked_legacy()
		previous = {}
		return true
	return false

func card(id):
	if legendary(id): return L.LEGENDS[id-LEGEND]
	if is_extra(id): return D.EXTRA[(id-EXTRA)/EXTRA_SIZE][extra_index(id)]
	var hero = s.get("hero",0)
	return L.SECRET[hero] if id==SECRET else L.CARDS[cult(id,hero)][slot_of(id)]

func heal(h):
	s.hp = mini(MAX_HP,s.hp+h)

func awaken(n):
	s.faith = mini(8,s.faith+n)

func fight(id):
	if s.phase != "road" or pending() or not id in paths():
		return
	previous = {}
	s.erase("god_used")
	s.erase("god_turn")
	s.erase("last_fallen")
	s.erase("grave")
	s.used_signs = []
	s.fight_hp = s.hp
	s.pressure_shift = 0
	s.merge({"foe":id, "phase":"battle","enemy":foe_life(id),"turn":1,
		"field":[null,null,null], "deck":[], "raised":false,"fallen":0, "offerings":0,
		"poison":2 if has_relic(Relic.TOOTH) else 0, "first":true,
		"casts":0,"magic":false,"deaths":0,"frost":-1, "message":"Выберите карту, затем свободное место."},true)
	if s.get("shortcut",false):
		s.enemy = ceili(s.enemy/2.0)
		s.erase("shortcut")
	s.other_tide = -1
	deal()
	if s.get("epilogue","") in ["free","sealed"]: s.mana += 2
	s.mana += s.get("advance",0)+int(s.legacy[1]!=0 and id not in GATES)
	s.erase("advance")
	if s.get("blessing",false):
		s.mana += 1
		s.erase("blessing")
	if id==0 and s.get("guide",false):
		s.hand = [1,0 if pack().count(0)>1 else 3,2]
		var left = pack().duplicate()
		for id_in_hand in s.hand: left.erase(id_in_hand)
		s.deck = shuffled_deck(left)
		s.hits = [0,4,0]

# Reserve two different cheap defenders and a spell from the actual deck.
# Do this on the first strike so skipping the lesson preserves normal draws.
func prepare_second_lesson():
	s.guide = false
	var next = [0,4,6 if 6 in s.deck else 7]
	for id in next:
		if id not in s.deck: return
	var left = s.deck.duplicate()
	for id in next: left.erase(id)
	s.deck = shuffled_deck(left)
	next.shuffle()
	s.deck.append_array(next)
	s.mentor = true

# One spell in the first two hands, one in the last two. Tutorial hand is fixed.
func shuffled_deck(cards,prefix=0):
	if cards.size()!=12 or cards.filter(is_spell).size()!=2:
		return custom_draw(cards,prefix)
	var cheap = []
	var units = []
	var spells = []
	for id in cards:
		if is_spell(id): spells.append(id)
		elif card(id)[1]==1: cheap.append(id)
		else: units.append(id)
	cheap.shuffle()
	spells.shuffle()
	var result = []
	var rounds = cards.size()/3
	var first = 0 if rounds==3 else randi_range(0,1)
	var second = randi_range(rounds-2,rounds-1)
	# Reserve a cheap defender for hands containing magic, even after trades.
	var reserved = [first,second]
	for turn in rounds:
		if reserved.size()>=cheap.size(): break
		if turn not in reserved: reserved.append(turn)
	while cheap.size()>reserved.size(): units.append(cheap.pop_back())
	units.shuffle()
	for turn in rounds:
		var hand = []
		if turn in [first,second]: hand.append(spells.pop_back())
		if turn in reserved and cheap: hand.append(cheap.pop_back())
		while hand.size()<3: hand.append(units.pop_back())
		hand.shuffle()
		result.append_array(hand)
	result.reverse()
	return result

# Keep each copy exactly once per cycle, including a partial final hand.
func custom_draw(cards,prefix):
	var spells = cards.filter(is_spell)
	var cheap = cards.filter(func(id): return not is_spell(id) and card(id)[1]==1)
	var units = cards.filter(func(id): return not is_spell(id) and card(id)[1]!=1)
	spells.shuffle()
	cheap.shuffle()
	units.shuffle()
	# At wraparound the previous cycle contributes one or two creatures.
	var full = (cards.size()+prefix)/3
	var order = range(full)
	if prefix==2: order.erase(0)
	order.shuffle()
	var magic_hands = order.slice(0,spells.size())
	var result = []
	for turn in full:
		var hand = []
		if turn in magic_hands: hand.append(spells.pop_back())
		if cheap and (hand or cheap.size()>spells.size()): hand.append(cheap.pop_back())
		var needed = 3-prefix if turn==0 else 3
		while hand.size()<needed:
			hand.append(units.pop_back() if units else cheap.pop_back())
		hand.shuffle()
		result.append_array(hand)
	result.append_array(spells)
	result.append_array(cheap)
	result.append_array(units)
	result.reverse()
	return result

func deal(carry=0,kept=null):
	s.second_phase = (s.foe in ABYSS_BOSSES or s.foe==LAST_GOD) and s.enemy*2<=foe_life(s.foe)
	s.ritual = false
	s.summons = 0
	s.mana = 3 + int(s.tide==Tide.FLOOD) + carry + int(Curse.DEBT in s.curses) + int(s.faith>=8) + int(s.turn==1 and 5 in s.history)
	if s.region==0 and s.turn%3==0: s.mana += 1
	s.magic = false
	s.frost = -1
	s.enraged = s.foe==Foe.HOLLOW_GOD and s.enemy<=45
	if s.turn%2==0:
		if has_relic(Relic.COIN): s.mana += 1
		if s.foe==Foe.RAVEN_KNIGHT: s.mana -= 1
		if s.foe==Foe.ICE_WIDOW:
			for lane in 3:
				if s.field[lane]:
					s.frost = lane
					break
	if s.turn==3 and has_relic(Relic.KEY): s.mana += 2
	if s.foe==Foe.PUPPET_COUNT:
		for lane in [2,1,0]:
			if s.field[lane]:
				s.frost = lane
				break
	s.hand = []
	s.held = kept!=null
	s.hold = -1
	# A held card comes back in slot 0 on top of the usual three.
	if kept!=null: s.hand.append(kept)
	var skipped = []
	while s.hand.size()<3+int(kept!=null):
		if s.deck.is_empty():
			s.deck = shuffled_deck(pack(),s.hand.size())
		var drawn = s.deck.pop_back()
		# A held spell keeps the one-spell-per-hand rule: a second spell waits in the deck.
		if kept!=null and is_spell(kept) and is_spell(drawn) and skipped.is_empty() and not s.deck.is_empty():
			skipped.append(drawn)
			continue
		s.hand.append(drawn)
	for id in skipped: s.deck.push_back(id)
	var lanes = [0,1,2]
	lanes.shuffle()
	var count = 2
	var dmg = [4,6,8,6,6,7,6,7,7,7,8,7,7,7,8,7,5,4,8,8,7,7,6,7,7,8][s.foe] + int(s.faith>=4) + int(s.faith>=8) + (s.turn-1)/3
	if s.depth==0 and s.foe not in GATES: dmg += CAMPAIGN_HIT
	if s.trial==2 and s.foe not in GATES: dmg += 1
	if s.foe not in GATES: dmg += pressure_hit()
	if s.enraged: dmg += 1
	dmg += 2*int(Curse.DEBT in s.curses)
	dmg += wave_strength()+int(s.tide==Tide.FLOOD)+2*int(s.tide==Tide.GLASS)+2*int(s.foe==Foe.ICE_QUEEN and s.second_phase)
	if s.foe==LAST_GOD:
		if s.second_phase and s.turn%2==0: count = 3
	elif s.foe==Foe.SPARK_SHEPHERD and s.turn%2==0: dmg += 4
	elif s.foe==Foe.MIRE_WEAVER: lanes = [1, (s.turn/2)%2*2] if s.turn%2 else [0,2]
	elif s.foe==Foe.DOUBLE and s.turn%3==0: count = 3
	elif s.foe==Foe.BRIDGE_WARDEN:
		lanes = [0,1,2] if s.turn%3==0 else ([0,2] if s.turn%2 else [1,(s.turn/2)%2*2])
		count = lanes.size()
	elif s.foe==Foe.SUN_USURER:
		if s.turn%3==0: count = 3
	elif s.foe==Foe.ICE_QUEEN:
		var target = -1
		for i in 3:
			if s.field[i] and (target<0 or power(s.field[i])>power(s.field[target])): target = i
		s.frost = target
		if s.turn%3==0: count = 3
		elif target>=0: lanes.erase(target)
	elif s.foe==NAME_EATER:
		s.frost = (s.turn-1)%3
		lanes = [(s.frost+1)%3,(s.frost+2)%3,s.frost]
		count = 3 if s.turn%3==0 else 2
	elif s.foe==Foe.GOLDEN_TONGUE:
		lanes = [0,2,1]
		count = 3 if s.turn%3==0 else 2
	elif s.foe==Foe.SILENT_MOTHER:
		count = 2 if s.turn==1 else (1 if s.turn%2 else 3)
	elif s.foe==Foe.MUTE_CHOIR:
		lanes = [0,2] if s.turn%2 else [1]
		count = lanes.size()
	elif s.foe==Foe.GATEKEEPER or (s.foe==Foe.BRASS_WARDEN and s.turn%2) or (s.foe==Foe.EXECUTIONER and s.turn%3!=0):
		count = 1
	elif s.foe in [Foe.ICE_WIDOW,Foe.SCARLET_HORN,Foe.DAWN_JUDGE] and s.turn%2 == 0 or s.foe in [Foe.STONE_KING,Foe.HOLLOW_GOD,Foe.PUPPET_COUNT] and s.turn%3 == 0:
		count = 3
	s.hits = [0,0,0]
	for i in count:
		s.hits[lanes[i]] = dmg
	# Keep the telegraphed lane fixed even when a spell cancels its hit.
	s.breach = -1
	if (s.foe==Foe.EXECUTIONER and count==1) or (s.foe in BOSSES and s.turn%2==0):
		s.breach = lanes[0]

func stats(id):
	var level = s.levels[id]
	var ring = s.first and has_relic(Relic.RING)
	var extra = 4*int(ring and bonded(Relic.RING))
	var crown = has_relic(Relic.CROWN) and card(id)[1]==3
	return [card(id)[2]+level+int(s.first and 1 in s.history)+2*int(ring)+4*int(crown)+extra,
		card(id)[3]+level+int(3 in s.history)+3*int(ring)+extra+3*int(s.first and s.legacy[0]==Leader.AGATHA)]

func power(u):
	if s.frost>=0 and is_same(s.field[s.frost],u): return 0
	var value = u.atk+extra_attack()
	match s.tide:
		Tide.ZENITH: value += 5*int(is_same(s.field[1],u))
		Tide.WINGS: value += -2 if is_same(s.field[1],u) else 3
		Tide.GLASS: value += 2
	return maxi(0,value)

func boost_life(u):
	return (4 if belongs(u.id,4,1) else 2)+3*int(s.tide==Tide.FORGE)+2*int(s.region==2)

func boost_attack():
	return 5 if s.tide==Tide.FORGE else 2

func exposed_damage():
	if damage()>=s.enemy: return 0
	if Curse.HUNGER in s.curses or s.foe in [Foe.DUST_PRINCE,Foe.MUTE_CHOIR] or (has_relic(Relic.SHROUD) and s.deaths==0):
		var preview = new()
		preview.s = s.duplicate(true)
		preview.strike(true)
		return maxi(0,s.hp-preview.s.hp)
	var lost = drain()
	for i in 3:
		lost += hero_hit(i)
	return lost

func sign_ready(id):
	return id in s.signs and id not in s.get("used_signs",[])

func summon(index, lane):
	if s.phase!="battle" or s.field[lane] != null or s.hand[index]==null:
		return
	var id = s.hand[index]
	if is_spell(id) or card(id)[1] > s.mana:
		return
	remember()
	s.mana -= card(id)[1]
	s.hand[index] = null
	var base = stats(id)
	var u = {"id":id,"atk":base[0],"hp":base[1],"revived":false,"up":false}
	s.first = false
	var allies = []
	var near = []
	for i in 3:
		if s.field[i] != null:
			allies.append(s.field[i])
			if absi(i-lane)==1:
				near.append(s.field[i])
	s.field[lane] = u
	s.summons = s.get("summons",0)+1
	if sign_ready(id):
		if not s.has("used_signs"): s.used_signs = []
		s.used_signs.append(id)
		match s.signs[id]:
			0: heal(2)
			1: s.enemy -= 5
			2: s.mana += 1
	if s.tide==Tide.SNAKES: s.poison += 2
	if lane!=1 and has_relic(Relic.BONES): u.hp += 2+4*int(bonded(Relic.BONES))
	if lane==1 and has_relic(Relic.THREAD):
		for a in near: a.atk += 2
	if card(id)[1]==1 and has_relic(Relic.COAL): s.enemy -= 2
	if card(id)[1]==1 and bonded(Relic.COAL): s.poison += 2
	if card(id)[1]==3 and has_relic(Relic.CROWN):
		s.mana += 1
		if bonded(Relic.CROWN): heal(4)
	if has_trait(id,0):
		match slot_of(id):
			0: s.enemy -= 3
			2:
				for a in allies: a.atk += 2
			3: s.enemy -= 2*allies.size()
			4: s.poison += 2
	if has_trait(id,1):
		match slot_of(id):
			0:
				if s.hits[lane]>0: u.hp += 4
			2:
				for a in allies: a.hp += 3
			3: s.mana += 1
			4: heal(2)
			5:
				for i in 3: s.hits[i] = maxi(0,s.hits[i]-2)
	# The hero grants the passive. Only the printed ability follows a guest.
	if s.hero==3:
		for a in near:
			a.atk += 1
			u.atk += 1
			u.hp += 1
	if s.hero==4: s.poison += 2
	if legendary(id):
		match id-LEGEND:
			0:
				var lane_hit = s.hits.find(s.hits.max())
				s.enemy -= s.hits[lane_hit]
				s.hits[lane_hit] = 0
			1:
				heal(3)
				for a in allies:
					a.atk += 2
					a.hp += 2
			2: s.enemy -= s.faith*2
	else:
		creature_effect(id,u,lane,allies,near)
	s.message = "Нажмите на союзника для усиления или жертвы."
	check()

func creature_effect(id,u,lane,allies,near):
	if is_extra(id) or cult(id,s.hero)>=6:
		summon_effect(code_of(id),u,lane,allies,near)
		return
	var slot = slot_of(id)
	match cult(id,s.hero):
		0:
			if slot == 1: s.enemy -= s.fallen*2
			if slot == 3: u.atk += s.fallen
			if slot == 4 and s.fallen: u.atk += 2
			if slot == 5: u.hp += s.fallen
		1:
			if slot == 2: heal(2)
			if slot == 3: u.atk += s.offerings
			if slot == 4: s.enemy -= 3
			if slot == 5 and s.ritual: u.atk += 3
		2:
			if slot in [0,5]: u.atk += allies.size()
			for a in allies:
				if slot == 1: a.hp += 2
				if slot == 3: a.atk += 2
				if slot == 4: a.hp += 1
		3:
			for a in near:
				match slot:
					0: a.hp += 2
					1: s.enemy -= 3
					2: u.hp += 2
					3: a.atk *= 2
					4: a.atk += 1
			if slot == 5 and near: s.mana += 1
		4:
			if slot == 2:
				heal(1)
				s.poison += 2
			if slot == 3: s.poison *= 2
			if slot == 4: s.poison += 1
			if slot == 5 and s.poison>=4: u.hp += 3
		5:
			if slot == 0: heal(1)
			if slot == 3: heal(3)
			if slot == 4 and s.hits[lane]>0: u.atk += 2
			if slot == 5: u.hp += 3-s.hits.count(0)
			for a in allies:
				if slot == 2: a.hp += 2
				if slot == 3: a.atk += 1

func lose_hp(amount):
	s.hp = maxi(1,s.hp-amount)

func missing_hp():
	return MAX_HP-s.hp

# Extra cards and the three later cults. Codes: cult.position, see code().
func summon_effect(key,u,lane,allies,near):
	var strongest = 0
	for a in near: strongest = maxi(strongest,a.atk)
	match key:
		"0.10": heal(mini(4,s.fallen))
		"0.12":
			u.atk += mini(4,s.fallen)
			u.hp += mini(4,s.fallen)
		"0.14": s.fallen += 1
		"1.10": s.enemy -= mini(8,2*s.offerings)
		"1.12": lose_hp(2)
		"2.9": if lane!=1: u.atk += 2
		"2.10": if s.hits[lane]>0: u.hp += 3
		"2.11":
			for a in allies: a.atk += 1
		"2.12":
			for a in allies:
				a.atk += 1
				a.hp += 2
		"3.9":
			if lane==1:
				u.atk += 2
				u.hp += 2
		"3.10": u.atk = maxi(u.atk,strongest)
		"3.11":
			for a in near:
				a.atk += 1
				a.hp += 1
		"3.12": u.atk += 2*near.size()
		"3.13": if near: s.enemy -= 2
		"3.14":
			if near.size()==2:
				s.mana += 1
				for a in near: a.hp += 2
		"4.9": s.poison += 2
		"4.12": s.poison += 4
		"4.13": if s.poison>=3: u.atk += 2
		"4.14": heal(mini(4,s.poison/2))
		"5.9": if s.hits[lane]==0: heal(2)
		"5.11":
			for i in 3: s.hits[i] = maxi(0,s.hits[i]-1)
		"5.14": s.enemy -= 2*(3-s.hits.count(0))
		"6.1": if s.magic: s.mana += 1
		"6.2": u.atk += mini(4,s.casts)
		"6.3": s.enemy -= mini(8,2*s.casts)
		"6.4": if s.magic: s.enemy -= 3
		"6.9": if s.magic: u.hp += 2
		"6.11": if s.magic: heal(2)
		"6.13": s.enemy -= mini(4,s.casts)
		"6.14":
			u.atk += mini(4,s.casts)
			u.hp += mini(4,s.casts)
		"7.4":
			if allies.any(func(a): return a.up):
				u.atk += 2
				u.hp += 1
		"7.11": if allies.any(func(a): return a.up): s.mana += 1
		"7.12": forge(lane,true)
		"8.1": if s.hp<=12: u.atk += 3
		"8.3":
			s.enemy -= 3
			heal(1)
		"8.4":
			heal(1)
			s.enemy -= 1
		"8.5": u.atk += mini(4,missing_hp()/4)
		"8.9": if s.hits[lane]==0: u.atk += 2
		"8.11":
			lose_hp(2)
			for a in allies: a.atk += 2
		"8.13": if s.hp<=12: heal(3)
		"8.14": s.enemy -= mini(6,missing_hp()/2)

# Resolve the same values for the preview and the actual cast.
func spell_effect(id):
	var allies = 3-s.field.count(null)
	var pairs = int(s.field[1]!=null)*maxi(0,allies-1)
	var targets = 3-s.hits.count(0)
	var effect = {"damage":0,"heal":0,"attack":0,"life":0,"guard":0,"poison":0,"mana":0,"cost":0,"revive":0,"forge":0}
	if is_extra(id) or s.hero>=6:
		spell_code(code_of(id),effect,allies,pairs,targets)
	elif id==SECRET:
		match s.hero:
			0: effect.attack = mini(4,s.fallen)
			1:
				effect.damage = 4
				if s.ritual: effect.heal = 4
			2: effect.life = 3
			3: effect.attack = 2*pairs
			4:
				effect.damage = s.poison
				effect.poison = 1
			5:
				effect.guard = 2
				effect.damage = 2
	else:
		match s.hero:
			0:
				if id==6: effect.damage = 2+mini(4,s.fallen)
				else:
					effect.damage = 3
					effect.attack = 1
					effect.life = 1
			1:
				if id==6: effect.damage = 6 if s.ritual else 3
				else:
					effect.damage = 5
					effect.heal = s.offerings
			2:
				if id==6:
					effect.heal = 2
					effect.life = 1
				else:
					effect.damage = 3
					effect.guard = 2
			3: effect.damage = 2+allies if id==6 else 4+2*pairs
			4:
				if id==6: effect.poison = 2
				else: effect.damage = 3+mini(6,s.poison)
			5:
				effect.heal = 3 if id==6 else 2
				effect.damage = 1 if id==6 else 2*targets
	if s.hero==6:
		effect.damage += 3
		effect.attack += 1
		effect.life += 2
	effect.damage += 2*on_field("6.12")
	if has_relic(Relic.TONGUE): effect.damage += 3+4*int(bonded(Relic.TONGUE))
	if has_relic(Relic.ECHO) and (s.casts==0 or bonded(Relic.ECHO)):
		for key in ["damage","heal","attack","life","guard","poison","mana"]: effect[key] *= 2
	if s.tide==Tide.STORM and not s.magic: effect.damage += 7
	effect.heal = mini(MAX_HP-s.hp,effect.heal)
	if not allies:
		effect.attack = 0
		effect.life = 0
	return effect

func spell_code(key,effect,allies,pairs,targets):
	match key:
		"0.15": effect.guard = mini(4,s.fallen)
		"0.16":
			effect.damage = 4
			effect.heal = mini(4,s.fallen)
		"0.17": if s.has("grave") and null in s.field: effect.revive = 3
		"1.15":
			effect.cost = 2
			effect.mana = 3
		"1.16": effect.damage = mini(9,3*s.offerings)
		"1.17":
			effect.attack = 2
			if s.ritual: effect.life = 2
		"2.15":
			effect.attack = 1
			effect.life = 1
		"2.16":
			effect.damage = 2
			effect.guard = allies
		"2.17": effect.heal = 4
		"3.15": effect.attack = 2 if allies==3 else 1
		"3.16": effect.damage = 3*allies
		"3.17":
			effect.attack = pairs
			effect.life = 2*pairs
		"4.15": effect.poison = 3
		"4.16": effect.poison = mini(8,s.poison)
		"4.17": effect.heal = mini(6,s.poison)
		"5.15":
			effect.life = 2
			effect.heal = 1
		"5.16": effect.damage = s.hits.max()
		"5.17": effect.guard = 3
		"6.6": effect.damage = 5
		"6.7":
			effect.heal = 1
			effect.attack = 1
			effect.life = 1
		"6.8": effect.damage = mini(8,2*s.casts)
		"6.15": effect.mana = 2
		"6.16": effect.damage = mini(9,5+s.casts)
		"6.17":
			effect.guard = 2
			effect.heal = 1
		"7.6":
			effect.attack = 1
			effect.life = 2
		"7.7": effect.damage = 4+2*boosted()
		"7.8": effect.forge = mini(2,allies-boosted())
		"7.15": effect.attack = 2
		"7.16":
			effect.attack = 1
			effect.life = 3
		"7.17":
			effect.heal = 2
			effect.guard = boosted()
		"8.6":
			effect.damage = 2
			effect.heal = 2
		"8.7":
			effect.damage = 2*allies
			effect.heal = allies
		"8.8": effect.damage = mini(10,missing_hp())
		"8.15":
			effect.cost = 3
			effect.attack = 2
		"8.16":
			effect.damage = 5
			effect.heal = 2
		"8.17":
			effect.guard = 2
			effect.heal = 1

func spell_summary(id):
	var e = spell_effect(id)
	if e.cost and s.hp<=e.cost: return ""
	var parts = []
	if e.damage: parts.append("Урон %d"%e.damage)
	if e.heal: parts.append("Лечение +%d"%e.heal)
	if e.attack: parts.append("Всем +%d/+%d"%[e.attack,e.life])
	elif e.life: parts.append("Всем +%d к жизни"%e.life)
	if e.guard: parts.append("Удары врага −%d"%e.guard)
	if e.poison: parts.append("Яд +%d"%e.poison)
	if e.mana: parts.append("Мана +%d"%e.mana)
	if e.revive: parts.append("%s возвращается"%card(s.grave.id)[0])
	if e.forge: parts.append("Усиление ×%d"%e.forge)
	if parts and e.cost: parts.append("Цена · %d жизни"%e.cost)
	return "  ·  ".join(parts)

func cast(index):
	if s.phase!="battle" or index<0 or index>=s.hand.size() or s.hand[index]==null: return false
	var id = s.hand[index]
	if not is_spell(id) or card(id)[1]>s.mana: return false
	var result = spell_summary(id)
	if result.is_empty(): return false
	remember()
	var e = spell_effect(id)
	s.mana -= card(id)[1]
	if s.casts==0 and has_relic(Relic.SCROLL):
		if bonded(Relic.SCROLL): s.mana += 2
		result += " · Можно повторить"
	else:
		s.hand[index] = null
	if s.foe==Foe.SPARK_SHEPHERD and s.turn%2==0 and not s.magic:
		for i in 3: s.hits[i] = maxi(0,s.hits[i]-4)
	s.casts += 1
	s.magic = true
	if has_relic(Relic.STAR): s.mana += 1
	s.enemy -= e.damage
	heal(e.heal)
	s.poison += e.poison
	s.mana += e.mana
	s.hp -= e.cost
	for i in 3:
		if e.guard: s.hits[i] = maxi(0,s.hits[i]-e.guard)
		if s.field[i]:
			s.field[i].atk += e.attack
			s.field[i].hp += e.life
			if code_of(s.field[i].id)=="6.0": s.field[i].atk += 1
			if code_of(s.field[i].id)=="6.10": s.field[i].atk += 2
	if e.revive: raise_grave(e.revive)
	for n in e.forge:
		for i in 3:
			if s.field[i] and not s.field[i].up:
				forge(i,true)
				break
	if s.hero==6: s.progress += 1
	s.message = result
	check()
	return true

# One unplayed card may be set aside for the next turn. A card that was
# already held (slot 0 after a hold) must be played or discarded.
func can_hold(i):
	if s.phase!="battle" or (s.get("guide",false) and s.turn==1): return false
	if i<0 or i>=s.hand.size() or s.hand[i]==null: return false
	return not (i==0 and s.get("held",false))

func hold_card(i):
	if not can_hold(i): return
	s.hold = -1 if s.get("hold",-1)==i else i
	s.profile["hold_taught"] = true

func boost_cost(u):
	return 0 if code_of(u.id)=="7.0" else 1

func boost(i):
	var u = s.field[i]
	if s.phase != "battle" or not u or u.up or s.mana < boost_cost(u):
		return
	remember()
	s.mana -= boost_cost(u)
	forge(i)
	s.message = "Существо усилено до конца его жизни."
	check()

# The boost itself. Spells, gifts and the Steel Giant reuse it without paying mana.
func forge(i,_free=false):
	var u = s.field[i]
	u.atk += boost_attack()
	u.hp += boost_life(u)
	u.up = true
	if has_relic(Relic.WREATH):
		for a in s.field:
			if a and not is_same(a,u): a.hp += 2
	if slot_of(u.id)==1 and has_trait(u.id,1): heal(2)
	if has_relic(Relic.HAMMER): s.enemy -= 3+4*int(bonded(Relic.HAMMER))
	if s.hero==7:
		u.atk += 1
		u.hp += 1
		s.enemy -= 2
		s.progress += 1
	s.enemy -= 2*on_field("7.5")
	match code_of(u.id):
		"7.1": s.enemy -= 3
		"7.3": u.atk += 3
		"7.9": heal(2)
		"7.13":
			for j in [i-1,i+1]:
				if j>=0 and j<3 and s.field[j]: s.field[j].hp += 1
		"7.14": s.enemy -= 4

# Return the last fallen ally to the free place facing the strongest blow.
func raise_grave(life):
	var lane = -1
	for i in 3:
		if not s.field[i] and (lane<0 or unguarded(i)>unguarded(lane)): lane = i
	if lane<0 or not s.has("grave"): return
	var u = s.grave.duplicate()
	u.hp = life
	u.revived = true
	s.field[lane] = u
	s.erase("grave")

func offering_mana(id):
	return 1+int(belongs(id,1,0))+int(great_offering())+int(s.faith>=3)

func offering_damage():
	return 2*on_field("1.14")+2+8*int(s.tide==Tide.RAIN)+3*int(s.faith>=3)+4*int(s.hero==1)+3*int(has_relic(Relic.BLOOD))+5*int(bonded(Relic.BLOOD))

# Preview and activation use the same numbers. An unavailable gift costs nothing.
func god_limit():
	return 2 if s.get("epilogue","")=="awake" else 1

func god_left():
	# Pre-awakening saves used a boolean for the single charge.
	return god_limit()-int(s.get("god_used",0))

func god_power():
	var p = {"reason":"","result":"","damage":0,"heal":0,"poison":0,"lane":-1,
		"attack":[0,0,0],"life":[0,0,0],"ward":[0,0,0],"forge":[]}
	if s.get("phase","")!="battle" or s.faith<8:
		p.reason = "Дар доступен в бою с 8 рунами."
	elif god_left()<=0:
		p.reason = "Дар уже использован. Он вернётся в следующем бою."
	elif s.get("god_turn",0)==s.turn:
		p.reason = "Второй дар можно применить со следующего хода."
	if p.reason: return p
	match s.hero:
		0:
			if not s.has("last_fallen"):
				p.reason = "Пока нет павших. Жертва тоже считается."
				return p
			for i in 3:
				if not s.field[i] and (p.lane<0 or unguarded(i)>unguarded(p.lane)):
					p.lane = i
			if p.lane<0:
				p.reason = "Освободите одно место для павшего."
			else:
				p.result = "%s · место %s · 6 здоровья"%[card(s.last_fallen.id)[0],["I","II","III"][p.lane]]
		1:
			p.damage = 6+2*mini(3,s.offerings)
			p.result = "Врагу %d урона"%p.damage
		2:
			var count = 0
			for i in 3:
				if s.field[i]:
					p.attack[i] = 2
					p.life[i] = 4
					count += 1
			if count==0: p.reason = "Сначала призовите союзника."
			else: p.result = "Союзников на поле · %d. Каждому +2 / +4"%count
		3:
			for i in 2:
				if s.field[i] and s.field[i+1]:
					p.attack[i] += 1
					p.attack[i+1] += 1
					p.damage += 4
			if not p.damage: p.reason = "Поставьте двух союзников рядом."
			else: p.result = "Врагу %d урона · отряду +%d к силе"%[p.damage,p.damage/2]
		4:
			p.poison = 3
			p.damage = mini(8,s.poison+p.poison)
			p.result = "Врагу %d урона · яд %d → %d"%[p.damage,s.poison,s.poison+p.poison]
		5:
			p.heal = clampi(MAX_HP-s.hp,0,5)
			for i in 3: p.ward[i] = mini(5,s.hits[i])
			if not p.heal and p.ward.max()==0:
				p.reason = "Здоровье полное, ударов нет. Сохраните дар."
			else:
				p.result = "Вам +%d здоровья · удары %d / %d / %d"%[p.heal,s.hits[0]-p.ward[0],s.hits[1]-p.ward[1],s.hits[2]-p.ward[2]]
		6:
			p.damage = mini(12,4+2*s.casts)
			p.result = "Врагу %d урона · заклинаний в бою %d"%[p.damage,s.casts]
		7:
			for i in 3:
				if s.field[i] and not s.field[i].up: p.forge.append(i)
			p.damage = 2*p.forge.size()
			if p.forge.is_empty(): p.reason = "Нет неусиленных союзников на поле."
			else: p.result = "Усилено союзников · %d · врагу %d урона"%[p.forge.size(),p.damage]
		8:
			p.damage = 6
			p.heal = clampi(MAX_HP-s.hp,0,6)
			p.result = "Врагу 6 урона · вам +%d здоровья"%p.heal
	return p

func invoke_god():
	var p = god_power()
	if p.reason: return {}
	remember()
	s.god_used = int(s.get("god_used",0))+1
	s.god_turn = s.turn
	if p.lane>=0:
		var u = s.last_fallen.duplicate()
		u.hp = 6
		u.revived = true
		s.field[p.lane] = u
		s.erase("last_fallen")
	for i in 3:
		if s.field[i]:
			s.field[i].atk += p.attack[i]
			s.field[i].hp += p.life[i]
		s.hits[i] -= p.ward[i]
	s.hp += p.heal
	s.poison += p.poison
	s.enemy -= p.damage
	for i in p.forge: forge(i,true)
	s.message = p.result
	check()
	return p

func offer(i):
	var u = s.field[i]
	if s.phase != "battle" or not u or s.ritual or s.hp<=blood_cost():
		return
	remember()
	s.hp -= blood_cost()
	s.ritual = true
	s.sacrificed = true
	if s.foe==Foe.EXECUTIONER:
		for lane in 3:
			if s.hits[lane]>0: s.hits[lane] += 2
	if has_relic(Relic.VEIL): s.hits[i] = 0
	if s.frost==i and s.foe!=NAME_EATER: s.frost = -1
	if s.hero==0: s.last_fallen = u.duplicate()
	s.grave = u.duplicate()
	s.field[i] = null
	s.mana += offering_mana(u.id)
	match code_of(u.id):
		"1.9": s.enemy -= 3
		"1.13": awaken(1)
	heal(on_field("1.11"))
	if has_relic(Relic.BREAD): heal(2)
	if s.hero==1: s.progress += 1
	if has_relic(Relic.SCALES):
		for a in s.field:
			if a:
				a.atk += 2
				if bonded(Relic.SCALES): a.hp += 4
	if s.region==1: s.poison += 3
	s.offerings += 1
	s.fallen += 1
	s.enemy -= offering_damage()
	awaken(1)
	if s.hero==1: heal(1)
	for a in s.field:
		if a and belongs(a.id,1,1): a.atk += 2
	s.message = "Жертва принята. Пробуждение %d / 8." % s.faith
	check()

func mirrored():
	var ids = []
	for u in s.field:
		if u:
			if u.id in ids: return true
			ids.append(u.id)
	return false

# Conditional attacks are calculated before confirmation and never rerolled.
func critical():
	if not (s.magic and s.ritual): return 0
	var strongest = 0
	for u in s.field:
		if u: strongest = maxi(strongest,power(u))
	return strongest

func chorus():
	return s.magic and s.get("summons",0)>=2 and s.field.count(null)<=1

func combo_text():
	var labels = []
	var bonus = critical()
	if bonus: labels.append("Крит +%d"%bonus)
	if chorus(): labels.append("Хор +4")
	return " · ".join(labels)

func damage():
	var total = 0
	for u in s.field:
		if u: total += power(u)
	var allies = 3-s.field.count(null)
	if has_relic(Relic.THRONE) and (allies==1 or (allies==2 and s.ritual and bonded(Relic.THRONE))):
		total *= 2
	total += s.poison+critical()+4*int(chorus())
	if s.foe==Foe.DOUBLE and mirrored(): total -= 8
	if allies:
		if s.legacy[0]==Leader.MIRON and s.mana==0: total += 2
		if allies==1 and has_relic(Relic.WOLF): total += 5
		if allies==3 and has_relic(Relic.BANNER): total += 5+6*int(bonded(Relic.BANNER))
		if not s.ritual and has_relic(Relic.OATH): total += 2
		if s.hp<=12 and has_relic(Relic.MIRROR): total += 4+8*int(not s.ritual and bonded(Relic.MIRROR))
	if s.foe==Foe.BRIDGE_WARDEN and (not s.field[0] or not s.field[2]): total -= 8
	if s.foe==Foe.GOLDEN_TONGUE and not s.field[1]: total -= 6
	if s.foe==Foe.STONE_KING and allies<3: total -= 4
	return maxi(0,total)

func next_poison():
	if has_relic(Relic.TOOTH): return s.poison
	var decay = 4 if s.poison>=6 else (2 if s.poison>=4 else 1)
	decay = maxi(0,decay-on_field("4.11"))
	return maxi(0,s.poison-decay)

func incoming(i):
	var u = s.field[i]
	if not u: return unguarded(i)
	return maxi(0,s.hits[i]-2*int(belongs(u.id,2,2))-3*int(form_of(u.id)==Form.GUARDIAN)-armor(u))

func armor(u):
	match code_of(u.id):
		"5.10","7.10": return 1
		"7.2": return 2*int(u.up)
		"6.5": return 2*int(s.magic)
	return 0

# Healing from the squad's attack: the Vampire's gift and creatures that drink.
func leech():
	if s.field.count(null)==3: return 0
	var amount = on_field("8.0")+2*on_field("8.12")
	if s.hero==8: amount += 2 if s.hp<=8 else 1
	return amount

func hero_hit(i):
	if not s.field[i]: return unguarded(i)
	if s.get("breach",-1)!=i or s.field[i].up: return 0
	return clampi(incoming(i)-s.field[i].hp,0,3)

func strike(preview=false):
	if s.phase != "battle": return
	previous = {}
	if not preview:
		match s.hero:
			2:
				for u in s.field:
					if u: s.progress = maxi(s.progress,power(u))
			3: s.progress += int(null not in s.field)
			4: s.progress = maxi(s.progress,s.poison)
	var dealt = damage()
	s.enemy -= dealt
	if dealt>0: heal(leech())
	s.poison = next_poison()
	if preview and s.enemy<=0: return
	if not preview and check(): return
	
	var lost = drain()
	for i in 3:
		var hit = s.hits[i]
		var u = s.field[i]
		lost += hero_hit(i)
		if not u: continue
		if hit:
			hit = incoming(i)
			if has_relic(Relic.THORN): s.enemy -= 1+2*int(bonded(Relic.THORN))
			u.hp -= hit
			if hit>0 and u.hp>0 and slot_of(u.id)==5 and has_trait(u.id,0): u.atk += 3
			if s.hero==5:
				s.enemy -= 2
				if u.hp>0:
					u.hp += 1
			if u.hp>0 and belongs(u.id,5,1): u.atk += 2
			if u.hp>0 and code_of(u.id)=="5.12": s.enemy -= 2
		if u.hp<=0:
			s.fallen += 1
			s.deaths += 1
			if form_of(u.id)==Form.AVENGER: s.enemy -= power(u)
			if s.hero==0: s.progress += 1
			if s.foe in [Foe.DUST_PRINCE,Foe.MUTE_CHOIR]: lost += 1
			if Curse.HUNGER in s.curses:
				lost += 1
				s.enemy -= 5
			if slot_of(u.id)==1 and has_trait(u.id,0): s.enemy -= 5
			if has_relic(Relic.ASH): s.enemy -= 2
			if s.deaths==1 and has_relic(Relic.SHROUD): heal(4)
			if s.foe==Foe.WEEPING_SISTER and s.enemy>0: s.enemy = mini(foe_life(Foe.WEEPING_SISTER),s.enemy+2)
			if belongs(u.id,4,0): s.poison += 2
			if belongs(u.id,0,0): s.enemy -= 2
			for a in s.field:
				if a and not is_same(a,u) and belongs(a.id,0,2): a.atk += 2
			match code_of(u.id):
				"0.11":
					for a in s.field:
						if a and not is_same(a,u): a.atk += 2
				"0.13": s.enemy -= mini(8,2*s.fallen)
				"4.10": s.poison += 4
				"8.2": heal(3)
			for a in s.field:
				if a and not is_same(a,u) and a.hp>0:
					match code_of(a.id):
						"0.9":
							a.atk += 1
							a.hp += 1
						"8.10": heal(2)
			if s.hero==0:
				if not s.raised and not u.revived:
					u.revived = true
					u.hp = 1
					s.raised = true
					if has_relic(Relic.EARTH): u.hp += 1
					continue
				s.last_fallen = u.duplicate()
			s.grave = u.duplicate()
			s.field[i] = null
		else:
			if has_relic(Relic.EARTH): u.hp += 1
			if s.hero==2:
				u.hp += 1
				u.atk += 1
			match code_of(u.id):
				"2.13","5.13": heal(1)
				"2.14":
					for a in s.field:
						if a: a.hp += 1
	s.hp -= lost
	if preview: return
	if check(): return
	if s.foe==Foe.SUN_PRIEST and not s.ritual and not s.magic: s.enemy = mini(foe_life(Foe.SUN_PRIEST),s.enemy+5)
	s.message = "Удар на %d   ·   Потеря здоровья: %d" % [dealt,lost]
	var teaching = s.get("guide",false) and s.turn==1 and s.foe==Foe.GATEKEEPER
	if teaching: prepare_second_lesson()
	s.turn += 1
	var kept = s.hand[s.hold] if can_hold(s.get("hold",-1)) else null
	deal(mini(2,s.mana) if has_relic(Relic.HOURGLASS) else 0,kept)
	if teaching and s.get("mentor",false):
		# The first defender covers the centre. Leave a new lane to read.
		s.hits = [4,0,0] if randi()%2==0 else [0,0,4]

func check():
	if s.phase!="battle": return true
	if s.hero==8: s.progress = maxi(s.progress,missing_hp())
	if s.stage>=1 and (s.hp<=0 or s.enemy<=0): s.erase("mentor")
	if s.hp<=0:
		s.profile.losses += 1
		s.phase = "lost"
	elif s.enemy<=0:
		adapt()
		if is_elite(s.foe): s.profile.elites += 1
		if s.depth>0:
			s.profile.waves += 1
			if is_elite(s.foe): heal(5)
			if s.foe in ABYSS_BOSSES and s.foe not in s.profile.hunted: s.profile.hunted.append(s.foe)
			s.record = maxi(s.record,s.depth)
			offer_reward()
			return true
		s.history.append(s.foe)
		if s.foe==LAST_GOD:
			s.victory = true
			s.phase = s.epilogue
		elif s.foe==NAME_EATER:
			s.sixth_win = true
			s.phase = s.epilogue
		elif s.foe in BOSSES:
			record_win()
			s.phase = "choice"
			s.cleared = true
			if s.hero==5: s.progress = s.hp
			if s.progress>=L.GOALS[s.hero] and s.hero not in s.unlocked:
				s.unlocked.append(s.hero)
				s.discovery = true
		else:
			if s.foe==Foe.BRASS_WARDEN: s.advance = 1
			if s.foe==Foe.MUTE_CHOIR: awaken(2)
			if s.foe==Foe.EXECUTIONER: heal(7)
			if s.foe==Foe.SUN_PRIEST: awaken(2)
			if s.foe==Foe.WEEPING_SISTER: heal(9)
			offer_reward()
	return s.phase!="battle"

func offer_reward():
	s.phase = "reward"
	var pool = creatures()
	pool.shuffle()
	# Keep one choice for a new build, and one for finishing a gift.
	var ready = pool.filter(func(id): return s.traits[id] in [1,2])
	if ready:
		var target = ready.front()
		pool.erase(target)
		pool.push_front(target)
	s.options = pool.slice(0,2)

func challenge_ready():
	return s.faith==8 and s.history.any(is_elite)

func can_challenge():
	return s.phase in ENDINGS and s.depth==0 and s.stage==4 and challenge_ready()

func challenge():
	if not can_challenge(): return
	s.epilogue = s.phase
	s.stage = 5
	if s.legacy[2]==Mode.TEMPEST: roll_tide()
	s.phase = "road"
	heal(MAX_HP)

func can_face_god():
	return s.phase in ENDINGS and s.depth==0 and s.stage in [4,5] and s.unlocked.size()>=SEALS

func face_god():
	if not can_face_god(): return
	s.epilogue = s.phase
	s.stage = 6
	s.phase = "road"
	if s.legacy[2]==Mode.TEMPEST: roll_tide()
	heal(MAX_HP)

func enter_endless():
	if s.phase not in ENDINGS or s.depth>0: return
	s.epilogue = s.phase
	heal(MAX_HP)
	s.phase = "road"
	s.active = s.relics.slice(0,ACTIVE_LIMIT)
	s.tide = -1
	next_wave()
	if NAME_EATER in s.history: open_shop(true)

func wave_strength():
	return 1+(s.depth-1)/3 if s.depth>0 else 0

func roll_tide():
	var rules = range(L.TIDES.size())
	rules.erase(s.tide)
	s.tide = rules.pick_random()
	rules.erase(s.tide)
	s.other_tide = rules.pick_random() if s.depth>=13 else -1

func switch_tide():
	if s.phase!="road" or pending() or s.other_tide<0: return
	var old = s.tide
	s.tide = s.other_tide
	s.other_tide = old

func next_wave():
	s.depth += 1
	s.other_tide = -1
	if s.depth>=3 and s.depth%2==1: roll_tide()
	if not s.has("itinerary"):
		s.itinerary = range(L.REGIONS.size())
		s.itinerary.shuffle()
	s.region = s.itinerary[((s.depth-1)/4)%s.itinerary.size()]
	var area = L.REGIONS[s.region]
	if s.depth%4==0:
		s.wave_boss = area[4]
		s.wave_paths = [s.wave_boss]
	else:
		var normal = area[2].duplicate()
		var elites = area[3].duplicate()
		if s.depth%4==1: normal = [normal[0]]
		if normal.size()>1: normal.erase(s.foe)
		elites.erase(s.foe)
		s.wave_paths = [normal.pick_random(),elites.pick_random()]

func forge_target():
	for id in creatures():
		if s.traits[id] in [1,2]: return id
	return -1

func hidden_pairs():
	return L.BONDS.filter(func(pair): return pair[0] not in s.relics and pair[1] not in s.relics)

func offer_way():
	var pool = range(L.WAYS.size())
	if forge_target()<0: pool.erase(6)
	if hidden_pairs().is_empty(): pool.erase(8)
	if not s.curses: pool.erase(10)
	for id in pool.duplicate():
		if s.hp<=L.WAYS[id][3]: pool.erase(id)
	if s.hp==MAX_HP: pool.erase(3)
	if s.faith>6:
		for i in [1,3,5]: pool.erase(i)
	if available_relics().is_empty():
		pool.erase(0)
		pool.erase(5)
	if pool.is_empty(): return
	var fresh = pool.filter(func(id): return id not in s.visited)
	if fresh: pool = fresh
	elif s.depth>0: s.visited.clear()
	else: return
	s.way = pool.pick_random()
	if s.way==7: s.sun = bool(randi()%2)
	if s.way==8: s.crypt = hidden_pairs().pick_random().slice(0,2)
	s.visited.append(s.way)
	var choices = range(L.CURSES.size()).filter(func(i): return i not in s.curses)
	if choices: s.pact = choices.pick_random()

func accept_curse():
	if s.phase!="road" or not s.has("pact") or not s.has("way") or s.has("draft"): return
	if s.pact not in s.curses: s.curses.append(s.pact)
	accept_way(false)

func grant_trait(id,branch,form):
	s.traits[id] |= 1<<branch
	if evolved(id):
		s.levels[id] += 2
		s.forms[id] = form
		if form not in s.profile.forms: s.profile.forms.append(form)

func cup_healing():
	return 12 if s.legacy[0]==Leader.WANDERER else 9

func reward(id,branch=-1,form=Form.AVENGER):
	if s.phase!="reward": return
	if id==-1 and s.hp<MAX_HP: heal(cup_healing())
	elif id in s.options:
		if s.traits[id]==3: s.levels[id] += 1
		else:
			if form not in [Form.AVENGER,Form.GUARDIAN]: return
			if branch<0: branch = int(has_trait(id,0))
			if branch not in [0,1] or has_trait(id,branch): return
			grant_trait(id,branch,form)
	else: return
	s.phase = "road"
	offer_loot()
	if is_elite(s.foe) and available_relics():
		s.bounty = true
		draft_relics()
	if s.depth>0:
		var won = s.depth
		next_wave()
		if won%4==0: open_shop()
		elif won%4==2:
			offer_way()
		return
	s.stage += 1
	if s.legacy[2]==Mode.TEMPEST: roll_tide()
	if s.stage in [1,3]: open_shop()
	else: offer_way()

# After each won fight: take one of three cards of your cult into the deck, or pass.
func loot_pool():
	var pool = own_cards(s.hero,s.hero in s.unlocked)
	pool.erase(SECRET)
	return pool.filter(func(id): return pack().count(id)<MAX_COPIES)

func offer_loot():
	if s.get("guide",false) or pack().size()>=MAX_PACK: return
	var pool = loot_pool()
	# New cards first, then the rest. A spell is offered only while the deck can take one.
	if pack().filter(is_spell).size()>=MAX_SPELLS: pool = pool.filter(func(id): return not is_spell(id))
	pool.shuffle()
	pool.sort_custom(func(a,b): return int(a in pack())<int(b in pack()))
	if pool.size()<2: return
	var choice = pool.slice(0,mini(5,pool.size()))
	choice.shuffle()
	s.loot = choice.slice(0,3)

func take_loot(id):
	if s.phase!="road" or not s.has("loot"): return
	if id in s.loot and pack().size()<MAX_PACK:
		var cards = pack().duplicate()
		cards.append(id)
		s.pack = cards
		discover(id)
	s.erase("loot")

func tradable(id):
	return pack().count(id)>1 or (s.depth>0 and id>=CARD_COUNT and id in pack())

func trade_worth(id):
	var a = card(id)
	var traits = 0
	if id<s.traits.size(): traits = int(has_trait(id,0))+int(has_trait(id,1))
	return a[2]+a[3]+2*level_of(id)+4*traits+8*int(legendary(id))

func open_shop(guarantee=false):
	var sources = creatures().filter(tradable)
	var legends = range(LEGEND,LEGEND+L.LEGENDS.size()).filter(func(i): return i not in pack())
	var rare = legends.size()>0 and (guarantee or randf()<0.20)
	if rare:
		var eligible = sources.filter(func(i): return legal_trade_cost(i,legends[0]))
		if eligible: sources = eligible
		else: rare = false
	if not sources: sources = creatures()
	# Open on a sensible deal: give up the weakest spare copy for the strongest guest.
	sources.shuffle()
	var source = sources.front()
	for i in sources:
		if trade_worth(i)<trade_worth(source) or (trade_worth(i)==trade_worth(source) and pack().count(i)>pack().count(source)):
			source = i
	s.visitors = []
	if rare: s.visitors.append(legends.pick_random())
	# Two creatures of your own cult that the deck lacks, or holds fewest copies of.
	var kin = range(CREATURE_COUNT).map(func(i): return extra(s.hero,i))
	kin.shuffle()
	kin.sort_custom(func(a,b): return pack().count(a)<pack().count(b))
	for candidate in kin:
		if s.visitors.size()>=2+int(rare): break
		if candidate!=source and legal_trade_cost(source,candidate):
			s.visitors.append(candidate)
	if s.visitors.is_empty(): s.visitors.append(kin[0] if kin[0]!=source else kin[1])
	s.visitors.sort_custom(func(a,b): return trade_worth(a)>trade_worth(b))
	s.event = [source,s.visitors[0],randi_range(0,1)]
	s.sign = (s.event[1]+s.stage+s.depth)%L.SIGNS.size()

func craft_error(id,op):
	if s.phase!="road" or not s.has("event") or s.has("draft") or id not in pack(): return "Лавка закрыта"
	match op:
		Craft.REMOVE:
			if pack().size()<=MIN_PACK: return "Минимум 9 карт"
			if is_spell(id) and pack().filter(is_spell).size()==1: return "Оставьте одно заклинание"
			if not is_spell(id) and pack().count(id)==1 and creatures().size()<=2: return "Оставьте два вида существ"
			if not is_spell(id) and card(id)[1]==1 and cheap_count()<=2: return "Нужны два существа за 1@Мана"
		Craft.COPY:
			if pack().size()>=MAX_PACK: return "Максимум %d карт"%MAX_PACK
			if is_spell(id) and pack().filter(is_spell).size()>=3: return "Максимум три заклинания"
		Craft.SIGN:
			if is_spell(id): return "Только для существ"
			if id in s.signs: return "У карты уже есть знак"
			if not s.has("sign"): return "Нет знака"
		_: return "Недоступно"
	return ""

func craft(id,op):
	if craft_error(id,op)!="": return false
	var cards = pack().duplicate()
	match op:
		Craft.REMOVE: cards.erase(id)
		Craft.COPY: cards.append(id)
		Craft.SIGN: s.signs[id] = s.sign
	s.pack = cards
	encounter(false)
	return true

func encounter(trade):
	if s.phase!="road" or not s.has("event") or s.has("draft") or s.has("loot"): return
	if trade:
		if not can_swap(s.event[0],s.event[1]): return
		var cards = pack().duplicate()
		cards[cards.find(s.event[0])] = s.event[1]
		s.pack = cards
		discover(s.event[1])
		# Extend only after a guest joins. Old saves keep their six entries.
		while s.levels.size()<=s.event[1]:
			s.levels.append(0)
			s.traits.append(0)
		if s.event[2]==0 and s.hp<MAX_HP: heal(4)
		else: s.blessing = true
	s.erase("event")
	s.erase("sign")
	s.erase("visitors")
	draft_relics()

func draft_relics():
	var pool = available_relics()
	if pool.is_empty(): return
	pool.shuffle()
	s.draft = pool.slice(0,3)
	var partners = pool.filter(func(id): return has_relic(linked(id)))
	if partners and (s.has("bounty") or randf()<0.55) and partners[0] not in s.draft:
		s.draft[2] = partners[0]

static func ending_id(phase,hero):
	return 2+hero if phase=="awake" else int(phase=="sealed")

func ending(wake):
	if s.phase=="choice" and (not wake or s.faith==8):
		s.phase = "awake" if wake else ("free" if s.faith==0 else "sealed")
		var id = ending_id(s.phase,s.hero)
		if id not in s.finales: s.finales.append(id)

func pending():
	return s.has("loot") or s.has("event") or s.has("draft") or s.has("way")

func available_relics():
	return range(L.RELICS.size()).filter(func(id): return id not in s.relics)

func take_relic(id):
	if s.phase!="road" or s.has("loot") or id not in s.get("draft",[]): return
	collect_relic(id)
	s.erase("draft")
	s.erase("bounty")

func most_common():
	var best = creatures().front()
	for i in creatures():
		if pack().count(i)>pack().count(best): best = i
	return best

func accept_way(accept,form=Form.AVENGER):
	if s.phase!="road" or not s.has("way") or s.has("draft") or s.has("loot"): return
	if accept:
		var e = L.WAYS[s.way]
		if s.way==6 and (forge_target()<0 or form not in [0,1]): return
		if s.way==8 and not s.has("crypt"): return
		if s.way==10 and not s.curses: return
		if s.hp<=e[3] or s.faith+e[4]>8: return
		s.hp -= e[3]
		awaken(e[4])
		match s.way:
			0,5:
				if available_relics(): collect_relic(available_relics().pick_random())
				else: heal(9)
			1: s.levels[most_common()] += 2
			2: s.advance = 2
			3: heal(12)
			4:
				for i in creatures(): s.levels[i] += 1
			6:
				var target = forge_target()
				grant_trait(target,int(has_trait(target,0)),form)
			7:
				if s.get("sun",false):
					for i in creatures(): s.levels[i] += 3
				else: s.levels[most_common()] += 1
			8:
				for i in creatures(): s.levels[i] += 1
				for id in s.crypt: collect_relic(id)
			9: s.shortcut = true
			10: s.curses.pop_back()
	for key in ["way","pact","crypt","sun"]: s.erase(key)

func can_swap(source,target):
	if source==target or source not in creatures(): return false
	if not tradable(source):
		if not s.has("event") or creatures().any(tradable): return false
	if target not in range(CREATURE_COUNT) and target not in s.get("visitors",[]): return false
	return legal_trade_cost(source,target)

func legal_trade_cost(source,target):
	if card(source)[1]!=1 or card(target)[1]==1: return true
	return cheap_count()>2

func cheap_count():
	return pack().filter(func(id): return not is_spell(id) and card(id)[1]==1).size()

func prepare(source,target):
	if s.phase!="road" or s.stage!=0 or not can_swap(source,target): return
	var cards = pack().duplicate()
	cards[cards.find(source)] = target
	s.pack = cards

func set_trial(id):
	if s.phase=="road" and s.stage==0 and s.cleared and id in range(L.TRIALS.size()):
		s.trial = id

func cycle_trade(side):
	if not s.has("event") or side not in [0,1]: return
	var choices = creatures() if side==0 else range(CREATURE_COUNT)+s.get("visitors",[])
	var current = choices.find(s.event[side])
	for step in choices.size():
		var pair = s.event.duplicate()
		pair[side] = choices[(current+step+1)%choices.size()]
		if can_swap(pair[0],pair[1]):
			s.event = pair
			return

func enemy_intent():
	match s.foe:
		1: return "Ворон украл 1@Мана" if s.turn%2==0 else "Следующий ход · ворон украдёт 1@Мана"
		2: return "Двойной удар · жертва усилит оба" if s.turn%3==0 else "Жертва даст врагу +2@Удар"
		3:
			if s.frost>=0: return "Лёд · %s теряет @Сила на ход"%card(s.field[s.frost].id)[0]
			if s.turn%2: return "Далее · заморозка слева и удар по всем"
		4: return "Молитва сорвана" if s.magic or s.ritual else "Врагу +5@Лечение · сорвите магией или жертвой"
		5: return "Отряду −4@Урон · займите все места" if null in s.field else "Броня разбита"
		6: return "Сестре +2@Лечение за каждого убитого"
		8: return "Гибель союзника от удара стоит 1@Жизнь"
		9: return "Удар по всем" if s.turn%2==0 else "Далее · удар по всем"
		10: return "Центр защищён" if s.field[1] else "Пустой центр · потеря 2@Жизнь"
		11: return "0@Сила · "+card(s.field[s.frost].id)[0] if s.frost>=0 else "У крайнего справа 0@Сила"
		12: return "Яд снят" if s.magic else "Яд −3@Жизнь · спасёт заклинание"
		13: return "По пустому месту +3@Удар"
		NAME_EATER:
			var lane = ["I","II","III"][s.frost]
			return "Печать %s · у союзника 0@Сила"%lane if s.field[s.frost] else "Печать %s пуста · потеря 3@Жизнь"%lane
		14: return "Центр занят · щит разбит" if s.field[1] else "Отряду −6@Урон · займите центр"
		15: return "Тишина нарушена" if s.magic or s.ritual else "Потеря 3@Жизнь · спасёт магия или жертва"
		16: return "Далее · два удара" if s.turn%2 else "Далее · один удар"
		17: return "Гибель от удара стоит 1@Жизнь · далее центр" if s.turn%2 else "Гибель от удара стоит 1@Жизнь · далее края"
		22: return "Пламя +4@Удар · спасёт магия" if s.turn%2==0 and not s.magic else ("Огонь погашен" if s.turn%2==0 else "На следующем ходу +4@Удар")
		23: return "Центр пуст · −2@Жизнь" if enemy_drain() else ("Следующий удар по краям" if s.turn%2 else "Центр защищён")
		24: return "Повтор карты · отряду −8@Урон" if mirrored() else "Не ставьте одинаковых существ"
		LAST_GOD:
			var order = ["Займите центр","Сотворите заклинание","Принесите жертву"][divine_demand()]
			return order+" или −4@Жизнь" if defiant() else "Требование выполнено"
		19:
			var text = "Отряду −8@Урон · займите края" if not s.field[0] or not s.field[2] else "Оба края заняты · щит разбит"
			return text+(" · Центр −3@Жизнь" if enemy_drain() else " · Центр защищён") if s.second_phase else text
		20: return ("Долг ×%d · −%d@Жизнь · тратьте @Мана"%[3 if s.second_phase else 2,enemy_drain()]) if s.mana else "Долг погашен"
		21:
			var text = "Лёд · "+card(s.field[s.frost].id)[0] if s.frost>=0 else "Заморозит сильнейшего"
			return text+" · Врагу +2@Удар" if s.second_phase else text
		7: return "Ярость · врагу +1@Удар" if s.get("enraged",false) else "При 45@Жизнь ярость со следующего хода"
	return ""
