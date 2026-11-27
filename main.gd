extends Node3D
# Chirp: you are a smoke detector with a dying battery. Game rules, the 3D house and the interface.

const Houses = preload("res://houses.gd")
const Models = preload("res://models.gd")
const SfxScript = preload("res://sfx.gd")

const WH := 1.25        # height walls are drawn to (cut away so you can see in)
const CEIL := 2.5       # real ceiling height, used for shadows and the detectors
const TH := 0.24        # wall thickness
const DET_Y := 2.3
const NIGHT_LEN := 150.0
const THROW_LOUD := 1.4
const FADE := 0.03
const WEEK := 5
const DAYS := ["MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY"]
const DIRS := [[1, 0], [-1, 0], [0, 1], [0, -1]]
const NOBLOCK := ["rug", "petbed"]
const UPGRADES := [
	{"name": "Slightly less dead battery", "desc": "+8 chirps per night.", "k": "battery", "add": 8.0},
	{"name": "Ventriloquist", "desc": "Throw recharges 35% faster.", "k": "throw_cd", "mul": 0.65},
	{"name": "Slow fuse", "desc": "The urge to chirp builds 30% slower.", "k": "urge_time", "mul": 1.3},
	{"name": "Echoey ductwork", "desc": "The homeowner pinpoints sound 25% worse.", "k": "blur", "mul": 1.25},
	{"name": "Melatonin gummies", "desc": "The homeowner wakes 30% slower.", "k": "wake", "mul": 0.7},
	{"name": "Piercing chirp", "desc": "+50% points. Wakes them 25% faster.", "k": "points", "mul": 1.5, "k2": "wake", "mul2": 1.25},
	{"name": "Deep lungs", "desc": "Hold Breath and Voice Decoy recharge 30% faster.", "k": "ability_cd", "mul": 0.7}]
const LINES := {
	"wake": ["What is that?!", "No. No no no.", "It is 3 a.m.", "Not tonight."],
	"hear": ["There!", "Where ARE you?", "I heard that.", "Which one...", "Hmm."],
	"inspect": ["It is THIS one.", "Got you.", "Stool. Now."],
	"doubt": ["Wait. That was over there.", "Hang on.", "No... other room?"],
	"wrong": ["...it was not that one.", "I just changed this one!", "Unbelievable."],
	"give_up": ["Fine. FINE.", "I give up.", "Must have stopped.", "I have work at 7."],
	"doze": ["Oh COME ON.", "I was SO close.", "Why."],
	"alarm": ["IS THERE A FIRE?!", "ALL OF THEM?!", "MY EARS."],
	"pet": ["What is it? Show me.", "Good idea. Where?"]}
const C_LED := Color(1.0, 0.29, 0.24)
const C_YOU := Color(0.36, 0.95, 0.63)
const C_LAMP := Color(1.0, 0.78, 0.38)
const C_INK := Color(0.87, 0.9, 0.96)
const C_DIM := Color(0.53, 0.58, 0.7)
const DRAWER := Vector3(400, 0, 400)
const PROFILES := [
	{"name": "DAVE", "blurb": "Average sleeper, average temper.", "wake": 1.0, "blur": 1.0, "speed": 1.0, "patience": 1.0, "pj": 0x4f6896, "pj2": 0x42587f, "hair": 0x2e2420, "size": 1.0},
	{"name": "PRIYA", "blurb": "Light sleeper. Wakes at anything, gives up fast.", "wake": 1.6, "blur": 1.0, "speed": 1.1, "patience": 0.7, "pj": 0x8a4f78, "pj2": 0x6e3d60, "hair": 0x15100e, "size": 0.95},
	{"name": "GRANDPA WALT", "blurb": "Hard of hearing and slow, but never gives up.", "wake": 0.6, "blur": 1.5, "speed": 0.75, "patience": 1.7, "pj": 0x7a6a4a, "pj2": 0x5e5238, "hair": 0xc9c6c0, "size": 0.95},
	{"name": "JESS", "blurb": "Insomniac. Barely sleeps and hears everything.", "wake": 1.3, "blur": 0.75, "speed": 1.05, "patience": 1.0, "pj": 0x3f7a5a, "pj2": 0x305e45, "hair": 0x8a4a22, "size": 1.0}]
const CHAPTERS := [
	{"name": "JANUARY: MOVE-IN", "house": 0, "profile": 0, "pet": "none", "nights": 3, "goal": 800,
		"text": "New house, new owner, and one smoke detector with a dying battery. Dave has no idea what he just bought."},
	{"name": "MARCH: THE PUPPY", "house": 0, "profile": 0, "pet": "dog", "nights": 3, "goal": 1600,
		"text": "Dave got a puppy. It hears everything, and it knows exactly where you are."},
	{"name": "JUNE: GRANDPA VISITS", "house": 0, "profile": 2, "pet": "dog", "nights": 3, "goal": 1300,
		"text": "Grandpa Walt has the guest room for the summer. He is half deaf and fully stubborn."},
	{"name": "SEPTEMBER: THE BABY", "house": 0, "profile": 1, "pet": "dog", "nights": 3, "goal": 1400,
		"text": "Priya and Dave had a baby. Priya now wakes at the drop of a pin."},
	{"name": "DECEMBER: MOVING DAY", "house": 2, "profile": 1, "pet": "dog", "nights": 4, "goal": 2800,
		"text": "They moved to a bigger house to escape the chirping. The movers packed you by mistake."}]
const DETECTORS := [
	{"name": "SMOKE DETECTOR", "desc": "The classic. Nothing special.", "need": 0, "points": 1.0, "wake": 1.0, "blur": 1.0, "loud": 1.0, "body": 0xf1f0ec, "led": Color(1.0, 0.12, 0.08), "shape": 0},
	{"name": "CO ALARM", "desc": "Quieter chirp, harder to pinpoint. Scores 20% less.", "need": 3000, "points": 0.8, "wake": 0.8, "blur": 1.35, "loud": 0.8, "body": 0xe2dcc4, "led": Color(0.2, 1.0, 0.35), "shape": 1},
	{"name": "VINTAGE DETECTOR", "desc": "Loud, yellowed and proud. +60% points, wakes them faster.", "need": 10000, "points": 1.6, "wake": 1.3, "blur": 1.0, "loud": 1.25, "body": 0xd2bc7e, "led": Color(1.0, 0.45, 0.05), "shape": 2},
	{"name": "SMART SPEAKER", "desc": "Voice Decoy is free and recharges twice as fast.", "need": 25000, "story": true, "points": 1.0, "wake": 1.0, "blur": 1.0, "loud": 1.0, "body": 0x22252c, "led": Color(0.2, 0.6, 1.0), "shape": 3, "voice": true}]
const DET_SHAPES := [Vector3(1, 1, 1), Vector3(0.85, 1.5, 1.15), Vector3(1.12, 1.6, 1.12), Vector3(0.8, 2.4, 0.8)]

# ---- game state ----
var H := {}
var phase := "title"
var night := 1
var score := 0
var mods := {}
var me := -1
var dets: Array = []
var man := {}
var pet := {}
var floats: Array = []
var time := 0.0
var battery := 0
var urge := 0.0
var chirp_cd := 0.0
var throw_cd := 0.0
var alarm_used := false
var hold_cd := 0.0
var voice_cd := 0.0
var hold := 0.0
var flash := 0.0
var t := 0.0
var offers: Array = []
var last_src := -1
var last_t := -99.0
var best := {}
var sim := false
var mode := "free"
var chapter := 0
var det_type := 0
var profile := {}
var pet_kind := "dog"
var save := {"total": 0, "story": 0, "best": {}, "det": 0, "closeups": true}
var no_save := false
var unlock_snap: Array = []
var was_found := false
var last_card: Array = []
var clock_rt := 0.0
var cam_mode := "house"
var cam_near := 1.0
var cam_far := 200.0
var focus := Vector3.ZERO
var focus_k := 0.0
var focus_until := -1.0
var focus_zoom := 0.0
var caught_t := 0.0
var caught_stage := 0
var battery_node: Node3D
var battery_vel := Vector3.ZERO
var drawer_mat: StandardMaterial3D
var drawer_det: Node3D
var fade_rect: ColorRect
var rec: Array = []
var rec_acc := 0.0
var clip := {}
var pending := {}
var replaying := {}

# ---- scene ----
var house_root: Node3D
var cam: Camera3D
var cam_base := Vector3.ZERO
var cam_look := Vector3.ZERO
var env: Environment
var moon: DirectionalLight3D
var torch: SpotLight3D
var lamp_light: OmniLight3D
var flash_light: OmniLight3D
var self_light: OmniLight3D
var man_m: Node3D
var pet_m: Node3D
var stool: Node3D
var det_nodes: Array = []
var doors: Array = []
var rings: Array = []
var lamp_shade: StandardMaterial3D
var tex_cache := {}
var sfx: Node3D
var yaw := 0.0
var compat := false
var amb_base := 0.8
var pet_yaw := 0.0

# ---- interface ----
var ui: CanvasLayer
var tags: Control
var det_tags: Array = []
var bubble: PanelContainer
var bubble_lbl: Label
var wake_tag: Control
var wake_fill: ColorRect
var banner: PanelContainer
var banner_lbl: Label
var overlay: ColorRect
var card: VBoxContainer
var l_house: Label
var l_night: Label
var l_clock: Label
var l_score: Label
var l_best: Label
var l_bat: Label
var l_throw: Label
var f_bat: ColorRect
var f_urge: ColorRect
var f_throw: ColorRect
var b_chirp: Button
var b_alarm: Button
var b_hold: Button
var b_voice: Button
var b_mute: Button
var b_close: Button


func _ready() -> void:
	randomize()
	var args = OS.get_cmdline_user_args()
	sim = args.has("--sim")
	_build_stage()
	_build_ui()
	sfx = SfxScript.new()
	add_child(sfx)
	no_save = sim or args.has("--selftest") or args.has("--nosave") or _has_shot(args)
	_load_game()
	mods = _fresh_mods()
	load_house(0)
	_idle_cast()
	if not sim:
		_build_drawer()
		_build_battery()
	title_card()
	get_viewport().size_changed.connect(_fit_camera)
	if sim:
		_run_sim()
		_run_story_sim()
		get_tree().quit()
		return
	if args.has("--selftest"):
		_selftest()
		get_tree().quit()
		return
	for a in args:
		if a.begins_with("--shot="):
			_shot(a.substr(7), args)
			return


func _process(delta: float) -> void:
	if sim:
		return
	_tick(minf(delta, 0.05))


func _tick(dt: float) -> void:
	clock_rt += dt
	update(dt)
	if phase == "caught":
		_caught_step(dt)
	elif phase == "replay":
		_replay_step(dt)
	draw(dt)
	hud()


# ====================================================================== grid helpers
func walk(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < H.cols and y < H.rows and H.grid[y * H.cols + x] == 1


func bfs(sx: int, sy: int) -> PackedInt32Array:
	var cols: int = H.cols
	var d = PackedInt32Array()
	d.resize(cols * int(H.rows))
	d.fill(-1)
	var q = PackedInt32Array([sy * cols + sx])
	d[sy * cols + sx] = 0
	var i = 0
	while i < q.size():
		var c = q[i]
		i += 1
		var x = c % cols
		@warning_ignore("integer_division")
		var y = c / cols
		for dir in DIRS:
			var nx: int = x + dir[0]
			var ny: int = y + dir[1]
			if walk(nx, ny) and d[ny * cols + nx] < 0:
				d[ny * cols + nx] = d[c] + 1
				q.append(ny * cols + nx)
	return d


func tile_of(e: Dictionary) -> int:
	return roundi(e.y) * int(H.cols) + roundi(e.x)


func spot_tile(i: int) -> int:
	return int(H.spots[i].y) * int(H.cols) + int(H.spots[i].x)


func room_kind(tx: int, ty: int) -> String:
	for r in H.def.rooms:
		if tx >= r[1] and tx <= r[3] and ty >= r[2] and ty <= r[4]:
			return r[5]
	return "wood"


func wpos(tx: float, ty: float, h: float = 0.0) -> Vector3:
	return Vector3(tx + 0.5, h, ty + 0.5)


# ====================================================================== flow
func _fresh_mods() -> Dictionary:
	var m = {"battery": 30.0, "throw_cd": 12.0, "urge_time": 26.0, "blur": 1.0, "wake": 1.0, "points": 1.0, "ability_cd": 1.0,
		"speed": 1.0, "patience": 1.0, "loud": 1.0, "voice_cost": 3, "voice_cd": 1.0}
	m.wake *= float(profile.get("wake", 1.0))
	m.blur *= float(profile.get("blur", 1.0))
	m.speed = float(profile.get("speed", 1.0))
	m.patience = float(profile.get("patience", 1.0))
	var D: Dictionary = DETECTORS[det_type]
	m.points *= float(D.points)
	m.wake *= float(D.wake)
	m.blur *= float(D.blur)
	m.loud = float(D.loud)
	if D.get("voice", false):
		m.voice_cost = 0
		m.voice_cd = 0.5
	return m


func load_house(i: int) -> void:
	var def: Dictionary = Houses.LIST[i]
	var rows: int = def.map.size()
	var cols: int = def.map[0].length()
	var grid = PackedByteArray()
	grid.resize(cols * rows)
	for y in rows:
		for x in cols:
			grid[y * cols + x] = 0 if def.map[y][x] == "#" else 1
	for f in def.furn:
		if NOBLOCK.has(f[0]):
			continue
		for dy in int(f[4]):
			for dx in int(f[3]):
				grid[(int(f[2]) + dy) * cols + int(f[1]) + dx] = 0
	H = {"def": def, "i": i, "cols": cols, "rows": rows, "grid": grid}
	pet_kind = def.pet
	H.bed = Vector2i(def.bed[0], def.bed[1])
	H.bed_dist = bfs(def.bed[0], def.bed[1])
	H.pet_dist = bfs(def.pet_home[0], def.pet_home[1])
	H.sleep = Vector3(def.sleep[0], def.sleep[1], def.sleep[2])
	H.lamp_pos = Vector3.ZERO
	var spots = []
	for s in def.spots:
		var bd: int = H.bed_dist[int(s[1]) * cols + int(s[0])]
		spots.append({"x": s[0], "y": s[1], "room": s[2], "dist": bfs(s[0], s[1]), "mult": 2.0 if bd <= 6 else (1.5 if bd <= 16 else 1.0)})
	H.spots = spots
	if not sim:
		_build_world()


func _idle_cast() -> void:
	dets = []
	for s in H.spots:
		dets.append({"susp": 0.0, "cleared": false})
	man = {"x": float(H.bed.x), "y": float(H.bed.y), "mv": false, "nx": 0, "ny": 0, "state": "asleep", "wake": 0.0, "patience": 0.0, "target": -1,
		"timer": 0.0, "anger": 0, "slept_at": -99.0, "dir": PI / 2, "bubble": "", "bubble_t": 0.0, "walked": 0.0, "snore_t": 1.0}
	pet = {"x": float(H.def.pet_home[0]), "y": float(H.def.pet_home[1]), "mv": false, "nx": 0, "ny": 0, "state": "sleep", "target": -1, "timer": 0.0,
		"dir": PI / 2, "bark_t": 0.0}
	if pet_kind == "none":
		pet.state = "away"


func new_run(i: int = -1) -> void:
	if i >= 0:
		load_house(i)
	if mode == "story":
		var c: Dictionary = CHAPTERS[chapter]
		profile = PROFILES[c.profile]
		pet_kind = c.pet
	else:
		profile = PROFILES[0] if sim else PROFILES[randi() % PROFILES.size()]
		pet_kind = H.def.pet
	night = 1
	score = 0
	was_found = false
	mods = _fresh_mods()
	unlock_snap = _unlocked_list()
	if not sim:
		_rebuild_cast()
		sfx.start_hum(wpos(H.cols * 0.3, 2, 1.0))
	to_pick()


func to_pick() -> void:
	phase = "pick"
	me = -1
	time = 0.0
	_clear_floats()
	_idle_cast()
	battery = roundi(mods.battery)
	urge = 0.0
	chirp_cd = 0.0
	throw_cd = 0.0
	alarm_used = false
	hold_cd = 0.0
	voice_cd = 0.0
	hold = 0.0
	flash = 0.0
	last_src = -1
	rec = []
	pending = {}
	clip = {}
	cam_mode = "house"
	focus_until = -1.0
	caught_t = 0.0
	if not sim:
		battery_node.visible = false
		_style_detectors()
		overlay.hide()
		banner_lbl.text = "%s NIGHT.  Tonight: %s. %s\nClick any smoke detector to pick your ceiling. Spots nearer the bed pay more, and are heard better." % [DAYS[night - 1], String(profile.name).capitalize(), profile.blurb]
		banner.show()


func start_night(i: int) -> void:
	me = i
	if not sim:
		_style_detectors()
	phase = "play"
	if not sim:
		banner.hide()
		overlay.hide()


func _save_best() -> void:
	if score > int(best.get(H.i, 0)):
		best[H.i] = score


func end_night(found: bool) -> void:
	if found:
		was_found = true
		if not sim:
			mark(6, "BUSTED", wpos(man.x, man.y, 1.2))
			_record(1.0, true)
			_commit()
			phase = "caught"
			caught_t = 0.0
			caught_stage = 0
			banner.hide()
			focus_on(wpos(man.x, man.y, 1.4), 3.0, 0.55)
			return
		_finish_found()
		return
	if not sim:
		_record(1.0, true)
		_commit()
	if night >= nights_total():
		phase = "over"
		_save_best()
		var won = mode == "story" and score >= int(CHAPTERS[chapter].goal)
		if won:
			save.story = maxi(int(save.story), chapter + 1)
		var unlocked = _bank_score()
		if mode == "story":
			_story_week_done(won, unlocked)
		else:
			var body = ["You chirped through the whole work week. The homeowner has moved into a hotel.", "Final score: %d" % score]
			body.append_array(unlocked)
			show_card("SATURDAY.", true, body, _end_buttons([["ANOTHER WEEK", "A new homeowner moves in.", func(): new_run()]]))
		return
	phase = "upgrade"
	var pool = UPGRADES.duplicate()
	pool.shuffle()
	offers = pool.slice(0, 3)
	var btns = []
	for u in offers:
		btns.append([u.name, u.desc, take_upgrade.bind(u)])
	if not clip.is_empty():
		btns.append(["WATCH REPLAY", clip.label, _start_replay])
	show_card("Survived %s." % DAYS[night - 1].to_lower(), false, ["The homeowner buys fresh batteries for every detector except, somehow, you. Pick one:"], btns)


func _finish_found() -> void:
	phase = "over"
	_save_best()
	var unlocked = _bank_score()
	var body = ["The homeowner pulled your battery on %s night at %s. You are in a drawer now." % [DAYS[night - 1].to_lower(), clock()], "Final score: %d" % score]
	body.append_array(unlocked)
	var again = ["TRY THE CHAPTER AGAIN", CHAPTERS[chapter].name, _start_chapter] if mode == "story" else ["CHIRP AGAIN", "Same house, a new homeowner.", func(): new_run()]
	show_card("FOUND.", true, body, _end_buttons([again]))


func _story_week_done(won: bool, unlocked: Array) -> void:
	var c: Dictionary = CHAPTERS[chapter]
	if not won:
		show_card("NOT ENOUGH CHAOS.", true, ["You survived the week but scored only %d of the %d needed. Nobody will remember this week." % [score, c.goal]],
			_end_buttons([["TRY AGAIN", c.name, _start_chapter]]))
		return
	var body = ["Score %d, goal %d." % [score, c.goal]]
	body.append_array(unlocked)
	if chapter + 1 < CHAPTERS.size():
		show_card("CHAPTER COMPLETE.", true, body, _end_buttons([["NEXT CHAPTER", CHAPTERS[chapter + 1].name, _pick_detector.bind("story", chapter + 1)]]))
	else:
		body.push_front("Twelve months. They never found you. You are now, technically, the oldest working smoke detector in the county.")
		show_card("ONE YEAR.", true, body, _end_buttons([]))


func _end_buttons(first: Array) -> Array:
	var btns = first.duplicate()
	if not clip.is_empty():
		btns.append(["WATCH REPLAY", clip.label, _start_replay])
	btns.append(["MAIN MENU", "", title_card])
	return btns


func take_upgrade(u: Dictionary) -> void:
	if u.has("add"):
		mods[u.k] += u.add
	if u.has("mul"):
		mods[u.k] *= u.mul
	if u.has("k2"):
		mods[u.k2] *= u.mul2
	night += 1
	to_pick()


func clock() -> String:
	var m = 60 + int(time / NIGHT_LEN * 300.0)
	@warning_ignore("integer_division")
	return "%d:%02d AM" % [m / 60, m % 60]


func title_card() -> void:
	phase = "title"
	cam_mode = "house"
	focus_until = -1.0
	var st = int(save.story)
	var story_sub = "All five chapters done. Replay any of them."
	if st < CHAPTERS.size():
		story_sub = "Chapter %d of %d: %s" % [st + 1, CHAPTERS.size(), CHAPTERS[st].name]
	show_card("CHIRP", true, ["You are a smoke detector with a dying battery. It is 1 a.m. Your only joy is the chirp.",
		"Chirp to score. The homeowner wakes, hunts by ear, and pulls the battery from whichever detector they blame. Riskier chirps pay more. If you hold it in too long, you chirp anyway.",
		"Lifetime score %d.  Detectors unlocked: %d of %d." % [int(save.total), _unlocked_list().count(true), DETECTORS.size()]],
		[["STORY MODE", story_sub, story_menu], ["FREE PLAY", "Any house, a different homeowner every week.", free_menu]])


func story_menu() -> void:
	var btns = []
	for i in CHAPTERS.size():
		var c: Dictionary = CHAPTERS[i]
		var P: Dictionary = PROFILES[c.profile]
		var locked = i > int(save.story)
		var sub = "%s, %s. Goal %d over %d nights." % [String(Houses.LIST[c.house].name).capitalize(), String(P.name).capitalize(), c.goal, c.nights]
		if locked:
			sub = "Locked: finish the chapter before it."
		btns.append([("DONE   " if int(save.story) > i else "") + c.name, sub, _pick_detector.bind("story", i), locked])
	btns.append(["BACK", "", title_card])
	show_card("Story", false, ["One house, one year, one dying battery. Finish each chapter's week with enough points to open the next."], btns)


func free_menu() -> void:
	var btns = []
	for i in Houses.LIST.size():
		btns.append([Houses.LIST[i].name, Houses.LIST[i].blurb, _pick_detector.bind("free", i)])
	btns.append(["BACK", "", title_card])
	show_card("Free play", false, ["Pick a house. The homeowner changes every week."], btns)


func _pick_detector(m: String, i: int) -> void:
	if _unlocked_list().count(true) <= 1:
		_begin(m, i, 0)
		return
	var btns = []
	for d in DETECTORS.size():
		var D: Dictionary = DETECTORS[d]
		var ok = det_unlocked(d)
		var sub = String(D.desc)
		if not ok:
			sub = "Locked: score %d in total to unlock (you have %d)%s." % [D.need, int(save.total), ", or finish story mode" if D.get("story", false) else ""]
		btns.append([String(D.name) + ("   (last used)" if d == det_type else ""), sub, _begin.bind(m, i, d), not ok])
	btns.append(["BACK", "", story_menu if m == "story" else free_menu])
	show_card("Choose your detector", false, ["Lifetime score: %d" % int(save.total)], btns)


func _begin(m: String, i: int, d: int) -> void:
	mode = m
	det_type = d
	_save_game()
	if m == "story":
		chapter = i
		var c: Dictionary = CHAPTERS[i]
		var P: Dictionary = PROFILES[c.profile]
		show_card(c.name, false, [c.text, "Homeowner: %s. %s" % [String(P.name).capitalize(), P.blurb],
			"Pet: %s.   Goal: survive %d nights and score %d." % ["none" if c.pet == "none" else "a " + c.pet, c.nights, c.goal]],
			[["START THE WEEK", String(Houses.LIST[c.house].name).capitalize(), _start_chapter], ["BACK", "", story_menu]])
	else:
		new_run(i)


func _start_chapter() -> void:
	mode = "story"
	new_run(CHAPTERS[chapter].house)


func nights_total() -> int:
	return int(CHAPTERS[chapter].nights) if mode == "story" else WEEK


func det_unlocked(i: int) -> bool:
	var D: Dictionary = DETECTORS[i]
	if int(save.total) >= int(D.need):
		return true
	return D.get("story", false) and int(save.story) >= CHAPTERS.size()


func _unlocked_list() -> Array:
	var a = []
	for i in DETECTORS.size():
		a.append(det_unlocked(i))
	return a


func _bank_score() -> Array:
	save.total = int(save.total) + score
	var now = _unlocked_list()
	var lines = []
	for i in now.size():
		if now[i] and (i >= unlock_snap.size() or not unlock_snap[i]):
			lines.append("UNLOCKED: %s. %s" % [DETECTORS[i].name, DETECTORS[i].desc])
	unlock_snap = now
	_save_game()
	return lines


func _load_game() -> void:
	var cf = ConfigFile.new()
	if cf.load("user://save.cfg") == OK:
		for k in save.keys():
			save[k] = cf.get_value("save", k, save[k])
	best = save.best
	det_type = clampi(int(save.det), 0, DETECTORS.size() - 1)
	if not det_unlocked(det_type):
		det_type = 0


func _save_game() -> void:
	if no_save:
		return
	save.best = best
	save.det = det_type
	var cf = ConfigFile.new()
	for k in save.keys():
		cf.set_value("save", k, save[k])
	cf.save("user://save.cfg")


func _has_shot(args: PackedStringArray) -> bool:
	for a in args:
		if a.begins_with("--shot="):
			return true
	return false


# ====================================================================== homeowner
func say(key: String) -> void:
	var a: Array = LINES[key]
	man.bubble = a[randi() % a.size()]
	man.bubble_t = 2.4
	if not sim:
		if sfx.has_rec("grumble"):
			sfx.play("grumble", wpos(man.x, man.y, 1.5), -10.0)
		else:
			for i in 2 + randi() % 4:
				sfx.play("grumble", wpos(man.x, man.y, 1.5), -12.0, randf_range(0.85, 1.35), i * 0.12)


func patience_max() -> float:
	return (10.0 + 2.0 * night) * float(mods.get("patience", 1.0))


func threshold() -> float:
	return maxf(0.7, 1.25 - 0.06 * (night - 1))


func accumulate(src: int, amount: float) -> int:
	var hd: float = maxf(0.0, H.spots[src].dist[tile_of(man)])
	var sigma: float = (4.5 + 0.6 * hd) * mods.blur * maxf(0.5, 1.0 - 0.1 * (night - 1))
	var w = []
	var sum = 0.0
	var heard = -1
	var hw = 0.0
	for i in H.spots.size():
		if dets[i].cleared:
			w.append(0.0)
			continue
		var d: float = H.spots[src].dist[spot_tile(i)]
		var v: float = exp(-d * d / (2.0 * sigma * sigma)) * randf_range(0.7, 1.3)
		w.append(v)
		sum += v
		if v > hw:
			hw = v
			heard = i
	if sum > 0.0:
		for i in w.size():
			dets[i].susp += w[i] / sum * amount
	return heard


func wake_up(key: String) -> void:
	man.state = "hunting"
	man.patience = patience_max()
	man.wake = 0.0
	say(key)
	if not sim:
		sfx.play("click", wpos(man.x, man.y, 1.0), -10.0)


func hear(src: int, loud: float) -> void:
	var hd: float = maxf(0.0, H.spots[src].dist[tile_of(man)])
	match man.state:
		"asleep":
			var fresh = 1.5 if time - man.slept_at < 4.0 else 1.0
			man.wake += 0.6 * mods.wake * (1.0 + 0.15 * man.anger) * fresh * minf(loud, 1.5) / (1.0 + hd / 6.0)
			if man.wake >= 1.0:
				wake_up("wake")
				accumulate(src, 0.5 * loud)
		"dozing", "returning":
			var was: String = man.state
			man.state = "hunting"
			man.patience = patience_max()
			say("doze" if was == "dozing" else "hear")
			accumulate(src, loud)
		"stunned":
			accumulate(src, 0.3 * loud)
		_:
			man.patience = patience_max()
			var heard = accumulate(src, loud)
			if man.state == "inspecting" and heard != man.target:
				dets[man.target].susp *= 0.5
				man.state = "hunting"
				say("doubt")
			elif man.state == "hunting" and randf() < 0.5:
				say("hear")


func step_to(o: Dictionary, dist: PackedInt32Array, speed: float, dt: float, stop_at: int) -> bool:
	var budget = speed * dt
	var guard = 0
	var cols: int = H.cols
	while budget > 0.0 and guard < 20:
		guard += 1
		if not o.mv or (is_equal_approx(o.x, o.nx) and is_equal_approx(o.y, o.ny)):
			var tx = roundi(o.x)
			var ty = roundi(o.y)
			var cur = dist[ty * cols + tx]
			if cur <= stop_at:
				o.mv = false
				return true
			var bd = cur
			var found = false
			var bx = 0
			var by = 0
			for dir in DIRS:
				var nx: int = tx + dir[0]
				var ny: int = ty + dir[1]
				if not walk(nx, ny):
					continue
				var n = dist[ny * cols + nx]
				if n >= 0 and n < bd:
					bd = n
					bx = nx
					by = ny
					found = true
			if not found:
				o.mv = false
				return true
			o.nx = bx
			o.ny = by
			o.mv = true
		var dx: float = o.nx - o.x
		var dy: float = o.ny - o.y
		var length = sqrt(dx * dx + dy * dy)
		if length > 0.0:
			o.dir = atan2(dy, dx)
		if length <= budget:
			o.x = float(o.nx)
			o.y = float(o.ny)
			budget -= length
			if o.has("walked"):
				o.walked += length
		else:
			o.x += dx / length * budget
			o.y += dy / length * budget
			if o.has("walked"):
				o.walked += budget
			budget = 0.0
	return false


func update_man(dt: float) -> void:
	var speed: float = (3.4 + 0.3 * (night - 1) + 0.2 * man.anger) * float(mods.get("speed", 1.0))
	if man.bubble_t > 0.0:
		man.bubble_t -= dt
	if man.walked >= 0.75:
		man.walked = 0.0
		if not sim:
			sfx.play("step", wpos(man.x, man.y, 0.1), -9.0, randf_range(0.9, 1.1))
			if randf() < 0.1:
				sfx.play("creak", wpos(man.x, man.y, 0.1), -20.0, randf_range(0.8, 1.2))
	match man.state:
		"asleep":
			man.wake = maxf(0.0, man.wake - 0.012 * dt)
			man.snore_t -= dt
			if man.snore_t <= 0.0:
				man.snore_t = 3.6
				if not sim:
					sfx.play("snore_in", wpos(man.x, man.y, 0.7), -14.0)
					sfx.play("snore_out", wpos(man.x, man.y, 0.7), -18.0, 1.0, 1.4)
		"stunned":
			man.timer -= dt
			if man.timer <= 0.0:
				man.state = "hunting"
				man.patience = patience_max()
		"hunting":
			man.patience -= dt
			if man.patience <= 0.0:
				man.state = "returning"
				say("give_up")
				for d in dets:
					d.susp *= 0.5
				return
			var top = -1
			var ts = 0.02
			for i in dets.size():
				if not dets[i].cleared and dets[i].susp > ts:
					ts = dets[i].susp
					top = i
			man.target = top
			if top < 0:
				return
			var arrived = step_to(man, H.spots[top].dist, speed, dt, 1)
			if arrived:
				var p: Dictionary = H.spots[top]
				if int(p.x) != roundi(man.x) or int(p.y) != roundi(man.y):
					man.dir = atan2(p.y - man.y, p.x - man.x)
				if dets[top].susp >= threshold():
					man.state = "inspecting"
					man.timer = 2.6
					say("inspect")
					focus_on(wpos(man.x, man.y, 1.2), 2.4, 0.5)
		"inspecting":
			man.timer -= dt
			if man.timer <= 0.0:
				if man.target == me:
					end_night(true)
					return
				dets[man.target].cleared = true
				dets[man.target].susp = 0.0
				man.anger += 1
				man.state = "hunting"
				man.patience = patience_max()
				say("wrong")
				mark(5, "WRONG DETECTOR", wpos(man.x, man.y, 1.2))
				focus_on(wpos(man.x, man.y, 1.2), 1.6, 0.45)
		"returning":
			if step_to(man, H.bed_dist, speed * 0.8, dt, 0):
				man.state = "dozing"
				man.timer = 4.0
				if not sim:
					sfx.play("click", wpos(man.x, man.y, 1.0), -10.0)
		"dozing":
			man.timer -= dt
			if man.timer <= 0.0:
				man.state = "asleep"
				man.wake = 0.0
				man.slept_at = time
				man.snore_t = 2.0


# ====================================================================== pet
func pet_hears(src: int, sure: bool) -> void:
	var dog: bool = pet_kind == "dog"
	var d: float = maxf(0.0, H.spots[src].dist[tile_of(pet)])
	var chance = 1.0 if sure else clampf(1.25 - d / 22.0, 0.15, 1.0) * (1.0 if dog else 0.6)
	if pet.state == "cower" or pet.state == "away" or randf() > chance:
		return
	pet.state = "go"
	pet.target = src


func update_pet(dt: float) -> void:
	var dog: bool = pet_kind == "dog"
	match pet.state:
		"go":
			if dets[pet.target].cleared and pet.target != me:
				pet.state = "home"
				return
			if step_to(pet, H.spots[pet.target].dist, 5.2 if dog else 4.2, dt, 1):
				pet.state = "sit"
				pet.timer = 8.0 if dog else 6.0
				pet.bark_t = 0.2
				var s: Dictionary = H.spots[pet.target]
				if int(s.x) != roundi(pet.x) or int(s.y) != roundi(pet.y):
					pet.dir = atan2(s.y - pet.y, s.x - pet.x)
		"sit":
			pet.timer -= dt
			pet.bark_t -= dt
			if pet.bark_t <= 0.0:
				pet.bark_t = 2.6 if dog else 99.0
				if dog and pet.timer > 7.0:
					focus_on(wpos(pet.x, pet.y, 0.4), 1.6, 0.4)
				if dog:
					if not sim:
						sfx.play("bark", wpos(pet.x, pet.y, 0.4), -5.0)
						sfx.play("bark", wpos(pet.x, pet.y, 0.4), -5.0, 1.05, 0.22)
					add_float(pet.x, pet.y, "WOOF", false, 1.1)
					if man.state == "asleep":
						man.wake += 0.4 * mods.wake
						if man.wake >= 1.0:
							wake_up("pet")
							mark(2, "THE DOG DID IT", wpos(pet.x, pet.y, 0.5))
					elif man.state == "dozing":
						man.timer = 4.0
				else:
					if not sim:
						sfx.play("meow", wpos(pet.x, pet.y, 0.3), -10.0)
					add_float(pet.x, pet.y, "MEOW", false, 0.9)
			if (man.state == "hunting" or man.state == "inspecting") and not dets[pet.target].cleared:
				dets[pet.target].susp += (0.04 if dog else 0.03) * dt
			if pet.timer <= 0.0:
				pet.state = "home"
		"cower":
			pet.timer -= dt
			if pet.timer <= 0.0:
				pet.state = "home"
		"home":
			if step_to(pet, H.pet_dist, 2.6, dt, 0):
				pet.state = "sleep"


# ====================================================================== chirping and abilities
func multiplier() -> Array:
	if man.state == "inspecting" and man.target != me:
		return [6.0, "WRONG ONE, PAL"]
	if man.state == "stunned":
		return [3.0, "EARS RINGING"]
	if man.state == "hunting" or man.state == "inspecting":
		var d: int = H.spots[me].dist[tile_of(man)]
		return [5.0, "RIGHT UNDER THEIR NOSE"] if d <= 5 else [2.0, "AWAKE"]
	if man.state == "returning":
		return [3.0, "BACK TO BED? NO."]
	if man.state == "dozing":
		return [4.0, "ALMOST ASLEEP"]
	if time - man.slept_at < 4.0:
		return [4.0, "JUST DRIFTED OFF"]
	return [1.0, ""]


func do_chirp(src: int) -> void:
	if phase != "play" or chirp_cd > 0.0 or src < 0:
		return
	var thrown = src != me
	if thrown and (throw_cd > 0.0 or dets[src].cleared or battery < 2):
		return
	var m = multiplier()
	var pts = roundi(10.0 * m[0] * H.spots[me].mult * mods.points * (0.5 if thrown else 1.0))
	score += pts
	battery -= 2 if thrown else 1
	chirp_cd = 1.2
	urge = 0.0
	if thrown:
		throw_cd = mods.throw_cd
	var p: Dictionary = H.spots[src]
	ring(src)
	last_src = src
	last_t = t
	add_float(p.x, p.y, "+%d %s" % [pts, m[1]], m[0] >= 4.0)
	if m[0] >= 5.0:
		mark(int(m[0]) - 2, m[1], wpos(H.spots[me].x, H.spots[me].y, 1.2))
		focus_on(wpos(H.spots[me].x, H.spots[me].y, 1.0), 1.3, 0.35)
	if not sim:
		sfx.play("chirp", wpos(p.x, p.y, DET_Y), -8.0 if thrown else -4.0, 0.9 if thrown else 1.0)
	hear(src, (THROW_LOUD if thrown else 1.0) * float(mods.get("loud", 1.0)))
	pet_hears(src, false)
	if phase == "play" and battery <= 0:
		end_night(false)


func false_alarm() -> void:
	if phase != "play" or alarm_used or battery < 5:
		return
	alarm_used = true
	battery -= 5
	flash = 3.0
	urge = 0.0
	chirp_cd = 3.0
	var live = dets.filter(func(d): return not d.cleared)
	var mean = 0.0
	for d in live:
		mean += d.susp
	mean /= maxf(1.0, live.size())
	for d in live:
		d.susp = mean * 0.8
	man.state = "stunned"
	man.timer = 5.0
	man.anger += 1
	man.wake = 0.0
	man.mv = false
	man.x = float(roundi(man.x))
	man.y = float(roundi(man.y))
	say("alarm")
	mark(3, "EVERYBODY UP", wpos(H.cols / 2.0, H.rows / 2.0, 1.0))
	pet.state = "cower"
	pet.timer = 6.0
	var pts = roundi(100.0 * H.spots[me].mult * mods.points)
	score += pts
	for i in dets.size():
		if not dets[i].cleared:
			ring(i)
	add_float(H.spots[me].x, H.spots[me].y, "+%d EVERYBODY UP" % pts, true)
	if not sim and sfx.has_rec("beep"):
		sfx.play("beep", wpos(H.cols / 2.0, H.rows / 2.0, DET_Y), -2.0)
	elif not sim:
		for i in 9:
			@warning_ignore("integer_division")
			sfx.play("beep", wpos(H.cols / 2.0, H.rows / 2.0, DET_Y), -3.0, 1.0, i * 0.2 + (i / 3) * 0.3)
	if battery <= 0:
		end_night(false)


func hold_breath() -> void:
	if phase != "play" or hold_cd > 0.0:
		return
	hold_cd = 30.0 * mods.ability_cd
	hold = 5.0
	chirp_cd = 5.0
	urge = 0.0
	dets[me].susp *= 0.5
	add_float(H.spots[me].x, H.spots[me].y, ". . .", false)


func voice_decoy() -> void:
	if phase != "play" or voice_cd > 0.0 or battery < int(mods.voice_cost):
		return
	var far = -1
	var fd = -1
	for i in dets.size():
		if i == me or dets[i].cleared:
			continue
		var dd: int = H.spots[me].dist[spot_tile(i)]
		if dd > fd:
			fd = dd
			far = i
	if far < 0:
		return
	voice_cd = 40.0 * mods.ability_cd * float(mods.voice_cd)
	battery -= int(mods.voice_cost)
	var pts = roundi(5.0 * multiplier()[0] * H.spots[me].mult * mods.points)
	score += pts
	var p: Dictionary = H.spots[far]
	ring(far)
	add_float(p.x, p.y, "\"LOW BATTERY\" +%d" % pts, false)
	if not sim:
		sfx.play("ding", wpos(p.x, p.y, DET_Y), -4.0)
		sfx.play("ding", wpos(p.x, p.y, DET_Y), -4.0, 0.75, 0.22)
		sfx.say("Low battery")
	hear(far, 2.5)
	pet_hears(far, true)
	if phase == "play" and battery <= 0:
		end_night(false)


func update(dt: float) -> void:
	t += dt
	for f in floats:
		f.t += dt
	var keep = []
	for f in floats:
		if f.t < 1.7:
			keep.append(f)
		elif f.node != null:
			f.node.queue_free()
	floats = keep
	if phase != "play":
		return
	time += dt
	chirp_cd = maxf(0.0, chirp_cd - dt)
	throw_cd = maxf(0.0, throw_cd - dt)
	hold_cd = maxf(0.0, hold_cd - dt)
	voice_cd = maxf(0.0, voice_cd - dt)
	hold = maxf(0.0, hold - dt)
	flash = maxf(0.0, flash - dt)
	var fade = exp(-FADE * dt)
	for d in dets:
		d.susp *= fade
	if hold <= 0.0:
		urge += dt / mods.urge_time
	if urge >= 1.0:
		chirp_cd = 0.0
		do_chirp(me)
	if phase != "play":
		return
	update_man(dt)
	if phase != "play":
		return
	update_pet(dt)
	if phase == "play":
		_record(dt)
	if phase == "play" and time >= NIGHT_LEN:
		end_night(false)


# ====================================================================== stage: lights, camera, environment
func _build_stage() -> void:
	compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if compat:
		amb_base = 2.6   # the web renderer has no global illumination, so the night-sky fill comes from ambient light instead
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.24, 0.33, 0.62)   # never on screen (the ground fills the view); it is the night-sky light the house interior receives
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.16, 0.22, 0.42)
	env.ambient_light_energy = amb_base
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.3
	env.tonemap_white = 10.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.4
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 2.2
	env.ssil_enabled = true
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.sdfgi_enabled = true
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.2
	env.sdfgi_energy = 1.3
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_length = 110.0
	env.volumetric_fog_detail_spread = 0.8
	env.volumetric_fog_anisotropy = 0.5
	env.volumetric_fog_ambient_inject = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.05
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)

	cam = Camera3D.new()
	cam.fov = 30.0
	add_child(cam)

	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.68, 1.0)
	moon.light_energy = 4.5
	moon.light_indirect_energy = 0.0
	moon.light_volumetric_fog_energy = 2.2
	moon.light_angular_distance = 0.8
	moon.shadow_enabled = true
	moon.shadow_blur = 1.2
	moon.directional_shadow_max_distance = 130.0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(moon)
	moon.look_at_from_position(Vector3.ZERO, Vector3(0.74, -0.38, 0.6), Vector3.UP)

	torch = SpotLight3D.new()
	torch.light_color = Color(1.0, 0.86, 0.66)
	torch.light_energy = 0.0
	torch.spot_range = 17.0
	torch.spot_angle = 27.0
	torch.spot_angle_attenuation = 0.7
	torch.spot_attenuation = 0.35
	torch.shadow_enabled = true
	torch.shadow_blur = 1.5
	torch.light_volumetric_fog_energy = 3.5
	torch.light_indirect_energy = 2.5
	add_child(torch)

	lamp_light = OmniLight3D.new()
	lamp_light.light_color = Color(1.0, 0.66, 0.36)
	lamp_light.light_energy = 0.0
	lamp_light.omni_range = 7.0
	lamp_light.shadow_enabled = true
	lamp_light.light_volumetric_fog_energy = 1.2
	lamp_light.light_indirect_energy = 2.0
	add_child(lamp_light)

	flash_light = OmniLight3D.new()
	flash_light.light_color = Color(1.0, 0.2, 0.14)
	flash_light.light_energy = 0.0
	flash_light.omni_range = 6.0
	flash_light.light_volumetric_fog_energy = 2.0
	add_child(flash_light)

	self_light = OmniLight3D.new()
	self_light.light_color = Color(1.0, 0.8, 0.6)
	self_light.light_energy = 0.0
	self_light.omni_range = 2.6
	self_light.light_volumetric_fog_energy = 0.0
	add_child(self_light)


func _fit_camera() -> void:
	if H.is_empty() or cam == null:
		return
	var vp = get_viewport().get_visible_rect().size
	var aspect = vp.x / maxf(1.0, vp.y)
	var pitch = deg_to_rad(54.0)
	var vf = deg_to_rad(cam.fov)
	var hf = 2.0 * atan(tan(vf / 2.0) * aspect)
	var d_w: float = (H.cols / 2.0 + 1.4) / tan(hf / 2.0)
	var d_h: float = (H.rows / 2.0 * sin(pitch) + 2.9) / tan(vf / 2.0)
	var dist = maxf(d_w, d_h) * 1.03
	var cx: float = H.cols / 2.0
	var cz: float = H.rows / 2.0 + 0.2
	cam_base = Vector3(cx, sin(pitch) * dist, cz + cos(pitch) * dist)
	cam_look = Vector3(cx, 0.4, cz)
	cam_near = dist * 0.15
	cam_far = dist * 3.0
	cam.near = cam_near
	cam.far = cam_far
	cam.position = cam_base
	cam.look_at(cam_look)


# ====================================================================== world building
func _tex(kind: String) -> Array:
	if tex_cache.has(kind):
		return tex_cache[kind]
	var n = 256
	var img = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var hgt = Image.create(n, n, false, Image.FORMAT_RGBA8)
	hgt.fill(Color(0.5, 0.5, 0.5))
	match kind:
		"wood":
			for r in 8:
				var px = -int(randf() * 120.0)
				while px < n:
					var w = int(randf_range(90, 170))
					var x0 = maxi(px, 0)
					var x1 = mini(px + w, n)
					if x1 > x0:
						var c = Color.from_hsv(randf_range(22, 29) / 360.0, randf_range(0.5, 0.62), randf_range(0.3, 0.5))
						img.fill_rect(Rect2i(x0, r * 32, x1 - x0, 32), c)
						var hv = randf_range(0.5, 0.62)
						hgt.fill_rect(Rect2i(x0, r * 32, x1 - x0, 32), Color(hv, hv, hv))
						img.fill_rect(Rect2i(x0, r * 32, 1, 32), c * 0.45)
						hgt.fill_rect(Rect2i(x0, r * 32, 2, 32), Color(0.15, 0.15, 0.15))
						for k in 4:
							var gy = r * 32 + 3 + randi() % 26
							img.fill_rect(Rect2i(x0, gy, x1 - x0, 1), c * randf_range(0.82, 0.93))
					px += w
				img.fill_rect(Rect2i(0, r * 32, n, 1), Color(0.05, 0.03, 0.02))
				hgt.fill_rect(Rect2i(0, r * 32, n, 2), Color(0.15, 0.15, 0.15))
		"tile":
			img.fill(Color(0.16, 0.15, 0.14))
			hgt.fill(Color(0.2, 0.2, 0.2))
			for i in 4:
				for j in 4:
					var c = Color.from_hsv(randf_range(28, 40) / 360.0, randf_range(0.06, 0.12), randf_range(0.5, 0.6))
					img.fill_rect(Rect2i(i * 64 + 2, j * 64 + 2, 60, 60), c)
					hgt.fill_rect(Rect2i(i * 64 + 3, j * 64 + 3, 58, 58), Color(0.6, 0.6, 0.6))
		_:
			var base = Color(0.2, 0.215, 0.29) if kind == "carpet" else (Color(0.36, 0.375, 0.39) if kind == "concrete" else Color(0.8, 0.77, 0.71))
			img.fill(base)
			for i in 9000:
				var x = randi() % n
				var y = randi() % n
				var k = randf_range(0.82, 1.16)
				img.set_pixel(x, y, Color(base.r * k, base.g * k, base.b * k))
				var hv = randf_range(0.35, 0.65)
				hgt.set_pixel(x, y, Color(hv, hv, hv))
	img.generate_mipmaps()
	hgt.bump_map_to_normal_map(5.0 if kind == "wood" or kind == "tile" else 2.0)
	hgt.generate_mipmaps()
	var pair = [ImageTexture.create_from_image(img), ImageTexture.create_from_image(hgt)]
	tex_cache[kind] = pair
	return pair


func _floor_mat(kind: String, w: float, h: float) -> StandardMaterial3D:
	var pair = _tex(kind)
	var m = StandardMaterial3D.new()
	m.albedo_texture = pair[0]
	m.normal_enabled = true
	m.normal_texture = pair[1]
	m.normal_scale = 0.8
	m.roughness = 0.2 if kind == "tile" else (0.38 if kind == "wood" else 0.97)
	var div = 3.2 if kind == "wood" else (2.4 if kind == "tile" else 3.0)
	m.uv1_scale = Vector3(w / div, h / div, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _flat(w: float, h: float, m: Material, x: float, y: float, z: float) -> void:
	var mi = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(w, h)
	mi.mesh = pm
	mi.material_override = m
	mi.position = Vector3(x, y, z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	house_root.add_child(mi)


func _slab(x: float, z: float, w: float, d: float, y0: float, y1: float, m: Material, mode: int) -> void:
	var mi = MeshInstance3D.new()
	mi.mesh = Models.rbox_mesh(1.0, 1.0, 1.0, 0.0)
	mi.material_override = m
	mi.position = Vector3(x, (y0 + y1) / 2.0, z)
	mi.scale = Vector3(w, y1 - y0, d)
	mi.cast_shadow = mode
	if mode == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	house_root.add_child(mi)


func _omni(pos: Vector3, c: Color, energy: float, rng: float) -> void:
	var l = OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rng
	l.position = pos
	l.light_volumetric_fog_energy = 0.6
	house_root.add_child(l)


func _build_world() -> void:
	if house_root != null:
		house_root.queue_free()
	house_root = Node3D.new()
	add_child(house_root)
	det_nodes = []
	doors = []
	rings = []
	lamp_shade = null
	var def: Dictionary = H.def
	var cols: int = H.cols
	var rows: int = H.rows
	var map: Array = def.map
	var is_w = func(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < cols and y < rows and (map[y][x] == "#" or map[y][x] == "+")
	var SH_ON = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var SH_OFF = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var SH_ONLY = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

	# floors: wood everywhere, room finishes laid over it out to the wall centre lines
	_flat(cols - 1 + TH, rows - 1 + TH, _floor_mat("wood", cols, rows), cols / 2.0, 0.0, rows / 2.0)
	var ri = 0
	for r in def.rooms:
		var w: float = r[3] - r[1] + 2
		var h: float = r[4] - r[2] + 2
		_flat(w, h, _floor_mat(r[5], w, h), (r[1] + r[3] + 1) / 2.0, 0.012 + ri * 0.002, (r[2] + r[4] + 1) / 2.0)
		ri += 1
	var gm = StandardMaterial3D.new()
	gm.albedo_color = Color(0.012, 0.014, 0.02)
	gm.roughness = 1.0
	_flat(cols + 200.0, rows + 200.0, gm, cols / 2.0, -0.03, rows / 2.0)

	# windows: in the far wall and the left wall, where moonlight comes from
	var win = {}
	for x in range(2, cols - 1, 4):
		if map[1][x] != "#":
			win[Vector2i(x, 0)] = true
	for y in range(2, rows - 1, 4):
		if map[y][1] != "#":
			win[Vector2i(0, y)] = true

	# thin walls: a post per wall tile plus an arm toward each neighbouring wall or door.
	# Drawn low so you can see in; an unseen upper part and roof still cast shadows.
	var wall_m = StandardMaterial3D.new()
	wall_m.albedo_color = Color(0.8, 0.77, 0.71)
	wall_m.roughness = 0.93
	var cap_m = StandardMaterial3D.new()
	cap_m.albedo_color = Color(0.02, 0.022, 0.03)
	cap_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for y in rows:
		for x in cols:
			if map[y][x] != "#":
				continue
			var segs = [[x + 0.5, y + 0.5, TH, TH]]
			if is_w.call(x + 1, y):
				segs.append([x + 0.75, y + 0.5, 0.5, TH])
			if is_w.call(x - 1, y):
				segs.append([x + 0.25, y + 0.5, 0.5, TH])
			if is_w.call(x, y + 1):
				segs.append([x + 0.5, y + 0.75, TH, 0.5])
			if is_w.call(x, y - 1):
				segs.append([x + 0.5, y + 0.25, TH, 0.5])
			var bands = [[0.0, WH, false], [WH, CEIL, true]]
			var top = WH
			if win.has(Vector2i(x, y)):
				bands = [[0.0, 0.36, false], [1.12, WH, false], [WH, CEIL, true]]
			elif y == rows - 1:
				bands = [[0.0, 0.3, false], [0.3, CEIL, true]]
				top = 0.3
			for s in segs:
				for b in bands:
					_slab(s[0], s[1], s[2], s[3], b[0], b[1], wall_m, SH_ONLY if b[2] else SH_ON)
				_slab(s[0], s[1], s[2] + 0.012, s[3] + 0.012, top, top + 0.012, cap_m, SH_OFF)
	_slab(cols / 2.0, rows / 2.0, cols + 0.6, rows + 0.6, CEIL, CEIL + 0.12, wall_m, SH_ONLY)

	# window frames and glass
	var frame_m = Models.M(0xe6e2d8, 0.6)
	var glass_m = StandardMaterial3D.new()
	glass_m.albedo_color = Color(0.5, 0.65, 1.0, 0.18)
	glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_m.roughness = 0.05
	glass_m.emission_enabled = true
	glass_m.emission = Color(0.35, 0.5, 1.0)
	glass_m.emission_energy_multiplier = 0.5
	for k in win.keys():
		var along_x: bool = k.y == 0
		var c = Vector3(k.x + 0.5, 0.74, k.y + 0.5)
		var wide = Vector3(1.0, 0.0, 0.0) if along_x else Vector3(0.0, 0.0, 1.0)
		var thin = Vector3(0.0, 0.0, 1.0) if along_x else Vector3(1.0, 0.0, 0.0)
		var parts = [[Vector3.ZERO, 1.0, 0.76, 0.02, glass_m], [Vector3(0, -0.37, 0), 1.0, 0.05, TH + 0.08, frame_m], [Vector3(0, 0.37, 0), 1.0, 0.04, TH + 0.04, frame_m],
			[Vector3.ZERO, 0.035, 0.76, 0.05, frame_m], [Vector3.ZERO, 1.0, 0.03, 0.05, frame_m]]
		for p in parts:
			var mi = MeshInstance3D.new()
			var size: Vector3 = wide * p[1] + Vector3(0, p[2], 0) + thin * p[3]
			mi.mesh = Models.rbox_mesh(size.x, size.y, size.z, 0.0)
			mi.material_override = p[4]
			mi.position = c + p[0]
			mi.cast_shadow = SH_OFF if p[4] == glass_m else SH_ON
			house_root.add_child(mi)

	# haze only inside the house, so the torch and the moonlight through the windows show as beams
	# (the web renderer has no volumetric fog, so it gets none)
	if not compat:
		var fog = FogVolume.new()
		fog.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
		fog.size = Vector3(cols - 1, CEIL, rows - 1)
		fog.position = Vector3(cols / 2.0, CEIL / 2.0, rows / 2.0)
		var fmat = FogMaterial.new()
		fmat.density = 0.06
		fmat.albedo = Color(0.85, 0.9, 1.0)
		fmat.edge_fade = 0.3
		fog.material = fmat
		house_root.add_child(fog)

	# doors
	var door_m = Models.M(0x7a5a3c, 0.5)
	var knob_m = Models.M(0xc9a25a, 0.3, 0.7)
	for y in rows:
		for x in cols:
			if map[y][x] != "+":
				continue
			var along_x: bool = map[y][x - 1] == "#" and map[y][x + 1] == "#"
			var piv = Node3D.new()
			if along_x:
				piv.position = Vector3(x + 0.02, 0, y + 0.5)
				Models.B(piv, 0.94, WH - 0.04, 0.07, door_m, 0.48, WH / 2, 0, 0.015)
				Models.Sp(piv, 0.035, knob_m, 0.84, 0.62, 0.06)
			else:
				piv.position = Vector3(x + 0.5, 0, y + 0.02)
				Models.B(piv, 0.07, WH - 0.04, 0.94, door_m, 0, WH / 2, 0.48, 0.015)
				Models.Sp(piv, 0.035, knob_m, 0.06, 0.62, 0.84)
			house_root.add_child(piv)
			doors.append({"piv": piv, "x": x, "y": y, "open": 0.0, "want": false})

	# furniture, pushed back against any wall it stands beside, and the small lights that stay on at night
	var nudge_d = 0.5 - TH / 2.0 - 0.03
	var bed_done = false
	var seen = {}
	for f in def.furn:
		var type: String = f[0]
		var fx: int = f[1]
		var fy: int = f[2]
		var fw: int = f[3]
		var fh: int = f[4]
		var o: Dictionary = f[5]
		var nx = 0.0
		var nz = 0.0
		if not NOBLOCK.has(type):
			var l = true
			var r = true
			var tt = true
			var b = true
			for j in fh:
				if map[fy + j][fx - 1] != "#":
					l = false
				if map[fy + j][fx + fw] != "#":
					r = false
			for i in fw:
				if map[fy - 1][fx + i] != "#":
					tt = false
				if map[fy + fh][fx + i] != "#":
					b = false
			nx = -nudge_d if (l and not r) else (nudge_d if (r and not l) else 0.0)
			nz = -nudge_d if (tt and not b) else (nudge_d if (b and not tt) else 0.0)
		var cx = fx + fw / 2.0 + nx
		var cz = fy + fh / 2.0 + nz
		var g: Node3D = Models.build(type, fw, fh, o)
		g.position = Vector3(cx, 0, cz)
		g.rotation.y = o.get("r", 0.0)
		house_root.add_child(g)
		if g.has_meta("lamp_shade"):
			lamp_shade = g.get_meta("lamp_shade")
			H.lamp_pos = Vector3(cx, 1.0, cz)
		if type == "bed" and not bed_done:
			bed_done = true
			H.sleep = Vector3(def.sleep[0] + nx, def.sleep[1] + nz, def.sleep[2])
		if seen.has(type):
			continue
		seen[type] = true
		var fs = -1.0 if o.has("r") else 1.0
		if type == "desk":
			_omni(Vector3(cx - 0.15 * fs, 1.15, cz + 0.3 * fs), Color(0.35, 0.5, 1.0), 1.4, 4.0)
		elif type == "counter":
			_omni(Vector3(cx, 1.25, cz + 0.3 * fs), Color(0.3, 1.0, 0.75), 0.35, 3.0)
			var mi = Models.B(house_root, 0.1, 0.035, 0.012, Models.glow_mat(Color(0.2, 1.0, 0.7), 3.0), cx + fw / 2.0 - 0.6, 0.6, cz + 0.225 * fs, 0.0)
			mi.cast_shadow = SH_OFF
		elif type == "petbed":
			_omni(Vector3(cx + 0.4, 0.35, cz - 0.3), Color(1.0, 0.6, 0.3), 1.3, 4.5)
			Models.B(house_root, 0.08, 0.12, 0.05, Models.glow_mat(Color(1.0, 0.62, 0.3), 4.0), cx + 0.42, 0.22, cz - 0.4, 0.0).cast_shadow = SH_OFF
		elif type == "tv":
			Models.B(house_root, 0.03, 0.03, 0.012, Models.glow_mat(Color(1.0, 0.1, 0.08), 4.0), cx + fw / 2.0 - 0.45, 0.63, cz - 0.215 * fs, 0.0).cast_shadow = SH_OFF
	lamp_light.position = H.lamp_pos

	# detectors, each on a patch of ceiling
	for p in H.spots:
		var g = Node3D.new()
		g.position = Vector3(p.x + 0.5, DET_Y, p.y + 0.5)
		Models.C(g, 0.34, 0.38, 0.05, Models.M(0xd8d4ca, 0.95), 0, 0.075, 0, 28).cast_shadow = SH_OFF
		var lid = Node3D.new()
		lid.position = Vector3(-0.2, 0, 0)
		g.add_child(lid)
		var body = Models.C(lid, 0.22, 0.2, 0.09, Models.M(0xf1f0ec, 0.45), 0.2, 0, 0, 28)
		body.cast_shadow = SH_OFF
		Models.C(lid, 0.12, 0.12, 0.02, Models.M(0xcfcdc6, 0.6), 0.2, -0.05, 0, 20).cast_shadow = SH_OFF
		var led_m = Models.glow_mat(Color(1.0, 0.12, 0.08), 0.2)
		Models.Sp(lid, 0.035, led_m, 0.31, -0.05, 0.09).cast_shadow = SH_OFF
		var halo_m = _ring_mat(C_YOU)
		var halo = _ring_node(0.33, 0.03, halo_m)
		halo.position.y = -0.07
		g.add_child(halo)
		var drop_m = _ring_mat(C_LAMP)
		var drop = _ring_node(0.32, 0.025, drop_m)
		drop.position.y = -DET_Y + 0.05
		g.add_child(drop)
		house_root.add_child(g)
		det_nodes.append({"lid": lid, "led": led_m, "halo": halo_m, "drop": drop_m, "body": body})
	for i in 14:
		var rm = _ring_mat(C_LED)
		var rn = _ring_node(0.95, 0.012, rm)
		rn.visible = false
		house_root.add_child(rn)
		rings.append({"node": rn, "mat": rm, "t": 9.0})

	# cast
	man_m = Models.person()
	man_m.scale = Vector3.ONE * 1.18
	house_root.add_child(man_m)
	pet_m = Models.pet(def.pet)
	house_root.add_child(pet_m)
	stool = Node3D.new()
	Models.C(stool, 0.24, 0.24, 0.05, Models.M(Models.WOOD), 0, 0.42, 0, 16)
	for a in [0.0, 2.1, 4.2]:
		Models.C(stool, 0.025, 0.03, 0.42, Models.M(Models.WOOD), cos(a) * 0.17, 0.21, sin(a) * 0.17, 6)
	stool.visible = false
	house_root.add_child(stool)
	_fit_camera()
	_build_tags()


func _ring_mat(c: Color) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(c.r, c.g, c.b, 0.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _ring_node(radius: float, thick: float, m: Material) -> MeshInstance3D:
	var tm = TorusMesh.new()
	tm.inner_radius = radius - thick
	tm.outer_radius = radius + thick
	tm.rings = 48
	tm.ring_segments = 6
	var mi = MeshInstance3D.new()
	mi.mesh = tm
	mi.material_override = m
	mi.scale = Vector3(1, 0.15, 1)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func ring(i: int) -> void:
	if sim:
		return
	for r in rings:
		if r.t >= 1.2:
			r.t = 0.0
			r.node.position = wpos(H.spots[i].x, H.spots[i].y, DET_Y - 0.05)
			r.node.visible = true
			return


# ====================================================================== per-frame visuals
func _lerp_angle_k(a: float, b: float, k: float) -> float:
	return lerp_angle(a, b, k)


func draw(dt: float) -> void:
	if house_root == null or man.is_empty():
		return
	var k = minf(1.0, dt * 10.0)
	var in_bed: bool = man.state == "asleep" or man.state == "dozing"
	var moving: bool = man.mv and not in_bed and man.state != "inspecting" and man.state != "stunned"
	var sw = sin(t * 11.0) * 0.7 if moving else 0.0
	var leg_l: Node3D = man_m.get_meta("leg_l")
	var leg_r: Node3D = man_m.get_meta("leg_r")
	var arm_l: Node3D = man_m.get_meta("arm_l")
	var arm_r: Node3D = man_m.get_meta("arm_r")
	leg_l.rotation.x = sw
	leg_r.rotation.x = -sw
	arm_l.rotation = Vector3(-sw * 0.7, 0, 0)
	arm_r.rotation = Vector3(0.0 if in_bed else -0.9, 0, 0)
	stool.visible = false
	stool.rotation = Vector3.ZERO
	if in_bed:
		var hz = 1.0 if H.sleep.z != 0.0 else -1.0
		man_m.position = Vector3(H.sleep.x, 0.7 + sin(t * 1.6) * 0.012, H.sleep.y - hz * 1.0)
		man_m.rotation = Vector3(-PI / 2, H.sleep.z, 0)
	else:
		yaw = lerp_angle(yaw, PI / 2 - man.dir, k)
		var lift = 0.0
		if man.state == "inspecting":
			lift = 0.45
			stool.visible = true
			stool.position = wpos(man.x, man.y)
			arm_l.rotation.x = -2.8
			arm_r.rotation.x = -2.8 + sin(t * 14.0) * 0.15
		if man.state == "stunned":
			arm_l.rotation = Vector3(-2.6, 0, -0.5)
			arm_r.rotation = Vector3(-2.6, 0, 0.5)
		man_m.position = wpos(man.x, man.y, lift + (absf(sin(t * 11.0)) * 0.03 if moving else 0.0))
		man_m.rotation = Vector3(0, yaw + (sin(t * 20.0) * 0.12 if man.state == "stunned" else 0.0), 0)
	if phase == "caught":
		var ct = caught_t
		var base = wpos(man.x, man.y, 0.45)
		var side = Vector3(cos(yaw), 0, -sin(yaw))
		if ct < 1.9:
			man_m.rotation.z = sin(ct * 10.0) * 0.12 * minf(1.0, ct)
			if ct >= 1.2:
				arm_r.rotation.x = -2.0
		else:
			var f = clampf((ct - 1.9) / 0.5, 0.0, 1.0)
			f = f * f
			man_m.rotation.z = 1.5 * f
			man_m.position = base.lerp(base - side * 0.7 + Vector3(0, -0.3, 0), f)
			stool.rotation.z = -1.4 * f
			arm_l.rotation = Vector3(-1.5 + sin(ct * 18.0) * 0.8, 0, -0.6)
			arm_r.rotation = Vector3(-1.5 - sin(ct * 18.0) * 0.8, 0, 0.6)
	var fwd = Vector3(sin(yaw), 0, cos(yaw))
	var want = 7.0 if (not in_bed and man.state != "stunned") else 0.0
	torch.light_energy += (want - torch.light_energy) * k
	torch.visible = torch.light_energy > 0.02
	var tp = wpos(man.x, man.y, 1.3 + (0.45 if man.state == "inspecting" else 0.0)) + fwd * 0.32
	var tt = wpos(man.x, man.y, 0.0) + fwd * 6.0
	if man.state == "inspecting" and man.target >= 0:
		tt = wpos(H.spots[man.target].x, H.spots[man.target].y, DET_Y)
	if tp.distance_to(tt) > 0.05:
		var up = Vector3.UP if absf((tt - tp).normalized().y) < 0.95 else Vector3.FORWARD
		torch.look_at_from_position(tp, tt, up)
	self_light.light_energy = torch.light_energy * 0.06
	self_light.position = wpos(man.x, man.y, 1.5) + fwd * 0.5
	var lamp_on = 0.0 if man.state == "asleep" else 1.0
	lamp_light.light_energy += (lamp_on * 3.5 - lamp_light.light_energy) * k
	lamp_light.visible = lamp_light.light_energy > 0.02
	if lamp_shade != null:
		lamp_shade.emission_energy_multiplier = lamp_light.light_energy * 1.6

	# pet
	var p_moving: bool = pet.mv and (pet.state == "go" or pet.state == "home")
	pet_yaw = lerp_angle(pet_yaw, PI / 2 - pet.dir, k)
	pet_m.position = wpos(pet.x, pet.y, absf(sin(t * 16.0)) * 0.05 if p_moving else 0.0)
	pet_m.rotation.y = pet_yaw
	pet_m.visible = pet.state != "away"
	var body: Node3D = pet_m.get_meta("body")
	var tail: Node3D = pet_m.get_meta("tail")
	var lying: bool = pet.state == "sleep" or pet.state == "cower"
	body.scale.y += ((0.55 if lying else 1.0) - body.scale.y) * k
	body.rotation.x += ((-0.45 if pet.state == "sit" else 0.0) - body.rotation.x) * k
	tail.rotation.z = sin(t * 18.0) * 0.6 if (pet.state == "sit" or p_moving) else 0.0

	# doors swing open for whoever is near
	for d in doors:
		var near = false
		if not in_bed and Vector2(man.x - d.x, man.y - d.y).length() < 1.7:
			near = true
		if pet.state != "sleep" and pet.state != "away" and Vector2(pet.x - d.x, pet.y - d.y).length() < 1.3:
			near = true
		if near and not d.want and d.open < 0.05:
			sfx.play("door", wpos(d.x, d.y, 0.8), -22.0, randf_range(0.9, 1.1))
		d.want = near
		d.open += ((1.0 if near else 0.0) - d.open) * minf(1.0, dt * 6.0)
		d.piv.rotation.y = d.open * 1.4

	# detectors, their labels and the flash when one chirps
	var vp = get_viewport().get_visible_rect().size
	var thr = threshold()
	var alarm = flash > 0.0 and sin(t * 30.0) > 0.0
	var flash_i = 0.0
	for i in det_nodes.size():
		var n: Dictionary = det_nodes[i]
		var d: Dictionary = dets[i] if i < dets.size() else {"susp": 0.0, "cleared": false}
		var mine = i == me
		var sp: Dictionary = H.spots[i]
		n.lid.rotation.z += ((-1.2 if d.cleared else 0.0) - n.lid.rotation.z) * k
		var recent = maxf(0.0, 1.0 - (t - last_t) / 0.35) if last_src == i else 0.0
		var lit = 0.03
		if recent > 0.0 or (alarm and not d.cleared):
			lit = 1.0
		elif mine and hold <= 0.0 and sin(t * 2.2) > 0.93:
			lit = 0.7
		if d.cleared:
			lit = 0.0
		n.led.emission_energy_multiplier = lit * 14.0
		if recent > flash_i:
			flash_i = recent
			flash_light.position = wpos(sp.x, sp.y, DET_Y - 0.3)
		n.halo.albedo_color.a = 0.8 if mine else 0.0
		var da = 0.0
		if phase == "pick":
			da = 0.45 + sin(t * 4.0 + i) * 0.25
		elif mine:
			da = 0.4
		n.drop.albedo_color = Color(C_YOU.r, C_YOU.g, C_YOU.b, da) if mine else Color(C_LAMP.r, C_LAMP.g, C_LAMP.b, da)
		var tg: Dictionary = det_tags[i]
		var show_tag = phase == "pick" or phase == "play"
		tg.root.visible = show_tag
		if show_tag:
			var s = cam.unproject_position(wpos(sp.x, sp.y, DET_Y - 0.3))
			tg.root.position = Vector2(s.x - 40.0, s.y + 6.0)
			tg.lbl.text = ("x%s" % str(sp.mult)) if phase == "pick" else ("YOU" if mine else ("DEAD" if d.cleared else ""))
			tg.lbl.add_theme_color_override("font_color", C_YOU if (mine and phase == "play") else C_LAMP)
			var show_bar: bool = phase == "play" and not d.cleared and d.susp > 0.01
			tg.bar.visible = show_bar
			if show_bar:
				var fr = minf(1.0, d.susp / thr)
				tg.fill.anchor_right = fr
				tg.fill.color = C_LED if fr >= 1.0 else C_LAMP
	if flash > 0.0 and me >= 0:
		flash_light.position = Vector3(H.cols / 2.0, 2.2, H.rows / 2.0)
		flash_light.omni_range = 40.0
		flash_light.light_energy = 6.0 if alarm else 0.5
	else:
		flash_light.omni_range = 6.0
		flash_light.light_energy = flash_i * 5.0
	flash_light.visible = flash_light.light_energy > 0.02
	for r in rings:
		if r.t >= 1.2:
			r.node.visible = false
			continue
		r.t += dt
		var s: float = 0.3 + r.t * 7.0
		r.node.scale = Vector3(s, 0.15, s)
		r.mat.albedo_color.a = maxf(0.0, 0.35 * (1.0 - r.t / 1.2))

	# speech, the waking meter and floating score text
	bubble.visible = man.bubble_t > 0.0
	var head = man_m.position + (Vector3(0, 0.7, 0.8) if in_bed else Vector3(0, 2.3, 0))
	if bubble.visible:
		bubble_lbl.text = man.bubble
		var s = cam.unproject_position(head)
		bubble.position = Vector2(clampf(s.x - bubble.size.x / 2.0, 8.0, vp.x - bubble.size.x - 8.0), maxf(70.0, s.y - 34.0))
	wake_tag.visible = phase == "play" and man.state == "asleep" and man.wake > 0.03
	if wake_tag.visible:
		var s = cam.unproject_position(head)
		wake_tag.position = Vector2(s.x - 40.0, s.y - 30.0)
		wake_fill.anchor_right = minf(1.0, man.wake)
	for f in floats:
		if f.node != null:
			var s = cam.unproject_position(f.pos + Vector3(0, f.t * 0.9, 0))
			f.node.position = Vector2(clampf(s.x - f.node.size.x / 2.0, 8.0, vp.x - f.node.size.x - 8.0), maxf(64.0, s.y - 20.0))
			f.node.modulate.a = maxf(0.0, 1.0 - f.t / 1.7)

	# dawn creeps in at the end of the night; the camera drifts very slightly
	var dawn = clampf((time / NIGHT_LEN - 0.82) / 0.18, 0.0, 1.0) if phase == "play" else 0.0
	env.ambient_light_energy = amb_base + dawn * 1.4
	env.ambient_light_color = Color(0.16 + dawn * 0.5, 0.22 + dawn * 0.25, 0.42)
	if cam_mode == "drawer":
		cam.near = 0.05
		cam.far = 30.0
		cam.position = DRAWER + Vector3(0.05, 1.45, 1.0)
		cam.look_at(DRAWER + Vector3(0.0, 0.04, 0.02))
		return
	cam.near = cam_near
	cam.far = cam_far
	var tk = focus_zoom if clock_rt < focus_until else 0.0
	focus_k += (tk - focus_k) * minf(1.0, dt * 2.5)
	var shake = 0.08 if flash > 0.0 else 0.0
	var eye = cam_base.lerp(focus + (cam_base - cam_look) * 0.45, focus_k)
	var look = cam_look.lerp(focus, focus_k)
	cam.position = eye + Vector3(sin(clock_rt * 0.25) * 0.35 * (1.0 - focus_k) + randf_range(-shake, shake), 0, randf_range(-shake, shake))
	cam.look_at(look)


func add_float(tx: float, ty: float, text: String, hot: bool, h: float = DET_Y + 0.3) -> void:
	if sim:
		return
	var l = _label(text.strip_edges(), 17, C_LAMP if hot else C_INK)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	tags.add_child(l)
	floats.append({"pos": wpos(tx, ty, h), "t": 0.0, "node": l})


func _clear_floats() -> void:
	for f in floats:
		if f.node != null:
			f.node.queue_free()
	floats = []


# ====================================================================== interface
func _label(text: String, size: int, c: Color) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _bar(parent: Control, c: Color, w: float, h: float) -> ColorRect:
	var holder = Control.new()
	holder.custom_minimum_size = Vector2(w, h)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg = ColorRect.new()
	bg.color = Color(0.07, 0.09, 0.19, 0.9)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bg)
	var fill = ColorRect.new()
	fill.color = c
	fill.anchor_bottom = 1.0
	fill.anchor_right = 0.0
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(fill)
	parent.add_child(holder)
	return fill


func _panel(bg: Color, pad: int) -> PanelContainer:
	var p = PanelContainer.new()
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_content_margin_all(pad)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _button(text: String, bg: Color, fg: Color, size: int, cb: Callable) -> Button:
	var b = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb = StyleBoxFlat.new()
		sb.bg_color = bg.lightened(0.12) if st == "hover" else (bg.darkened(0.5) if st == "disabled" else bg)
		sb.set_content_margin_all(10)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		b.add_theme_stylebox_override(st, sb)
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(cn, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.4))
	b.pressed.connect(cb)
	return b


func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	tags = Control.new()
	tags.set_anchors_preset(Control.PRESET_FULL_RECT)
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(tags)

	var top = HBoxContainer.new()
	top.position = Vector2(20, 10)
	top.add_theme_constant_override("separation", 26)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(top)
	top.add_child(_label("CHIRP", 26, C_LED))
	l_house = _label("-", 16, C_INK)
	l_night = _label("", 16, C_DIM)
	l_clock = _label("", 16, C_INK)
	l_score = _label("", 16, C_INK)
	l_best = _label("", 16, C_DIM)
	for l in [l_house, l_night, l_clock, l_score, l_best]:
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(l)

	var meters = HBoxContainer.new()
	meters.position = Vector2(20, 48)
	meters.add_theme_constant_override("separation", 18)
	meters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(meters)
	var cols = []
	for i in 3:
		var v = VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meters.add_child(v)
		cols.append(v)
	l_bat = _label("BATTERY", 11, C_DIM)
	cols[0].add_child(l_bat)
	f_bat = _bar(cols[0], C_YOU, 260, 8)
	cols[1].add_child(_label("URGE TO CHIRP", 11, C_DIM))
	f_urge = _bar(cols[1], C_LED, 260, 8)
	l_throw = _label("THROW READY", 11, C_DIM)
	cols[2].add_child(l_throw)
	f_throw = _bar(cols[2], C_LAMP, 260, 8)

	var bottom = HBoxContainer.new()
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = 20
	bottom.offset_top = -62
	bottom.offset_bottom = -16
	bottom.add_theme_constant_override("separation", 8)
	ui.add_child(bottom)
	var dark = Color(0.07, 0.09, 0.19, 0.92)
	b_chirp = _button("CHIRP  [space]", C_LED, Color.WHITE, 20, func(): do_chirp(me))
	b_alarm = _button("1  FALSE ALARM", dark, C_INK, 14, false_alarm)
	b_hold = _button("2  HOLD BREATH", dark, C_INK, 14, hold_breath)
	b_voice = _button("3  VOICE DECOY", dark, C_INK, 14, voice_decoy)
	b_mute = _button("SOUND ON", dark, C_DIM, 14, func():
		sfx.set_muted(not sfx.muted)
		b_mute.text = "SOUND OFF" if sfx.muted else "SOUND ON")
	b_close = _button("CLOSE-UPS ON", dark, C_DIM, 14, func():
		save.closeups = not save.closeups
		_save_game())
	for b in [b_chirp, b_alarm, b_hold, b_voice, b_close, b_mute]:
		bottom.add_child(b)

	banner = _panel(Color(0.01, 0.02, 0.04, 0.85), 12)
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.offset_top = 78
	banner_lbl = _label("", 17, C_LAMP)
	banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(banner_lbl)
	banner.hide()
	ui.add_child(banner)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade_rect)

	bubble = _panel(Color(0.91, 0.93, 0.97), 6)
	bubble_lbl = _label("", 15, Color(0.04, 0.06, 0.12))
	bubble.add_child(bubble_lbl)
	bubble.hide()
	tags.add_child(bubble)

	wake_tag = VBoxContainer.new()
	wake_tag.custom_minimum_size = Vector2(80, 0)
	wake_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wl = _label("WAKING", 11, C_LAMP)
	wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wake_tag.add_child(wl)
	wake_fill = _bar(wake_tag, C_LAMP, 80, 6)
	wake_tag.hide()
	tags.add_child(wake_tag)

	overlay = ColorRect.new()
	overlay.color = Color(0.01, 0.015, 0.035, 0.78)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(overlay)
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	card = VBoxContainer.new()
	card.custom_minimum_size = Vector2(600, 0)
	card.add_theme_constant_override("separation", 12)
	center.add_child(card)


func _build_tags() -> void:
	for tg in det_tags:
		tg.root.queue_free()
	det_tags = []
	for s in H.spots:
		var v = VBoxContainer.new()
		v.custom_minimum_size = Vector2(80, 0)
		v.add_theme_constant_override("separation", 1)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l = _label("", 13, C_LAMP)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("outline_size", 5)
		v.add_child(l)
		var holder = CenterContainer.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(holder)
		var fill = _bar(holder, C_LAMP, 44, 6)
		tags.add_child(v)
		det_tags.append({"root": v, "lbl": l, "bar": holder, "fill": fill})


func show_card(title: String, big: bool, body: Array, buttons: Array) -> void:
	if sim:
		return
	last_card = [title, big, body, buttons]
	banner.hide()
	for c in card.get_children():
		c.queue_free()
	card.add_child(_label(title, 64 if big else 28, C_LED if big else C_LAMP))
	for i in body.size():
		var l = _label(body[i], 17, C_INK if i < body.size() - 1 or body.size() == 1 else C_DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(600, 0)
		card.add_child(l)
	for b in buttons:
		var txt: String = b[0]
		if b[1] != "":
			txt += "\n" + b[1]
		var btn = _button(txt, C_LAMP, Color(0.04, 0.06, 0.12), 16, b[2])
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if b.size() > 3 and b[3]:
			btn.disabled = true
		card.add_child(btn)
	overlay.show()


func hud() -> void:
	l_house.text = H.def.name + ("    " + String(profile.name) if not profile.is_empty() else "")
	l_night.text = "NIGHT %d/%d" % [night, nights_total()]
	l_clock.text = clock()
	l_score.text = ("SCORE %d / %d" % [score, int(CHAPTERS[chapter].goal)]) if mode == "story" else ("SCORE %d" % score)
	l_best.text = "BEST %d" % maxi(int(best.get(H.i, 0)), score)
	var max_b = roundi(mods.battery)
	l_bat.text = "BATTERY %d/%d" % [maxi(0, battery), max_b]
	f_bat.anchor_right = clampf(float(battery) / max_b, 0.0, 1.0)
	f_urge.anchor_right = clampf(urge, 0.0, 1.0)
	l_throw.text = ("THROW IN %dS" % ceili(throw_cd)) if throw_cd > 0.0 else "THROW READY"
	f_throw.anchor_right = clampf(1.0 - throw_cd / mods.throw_cd, 0.0, 1.0)
	var play = phase == "play"
	b_chirp.disabled = not play or chirp_cd > 0.0
	b_alarm.text = "1  FALSE ALARM  " + ("(used)" if alarm_used else "(once, 5 battery)")
	b_alarm.disabled = not play or alarm_used or battery < 5
	b_hold.text = "2  HOLD BREATH  " + (("(%ds)" % ceili(hold_cd)) if hold_cd > 0.0 else "(halves suspicion)")
	b_hold.disabled = not play or hold_cd > 0.0
	b_voice.text = "3  VOICE DECOY  " + (("(%ds)" % ceili(voice_cd)) if voice_cd > 0.0 else ("(%d battery)" % int(mods.voice_cost) if int(mods.voice_cost) > 0 else "(free)"))
	b_voice.disabled = not play or voice_cd > 0.0 or battery < int(mods.voice_cost)
	b_close.text = "CLOSE-UPS ON" if save.closeups else "CLOSE-UPS OFF"


func spot_at(pos: Vector2) -> int:
	var hit = -1
	var bd = maxf(26.0, get_viewport().get_visible_rect().size.x * 0.03)
	for i in H.spots.size():
		var p: Dictionary = H.spots[i]
		var a = cam.unproject_position(wpos(p.x, p.y, DET_Y))
		var b = cam.unproject_position(wpos(p.x, p.y, 0.0))
		var ab = b - a
		var k = clampf((pos - a).dot(ab) / maxf(1.0, ab.length_squared()), 0.0, 1.0)
		var d = pos.distance_to(a + ab * k)
		if d < bd:
			bd = d
			hit = i
	return hit


func _unhandled_input(event: InputEvent) -> void:
	if phase == "replay" and ((event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo)):
		_end_replay()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i = spot_at(event.position)
		if i < 0:
			return
		if phase == "pick":
			start_night(i)
		elif phase == "play":
			do_chirp(i)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: do_chirp(me)
			KEY_1: false_alarm()
			KEY_2: hold_breath()
			KEY_3: voice_decoy()


# ====================================================================== test hooks (run with: -- --sim  or  -- --shot=name --house=0 --state=walk)
func _run_sim() -> void:
	var bots = ["passive", "sleeper", "smart"]
	for hi in Houses.LIST.size():
		for bot in bots:
			var nights = 0
			var total = 0
			var found = 0
			var n = 30
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--runs="):
					n = int(a.substr(7))
			for run in n:
				new_run(hi)
				var guard = 0
				while guard < 400000:
					guard += 1
					if phase == "pick":
						start_night(0)
					elif phase == "upgrade":
						take_upgrade(offers[0])
					elif phase == "over":
						break
					else:
						_bot(bot)
						update(1.0 / 30.0)
				var f: bool = was_found
				nights += night - 1 if f else night
				total += score
				found += 1 if f else 0
			print("%-14s %-8s %-10s nights %.1f  score %5d  found %d%%" % [Houses.LIST[hi].name, bot, H.spots[0].room, float(nights) / n, total / n, found * 100 / n])


func _bot(kind: String) -> void:
	if kind == "passive":
		return
	var my: float = dets[me].susp / threshold()
	if kind == "sleeper":
		if man.state == "asleep" and man.wake < 0.55:
			do_chirp(me)
		return
	var hd: int = H.spots[me].dist[tile_of(man)]
	var top = true
	for i in dets.size():
		if i != me and not dets[i].cleared and dets[i].susp > dets[me].susp:
			top = false
	if man.state == "asleep":
		if my < 0.5:
			do_chirp(me)
		return
	if my > 0.75:
		hold_breath()
	if man.state == "hunting" and top and my > 0.3:
		if throw_cd <= 0.0 and battery >= 2:
			var far = -1
			var fd = -1
			for i in dets.size():
				if i != me and not dets[i].cleared and H.spots[me].dist[spot_tile(i)] > fd:
					fd = H.spots[me].dist[spot_tile(i)]
					far = i
			if far >= 0:
				do_chirp(far)
				return
		else:
			voice_decoy()
	if hd >= 10 and my < 0.55:
		do_chirp(me)


func _shot(shot_name: String, args: PackedStringArray) -> void:
	var house = 0
	var state = "walk"
	for a in args:
		if a.begins_with("--house="):
			house = int(a.substr(8))
		if a.begins_with("--state="):
			state = a.substr(8)
	sfx.set_muted(true)
	if state == "story":
		story_menu()
	elif state != "title":
		new_run(house)
	if state != "title" and state != "pick" and state != "story":
		start_night(3 if H.spots.size() > 6 else 4)
		man.wake = 2.0
		do_chirp(me)
		var far = H.spots.size() - 1
		dets[far].susp = 2.0
		dets[me].susp = 0.0
		var steps = 150 if state == "walk" else 420
		for i in steps:
			if state == "inspect" and man.state == "inspecting":
				break
			update(1.0 / 30.0)
		if state == "alarm":
			false_alarm()
			update(0.1)
		if state == "caught" or state == "drawer":
			for i in dets.size():
				dets[i].susp = 0.0
			dets[me].susp = 4.0
			for i in 900:
				if phase == "caught":
					break
				dets[me].susp = maxf(dets[me].susp, 4.0)
				update(1.0 / 30.0)
			var until = 2.6 if state == "caught" else 4.8
			while phase == "caught" and caught_t < until:
				update(1.0 / 30.0)
				_caught_step(1.0 / 30.0)
	set_process(false)
	draw(1.0)
	hud()
	for i in 14:
		await get_tree().process_frame
		draw(0.0)
	await RenderingServer.frame_post_draw
	if shot_name == "live":
		return
	var path = "user://%s.png" % shot_name
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
	get_tree().quit()



# ====================================================================== cast, detectors, close-ups
func _rebuild_cast() -> void:
	if man_m != null and is_instance_valid(man_m):
		man_m.queue_free()
	man_m = Models.person(int(profile.pj), int(profile.pj2), int(profile.hair))
	man_m.scale = Vector3.ONE * 1.18 * float(profile.size)
	house_root.add_child(man_m)
	if pet_m != null and is_instance_valid(pet_m):
		pet_m.queue_free()
	pet_m = Models.pet("cat" if pet_kind == "cat" else "dog")
	house_root.add_child(pet_m)


func _style_detectors() -> void:
	for i in det_nodes.size():
		var n: Dictionary = det_nodes[i]
		var D: Dictionary = DETECTORS[det_type] if i == me else DETECTORS[0]
		n.body.material_override = Models.M(int(D.body), 0.3 if int(D.shape) == 3 else 0.45)
		n.body.scale = DET_SHAPES[int(D.shape)]
		n.led.emission = D.led


func focus_on(p: Vector3, dur: float, zoom: float) -> void:
	if sim or not save.closeups:
		return
	if clock_rt < focus_until and zoom < focus_zoom:
		return
	focus = p
	focus_zoom = zoom
	focus_until = clock_rt + dur


# ====================================================================== getting caught: the stool, the fall, the drawer
func _caught_step(dt: float) -> void:
	caught_t += dt
	var sp: Dictionary = H.spots[me]
	if caught_stage == 0 and caught_t >= 1.2:
		caught_stage = 1
		dets[me].cleared = true
		battery_node.visible = true
		battery_node.position = wpos(sp.x, sp.y, DET_Y - 0.15)
		battery_vel = Vector3(randf_range(-1.0, 1.0), 1.6, randf_range(0.6, 1.4))
		sfx.play("pop", wpos(sp.x, sp.y, DET_Y), -4.0)
		add_float(sp.x, sp.y, "YOINK", true)
		man.bubble = "HA! GOT YOU."
		man.bubble_t = 1.0
	elif caught_stage == 1 and caught_t >= 1.9:
		caught_stage = 2
		man.bubble = "Whoa. Whoa. WHOA."
		man.bubble_t = 0.8
	elif caught_stage == 2 and caught_t >= 2.4:
		caught_stage = 3
		sfx.play("thud", wpos(man.x, man.y, 0.2), -1.0)
		man.bubble = "Ow."
		man.bubble_t = 1.4
		focus_on(wpos(man.x, man.y, 0.4), 1.4, 0.6)
	elif caught_stage == 3 and caught_t >= 3.7:
		caught_stage = 4
		cam_mode = "drawer"
		man.bubble_t = 0.0
		fade_rect.color.a = 1.0
		var D: Dictionary = DETECTORS[det_type]
		drawer_mat.albedo_color = Models.col(int(D.body))
		drawer_det.scale = DET_SHAPES[int(D.shape)] * Vector3(1, 0.7, 1)
		sfx.play("drawer", DRAWER, -6.0)
		banner_lbl.text = "You are in the junk drawer now."
		banner.show()
	elif caught_stage == 4 and caught_t >= 6.0:
		caught_stage = 5
		_finish_found()
	if battery_node.visible:
		battery_vel.y -= 9.8 * dt
		battery_node.position += battery_vel * dt
		if battery_node.position.y > 0.07:
			battery_node.rotation += Vector3(7.0, 3.0, 5.0) * dt
		if battery_node.position.y < 0.06:
			battery_node.position.y = 0.06
			battery_vel = Vector3(battery_vel.x * 0.5, absf(battery_vel.y) * 0.35, battery_vel.z * 0.5)
	if fade_rect.color.a > 0.0:
		fade_rect.color.a = maxf(0.0, fade_rect.color.a - dt * 1.6)


func _torus(g: Node3D, r_in: float, r_out: float, m: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var tm = TorusMesh.new()
	tm.inner_radius = r_in
	tm.outer_radius = r_out
	tm.rings = 32
	tm.ring_segments = 10
	var mi = MeshInstance3D.new()
	mi.mesh = tm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	g.add_child(mi)


func _build_drawer() -> void:
	var g = Node3D.new()
	g.position = DRAWER
	add_child(g)
	var wood = Models.M(0x6b4a2e, 0.55)
	var inner = Models.M(0x9a7a56, 0.85)
	Models.B(g, 6.0, 0.1, 6.0, Models.M(0x1e1a17, 0.8), 0, -0.36, 0, 0.0)
	Models.B(g, 1.3, 0.03, 0.95, inner, 0, 0.0, 0, 0.005)
	for sx in [-1.0, 1.0]:
		Models.B(g, 0.03, 0.26, 0.95, wood, sx * 0.65, 0.12, 0, 0.005)
	Models.B(g, 1.3, 0.26, 0.03, wood, 0, 0.12, -0.475, 0.005)
	Models.B(g, 1.46, 0.36, 0.05, wood, 0, 0.1, 0.5, 0.012)
	Models.B(g, 0.32, 0.03, 0.045, Models.M(0xb8b8b8, 0.3, 0.8), 0, 0.17, 0.545, 0.012)
	Models.B(g, 3.0, 0.05, 1.4, Models.M(0x5a4a3a, 0.4), 0, 0.33, -1.2, 0.01)
	# junk
	var aa = Models.M(0x1d1d22, 0.35, 0.3)
	var copper = Models.M(0xc07a2a, 0.35, 0.5)
	for k in 4:
		var b = Node3D.new()
		Models.C(b, 0.028, 0.028, 0.2, aa, 0, 0, 0, 16)
		Models.C(b, 0.029, 0.029, 0.06, copper, 0, 0.075, 0, 16)
		b.position = Vector3(-0.42 + k * 0.06, 0.045, 0.22 + (k % 2) * 0.05)
		b.rotation = Vector3(0, 0.3 + k * 0.5, PI / 2)
		g.add_child(b)
	var menu = Models.B(g, 0.42, 0.008, 0.3, Models.M(0xb3342a, 0.8), -0.28, 0.02, -0.18, 0.0)
	menu.rotation.y = 0.35
	Models.B(g, 0.3, 0.009, 0.06, Models.M(0xf0e6c8, 0.8), -0.28, 0.026, -0.2, 0.0).rotation.y = 0.35
	_torus(g, 0.05, 0.075, Models.M(0xe8e0c8, 0.5), Vector3(0.42, 0.03, 0.25))
	_torus(g, 0.04, 0.046, Models.M(0xb39a44, 0.6), Vector3(0.3, 0.02, -0.25))
	_torus(g, 0.035, 0.041, Models.M(0x9a3a2a, 0.6), Vector3(0.36, 0.022, -0.3), Vector3(0.2, 0, 0.1))
	_torus(g, 0.025, 0.032, Models.M(Models.STEEL, 0.3, 0.9), Vector3(-0.05, 0.02, 0.33))
	for k in 2:
		var key = Models.B(g, 0.12, 0.008, 0.03, Models.M(0xc9b25a if k == 0 else Models.STEEL, 0.3, 0.9), -0.05 + 0.06, 0.022 + k * 0.01, 0.33 + k * 0.03, 0.004)
		key.rotation.y = 0.4 + k * 0.9
	var pen = Models.C(g, 0.01, 0.01, 0.26, Models.M(0x1f3f8a, 0.4), 0.05, 0.03, 0.12, 10)
	pen.rotation = Vector3(0, 1.1, PI / 2)
	for k in 3:
		var pk = Models.B(g, 0.07, 0.008, 0.05, Models.M(0x4a2a18, 0.5), 0.5 - k * 0.04, 0.02 + k * 0.008, 0.05 + k * 0.03, 0.003)
		pk.rotation.y = k * 0.7
	Models.B(g, 0.06, 0.1, 0.03, Models.M(0x2a2a30, 0.4), -0.5, 0.03, -0.32, 0.006).rotation = Vector3(PI / 2, 0.5, 0)
	# you
	drawer_det = Node3D.new()
	drawer_det.position = Vector3(0.1, 0.06, -0.04)
	drawer_det.rotation = Vector3(0.18, 0.5, -0.12)
	g.add_child(drawer_det)
	drawer_mat = StandardMaterial3D.new()
	drawer_mat.roughness = 0.7
	drawer_mat.albedo_color = Models.col(0xf1f0ec)
	Models.C(drawer_det, 0.22, 0.2, 0.09, drawer_mat, 0, 0, 0, 32)
	Models.C(drawer_det, 0.12, 0.12, 0.02, Models.M(0xcfcdc6, 0.6), 0, 0.05, 0, 24)
	Models.B(drawer_det, 0.12, 0.012, 0.08, Models.M(0x1a1a1a, 0.6), 0.1, 0.05, 0.05, 0.002)
	var spot = SpotLight3D.new()
	spot.light_color = Color(1.0, 0.86, 0.66)
	spot.light_energy = 1.3
	spot.spot_range = 4.0
	spot.spot_angle = 38.0
	spot.spot_attenuation = 0.8
	spot.shadow_enabled = true
	g.add_child(spot)
	spot.look_at_from_position(DRAWER + Vector3(0.5, 1.6, 0.9), DRAWER, Vector3.UP)
	var fill = OmniLight3D.new()
	fill.light_color = Color(0.5, 0.6, 1.0)
	fill.light_energy = 0.3
	fill.omni_range = 3.0
	fill.position = Vector3(-0.6, 0.8, 0.6)
	g.add_child(fill)


func _build_battery() -> void:
	battery_node = Node3D.new()
	Models.B(battery_node, 0.1, 0.16, 0.06, Models.M(0x1d1d22, 0.4, 0.2), 0, 0, 0, 0.01)
	Models.B(battery_node, 0.101, 0.05, 0.061, Models.M(0xd9a227, 0.4, 0.2), 0, 0.03, 0, 0.004)
	Models.C(battery_node, 0.012, 0.012, 0.02, Models.M(0xb8b8b8, 0.3, 0.8), -0.025, 0.09, 0, 8)
	Models.C(battery_node, 0.016, 0.016, 0.02, Models.M(0xb8b8b8, 0.3, 0.8), 0.025, 0.09, 0, 6)
	battery_node.scale = Vector3.ONE * 1.6
	battery_node.visible = false
	add_child(battery_node)


# ====================================================================== instant replay of the best moment of the night
func _record(dt: float, force: bool = false) -> void:
	if sim:
		return
	rec_acc += dt
	if rec_acc >= 1.0 / 30.0 or force:
		rec_acc = 0.0
		rec.append({"t": t, "man": man.duplicate(), "pet": pet.duplicate(), "dets": dets.duplicate(true), "last_src": last_src, "last_t": last_t, "flash": flash, "hold": hold})
		while rec.size() > 0 and t - float(rec[0].t) > 12.0:
			rec.pop_front()
	if not pending.is_empty() and t >= float(pending.at) + 2.5:
		_commit()


func mark(v: int, label: String, pos: Vector3) -> void:
	if sim:
		return
	if not pending.is_empty() and int(pending.v) > v:
		return
	pending = {"v": v, "label": label, "pos": pos, "at": t}


func _commit() -> void:
	if pending.is_empty():
		return
	if clip.is_empty() or int(pending.v) >= int(clip.v):
		var at: float = pending.at
		var frames = rec.filter(func(f): return float(f.t) >= at - 6.0)
		if frames.size() > 15:
			clip = {"v": pending.v, "label": pending.label, "pos": pending.pos, "at": at, "frames": frames}
	pending = {}


func _start_replay() -> void:
	if clip.is_empty():
		return
	replaying = {"phase": phase, "man": man, "pet": pet, "dets": dets, "t": t, "last_src": last_src, "last_t": last_t, "flash": flash, "hold": hold,
		"cam_mode": cam_mode, "i": 0, "clock": 0.0, "shot": false, "ring_t": float(clip.frames[0].last_t), "saved": ""}
	phase = "replay"
	overlay.hide()
	cam_mode = "house"
	battery_node.visible = false
	focus = clip.pos
	focus_zoom = 0.45
	focus_until = clock_rt + 9999.0
	banner_lbl.text = "REPLAY:  %s\nClick or press any key to skip." % clip.label
	banner.show()


func _replay_step(dt: float) -> void:
	var frames: Array = clip.frames
	replaying.clock += dt * 0.75
	var target: float = float(frames[0].t) + replaying.clock
	while replaying.i < frames.size() - 1 and float(frames[replaying.i + 1].t) <= target:
		replaying.i += 1
	var f: Dictionary = frames[replaying.i]
	man = f.man
	pet = f.pet
	dets = f.dets
	last_src = f.last_src
	last_t = f.last_t
	flash = f.flash
	hold = f.hold
	t = target
	if last_src >= 0 and last_t > float(replaying.ring_t) and last_t <= target:
		replaying.ring_t = last_t
		ring(last_src)
		sfx.play("chirp", wpos(H.spots[last_src].x, H.spots[last_src].y, DET_Y), -6.0)
	if not replaying.shot and target >= float(clip.at):
		replaying.shot = true
		_save_photo()
	if target > float(frames[-1].t) + 0.6:
		_end_replay()


func _end_replay() -> void:
	if replaying.is_empty():
		return
	var r: Dictionary = replaying
	replaying = {}
	man = r.man
	pet = r.pet
	dets = r.dets
	t = r.t
	last_src = r.last_src
	last_t = r.last_t
	flash = r.flash
	hold = r.hold
	cam_mode = r.cam_mode
	phase = r.phase
	focus_until = -1.0
	banner.hide()
	if last_card.is_empty():
		return
	var body: Array = last_card[2].filter(func(l): return not String(l).begins_with("Snapshot saved"))
	if r.saved != "":
		body.append("Snapshot saved: " + String(r.saved))
	show_card(last_card[0], last_card[1], body, last_card[3])


func _save_photo() -> void:
	if no_save:
		return
	var img = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	var dir = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	dir = ProjectSettings.globalize_path("user://snapshots") if dir == "" else dir.path_join("Chirp")
	DirAccess.make_dir_recursive_absolute(dir)
	var stamp = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var path = dir.path_join("chirp_%s.png" % stamp)
	if img.save_png(path) == OK:
		replaying.saved = path


# ====================================================================== more test hooks
func _sim_runs(default_n: int) -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--runs="):
			return int(a.substr(7))
	return default_n


func _run_story_sim() -> void:
	mode = "story"
	for c in CHAPTERS.size():
		chapter = c
		for bot in ["sleeper", "smart"]:
			var n = _sim_runs(30)
			var wins = 0
			var total = 0
			for run in n:
				new_run(CHAPTERS[c].house)
				var guard = 0
				while guard < 400000:
					guard += 1
					if phase == "pick":
						start_night(0)
					elif phase == "upgrade":
						take_upgrade(offers[0])
					elif phase == "over":
						break
					else:
						_bot(bot)
						update(1.0 / 30.0)
				total += score
				if not was_found and score >= int(CHAPTERS[c].goal):
					wins += 1
			print("%-24s %-8s score %5d  chapter won %d%%" % [CHAPTERS[c].name, bot, total / n, wins * 100 / n])
	mode = "free"


func _selftest() -> void:
	var fails: Array = []
	var check = func(cond: bool, what: String) -> void:
		if not cond:
			fails.append(what)
	var dt = 1.0 / 30.0
	title_card()
	check.call(last_card[0] == "CHIRP", "title card")
	story_menu()
	check.call(last_card[3].size() == CHAPTERS.size() + 1 and last_card[3][1][3] == true, "story menu locks later chapters")
	_pick_detector("story", 0)
	check.call(last_card[0] == CHAPTERS[0].name, "chapter intro card")
	_start_chapter()
	check.call(phase == "pick" and profile.name == "DAVE" and pet.state == "away", "chapter 1 starts with Dave and no pet")
	start_night(5)
	man.wake = 2.0
	do_chirp(me)
	var n = 0
	while phase == "play" and n < 4000:
		for i in dets.size():
			dets[i].susp = 5.0 if i == me else 0.0
		_tick(dt)
		n += 1
	check.call(phase == "caught", "homeowner climbs up and catches you (phase %s)" % phase)
	n = 0
	while phase == "caught" and n < 1000:
		_tick(dt)
		n += 1
	check.call(phase == "over" and last_card[0] == "FOUND.", "caught sequence ends on the FOUND card")
	check.call(not clip.is_empty() and clip.label == "BUSTED", "the capture is kept as the replay")
	var keep_man = man
	_start_replay()
	check.call(phase == "replay", "replay starts")
	n = 0
	while phase == "replay" and n < 2000:
		_tick(dt)
		n += 1
	check.call(phase == "over" and is_same(man, keep_man) and last_card[0] == "FOUND.", "replay ends and restores the game")
	save.total = 3500
	check.call(det_unlocked(1) and not det_unlocked(2), "CO alarm unlocks at 3000")
	save.story = 0
	mode = "story"
	chapter = 0
	new_run(0)
	start_night(0)
	score = 5000
	night = nights_total()
	end_night(false)
	check.call(int(save.story) == 1 and last_card[0] == "CHAPTER COMPLETE.", "winning a chapter opens the next")
	chapter = 1
	new_run(0)
	start_night(0)
	score = 10
	night = nights_total()
	end_night(false)
	check.call(last_card[0] == "NOT ENOUGH CHAOS.", "a low score fails the chapter")
	mode = "free"
	new_run(1)
	check.call(pet_kind == "cat", "free play uses the house's pet")
	start_night(2)
	man.wake = 2.0
	do_chirp(me)
	n = 0
	while phase == "play" and n < 4000 and not dets[0].cleared:
		for i in dets.size():
			dets[i].susp = 5.0 if i == 0 else 0.0
		_tick(dt)
		n += 1
	for i in 120:
		if phase == "play":
			_tick(dt)
	check.call(dets[0].cleared, "homeowner pulls the wrong detector")
	end_night(false)
	check.call(phase == "upgrade" and not clip.is_empty() and clip.label == "WRONG DETECTOR", "wrong pull becomes the night's replay (clip %s)" % str(clip.get("label", "none")))
	if fails.is_empty():
		print("SELFTEST OK")
	else:
		for f in fails:
			print("SELFTEST FAIL: ", f)
