extends Control
## Everything on screen. By default a normal window that the town fills: a bar on top, a dock of icons at the left, the upgrades beside the town, and every other page as a window over it.
## As an option, a strip along the bottom of the desktop with the same pages in one panel.

const NAME := "Guildmoor"        # the window says this
const BAR := 46.0
const TALL := 760.0
const HEAD := 64.0            # room above the scene for the blast
const DOCK := Dock.WIDE        # the icons at the left of the window
static var TOP := Hud.Bar.TALL # and the bar above it
const TOWN := 950.0            # this much of the world, from the chest to the boss, is always in sight
const FOOT := 116.0            # room below the road, for the quests and the next goal
const SIZES: Array[float] = [0.8, 1.0, 1.25]

var game: Game
var world: World
var view: SubViewport
var pic: Sprite2D
var bar: Control
var bar_row: Control
var panels: Panels              # the page you are on, a window over the town
var side: Panels                # the upgrades, beside the town
var pop: Panels                 # a short interruption in the middle, over everything else. The strip has one panel for both
var shade: ColorRect            # and the darkness behind it
var supplies: Label
var rate: Label
var pill: Kit.Pill
var shifts: Hud.Job
var clock: Button              # in the strip: the raid, how far along it is, and the way to it
var icons := {}
var caption: VBoxContainer
var cap_tween: Tween
var cap_title: Label
var cap_line: Label
var hint: Label                 # in the strip: a line about what just happened
var tag: PanelContainer
var tag_text: Label
var W := 1920.0
var K := 1.0                  # size setting
var shown := 0.0
var slow := 0.0
var saved := 0.0
var arrived := false
var watching := {}
var opener := ""
var struck_at := -9.0                    # when you last clicked the strongbox
var args := OS.get_cmdline_user_args()
# the full window
var big := true
var vista: Vista
var hud: Control
var purse: Control
var act: Control                         # what lies on the town: the step, the raid, the quests, the next goal
var head: BossPlate
var clan: ClanCard                       # your clan and its tasks
var dock: Dock
var top: Hud.Bar
var dim: ColorRect                       # over the town while a page is open. A click on it closes the page
var closer: Hud.Close
var toasts: Toasts
var tap: Hud.Tap                         # the sign on the strongbox
var coins: Hud.Coins
var seen := Rect2(0, 0, 1280, 720)       # the part of the world on screen
var seen_to := Rect2(0, 0, 1280, 720)    # and where the picture is gliding to
var glide: Tween
var side_way: Tween                      # how they slide in
var side_for := Vector2.ZERO             # the room the upgrades were built for
var spaced := -1.0                       # how long the space bar has been held
var asleep := false
var later := 0                        # the goals and the marks have a frame of their own after each update
var ticks := 0
var pic_h := 720.0
var pic_w := 1280.0                      # how wide the picture is drawn
var settling := false                    # the window is being set up, so its size is not the player's choice
var area := Rect2(0, 0, 1280, 720)        # where the picture is
var held_for := -1.0                     # how long the mouse has been held on the strongbox
var last_input := 0
var said := ""                           # a line about what just happened in the hideout
var said_until := 0.0
# before and during the first hours
static var held: FileAccess                # so that two copies never share one save
static var slot := -1                    # which of the three characters; the one played last to begin with
var base := ""                           # the first save file; the others are named after it
static var inside := false               # past the title: changing the view does not bring it back
var front: Start
var sound: Sound
var plaque: StationCard.Plaque
var tracker: GoalsTracker                 # the nearest goal, beside the quests
var fest: FestivalSign                    # the town event, see play/festival.gd
var visits: Visits                        # what comes by on the road
var goal_shown := ""
var done_until := 0.0                    # a step was just met: let it be seen
var done_step := {}


func _ready() -> void:
	theme = Kit.tips(); get_window().title = NAME; Phone.words(GuildState.data)        # the server reads that file too, and knows nothing about phones
	get_tree().auto_accept_quit = false
	var content: Dictionary = Phone.read("res://content.json")
	game = Game.new(content); game.settings.shop = true        # whether the upgrades stand open
	for a in args: if a.begins_with("--save="): game.path = a.trim_prefix("--save=")
	if game.path == Game.SAVE and not Phone.real: Game.bring_saves()
	if held == null and not Phone.real:        # Android starts an app only once
		var lock := game.path + ".lock"        # Windows will not delete a file another program holds open, and lets go of it even after a crash
		if _taken(lock):
			print("already open"); asked = true; inside = false
			for f in ["set_process", "set_process_input", "set_process_unhandled_input"]: call(f, false)
			if "--offscreen" not in args: OS.alert(Game.new(content).first.ui.twice, NAME)
			get_tree().quit(); return
		held = FileAccess.open(lock, FileAccess.WRITE)
		if held: held.store_string(str(OS.get_process_id())); held.flush()
	Account.begin(self, game.path); base = game.path if Account.one == null else Account.one.home()
	if Account.one:
		for q: Array in [[Account.one.called, _account], [Account.one.changed, _refresh]]: if not q[0].is_connected(q[1]): q[0].connect(q[1])
	if slot < 0: slot = Game.newest(base)
	game.path = Game.slot_path(base, slot)
	var fresh := not FileAccess.file_exists(game.path)
	game.start(); if fresh and "--strip" in args: game.settings.strip = true
	if Phone.on or not inside and game.loaded and not game.made: game.settings.strip = false        # a phone has no desktop. Somebody from before: ask who they are first
	Account.settings = game.settings; sound = Sound.new(); add_child(sound); sound.setup(game, "--offscreen" in args); big = not game.settings.strip; _window(); _build(); _apply(); arrived = _due(); if big: get_window().size_changed.connect(_sized); vista.set_road(game.road.size())
	sound.hour = func() -> float: return vista.day.at if vista and vista.day and vista.day.on else -1.0
	Platform.begin(get_tree()); Updater.begin(get_tree(), game.settings.updates); if Updater.one and not Updater.one.changed.is_connected(_update): Updater.one.changed.connect(_update)
	if big and not inside: _front(); return
	inside = true; if Account.owns(game.path): Account.one.play(game, slot)
	if big: _layout(); _icons()
	_people(); world.set_yard(_owned(), true, game.rules.lv); _week()
	shown = game.rules.bank; _welcome()


## Whether another copy has this save open. Linux lets go of files too easily, so there the lock says who holds it.
static func _taken(lock: String) -> bool:
	if not FileAccess.file_exists(lock): return false
	if OS.get_name() != "Linux": return DirAccess.remove_absolute(lock) != OK
	var id := FileAccess.get_file_as_string(lock).strip_edges(); return id.is_valid_int() and int(id) != OS.get_process_id() and _named(id) != "" and _named(id) == _named("self")
static func _named(id: String) -> String: var f := FileAccess.open("/proc/%s/comm" % id, FileAccess.READ); return f.get_line() if f else ""


func _hear(k: String) -> void: sound.cue(k)


## A new version is here while somebody plays: it waits until the game is closed.
func _update() -> void:
	if inside and Updater.one.state == Updater.READY: note("level", Hud.words.update.note % Updater.one.version, Hud.words.update.note_phone if Updater.phone else Hud.words.update.note_line)


## You, and whoever else is in your clan.
const FOLK := 12
func _people() -> void:
	world.set_people(game.members().slice(0, FOLK)); Pet.join(self)
	_banner()
## The clan has its banner in the town, and a click on it opens the clan.
func _banner() -> void:
	if not big: return
	var g: Guild = game.feature("guild") if inside else null; if g == null or not g.has(): vista.banner.visible = false; flown = ""; return
	var s := g.state(); var key := "%d %d" % [s.colour, s.crest]; if key != flown: flown = key; vista.banner.show_mark(Pal.CLOAKS[s.colour], GuildState.data.crests[s.crest])
var flown := ""


## The title, over the hideout on a clear evening.
func _front() -> void:
	hud.visible = false; var n := game.week_n if game.made else 0; var w := game.week_info(n); world.set_week(w, n, 1.0, 10); vista.show_lit(true, w, n, 10); vista.set_road(maxi(game.road.size(), 7) if game.made else 9)
	if game.made: _people(); world.set_yard(_owned(), true, game.rules.lv)
	else: world.set_yard(9, true); world.set_people([])
	front = Start.new(); add_child(front); front.size = size; front.setup(game, Game.characters(base, game.content)); front.chosen.connect(_chosen); front.darkness.connect(func() -> void: vista.go_dark(); sound.title(false); sound.rest += 60.0; sound.say("dark")); front.open(Start.first); Start.first = "title"; _apply(); sound.title(true); if Updater.one: var up := UpdateCard.new(); front.add_child(up); up.setup(front)


func _chosen(what: String, who: Dictionary) -> void:
	if what == "quit": _quit(); return
	if inside: return
	if what == "deleted": slot = -1; get_tree().reload_current_scene(); return
	if what in ["play", "keep"] and Account.owns(Game.slot_path(base, int(who.slot))):
		var there_: bool = await front.fetch_one(int(who.slot)); if not there_: return
	slot = int(who.slot); who.erase("slot"); game.use(Game.slot_path(base, slot)); Account.settings = game.settings
	if what == "new" and not game.begin(who): OS.alert(game.first.ui.not_kept, NAME); front.page = ""; front.open("title"); return
	if what == "new": game.save()        # at once: the game may be closed during the next second
	if Account.owns(game.path): Account.one.play(game, slot)
	inside = true; var dark := create_tween().set_parallel(); dark.tween_property(pic, "modulate", Color.BLACK, 0.5); dark.tween_property(front, "modulate:a", 0.0, 0.4); await dark.finished
	front.queue_free(); front = null; sound.title(false); opener = "yard"
	if what == "keep": game.me = who.duplicate(); game.made = true
	arrived = _due(); vista.show_lit(false, game.week_info(), game.week_n, 0); vista.set_road(game.road.size()); world.set_yard(0, true); world.set_yard(_owned(), true, game.rules.lv); _week(); _people(); shown = game.rules.bank; hud.visible = true; hud.modulate.a = 0.0; _layout(); _icons()
	if what == "new" and game.settings.motion: var p := world.people[0]; p.position.x = -30.0; p.set_job(Person.Job.WALK); p.goal = 112.0; p.speed = 46.0
	_welcome(); create_tween().tween_property(pic, "modulate", Color.WHITE, 1.2)
	if not watching.is_empty(): return        # Sunday was waiting
	var t := create_tween(); t.tween_interval(0.7); t.tween_property(hud, "modulate:a", 1.0, 0.8)


func _welcome() -> void:
	game.goal_step()        # an older hideout has done much of it already
	_unlock(); _returned(game.visit()); if dock: dock.settled = true
	var g: Guild = game.feature("guild"); if not g.news.is_connected(_news): g.news.connect(_news)
	for q: Array in [["armory", "got", _got], ["collection", "found", _found], ["achieve", "earned", _earned]]: var f := game.feature(q[0]); if f and f.has_signal(q[1]) and not f.is_connected(q[1], q[2]): f.connect(q[1], q[2])


# ---- what has happened, in a small note

## glyph, a title, a line below it, and the page it belongs to. The strip has one line for all of it.
func note(glyph: String, title: String, line := "", page := "", stay := 6.0) -> void:
	if not game.settings.notes: return
	if toasts: toasts.motion = game.settings.motion; toasts.add(glyph, title, line, page, stay)
	else: said = title if line == "" else "%s: %s" % [title, line]; said_until = Time.get_ticks_msec() / 1000.0 + stay + 2.0


func _news(what: String, arg: Variant) -> void:
	var w: Dictionary = Hud.words.toast
	match what:
		"goal": note(str(GuildState.data.goals[arg].icon) if GuildState.data.goals[arg].icon != "guns" else "e:sword", w.goal, w.goal_pay % Kit.cash((game.feature("guild") as Guild).goal_gold()), "company"); sound.say("goal")
		"hall": var h: Hall = game.feature("hall"); note("level", w.hall % [Hall.name_(int(arg)), h.level(int(arg))], h.now_(int(arg)), "company"); sound.say("level")
		"level": note("moves", w.level % int(arg), GuildState.data.ui.level_gives % roundi(((game.feature("guild") as Guild).state().level_factor() - 1.0) * 100.0), "company"); sound.say("level")
		"rank": note("gang", w.rank % GuildMarks.place(int(arg.n)), w.rank_line % int(arg.coins), "company"); sound.say("goal")
		"quarter": if float(arg.left) > 0.0: note("e:sword", w.quarter % [game.week_info(int(arg.n)).tower, 25 * roundi(ceilf(float(arg.left) * 4.0 - 1e-6))], w.quarter_line % Kit.cash(arg.gold), "raid"); sound.say("bag")
func _got(id: String) -> void:
	if Armory.by_id.has(id): sound.say("level")
	if (big and opener == "gear") or not game.page_open("gear"): return        # there you see it
	note("e:shield" if Armory.by_id.has(id) else "bags", Hud.words.toast.got if Armory.by_id.has(id) else Hud.words.toast.material, Armory.name_of(id), "gear")
func _found(name_: String) -> void:
	sound.say("find")
	if not big or opener != "goals": note("bags", Hud.words.toast.found, name_, "goals")
func _earned(l: Array) -> void: note(l[0].sign, Achieve.ui.toast if l.size() == 1 else Achieve.ui.toast_many % l.size(), l[0].name if l.size() == 1 else "", "achieve" if game.page_open("goals") else ""); sound.say("goal")


func _due() -> bool: return game.quests_open()
static func lower(s: String) -> String: return s if s.begins_with("The ") else s.left(1).to_lower() + s.substr(1)
static func the(s: String) -> String: return "the " + lower(s.trim_prefix("The "))
func _owned() -> int: return game.rules.best + 1


# ---- window

const LEAST := Vector2i(960, 560)


## A normal window. It opens where it was left, or centred at four fifths of the screen.
func _open_window() -> void:
	var w := get_window(); var st := game.settings; var n := DisplayServer.get_screen_count(); var s: int = st.screen if st.screen >= 0 and st.screen < n else DisplayServer.get_primary_screen(); var u := DisplayServer.screen_get_usable_rect(s)
	w.mouse_passthrough_polygon = PackedVector2Array(); w.always_on_top = false; w.unresizable = false; w.borderless = false; w.transparent = false; w.transparent_bg = false; w.min_size = LEAST if not Phone.on else Vector2i.ZERO; Engine.max_fps = st.win_fps
	settling = true; get_tree().create_timer(0.5).timeout.connect(_settled)
	if Phone.real: _measure(); return        # the phone decides how large it is
	if st.full:
		if w.current_screen != s and not "--offscreen" in args: w.mode = Window.MODE_WINDOWED; w.current_screen = s
		w.mode = Window.MODE_FULLSCREEN
	else:
		if w.mode != Window.MODE_WINDOWED: w.mode = Window.MODE_WINDOWED
		var most := u.size - Vector2i(16, 48); var z := Vector2i(st.win_w, st.win_h)
		if z.x < LEAST.x or z.y < LEAST.y: var x := int(minf(u.size.x * 0.80, (u.size.y * 0.86) * 16.0 / 9.0)); z = Vector2i(x, int(x * 9.0 / 16.0))
		z = z.min(most); w.size = z; w.position = u.position + (u.size - z) / 2 + Vector2i(0, 14)
		if st.maxed: w.mode = Window.MODE_MAXIMIZED
	if "--offscreen" in args: w.mode = Window.MODE_WINDOWED; w.size = Vector2i(1600, 900); w.position = Vector2i(20000, 0)
	for a in args: if a.begins_with("--window="): var p := a.trim_prefix("--window=").split("x"); w.size = Vector2i(int(p[0]), int(p[1]))
	_measure()


## A window that is taller than wide has the upgrades below the town.
func upright() -> bool: return _tall() > W * 1.1
func _dock() -> float: return 0.0 if Phone.tall_ else Phone.edge.x + (DOCK if dock and dock.visible else 0.0)
## How much the tabs at the foot take on a phone held upright.
func _nav() -> float: return 0.0 if not Phone.tall_ else Phone.edge.w + (Dock.LOW if dock and dock.visible else 0.0)
## Whether the upgrades stand beside the town now, and where.
func _side_on() -> bool: return front == null and inside and watching.is_empty() and (game.settings.shop or Phone.tall_) and _has("yard")
func side_rect() -> Rect2:
	if Phone.tall_: var h := stop_tall(mini(stop, 1)); return Rect2(0, _tall() - _nav() - h, W, h)
	var t := _tall(); var e := Phone.edge; if Phone.on and not upright(): var z := clampf(W - _dock() - e.z - 440.0, 504.0, 640.0) + e.z; return Rect2(W - z, TOP, z, t - TOP)        # from edge to edge: there is no room to give away
	if upright(): var y := roundf(t * 0.52); return Rect2(e.x + DOCK + 8.0, y, W - DOCK - 16.0 - e.x - e.z, t - y - 8.0 - e.w)
	var w := roundf(clampf(W * 0.41, 566.0, 660.0)); return Rect2(W - w - 8.0, TOP + 8.0, w, t - TOP - 16.0)
## The part of the window where nothing hides the town.
func free_rect() -> Rect2:
	var x := _dock(); var r := Rect2(x, TOP, W - x - Phone.edge.z, _tall() - TOP - (_nav() if Phone.tall_ else Phone.edge.w)); if not _side_on(): return r
	var s := side_rect(); if Phone.tall_: r.size.y = s.position.y + 6.0 - TOP
	elif upright(): r.size.y = s.position.y - 8.0 - TOP
	else: r.size.x = s.position.x - 8.0 - x
	return r
func _settled() -> void: settling = false


# ---- the upgrades as a sheet, on a phone held upright

static var stop := 1                     # how far it is up: 0 only what to buy next, 1 half of the glass, 2 all of it
var sheet_h := 0.0                       # how tall it is just now
var sheet_way: Tween
var pulling := false
var fell := 0.0                          # how far a dialog is pulled down
var fell_way: Tween
var popped := ""                         # the dialog that has come up
func stop_tall(n: int) -> float:
	var room := _tall() - TOP - _nav(); var need := side.shop.need() + Panels.Grip.TALL + 4.0 if side and side.shop else 1e9
	return roundf(minf([Panels.Grip.TALL + Shop.HEAD + Shop.FOOT + 2.0, clampf(room * (0.52 if room > 780.0 else 0.47), 300.0, 560.0), room - 6.0][n], need))
func _sheet(h: float) -> void:
	sheet_h = h; if side.shop == null: return
	side.shop.tall(h - Panels.Grip.TALL - 2.0); side.custom_minimum_size = Vector2(W, h); side.size = side.custom_minimum_size; side.position = Vector2(0, _tall() - _nav() - h); side.set_deferred("size", side.custom_minimum_size)
func sheet_to(n: int) -> void:
	stop = clampi(n, 0, 2); pulling = false; if sheet_way: sheet_way.kill()
	var to := stop_tall(stop); if game.settings.motion: sheet_way = create_tween(); sheet_way.tween_method(_sheet, sheet_h, to, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else: _sheet(to)
	_layout(true)
## A finger that came down here and has moved this far: the sheet it pulls, or nothing. bar: the list under it.
func pulls(at: Vector2, by: Vector2, bar: ScrollBar) -> Panels:
	if absf(by.x) > absf(by.y): return null
	var first := bar == null or bar.value < 1.0
	if pop.visible: return pop if pop.kind != "lit" and by.y > 0.0 and first and pop.get_global_rect().has_point(at) else null
	if opener != "yard" or not side.visible or side.shop == null or visits.offer.visible or not side.get_global_rect().has_point(at): return null
	return side if at.y < side.position.y + Panels.Grip.TALL + Shop.HEAD or (by.y > 0.0 and first) else null
func pull(what: Panels, by: float) -> void:
	if what == pop: fell = maxf(0.0, fell + by); if fell_way: fell_way.kill()
	else: pulling = true; if sheet_way: sheet_way.kill()
	if what == side: _sheet(clampf(sheet_h - by, stop_tall(0), stop_tall(2)))
## Let go: on to the stop it is flying to, or the nearest one.
func pulled(what: Panels, speed: float) -> void:
	if what == pop:
		if speed > 650.0 or fell > pop.size.y * 0.30: Phone.buzz("turn"); _drop(); return
		_fall(0.0, 0.2); return
	var to := sheet_h - speed * 0.16; var best := 0; for n in 3: if absf(stop_tall(n) - to) < absf(stop_tall(best) - to) - 1.0: best = n
	var gone := sheet_h - stop_tall(stop); if best == stop and absf(gone) > 56.0 and gone * speed <= 0.0: best = clampi(stop + int(signf(gone)), 0, 2)        # pulled on purpose, if not very far
	if best != stop: Phone.buzz("turn")
	sheet_to(best)
func _fall(to: float, long: float) -> void:
	if fell_way: fell_way.kill()
	if not game.settings.motion: fell = to; return
	fell_way = create_tween(); fell_way.tween_property(self, "fell", to, long).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
func _drop() -> void:
	_fall(pop.size.y, 0.16); if fell_way and game.settings.motion: await fell_way.finished
	if pop.visible: pop.shut()


## Turned from upright to sideways or back: whatever is open is built again for the new glass.
var was_tall := false
func _turned() -> void:
	was_tall = Phone.tall_; if not big or panels == null: return
	var f := get_viewport().gui_get_focus_owner(); if f: f.release_focus()
	for w: Tween in [side_way, sheet_way]: if w: w.kill()
	side_for = Vector2.ZERO; panels.fixed = Vector2.ZERO; fell = 0.0; dock.place(); if pop.visible and pop.kind == "sheet": pop.shut()
	elif pop.visible: pop.open(pop.kind, pop.last)


func _measure() -> void:
	var w := get_window(); var s := minf(w.size.x / 1280.0, w.size.y / 720.0); var dots := DisplayServer.screen_get_dpi(w.current_screen) / 96.0; K = clampf(s if s < 1.0 else maxf(1.0 + (s - 1.0) * 0.45, minf(s, dots)), 0.75, 2.6)
	if game.settings.ui == 0: K = maxf(0.75, K * 0.88)
	elif game.settings.ui == 2: K = clampf(s, K, 2.6)        # as large as everything still has its place
	if Phone.on: K = Phone.scale(w.size, game.settings.ui); Phone.look(w.size, K); TOP = Hud.Bar.LOW + Phone.edge.y if Phone.tall_ else Hud.Bar.TALL
	w.content_scale_factor = K; W = w.size.x / K; size = Vector2(W, _tall())


## The part of the land that fills the picture. The chest, the town and the boss are always in the free part of it.
func _frame() -> void:
	var t := _tall(); var whole := front != null or not inside or not watching.is_empty(); area = Rect2(0, 0, W, t)
	vista.near.trees.visible = whole
	if not whole:
		var f := free_rect(); area.size.y = f.end.y; var s := maxf(minf(f.size.x / TOWN, f.size.y / 610.0), area.size.y / 2300.0); var w := minf(W / s, 2080.0); var h := area.size.y / s; var x := -10.0 - (f.position.x + (f.size.x - TOWN * s) / 2) / s
		if Phone.on: x = maxf(x, Vista.X0); w = minf(W / s, Vista.X1 - x); seen_to = Rect2(x, 604.0 + minf(FOOT / s, 176.0) - h, w, h); return        # the upgrades stand where the land ends
		seen_to = Rect2(clampf(x, Vista.X0, Vista.X1 - w), 604.0 + minf(FOOT / s, 176.0) - h, w, h); return
	var h := 1280.0 * area.size.y / area.size.x; var wide := 1280.0        # wide windows see more land, tall ones more sky
	if h < 640.0: h = 640.0; wide = h * area.size.x / area.size.y
	if Phone.tall_ and front: wide = 700.0; h = wide * area.size.y / area.size.x; seen_to = Rect2(540.0 - wide / 2, 720.0 - h, wide, h); return
	if Phone.tall_ and not watching.is_empty(): wide = minf(1030.0, 2400.0 * area.size.x / area.size.y); h = wide * area.size.y / area.size.x; seen_to = Rect2(865.0 - wide / 2, 720.0 - h, wide, h); return        # where the fight is, and every bag
	h = minf(h, 2400.0)
	if wide > 2080.0: wide = 2080.0; h = 585.0        # wider than any screen: the picture stays whole, with dark at both ends
	seen_to = Rect2(640.0 - wide / 2, 720.0 - h, wide, h)


## Minimized. Without a screen Godot says so of every window, and then the tests would run asleep and never change size.
static func _low(w: Window) -> bool: return w.mode == Window.MODE_MINIMIZED and DisplayServer.get_name() != "headless"


func _sized() -> void:
	var w := get_window()
	if _low(w) or w.size.x < 64 or w.size.y < 64: return
	if not settling and not "--offscreen" in args:
		game.settings.screen = w.current_screen
		if w.mode == Window.MODE_MAXIMIZED: game.settings.maxed = true
		elif w.mode == Window.MODE_WINDOWED: game.settings.maxed = false; game.settings.win_w = w.size.x; game.settings.win_h = w.size.y
	_measure(); if Phone.tall_ != was_tall: _turned()
	_apply()


func _window() -> void:
	RenderingServer.set_default_clear_color(Pal.INK if big else Color.BLACK)
	if big: _open_window(); return
	var ww := get_window()
	if ww.mode != Window.MODE_WINDOWED: ww.mode = Window.MODE_WINDOWED
	ww.min_size = Vector2i.ZERO; ww.borderless = true; ww.unresizable = true; ww.transparent = true; ww.transparent_bg = true
	K = SIZES[clampi(game.settings.size, 0, 2)]; var w := get_window(); var n := DisplayServer.get_screen_count()
	var s: int = game.settings.screen if game.settings.screen >= 0 and game.settings.screen < n else DisplayServer.get_primary_screen()
	var u := DisplayServer.screen_get_usable_rect(s); if u.size.x < 1: u = Rect2i(0, 0, 1920, 1040)        # without a screen, in tests
	var tall := mini(int(TALL * K), u.size.y)
	w.always_on_top = game.settings.top; w.size = Vector2i(u.size.x, tall); w.position = Vector2i(u.position.x, u.end.y - tall); w.content_scale_factor = K
	if "--offscreen" in args: w.always_on_top = false; w.position = Vector2i(20000, 0)      # tests draw out of sight
	W = u.size.x / K; size = Vector2(W, tall / K); Engine.max_fps = game.settings.fps


func _tall() -> float: return get_window().size.y / K


## Only the strip and the open panel take clicks. Everything else goes to whatever is behind.
func _region() -> void:
	if big: return
	var t := _tall(); var top := t - BAR - (0.0 if game.settings.folded else (World.H + HEAD if not watching.is_empty() else World.H - 6.0)); var p := PackedVector2Array([Vector2(0, top)])
	if panels.visible:
		var r := Rect2(panels.position, panels.size).grow(3)
		if r.position.y < top: p.append_array([Vector2(r.position.x, top), r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, top)])
	p.append_array([Vector2(W, top), Vector2(W, t), Vector2(0, t)])
	for i in p.size(): p[i] *= K
	if get_window().mouse_passthrough_polygon != p: get_window().mouse_passthrough_polygon = p


func _shadowed(l: Label, a := 0.6, r := 5) -> Label: l.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.06, a)); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_outline_size", r); return l


## A soft darkness behind words that lie on the picture. Drawn under the letters.
func _veil(on: Control, where: Callable) -> void:
	var v := Control.new(); v.show_behind_parent = true; v.top_level = false; v.mouse_filter = MOUSE_FILTER_IGNORE; on.add_child(v, false, Node.INTERNAL_MODE_BACK); on.draw.connect(v.queue_redraw)
	v.draw.connect(func() -> void: v.draw_texture_rect(Pal.glow_tex(), where.call(), false, Color(0.03, 0.05, 0.12, 0.80)))


## A dark board behind a line of words that lies on a bright sky, as wide as the words.
func _plate(on: Label, fs: int) -> void:
	var v := Control.new(); v.show_behind_parent = true; v.mouse_filter = MOUSE_FILTER_IGNORE; on.add_child(v, false, Node.INTERNAL_MODE_BACK); on.draw.connect(v.queue_redraw)
	v.draw.connect(func() -> void:
		if on.text == "": return
		var tw := on.get_theme_font("font").get_string_size(on.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var x := (on.size.x - tw) / 2 if on.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 0.0; var s := Kit.tab(0); s.bg.a = 0.90; v.draw_style_box(s, Rect2(x - 18, -7, tw + 36, on.size.y + 13)))


func _build_window() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	view = SubViewport.new(); view.disable_3d = true; view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(view)
	vista = Vista.new(); world = vista; view.add_child(world); world.setup(W); world.scene_line.connect(_caption); world.scene_done.connect(_scene_done); world.cue.connect(_hear)
	pic = Sprite2D.new(); pic.texture = view.get_texture(); pic.centered = false; pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; add_child(pic)
	caption = Kit.col(2); caption.alignment = BoxContainer.ALIGNMENT_CENTER; cap_title = _shadowed(Kit.text("", 34, Pal.CREAM, "serif"), 0.55, 3); cap_line = _shadowed(Kit.text("", 19, Pal.CREAM.darkened(0.05), "serif"), 0.55, 3);
	for l: Label in [cap_title, cap_line]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; caption.add_child(l)
	caption.modulate.a = 0; caption.mouse_filter = MOUSE_FILTER_IGNORE; add_child(caption); _veil(cap_title, func() -> Rect2: return Rect2(cap_title.size.x / 2 - 620, -70, 1240, 230))
	hud = Control.new(); hud.mouse_filter = MOUSE_FILTER_IGNORE; add_child(hud); bar = hud; bar_row = hud; act = Control.new(); act.mouse_filter = MOUSE_FILTER_IGNORE; hud.add_child(act)
	was_tall = Phone.tall_; Phone.buzz_on = game.settings.buzz; Phone.turn(game.settings.turn); tap = Hud.Tap.new(); tap.button_down.connect(func() -> void: held_for = 0.0; _gather()); act.add_child(tap); head = BossPlate.new(); head.pressed.connect(func() -> void: _go("raid")); head.act.connect(func(what: String, arg: Variant) -> void: _do(what, arg)); act.add_child(head); clan = ClanCard.new(); clan.act.connect(func(what: String, arg: Variant) -> void: _do(what, arg)); act.add_child(clan)
	plaque = StationCard.Plaque.new(); plaque.pressed.connect(_lead); plaque.later.pressed.connect(func() -> void: game.touch(); game.put_off("guild"); sound.say("tick"); _goals()); act.add_child(plaque); shifts = Hud.Job.new(); shifts.pressed.connect(func() -> void: _do("shifts", null)); act.add_child(shifts); tracker = GoalsTracker.new(); tracker.setup(self)
	fest = FestivalSign.new(); fest.setup(self)
	side = Panels.new(); side.slim = true; hud.add_child(side); side.setup(game); side.wants.connect(_do); dim = ColorRect.new(); dim.color = Color(0.02, 0.03, 0.08, 0.55); dim.visible = false; dim.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _close_page()); hud.add_child(dim)
	panels = Panels.new(); hud.add_child(panels); panels.setup(game); panels.wants.connect(_do); opener = "yard"; closer = Hud.Close.new(); closer.visible = false; closer.pressed.connect(_close_page); hud.add_child(closer)
	dock = Dock.new(); dock.visible = false; hud.add_child(dock); dock.setup(game.settings.motion); dock.chosen.connect(_toggle); icons = dock.items.duplicate()
	top = Hud.Bar.new(); hud.add_child(top); top.setup(game); purse = top.purse; supplies = top.cash; rate = top.rate; icons.settings = top.settings; top.settings.pressed.connect(func() -> void: _toggle("settings")); top.who.pressed.connect(func() -> void: panels.open("class")); top.badge.pressed.connect(func() -> void: panels.open("rebuild"));
	toasts = Toasts.new(); toasts.chosen.connect(_go); hud.add_child(toasts);
	tag = PanelContainer.new(); tag.add_theme_stylebox_override("panel", Kit.flat(Color(Pal.PANEL, 0.95), 3, Pal.GOLD_D, 10, 4)); tag_text = Kit.text("", 14); tag.add_child(tag_text); tag.visible = false; tag.mouse_filter = MOUSE_FILTER_IGNORE; add_child(tag)
	visits = Visits.new(); add_child(visits); visits.setup(self); shade = ColorRect.new(); shade.color = Color(0.02, 0.03, 0.08, 0.66); shade.visible = false; shade.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and pop.kind != "lit": pop.shut()); add_child(shade)
	pop = Panels.new(); add_child(pop); pop.setup(game); pop.wants.connect(_do); pop.back = panels; Fingers.begin(self); panels.pop = pop; side.pop = pop; coins = Hud.Coins.new(); add_child(coins); struck.connect(_recoil)


## What is on screen depends on how far you have come. Nothing appears before it means something.
func _unlock() -> void:
	if not big: return
	var r := game.rules; var old := game.road.size() > 0 or r.begun_again(); var n := 0
	purse.visible = game.clicks > 0 or r.bank > 0.0 or r.lv[0] > 1 or old; rate.visible = "stone" in game.met or r.lv[0] > 1 or r.best > 0 or old
	for k: String in dock.items: n += 1; if dock.offer(k, _has(k)) and k != "yard": note({raid = "e:sword", company = "moves", gear = "e:shield", goals = "jobs"}[k], Hud.words.toast.new % (dock.items[k] as Dock.Item).word, Hud.words.toast.about[k], k, 9.0)
	if dock.visible != dock.any() or side.visible != (_side_on() and opener == "yard"): dock.visible = dock.any(); _layout(true)
	plaque.visible = not game.goal_now().is_empty() or not done_step.is_empty(); if arrived and not shifts.visible and dock.settled and game.shifts_worked == 0 and "quest" in game.met: note("jobs", Hud.words.toast.new % Hud.words.jobs.get_slice(" ", 0), Hud.words.toast.about.quests, "", 9.0)
	shifts.visible = arrived; tap.visible = watching.is_empty() and opener == "yard"


## Whether a page means something yet.
func _has(k: String) -> bool: return game.page_open(k)


## Show where the current step is done.
func _lead() -> void:
	game.touch(); var id := _wanted(); var step: String = game.goal_now().get("id", "")
	if step == "stone": _gather()
	elif step in ["supply", "fight"] and id == "raid": _close_page(); sound.say("tick"); head.motion = game.settings.motion; head.call_out()
	elif id in ["raid", "company", "gear"]: _go(id)
	elif id == "rebuild": panels.open("rebuild")
	elif id == "chest": _close_page(); _gather()
	elif id == "goals":
		if tracker.lit: _close_page(); tracker._press()
	elif id == "shift": _do("shifts", null)
	elif id != "": _point_card(id)


## What the step you are on asks for: the id of a card, "raid" for that page, "shift" for the small job. See Game.goal_card.
func _wanted() -> String: return game.goal_card(game.goal_now())


## What the boss you fight is weak to.
func _weak() -> int: var raid: Raid = game.feature("raid"); return int(GuildState.boss(raid.target()).weak)


func shop_() -> Shop: return side.shop if big else panels.shop
## Bring a card of the grid into view and let it light up.
func _point_card(id: String) -> void:
	_go("yard"); sound.say("tick"); if side.shop: side.shop.point(id)


## One goal at a time. When it is met, say so, and leave a breath before the next.
func _goals() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	if t > done_until:
		var met := game.goal_step(); done_step = met if met.get("id", "") == goal_shown else {}
		if not done_step.is_empty(): done_until = t + 2.2; sound.say("goal")
	var g := game.goal_now() if done_step.is_empty() else done_step
	goal_shown = g.get("id", ""); plaque.wait(goal_shown == "guild" and done_step.is_empty()); if g.is_empty(): return
	if goal_shown != "guild": asked_since = t
	elif opener == "company": looked = true
	elif looked or t - asked_since > 180.0: looked = false; asked_since = t; game.put_off("guild")        # they have looked and closed the page, or do not want to: on with something else
	plaque.put(game.goal_title(g), "Done" if not done_step.is_empty() else _help(g), 1.0 if not done_step.is_empty() else game.goal_share(g.id), not done_step.is_empty())


func _help(g: Dictionary) -> String:
	var c: ShopCard = side.shop.cards.get(game.goal_card(g)) if side.visible and side.shop else null
	if c and ShopGoods.mode == "ten" and c.state == ShopCard.OPEN and not c.can and game.card_cost(c.id) <= game.rules.bank: return Hud.words.goals.single % c.title        # it can be paid for, but not ten at once
	var raid: Raid = game.feature("raid"); if g.id != "fight" or raid.phase() != "fight" or raid.ready(): return game.goal_help(g)
	return Hud.words.goals.train % [Game.span(ceilf(raid.next_hit())), raid.words.bars[_weak()].name]


var asked_since := 0.0; var looked := false        # about the step that asks for a clan


## The next plot, and the little arrow over what is worth doing.
func _point() -> void:
	if not big: return
	var r := game.rules; var k := r.best + 1; var open_ := k < Rules.STATIONS and (r.begun_again() or (k == 1 and "pick5" in game.met) or (k > 1 and r.bank + r.rate() * 240.0 >= r.price(k)))
	vista.set_plot(k if open_ else (k if vista.plot_k == k else -1), open_ and r.can_afford(k, 1)); vista.set_nudge(-1); if side.shop: side.shop.want(_wanted())


## soft: the picture glides to its new place.
func _layout(soft := false) -> void:
	var t := _tall(); size = Vector2(W, t); _frame(); pic_w = minf(area.size.x, area.size.y * seen_to.size.x / seen_to.size.y); pic_h = minf(area.size.y, pic_w * seen_to.size.y / seen_to.size.x + 0.5); var px := _px(); var over := clampf(2400.0 / px.x, 1.0, 1.25); var z := Vector2i((Vector2(px) * over).round())
	if view.size != z: view.size = z; view.render_target_update_mode = SubViewport.UPDATE_ONCE
	pic.scale = Vector2(pic_w, pic_h) / Vector2(z); pic.position = area.position + Vector2(0.0 if Phone.on else (area.size.x - pic_w) / 2, area.size.y - pic_h); if glide: glide.kill()
	if soft and game.settings.motion and watching.is_empty(): glide = create_tween(); glide.tween_method(_see, seen, seen_to, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else: _see(seen_to)
	for c: Control in [hud, shade]: c.size = Vector2(W, t)
	if front: front.size = Vector2(W, t); front._fit()
	caption.position = Vector2(W * 0.08, t - 112); caption.size = Vector2(W * 0.84, 96); if Phone.tall_: caption.position.y = Phone.edge.y + t * 0.13
	for l: Label in [cap_title, cap_line]: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if Phone.tall_ else TextServer.AUTOWRAP_OFF
	top.size = Vector2(W, TOP); dock.position = Vector2(0, TOP); dock.size = Vector2(Phone.edge.x + DOCK, t - TOP); if Phone.tall_: dock.position.y = t - Dock.LOW - Phone.edge.w; dock.size = Vector2(W, Dock.LOW + Phone.edge.w)
	if Phone.on: dock.place(); dock.queue_redraw(); top.turn()
	top._fit()
	dim.position = Vector2(_dock(), TOP); dim.size = Vector2(W - _dock(), t - TOP)
	pop.room = clampf(t - 246.0, 200.0, 528.0); _show_page(); _place(); _place_act()
func _px() -> Vector2i: return Vector2i((Vector2(pic_w, pic_h) * K).round())
func _see(r: Rect2) -> void: seen = r; var k := Vector2(view.size) / seen.size; world.scale = k; world.position = -seen.position * k; vista.fit(seen, _px())


## The upgrades beside the town, and the page over it. Both are built again when their room has changed.
func _show_page() -> void:
	if not big: return
	var there := front == null and inside and watching.is_empty(); var on := _side_on(); var r := side_rect(); vista.fx.visible = true; if Phone.tall_: r = Rect2(0, r.position.y, W, _tall() - TOP - _nav())        # built for all of it, shown as far as it is up
	if on and opener != "yard" and side.shop: side.visible = false        # a page has the window to itself
	elif on and side_for == r.size and side.shop: side.visible = true; side.refresh()
	elif on and Phone.tall_: side_for = r.size; side.fixed = r.size; side.due = "yard"; side.open("yard"); _sheet(stop_tall(stop))
	elif on and (not side.visible or side_for != r.size or side.shop == null):
		var slides: bool = not side.visible and game.settings.motion and not upright(); side_for = r.size; side.fixed = r.size; side.due = "yard"; side.open("yard"); side.position = r.position; if slides: side.position.x = W; side_way = side.create_tween(); side_way.tween_property(side, "position:x", r.position.x, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	elif not on and side.visible: side.visible = false
	if on and side_for == r.size and not side.position.is_equal_approx(r.position) and upright() and not Phone.tall_: side.position = r.position
	if Phone.on and not Phone.tall_ and on and side_for == r.size and not (side_way and side_way.is_running() and side.get_meta("to", r.position) == r.position): side.position = r.position; if side_way: side_way.kill()
	side.set_meta("to", r.position); _fit_side(); var over_ := there and opener != "yard"; var room := Vector2(W - _dock(), _tall() - TOP - _nav()); var z := Vector2(clampf(room.x - 100.0, 860.0, 1560.0), minf(room.y - 28.0, 940.0)).floor(); if opener == "settings": z.x = 830.0
	if opener == "goals": z = z.min(Vector2(1280, 780))
	if Phone.on: z = room.floor()        # a page has all of it, and its x stands in the bar
	if over_:
		panels.due = opener; if not panels.visible or panels.kind != opener or panels.fixed != z: panels.fixed = z; panels.open(opener)
	else: panels.close()
	panels.shop = side.shop if not over_ else null; panels.size = z; panels.position = (Vector2(_dock(), TOP) + (room - z) / 2).round(); dim.visible = over_; closer.visible = over_ and (not Phone.tall_ or opener == "settings"); closer.position = panels.position + Vector2(z.x - 21.0, -17.0); if Phone.on: closer.position = Vector2(W - Phone.edge.z - 46.0, (TOP - 38.0) / 2) if not Phone.tall_ else Vector2(W - 49.0, Phone.edge.y + 9.0); closer.move_to_front()
	if Phone.tall_: top.settings.visible = not closer.visible
	else: top.settings.visible = true
	if top.shut != (over_ and Phone.on and not Phone.tall_): top.shut = not top.shut; top._fit()
	if over_: _fit_page()
	_doze()


## The settings are as tall as what is in them.
func _fit_page() -> void:
	if opener != "settings" or not panels.visible or panels.kind != opener or Phone.on: return
	var h := minf(panels.fixed.y, ceilf(panels.body.get_combined_minimum_size().y) + 42.0); if absf(h - panels.size.y) < 0.5: return
	panels.custom_minimum_size.y = h; panels.size.y = h; panels.position.y = roundf(TOP + (_tall() - TOP - h) / 2); closer.position.y = panels.position.y - 17.0


## The upgrades are only as tall as what there is to buy.
func _fit_side() -> void:
	if not side.visible or side.shop == null: return
	if Phone.tall_:
		if pulling or (sheet_way and sheet_way.is_running()) or absf(stop_tall(stop) - sheet_h) < 0.5: return
		_sheet(stop_tall(stop)); _layout(true); return
	var h := minf(side_for.y, ceilf(side.shop.need()) + 12.0); if absf(h - side.size.y) < 0.5: return
	side.shop.tall(h - 12.0); side.custom_minimum_size = Vector2(side_for.x, h); side.size = side.custom_minimum_size


## Go to a page. The town with the upgrades beside it is where you come back to.
func _go(k: String) -> void:
	if k == "achieve":        # a tab of the page Goals
		k = "goals"; GoalsPanel.tab = 4; if panels.visible and opener == k: for p: Node in panels.find_children("*", "", true, false): if p is GoalsPanel: (p as GoalsPanel).show_tab(4)
	if not big: if not panels.visible or opener != k: _toggle(k)
	if not big: return
	if pop.visible: pop.shut()
	if visits.offer.visible: visits.offer.shut()
	if k == "yard": var was := opener; opener = k; if was != k: _show_page(); sound.say("page")
	if k == "yard": _shop(true); _icons(); return
	if opener == k and panels.visible: return
	sound.say("page"); opener = k; _show_page(); _icons()
func _close_page() -> void: if opener != "yard": sound.say("page"); opener = "yard"; _show_page(); _icons()
## Opens or closes the upgrades beside the town.
func _shop(yes: bool) -> void: if bool(game.settings.shop) != yes: game.settings.shop = yes; sound.say("page"); _layout(true); _icons()


## What lies on the town: the step you are on, whoever speaks and the notes in the sky at the left, the raid over its boss, the quests and the next goal below the road.
func _place_act() -> void:
	var f := free_rect(); var x := f.position.x + 14.0; var y := TOP + 12.0; var there := opener == "yard"; var foot := f.end.y - 70.0
	head.wide = BossPlate.SLIM if f.size.x < 700.0 else BossPlate.WIDE
	if Phone.on: x = f.position.x + 8.0; y = TOP + 8.0; foot = f.end.y - 63.0; clan.slim = _side_on(); shifts.custom_minimum_size.x = clampf(f.size.x * 0.44, 140.0, 176.0); GoalsTracker.WIDE = clampf(f.size.x - 24.0 - shifts.custom_minimum_size.x, 130.0, 214.0)
	plaque.custom_minimum_size.x = clampf(f.size.x - 28.0, 380.0, 520.0); if Phone.on: plaque.custom_minimum_size = Vector2(clampf(f.size.x - 16.0, 260.0, 460.0), 72.0)
	if Phone.tall_: clan.slim = true; plaque.custom_minimum_size = Vector2(W - 16.0, 72.0); shifts.custom_minimum_size.x = 168.0; GoalsTracker.WIDE = W - 24.0 - (168.0 if shifts.visible else 0.0)
	plaque.size = plaque.custom_minimum_size; plaque.position = Vector2(x, y); if plaque.visible: y += plaque.size.y + 8.0
	shifts.size = Vector2(shifts.custom_minimum_size.x, 56); shifts.position = Vector2(x, foot); tracker.position = Vector2(x + (shifts.size.x + (8.0 if Phone.on else 10.0) if shifts.visible else 0.0), foot)
	var beast := world.tower.top() * world.tower.scale.y; var at := _to_ui(Vector2(world.tower_x, world.base - beast)); head.position = Vector2(clampf(at.x - head.size.x / 2, f.position.x + 12.0, f.end.x - head.size.x - 12.0), maxf(at.y - head.size.y - 16.0, y)).round(); if absf(head.tip - at.x + head.position.x) > 0.5: head.tip = at.x - head.position.x; head.queue_redraw()
	var box := _to_ui(vista.over_chest() if big else world.slot(0) + Vector2(-16, -58)); tap.position = Vector2(maxf(f.position.x + 6.0, box.x - tap.size.x / 2), box.y - tap.size.y - 6); tap.tip = box.x - tap.position.x
	y = fest.place(f, x, y, foot)
	if visits.offer.visible: clan.visible = false        # the offer takes its place until it is answered
	if clan.visible: clan.position = Vector2(x, y).round(); y += clan.size.y + 8.0; if Phone.on and head.position.x < clan.position.x + clan.size.x + 8.0: head.position.y = maxf(head.position.y, y)        # with large text there is little sky
	if visits.offer.visible: visits.offer.position = Vector2(x, y) if not Phone.tall_ else Vector2((W - visits.offer.size.x) / 2, _tall() - _nav() - visits.offer.size.y - 10.0).round(); y += visits.offer.size.y + 8.0
	if Phone.tall_: toasts.place(Vector2((W - Toasts.WIDE) / 2, foot - 62.0 if there else Phone.edge.y + 3.0).round(), true); visits.line.position = Vector2(W - 62.0 - visits.line.size.x, Phone.edge.y + 18.0); vista.cam_to = 0.0; return
	toasts.place(Vector2(x, y) if there and not Phone.on else Vector2(W - 80.0 - Toasts.WIDE - (Phone.edge.z + 44.0 if Phone.on else 0.0), (TOP - 44.0) / 2), not there or Phone.on); visits.line.position = Vector2(top.end(), 18); vista.cam_to = 0.0


func _build() -> void:
	if big: _build_window(); return
	mouse_filter = MOUSE_FILTER_IGNORE; var t := _tall()
	view = SubViewport.new(); view.transparent_bg = true; view.disable_3d = true; view.size = Vector2i(int(W * 2), int((World.H + HEAD) * 2)); view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(view)
	world = World.new(); world.scale = Vector2(2, 2); world.position.y = HEAD * 2; view.add_child(world); world.setup(W); world.scene_line.connect(_caption); world.scene_done.connect(_scene_done); world.cue.connect(_hear)
	pic = Sprite2D.new(); pic.texture = view.get_texture(); pic.centered = false; pic.scale = Vector2(0.5, 0.5); pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; pic.offset.y = -HEAD * 2; var m := ShaderMaterial.new(); m.shader = load("res://shaders/strip.gdshader"); pic.material = m; add_child(pic)
	caption = Kit.col(2); caption.alignment = BoxContainer.ALIGNMENT_CENTER; cap_title = Kit.text("", 30, Pal.CREAM, "serif"); cap_line = Kit.text("", 17, Pal.CREAM.darkened(0.08), "serif")
	for l: Label in [cap_title, cap_line]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.06, 0.75)); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_outline_size", 7); caption.add_child(l)
	caption.modulate.a = 0; caption.mouse_filter = MOUSE_FILTER_IGNORE; add_child(caption)
	hint = Kit.text("", 17, Pal.CREAM, "serif"); hint.modulate.a = 0; hint.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.06, 0.8)); hint.add_theme_constant_override("shadow_offset_x", 0); hint.add_theme_constant_override("shadow_offset_y", 1); hint.add_theme_constant_override("shadow_outline_size", 1); add_child(hint); _plate(hint, 17)
	tag = PanelContainer.new(); tag.add_theme_stylebox_override("panel", Kit.flat(Color(Pal.PANEL, 0.95), 3, Pal.GOLD_D, 9, 3)); tag_text = Kit.text("", 14); tag.add_child(tag_text); tag.visible = false; tag.mouse_filter = MOUSE_FILTER_IGNORE; add_child(tag)
	bar = Control.new(); add_child(bar); bar.draw.connect(_draw_bar); var h := Kit.row(0); h.set_anchors_preset(PRESET_FULL_RECT); var pad := Kit.pad(h, 22, 2, 12, 0); pad.set_anchors_preset(PRESET_FULL_RECT); bar.add_child(pad); bar_row = pad
	h.add_child(Kit.Bundle.new(0.62)); h.add_child(Kit.gap(9)); supplies = Kit.text("0", 21, Pal.CREAM, "serif"); supplies.custom_minimum_size.x = 98; h.add_child(supplies); rate = Kit.text("", 14, Pal.MUTED); rate.custom_minimum_size.x = 172; h.add_child(rate)
	pill = Kit.Pill.new(); pill.tooltip_text = "The best upgrade you can buy next"; pill.pressed.connect(func() -> void: _do("buy", -1)); h.add_child(pill); h.add_child(Kit.gap(10)); shifts = Hud.Job.new(true); shifts.pressed.connect(func() -> void: _do("shifts", null)); h.add_child(shifts)
	h.add_child(Kit.push()); clock = Kit.button("", "quiet", 14); clock.size_flags_vertical = SIZE_SHRINK_CENTER; clock.pressed.connect(func() -> void: _toggle("raid")); h.add_child(clock); h.add_child(Kit.gap(14))
	for i: Array in [["yard", "Upgrades  (1)"], ["company", "Your guild  (2)"], ["raid", "This week's raid  (3)"], ["gear", "What you wear on raids  (4)"], ["goals", "Your goals  (5)"], ["settings", "Settings  (6)"]]:
		var b := Kit.Icon.new(i[0], i[1]); b.pressed.connect(func() -> void: _toggle(i[0])); icons[i[0]] = b; h.add_child(b)
	var f := Kit.Icon.new("fold", "Hide the scene"); f.pressed.connect(func() -> void: _do("set", ["folded", not game.settings.folded])); icons.fold = f; h.add_child(f)
	panels = Panels.new(); add_child(panels); panels.setup(game); panels.wants.connect(_do); panels.closed.connect(func() -> void: opener = ""; _icons());


func _apply() -> void:
	if big:
		_layout(); Engine.max_fps = game.settings.win_fps
		if front == null and arrived and world.motion and not game.settings.motion: _people()
		world.set_motion(game.settings.motion); _comfort(); return
	var t := _tall(); size = Vector2(W, t); pic.position = Vector2(0, t - BAR - World.H); pic.visible = not game.settings.folded; view.render_target_update_mode = SubViewport.UPDATE_DISABLED if game.settings.folded else SubViewport.UPDATE_ALWAYS
	bar.position = Vector2(0, t - BAR); bar.size = Vector2(W, BAR); caption.position = Vector2(W * 0.03, t - BAR - World.H + 10); caption.size = Vector2(W * 0.40, 90); hint.position = Vector2(34, t - BAR - 122)
	world.awake = not game.settings.folded; world.process_mode = Node.PROCESS_MODE_DISABLED if game.settings.folded else Node.PROCESS_MODE_INHERIT; 
	if arrived and world.motion and not game.settings.motion: _people()        # nobody freezes halfway in
	world.set_motion(game.settings.motion); _comfort(); (icons.fold as Kit.Icon).on = game.settings.folded; (icons.fold as Kit.Icon).tooltip_text = "Show the scene" if game.settings.folded else "Hide the scene"; icons.fold.queue_redraw()


func _icons() -> void: for k: String in icons: var on: bool = opener == k if k != "yard" or not big else side.visible and opener == "yard"; icons[k].on = on; icons[k].queue_redraw()


## The top edge of the bar is the week itself: a thin amber line with ten small marks, one for each step of being ready.
func _draw_bar() -> void:
	bar.draw_rect(Rect2(0, 0, W, BAR), Pal.INK); bar.draw_rect(Rect2(0, 0, W, 3), Pal.LINE); var v: float = game.feature("raid").share(); bar.draw_rect(Rect2(0, 0, W * v, 3), Pal.EMBER)
	for i in range(1, 10): bar.draw_rect(Rect2(W * i / 10.0 - 1, 0, 2, 7), Pal.EMBER if v >= i / 10.0 else Pal.FAINT)


func _clock(raid: Raid) -> void:
	var yes := raid.ready(); var w := Hud.words; var at := raid.phase(); var s: String = w.raid.none_title if at == "none" else w.raid.pick if at == "pick" else w.start % game.week_info(raid.target()).tower if yes else w.raid.supplies % int(raid.share() * 100.0) if at == "prepare" else w.raid.health % ceili(100.0 - raid.share() * 100.0); clock.visible = raid.open()
	if s != clock.text: clock.text = s; Kit.paint(clock, "go" if yes else "quiet")


func _toggle(k: String) -> void:
	if not watching.is_empty(): return
	game.touch()
	if big:
		if pop.visible: pop.shut()
		Phone.buzz("turn")
		if k == "yard" and opener == "yard" and Phone.tall_: sound.say("page"); sheet_to(1 if stop != 1 else 0)
		elif k == "yard" and opener == "yard": _shop(not game.settings.shop)
		elif k == opener and k != "yard": _close_page()
		else: _go(k)
		return
	if panels.visible and opener == k: panels.shut(); return
	sound.say("page"); opener = k; panels.open(k); _icons(); _place()


func _place() -> void:
	if big:
		shade.visible = pop.visible; if not pop.visible: popped = ""; fell = 0.0; return
		if Phone.tall_:
			pop.reset_size(); if popped != pop.kind: var up := popped == ""; popped = pop.kind; if up: fell = pop.size.y if game.settings.motion else 0.0; _fall(0.0, 0.26)
			pop.position = Vector2(0, _tall() - pop.size.y + fell).round(); shade.color.a = (0.0 if pop.kind == "lit" else 0.62) * clampf(1.0 - fell / maxf(1.0, pop.size.y), 0.0, 1.0); return
		pop.reset_size(); pop.position = Vector2(maxf(W * 0.045, Phone.edge.x + 8.0 if Phone.on else 0.0) if pop.kind == "lit" else maxf((W - pop.size.x) / 2, Phone.edge.x if Phone.on else -9999.0), maxf(10.0, (_tall() - pop.size.y) / 2)).round(); shade.color.a = 0.0 if pop.kind == "lit" else 0.62; return
	if not panels.visible: return
	panels.reset_size(); var x := W - panels.size.x - 14; panels.position = Vector2(x, maxf(4, _tall() - BAR - panels.size.y - (12 if game.settings.folded else 26))).round()


# ---- each frame

func _process(d: float) -> void:
	if big and view and not asleep: _paint()
	game.greeting = panels != null and over().kind == "away"; if toasts: toasts.hold = game.greeting
	if front: slow += d; if slow > 0.25: slow = 0.0; _doze()
	if front or (big and not inside) or away_: return
	if absf(game.now() - game.last_seen) > 60.0: _returned(game.advance(game.now()))        # the PC slept, or its clock was changed. Not a visit: nobody touched anything
	else: game.advance(game.now())
	(game.feature("guild") as Guild).link.poll((game.feature("guild") as Guild).profile)
	if not big: (pic.material as ShaderMaterial).set_shader_parameter("fade", 0.12 if not watching.is_empty() else 0.36)
	var r := game.rules; var b := r.bank
	shown = b if absf(b - shown) < maxf(1.0, b * 0.001) else lerpf(shown, b, 1.0 - exp(-d * 9.0)); supplies.text = Kit.num(floorf(shown) if shown < 1000 else shown); slow += d; saved += d
	var q := r.best_buy(); var k: int = q.k
	if k >= 0 and pill:
		var n := Panels.buy_count(r, k); var c := r.price_n(k, n); pill.put(("Open " if r.lv[k] == 0 else "Upgrade ") + the(game.content.stations[k].name), "" if r.lv[k] == 0 else "to level %d" % (r.lv[k] + n), Kit.cost(c), b / maxf(c, 0.01), r.can_afford(k, n))
	if later > 0:
		later -= 1; if later == 1: tracker.tick()
		else: _marks(game.feature("raid"))
	if slow > 0.25:
		var raid: Raid = game.feature("raid"); slow = 0; rate.text = "+%s a second" % Kit.cash(r.rate()); shifts.visible = arrived; shifts.put(game)
		bar.queue_redraw(); panels.refresh(); if big: if opener == "yard" or ticks % 4 == 0: side.refresh()
		ticks += 1; if big: pop.refresh(); _fit_side(); top.put(game); clan.put(game.feature("guild")); clan.visible = clan.visible and not visits.offer.visible; head.motion = game.settings.motion; tap.motion = game.settings.motion; dock.motion = game.settings.motion; head.put(raid); tap.put("+" + Kit.cash(game.click_worth()), game.goal_now().get("id", "") == "stone"); _doze()
		else:
			_clock(raid); icons.raid.mark = raid.mark("raid") and opener != "raid"; icons.raid.queue_redraw(); icons.yard.mark = game.can_prestige() and opener != "yard"; icons.yard.queue_redraw(); for i_: String in ["company", "gear"]: icons[i_].mark = opener != i_ and game.features.any(func(f: Feature) -> bool: return f.mark(i_)); icons[i_].queue_redraw()
		_hints()
		if fest: fest.tick()
		if tracker: later = 2
		else:
			for i_: String in ["raid", "company", "gear", "goals"]: icons[i_].visible = _has(i_)
			icons.goals.mark = opener != "goals" and game.features.any(func(f: Feature) -> bool: return f.mark("goals")); icons.goals.queue_redraw()
		if world.stations.size() != _owned(): world.set_yard(_owned(), false, game.rules.lv)
		else: world.set_levels(game.rules.lv)
		var g: Guild = game.feature("guild"); arrived = arrived or _due(); if watching.is_empty() and world.people.size() != mini(FOLK, maxi(1, g.state().members.size() if g.has() else 1)): _people()
		if watching.is_empty(): _week()
		if big: _unlock(); _goals(); _point()
		if watching.is_empty() and game.unseen >= 0: _returned({})
	if saved > 20.0: saved = 0; _save()
	_place(); _region(); _hover()
	if big: _place_act(); _fit_page(); _hold(d); _hold_space(d); visits.tick()


func _week() -> void: var raid: Raid = game.feature("raid"); var n := raid.target(); world.set_week(game.week_info(n), n, raid.share(), 0)


## How things stand on each page, on its icon.
func _marks(raid: Raid) -> void:
	var on := func(k: String) -> bool: return opener != k and game.features.any(func(f: Feature) -> bool: return f.mark(k))
	dock.items.yard.dot(game.can_prestige()); var at := raid.phase(); var share := raid.share(); dock.items.raid.say("" if at in ["none", "pick"] else str(raid.hits()) if raid.ready() else "%d%%" % (ceili((1.0 - share) * 100.0) if at == "fight" else int(share * 100.0)), raid.mark("raid") and opener != "raid"); dock.items.raid.dot(at in ["none", "pick"] and raid.mark("raid"))
	var gl: Guild = game.feature("guild"); var arm: Armory = game.feature("armory")        # how much waits there, or a dot when it is nothing to count
	for k: String in ["company", "gear"]: var yes: bool = on.call(k); var many := 0 if not yes else arm.places.filter(arm.upgrade_in).size() if k == "gear" else gl.waits_for_you(); dock.items[k].say(str(many) if many > 0 else "", true); dock.items[k].dot(yes and many == 0)
	var n: int = tracker.ready_ + (game.feature("collection") as Collection).waiting().size() if game.feature("goals").open() else 0; dock.items.goals.say(str(n) if n > 0 else "", true); dock.items.goals.dot(n == 0 and on.call("goals"))


func _hints() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if big:        # the plaque says what to do, and the notes what happened
		if said != "": note("jobs", said, "", "", maxf(6.0, said_until - now)); said = ""
		vista.beckon.set_meta("on", watching.is_empty() and (tap.is_hovered() or (game.clicks < 10 and game.rules.best == 0 and game.rules.lv[0] == 1))); return
	var u: Dictionary = game.content.ui; var s := ""; var r := game.rules
	if not r.begun_again() and r.best == 0 and r.lv[0] == 1: s = u.welcome_2 if r.can_afford(0, 1) else u.welcome_1
	if said != "" and now < said_until: s = said
	if s != "" and hint.text != s: hint.text = s
	var to := 1.0 if s != "" and watching.is_empty() and not _folded() else 0.0
	if absf(hint.modulate.a - to) > 0.01: create_tween().tween_property(hint, "modulate:a", to, 0.25)


func _click_sound() -> void: if game.settings.click_sound: sound.say("stone")


## No need to draw what nobody can see, or to draw fast behind other windows.
func _doze() -> void:
	var w := get_window(); var low := _low(w)
	if low != asleep: asleep = low; world.awake = not low; view.process_mode = Node.PROCESS_MODE_DISABLED if low else Node.PROCESS_MODE_INHERIT        # Sunday waits too
	if big and view and low: view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var still := Time.get_ticks_msec() - last_input; var show_on := not watching.is_empty() and over().kind != "lit"; var busy := show_on or (w.has_focus() and still < 6000)
	Engine.max_fps = 5 if low else (game.settings.win_fps if busy else mini(30 if w.has_focus() and still < 60000 else 10 if Phone.on else 20, game.settings.win_fps))


## The town is two thirds of all there is to draw, and nothing in it moves fast: 30 pictures a second are enough, whatever the rest of the window does.
## While a raid is shown, or the picture itself moves, it keeps up.
const TOWN_FPS := 30.0
var painted := 0
func _paint() -> void:
	painted += 1; var each := maxi(1, roundi(Engine.max_fps / TOWN_FPS))
	if each == 1 or world.playing or (glide and glide.is_running()) or absf(vista.cam - vista.cam_to) > 0.2: view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	elif painted % each == 0: view.render_target_update_mode = SubViewport.UPDATE_ONCE
	elif view.render_target_update_mode == SubViewport.UPDATE_ALWAYS: view.render_target_update_mode = SubViewport.UPDATE_DISABLED


## Full speed the moment you move the mouse. Half of it when you are only watching.
func _input(e: InputEvent) -> void:
	last_input = Time.get_ticks_msec(); if game and inside and not away_ and (e is InputEventMouseButton or e is InputEventKey) and e.is_pressed(): game.act()
	if e is InputEventMouseButton and e.pressed: backed = -9000        # you are still playing
	if big and e is InputEventKey and e.keycode == KEY_SPACE and not e.echo:        # Space buys the best, not the button you clicked last. Only one chosen with the keyboard keeps it
		var f := get_viewport().gui_get_focus_owner(); if f is BaseButton and not f.has_focus(true): f.release_focus()
	if big and not asleep and Engine.max_fps < game.settings.win_fps: Engine.max_fps = game.settings.win_fps
	if big and inside and e is InputEventKey and e.keycode == KEY_ESCAPE and e.pressed and not e.echo and not get_viewport().gui_get_focus_owner() is LineEdit:        # while a tip is shown Godot would only close the tip, and the page would seem stuck
		_unhandled_input(e); get_viewport().set_input_as_handled()


func _to_world(at: Vector2) -> Vector2: return vista.through(seen.position + (at - pic.position) * seen.size / Vector2(pic_w, pic_h)) + Vector2(vista.cam, 0) if big else at - pic.position
func _to_ui(p: Vector2) -> Vector2: return pic.position + (vista.onto(p - Vector2(vista.cam, 0)) - seen.position) * Vector2(pic_w, pic_h) / seen.size if big else pic.position + p


const CHEST: Array[float] = [58.0, 68.0, 82.0, 98.0]        # how tall the chest looks at each of its four looks
## What is under the mouse in the full window: a person, a business, this week's target, or an old job on the horizon.
func _under(m: Vector2, folk_too: bool) -> Dictionary:
	if not world.stations.is_empty():        # nobody gets in the way of a click on the chest, and no house on the step above it
		var box := world.stations[0]; var high: float = CHEST[Station.look_at_level(0, game.rules.lv[0])] if big else 56.0; var half := 46.0 if big else 38.0; var low := 10.0
		if Phone.tall_: half = maxf(half, 28.0 * seen.size.x / pic_w); high = maxf(high, 86.0); low = 18.0        # the land is drawn small there, a finger is not
		if absf(box.position.x - m.x) < half and m.y < box.position.y + low and m.y > box.position.y - high: return _place_of(box)
	var v := visits.under(m); if not v.is_empty(): return v
	if folk_too:
		var best := -1; var near := 99.0        # whoever is nearest, but rather anybody than yourself
		var middle := world.stations.any(func(st: Station) -> bool: return absf(st.position.x - m.x) < 26 and m.y < st.position.y + 10 and m.y > st.position.y - world._reach(st.k).y)        # the middle of a building is the building, whoever stands there
		for i in world.people.size():
			var p := world.people[i]; var away := absf(p.position.x - m.x)
			if middle: continue
			if away < 12 and m.y < p.position.y + 5 and m.y > p.position.y - 50 and away + (30.0 if i == 0 else 15.0) < near: best = i; near = away + (30.0 if i == 0 else 15.0)
		if best >= 0: var p := world.people[best]; return {what = "person", i = best, say = p.who, at = p.position - Vector2(0, 54)}
	if vista.banner.visible and Rect2(vista.banner.position + Vector2(-2, -90), Vector2(48, 58)).has_point(m): return {what = "clan", say = "%s  ·  open Guild" % (game.feature("guild") as Guild).state().name, at = vista.banner.position + Vector2(20, -100)}
	if vista.plot_k >= 0 and vista.plot.visible: var q := world.slot(vista.plot_k); if absf(q.x - m.x) < 40 and m.y < q.y + 8 and m.y > q.y - 46: return {what = "plot", k = vista.plot_k, say = "Empty plot  ·  %s" % lower(str(game.content.stations[vista.plot_k].name)).trim_prefix("The "), at = q - Vector2(0, 50)}
	for i in range(world.stations.size() - 1, -1, -1):        # what stands in front of you on a higher step comes first
		var st := world.stations[i]; var r := world._reach(st.k); if absf(st.position.x - m.x) < r.x and m.y < st.position.y + 10 and m.y > st.position.y - r.y: return _place_of(st)
	for i in vista.marks.size():
		var b := vista.marks[i] + Vector2(vista.cam * 0.78, 0)
		if absf(b.x - m.x) < 13 and absf(b.y - 10 - m.y) < 22: return {what = "old", n = game.road.size() - 1 - i, say = game.week_info(game.road[game.road.size() - 1 - i].n).tower, at = b - Vector2(0, 30)}
	if absf(m.x - world.tower_x) < 124 and m.y < world.base + 8 and m.y > world.base - 330: return {what = "tower", say = "Raid boss: %s" % game.week_info(game.feature("raid").target()).tower, at = Vector2(world.tower_x, world.base - 350)}
	return {}


func _place_of(st: Station) -> Dictionary:
	return {what = "stone" if st.k == 0 else "station", k = st.k, say = Hud.words.box % Kit.cash(game.click_worth()) if st.k == 0 else "%s  ·  level %d" % [game.content.stations[st.k].name, game.rules.lv[st.k]], at = st.position - Vector2(0, world._reach(st.k).y - (14.0 if st.k < 10 else 2.0))}


func _hover_window() -> void:
	if not watching.is_empty(): return
	tag.visible = false; if Phone.on: return        # there you hold a finger on it, see Fingers
	var at := get_local_mouse_position(); var over := get_viewport().gui_get_hovered_control()
	if over != null or not Rect2(Vector2.ZERO, size).has_point(at): Input.set_default_cursor_shape(Input.CURSOR_ARROW); return
	var u := _under(_to_world(at), true); var hand: bool = not u.is_empty() and (u.what != "person" or u.i > 0); Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)
	if u.is_empty(): return
	tag_text.text = u.say; tag.reset_size(); tag.position = (_to_ui(u.at) - Vector2(tag.size.x / 2, tag.size.y)).clamp(Vector2(4, 4), Vector2(W - tag.size.x - 4, _tall())).round(); tag.visible = true


func _click_window(at: Vector2) -> void:
	var u := _under(_to_world(at), false)
	if u.get("what", "") != "stone":        # a person in the way of the strongbox is not who you meant
		var q := _under(_to_world(at), true); if q.get("what", "") == "person" and q.i > 0: _go("company"); return
		if q.get("what", "") == "clan": _go("company"); return
	match u.get("what", ""):
		"stone": held_for = 0.0; _gather()
		"visit": visits.press()
		"station", "plot": _point_card("s%d" % u.k)
		"tower": _go("raid")
		"old": _go("raid")
		_:
			visits.offer.shut()


func over() -> Panels: return pop if big else panels


## Holding the mouse on the strongbox goes on clicking.
func _hold(d: float) -> void:
	if held_for < 0.0: return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or not watching.is_empty() or pop.visible or opener != "yard": held_for = -1.0; return
	held_for += d; var clicks: Clicks = game.feature("clicks"); var pace: float = clicks.hold_rate() if clicks.has_method("hold_rate") else 5.0
	if held_for > 0.4 + 1.0 / pace: held_for -= 1.0 / pace; _gather()


## Space buys what is best next. In the very first step it is the chest that wants clicking.
func _spend() -> void:
	if game.goal_now().get("id", "") == "stone": _gather()
	elif side.visible and side.shop: side.shop.buy_next()
	else: _do("buy", -1)
func _hold_space(d: float) -> void:
	if spaced < 0.0: return
	if not Input.is_key_pressed(KEY_SPACE) or not watching.is_empty() or pop.visible or opener != "yard": spaced = -1.0; return
	spaced += d; if spaced > 0.55: spaced -= 0.14; _spend()


## One blow at the strongbox.
func _gather() -> void:
	struck_at = Time.get_ticks_msec() / 1000.0
	var x := game.click(); if x <= 0.0: return
	if game.get("lucky"): _lucky(x); return
	_click_sound(); Phone.buzz("tap"); world.strike(world.slot(0) + Vector2(randf_range(-22, 4), randf_range(-22, -10))); if game.settings.floats: _float("+" + Kit.cash(x), world.slot(0) + Vector2(randf_range(-20, 4), -84))
	if game.settings.motion and not world.stations.is_empty(): var s := world.stations[0]; var z := vista._size(0); s.scale = Vector2(1.05, 0.92) * z; s.create_tween().tween_property(s, "scale", Vector2.ONE * z, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _lucky(x: float) -> void:
	sound.say("bag"); Phone.buzz("good"); var at := world.slot(0) + Vector2(-8, -20); world.strike(at); world.strike(at + Vector2(6, -8)); _float("Lucky!  +" + Kit.cash(x), world.slot(0) + Vector2(-20, -100), 26)
	if game.settings.motion: coins.fly(_to_ui(at), purse.get_global_rect().position + Vector2(22, 30), 9)


## A small number that rises and fades.
func _float(s: String, at: Vector2, fs := 18) -> void:
	var l := _shadowed(Kit.text(s, fs, Pal.GOLD_L, "serif"), 0.7, 4); add_child(l); l.position = _to_ui(at) - Vector2(10, 12); var t := l.create_tween().set_parallel(); t.tween_property(l, "position:y", l.position.y - 34, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); t.tween_property(l, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN); t.chain().tween_callback(l.queue_free)


## The money bags of a raid: a hand over each, and a few words until you have clicked one for the first time.
func _bag_under(at: Vector2) -> Stuff.MoneyBag: return world.bag_at(_to_world(at)) if not watching.is_empty() and not watching.again and not over().visible else null
func _hover_bags() -> void:
	tag.visible = false; if world.show_ == null: return
	var over := _bag_under(get_local_mouse_position()); for b in world.show_.bags: b.hot = b == over
	var hand := CURSOR_POINTING_HAND if over else CURSOR_ARROW; mouse_default_cursor_shape = hand; if big: Input.set_default_cursor_shape(hand as Input.CursorShape)
	if watching.again or over().visible or world.show_.bags.is_empty() or world.show_.bags[0].age < 0.8 or game.road.any(func(e: Dictionary) -> bool: return e.get("bags", 0) > 0): return
	var first := world.show_.bags[0]; tag_text.text = world.show_.words.bags; tag_text.add_theme_font_size_override("font_size", 18); tag.reset_size(); tag.position = (_to_ui(first.position - Vector2(0, 40)) - Vector2(tag.size.x / 2, tag.size.y)).clamp(Vector2(4, 4), Vector2(W, _tall()) - tag.size - Vector2(4, 4)).round(); tag.visible = true


func _grab(at: Vector2) -> void:
	var b := _bag_under(at); if b == null: return
	var x: float = game.feature("raid").grab(watching.entry); if x <= 0.0: return
	var p := b.position - Vector2(12, 46) * b.m; var s := "+" + Kit.cash(x)
	if Phone.tall_: Phone.buzz("good"); var over := _to_ui(p).x + Kit.serif().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x - W; p.x -= maxf(0.0, over) * vista.lens.size.x / W        # all of the number stays on the glass
	world.show_.take(b); sound.say("bag"); _float(s, p, 27)


func _hover() -> void:
	if not watching.is_empty(): _hover_bags(); return
	if big: _hover_window(); return
	var m := get_local_mouse_position() - pic.position; tag.visible = false
	if game.settings.folded or m.y < 40 or m.y > World.H or (panels.visible and Rect2(panels.position, panels.size).has_point(m + pic.position)): mouse_default_cursor_shape = CURSOR_ARROW; return
	var s := ""; var at := Vector2.ZERO
	for p in world.people: if absf(p.position.x - m.x) < 9 and m.y > World.G - 30: s = p.who; at = p.position - Vector2(0, 38)
	if s == "":
		for st in world.stations: if absf(st.position.x - m.x) < 34 and m.y > st.position.y - (70 if st.k < 10 else 120): s = "%s  ·  level %d" % [game.content.stations[st.k].name, game.rules.lv[st.k]]; at = Vector2(st.position.x, st.position.y - (80 if st.k < 10 else 142))
	if s == "" and absf(m.x - world.tower_x) < 56: s = "Raid boss: %s" % game.week_info(game.feature("raid").target()).tower; at = Vector2(world.tower_x, World.G - 150)
	if s == "": return
	tag_text.text = s; tag.reset_size(); tag.position = (pic.position + at - Vector2(tag.size.x / 2, tag.size.y)).clamp(Vector2(4, 0), Vector2(W - tag.size.x - 4, _tall())).round(); tag.visible = true


func _comfort() -> void: world.steady = not game.settings.shake; Game.short = game.settings.short; if big: vista.day.on = game.settings.daytime; vista.weather.on = game.settings.weather


func _unhandled_input(e: InputEvent) -> void:
	if front or (big and not inside): return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var m: Vector2 = e.position - pic.position; game.touch()
		if not watching.is_empty(): _grab(e.position); return
		if big: _click_window(e.position); return
		if m.y > 60 and m.y < World.H:
			if absf(m.x - world.slot(0).x) < 48:
				if game.click() > 0.0: _click_sound(); world.strike(world.slot(0) + Vector2(randf_range(-20, 4), randf_range(-18, -8)))
			elif m.x < world.tower_x - 70:
				for st in world.stations: if absf(st.position.x - m.x) < 34 and opener != "yard": _toggle("yard"); break
			elif absf(m.x - world.tower_x) < 70 and opener != "raid": _toggle("raid")
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				if crown: crown.finish()
				elif not watching.is_empty() and not over().visible: world.hurry()
				elif big and pop.visible: pop.shut()
				elif big and visits.offer.visible: visits.offer.shut()
				elif big: _close_page()
				else: panels.shut()
			KEY_SPACE:
				if get_viewport().gui_get_focus_owner() is BaseButton: pass
				elif not big: _do("buy", -1)
				elif opener == "yard" and not pop.visible and watching.is_empty(): spaced = 0.0; _spend()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6: var k: String = Panels.PAGES[e.keycode - KEY_1]; if watching.is_empty() and icons[k].visible: _toggle(k)
			KEY_E: if big and watching.is_empty(): visits.press(true)
			KEY_C: if watching.is_empty() and not over().visible: game.touch(); _collect_all()
			KEY_M: _do("set", ["mute", not game.settings.mute])
			KEY_F11: if big: _do("set", ["full", not game.settings.full])


# ---- doing things

signal struck(out: Dictionary)        # an attack on the boss: {damage, critical, won}
func _do(what: String, arg: Variant) -> void:
	if what == "sound": sound.say(arg); return
	if not watching.is_empty() and what != "quit": return
	game.touch(); var r := game.rules
	match what:
		"buy":
			var k: int = int(arg[0]) if arg is Array else (int(r.best_buy().k) if int(arg) < 0 else int(arg)); var n: int = int(arg[1]) if arg is Array else Panels.buy_count(r, k) if k >= 0 else 1        # a business, or which and how many
			var raised := k >= 0 and r.lv[k] == 0; var bonus := k >= 0 and not raised and r.to_next_doubling(k) in range(1, n + 1)
			if k >= 0 and game.buy(k, n):
				sound.say("build" if raised else "bonus" if bonus else "coin"); Phone.buzz("good" if raised or bonus else "buy")
				world.set_yard(_owned(), false, game.rules.lv)
				if k < world.stations.size(): world.strike(world.slot(k) + Vector2(0, -26))
				game.yard_high = maxi(game.yard_high, k)
				slow = 1.0; panels.refresh()
		"click_up":        # which upgrade for clicks, and how many levels
			if (game.feature("clicks") as Clicks).buy(arg[0], int(arg[1])): sound.say("coin"); Phone.buzz("buy"); slow = 1.0; panels.refresh(); world.strike(world.slot(0) + Vector2(-8, -22))
		"train":        # Guns, Tools or Horses, and how many
			if (game.feature("raid") as Raid).train(int(arg[0]), int(arg[1])): sound.say("coin"); Phone.buzz("buy"); slow = 1.0; panels.refresh()
		"page":
			if big: _go(str(arg))
			elif opener != str(arg): _toggle(str(arg))
		"training": var weak: String = RaidBits.ICONS[_weak()]; _go("yard"); await get_tree().process_frame; if shop_(): shop_().point(weak)        # where the hardest hit comes from
		"shop": if big: _shop(bool(arg))
		"return": _collect_all(str(arg))
		"shifts":
			var got := game.take_shifts(); slow = 1.0; if got.count == 0: return
			sound.say("coin"); Phone.buzz("good"); if not big: return
			var at := shifts.get_global_rect(); _float("+" + Kit.cash(got.supplies), _to_world(at.get_center() - Vector2(0, 44)))
			if game.settings.motion: coins.fly(at.get_center(), purse.get_global_rect().position + Vector2(22, 30), mini(18, 7 + 3 * int(got.count))); get_tree().create_timer(0.7).timeout.connect(sound.say.bind("coin"))
		"role": game.set_role(int(arg)); sound.say("tick");
		"show": if big: _point_card("s%d" % int(arg))
		"rebuild":
			var give := game.prestige_gain()
			if game.prestige():
				sound.say("rebuild"); over().shut(); world.set_yard(0); world.set_yard(_owned(), false, game.rules.lv); shown = r.bank; _save(); Shop.left_at = 0.0; if big: opener = "yard"; game.settings.shop = true; _layout(); _icons()
				_again(); await _crown(give)
			if game.feature("perks").can_spend(): panels.open("perks")
		"found":        # a guild: name, colour, crest
			if (game.feature("guild") as Guild).create(str(arg[0]), int(arg[1]), int(arg[2])): sound.say("goal"); _save(); _again()
		"guild":        # any other request to the guild: what, and with what. See GuildState.OPS
			var out := (game.feature("guild") as Guild).act(str(arg[0]), arg[1] if arg.size() > 1 else {}); if out.ok: sound.say("tick"); _save()
			else: said = GuildState.data.why.get(out.why, ""); said_until = Time.get_ticks_msec() / 1000.0 + 5.0
			panels.refresh()
		"donate": if (game.feature("hall") as Hall).pay(int(arg)): saved = maxf(saved, 19.0); sound.say("coin"); slow = 1.0; panels.refresh()
		"guild_collect": var x := (game.feature("guild") as Guild).collect(); if x > 0.0: sound.say("coin"); slow = 1.0; panels.refresh()
		"raid_start": if (game.feature("raid") as Raid).start(int(arg)): sound.say("raid"); _week(); _save(); panels.refresh()
		"supply": if (game.feature("raid") as Raid).supply(int(arg)): saved = maxf(saved, 19.0); sound.say("coin"); slow = 1.0; panels.refresh()
		"attack":
			var out := (game.feature("raid") as Raid).attack(str(arg) if arg is String else ""); if not out.ok: return
			struck.emit(out); slow = 1.0; Phone.buzz("hard" if out.get("critical", false) or out.has("entry") else "hit")
			if out.has("entry"): _save(); _show_raid(out.entry, false)
			else:
				if not panels.visible or panels.kind != "raid": sound.say(RaidFight.NOISE[game.me.role])        # the page has its own sounds
				panels.refresh()
		"set":
			var had: Variant = game.settings[arg[0]]; game.settings[arg[0]] = arg[1]
			if arg[0] in ["size", "strip"]:
				if arg[1] != had and not _resize(): game.settings[arg[0]] = had
				return
			if arg[0] == "updates" and arg[1] and Updater.one: Updater.one.look()
			sound.levels(); sound.say("tick"); if big and arg[0] == "ui": _measure()
			if arg[0] == "turn": Phone.turn(int(arg[1]))
			if arg[0] == "buzz": Phone.buzz_on = bool(arg[1]); Phone.buzz("good")
			if big and arg[0] != "full": _apply()
			else: _window(); _apply()
			if panels.kind == "settings": panels.open("settings")
			_save()
		"vol":        # a slider: heard while you move it, kept when you let go
			game.settings[arg[0]] = arg[1]; game.settings.mute = false; sound.levels()
			if arg[2]: sound.say("tick"); _save()
		"defaults":
			var plain := Game.new(game.content); var first_: Dictionary = plain.settings; plain.let_go(); for k: String in first_: if k not in ["screen", "folded", "strip", "full", "win_w", "win_h", "maxed", "shop", "size"]: game.settings[k] = first_[k]
			Phone.buzz_on = game.settings.buzz; Phone.turn(game.settings.turn); sound.levels(); if big: _measure()
			_apply(); panels.open("settings"); _save()
		"folder": OS.shell_open(ProjectSettings.globalize_path(base.get_base_dir()))
		"screen": var n := DisplayServer.get_screen_count(); var was: int = game.settings.screen; game.settings.screen = (get_window().current_screen + 1) % n; if not _resize(): game.settings.screen = was
		"save": _save()
		"skip" when OS.is_debug_build(): game.skip += float(arg); var a := game.visit(); over().shut(); _returned(a)
		"ready" when OS.is_debug_build():        # playtest: on to the next step of the raid
			var raid: Raid = game.feature("raid"); var g := raid.state()
			match raid.phase():
				"none": (game.feature("guild") as Guild).create("", 0, 0)
				"pick": raid.start(raid.target())
				"prepare": for b in Raid.BARS: while raid.phase() == "prepare" and g.part(b) < int(g.raid.need): g._bring(raid.guild().link.me, b, 99, game.now())
				"fight": g.raid.hp = 1.0
			panels.refresh()
		"watch": var e: Dictionary = game.road[int(arg)]; over().shut(); _show_raid(e, true)
		"quit": _quit()
		"account": Start.first = "account"; _do("leave", null)
		"leave":
			if game.save():
				(game.feature("guild") as Guild).link.close(); inside = false; if Account.one: Account.one.leave()
				get_tree().reload_current_scene()
			else: OS.alert(game.first.ui.not_saved, NAME)


## The page you are on, built anew.
func _again() -> void:
	if big and opener == "yard":
		if side.visible: side.open("yard")
	else: panels.open(opener)


## Everything that waits, in one click, and then to a page: "raid", "company", "rebuild" or a card of the upgrades. With "" you stay where you are.
func _collect_all(to := "") -> void:
	var guild: Guild = game.feature("guild"); var goals: Goals = game.feature("goals"); var some := (game.rules.charges >= 1.0 and game.quests_open()) or not guild.waiting.is_empty() or not goals.ready().is_empty(); if game.quests_open(): game.take_shifts()        # not before there are quests
	guild.collect(); if some: sound.say("coin"); Phone.buzz("good"); slow = 1.0
	if not goals.ready().is_empty(): GoalsCoins.take(self, "", size / 2)
	elif big and some and game.settings.motion: coins.fly(size / 2, purse.get_global_rect().position + Vector2(22, 30), 14)
	match to:
		"": pass
		"raid", "company": if opener != to or not panels.visible: _toggle(to)
		"rebuild": panels.open("rebuild")
		_ when big: _point_card(to)
		_: if opener != "yard" or not panels.visible: _toggle("yard")


## The boss in the town feels an attack, wherever you attacked from.
func _recoil(out: Dictionary) -> void:
	if not big or not watching.is_empty() or out.has("entry") or world.tower.beast == null: return
	var hard: bool = out.get("critical", false); var at := Vector2(world.tower_x, world.base) + world.tower.mouth() * world.tower.scale; world.tower.beast.do("hurt"); world.strike(at); if game.settings.motion: vista.shake = 5.0 if hard else 2.0
	if opener == "yard": _float(Kit.num(float(out.get("damage", 0.0))) + ("  " + Hud.words.raid.critical if hard else ""), at - Vector2(16, 26), 28 if hard else 22)


## A new rank has the screen to itself for a moment. The strip has no room for that.
var crown: PrestigePage.Moment
func _crown(give: Dictionary) -> void:
	if not big or crown: return
	var w: Dictionary = Hud.words.prestige; crown = PrestigePage.Moment.new(int(give.rank), w.rank % PrestigePage.rank_name(game, give.rank), PrestigePage.times(give.times), w.new % PrestigePage.rank_(game, give.rank).title, game.settings.motion); add_child(crown); crown.set_anchors_and_offsets_preset(PRESET_FULL_RECT); crown.z_index = 20; sound.say("crown"); await crown.done; crown = null


## Start again in the new shape, but only once everything is safely on disk.
func _resize() -> bool:
	if front: return false
	return game.save() and get_tree().reload_current_scene() == OK


func _folded() -> bool: return not big and game.settings.folded


var pending := {}
func _returned(a: Dictionary) -> void:
	if a.get("hours", 0.0) > 0.25 and not pending.is_empty(): a = a.merged({hours = a.hours + pending.hours, supplies = a.supplies + pending.supplies}, true); pending = {}
	if not watching.is_empty():
		if a.get("hours", 0.0) > 0.25: pending = a.duplicate(true)        # away during a raid: you hear of it afterwards
		return
	if game.unseen >= 0 and a.get("hours", 0.0) > 0.25: pending = a.duplicate(true)        # what you came back to can wait until the job is done
	if game.unseen >= 0 and big and _low(get_window()): return        # it waits until you can see it
	if game.unseen >= 0: _show_raid(game.road[-1], false); _save(); return
	if not a.is_empty() and a.hours > 0.25 and a.supplies > 0: panels.open("away", a)
	_save()


func _show_raid(e: Dictionary, again: bool) -> void:
	if not watching.is_empty(): return
	if again and _folded(): game.settings.folded = false; _apply()
	over().shut(false); watching = {entry = e, again = again}; var fade := create_tween(); fade.tween_property(bar_row, "modulate:a", 0.0, 0.25 if big else 0.6); fade.tween_callback(bar_row.hide)
	if big: _layout(); pic.modulate = Color.BLACK; create_tween().tween_property(pic, "modulate", Color.WHITE, 0.6)        # the raid has the screen to itself, and no button is in the way of a click
	arrived = true
	for c: Node in get_children(): if c is GoalsCoins: c.queue_free()        # not over the words of the raid
	if _folded(): _scene_done(); return
	sound.scene(true)
	if big: vista.set_road(game.road.find(e)); vista.cam_to = 0.0
	var stage := 10; world.set_week(game.week_info(e.n), e.n, 1.0, stage); world.bags_left = 0 if again else maxi(0, Raid.BAGS - int(e.bags)); world.play_raid(game.week_info(e.n), e.n, 1)


func _caption(title: String, line: String) -> void:
	if cap_tween: cap_tween.kill()
	cap_title.text = title; cap_line.text = line
	cap_tween = create_tween(); cap_tween.tween_property(caption, "modulate:a", 1.0, 0.4); cap_tween.tween_interval(2.4 if line == "" else 3.6); cap_tween.tween_property(caption, "modulate:a", 0.0, 0.7)


func _scene_done() -> void:
	var w := watching
	if not w.again: panels.open("lit", w.entry); await over().closed; game.unseen = -1
	var fade := create_tween(); fade.tween_property(pic, "modulate", Color(0, 0, 0, 1), 0.6); await fade.finished
	world.end_raid(); watching = {}; tag.visible = false; tag_text.add_theme_font_size_override("font_size", 13 if big else 12); mouse_default_cursor_shape = CURSOR_ARROW; _week(); sound.scene(false)
	if big: vista.set_road(game.road.size()); opener = "yard"; _layout(); _icons()
	_save(); bar_row.show(); create_tween().tween_property(bar_row, "modulate:a", 1.0, 0.6); create_tween().tween_property(pic, "modulate", Color.WHITE, 0.9)
	if game.unseen < 0 and not pending.is_empty(): var rep := pending; pending = {}; _returned(rep)


func _exit_tree() -> void:
	if Account.one and Account.one.game == game: Account.one.game = null
	if game: game.let_go()


# ---- the account: a character is on one device at a time

var away_: Control                       # what stands over the game while another device has the character
func _refresh() -> void:
	if front == null: return
	var b: String = Account.one.home(); if b != base: base = b; slot = Game.newest(base)
	front.again(Game.characters(base, game.content))
func _account(what: String, with: Dictionary) -> void:
	if front or not inside: return
	var a := Account.one; var w: Dictionary = Hud.words.account; if what != "unsent": (game.feature("guild") as Guild).link.close()
	match what:
		"hand": game.save(); a.leave(1.0); _held(w.elsewhere, w.elsewhere_line, [[w.here, _here]])
		"taken": game.save(); _held(w.elsewhere, w.elsewhere_line, [[w.here, _here]])
		"unsent": game.save(); if toasts: toasts.add("jobs", w.unsent, "", "", 12.0)
		"newer": away_ = Control.new(); add_child(away_); _here()
		"choose": game.save(); _held(w.two, w.two_line, [[w.keep_here % Start.short(game), _pick.bind(with, true)], [w.keep_there % Start.short_of(with, game.content), _pick.bind(with, false)]])
		"out": game.save(); _held(w.out, w.out_line, [[w.title, _to_title]])
		_: game.save(); _held(w.why.get(what, w.why.unknown), "", [[w.title, _to_title]])
func _here() -> void: get_tree().reload_current_scene()
func _to_title() -> void: inside = false; slot = -1; Account.one.holding = false; get_tree().reload_current_scene()
func _pick(with: Dictionary, here: bool) -> void:
	if not Account.one.choose(slot, with, here): _held(Hud.words.account.why.disk, "", [[Hud.words.account.title, _to_title]]); return
	if here: game.save()
	_here()
func _held(title: String, line: String, ways: Array) -> void:
	if away_: away_.queue_free()
	away_ = Start.ask_over(title, line, ways); add_child(away_)




func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: _quit()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST: _back()
	elif what == NOTIFICATION_APPLICATION_PAUSED:        # another app is in front. The phone may close this one at any time without a word
		held_for = -1.0; backed = -9000; if game and game.path != "" and not front and inside and not away_: _save(); if Account.one: Account.one.leave(0.4)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		if Account.one: Account.one.fresh()
		if unsaved: _save()        # what could not be saved then, and says so if it still cannot
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_FOCUS_OUT: slow = 1.0


## The back button of a phone does what Esc does. With nothing left to close, a second press within three seconds leaves the game.
var backed := -9000
func _back() -> void:
	if lose_: backed = -9000; asked = false; lose_.queue_free(); lose_ = null; return        # to lose what is not saved takes the button, never a second press
	var on := get_viewport().gui_get_focus_owner(); if on is LineEdit or on is TextEdit: on.release_focus(); DisplayServer.virtual_keyboard_hide(); return        # first the keyboard goes, then the page
	if front == null and big and inside and Phone.tall_ and stop == 2 and not _shuts() and not away_: sheet_to(1); return        # the sheet over the town
	if front == null and big and inside and not _shuts():
		var t := Time.get_ticks_msec(); if t - backed < 3000: _quit(); return
		backed = t; if toasts: toasts.add("jobs", Hud.words.phone.back, "", "", 3.0)
		return
	backed = -9000; if front and front.page == "title" and not is_instance_valid(front.no_): _quit(); return
	for down: bool in [true, false]: var e := InputEventKey.new(); e.keycode = KEY_ESCAPE; e.pressed = down; Input.parse_input_event(e)
## Whether something is open that Esc closes.
func _shuts() -> bool: return crown != null or not watching.is_empty() or pop.visible or visits.offer.visible or opener != "yard" or get_viewport().gui_get_focus_owner() is LineEdit


## Says so if it did not work, once.
var unsaved := false
func _save() -> void:
	if away_: return        # another device goes on
	if game.save():
		unsaved = false; asked = false; if Account.one: Account.one.push()
	elif big and toasts: unsaved = true; toasts.add("jobs", game.first.ui.not_saved, "", "", 30.0)        # also when the notes are off, and again after every try until it works
	elif not unsaved: unsaved = true; said = game.first.ui.not_saved; said_until = Time.get_ticks_msec() / 1000.0 + 30.0


## It could not be saved: try again, go on, or quit and lose it. In the strip there is only room for a message.
var lose_: Control
func _lose() -> void:
	var w: Dictionary = game.first.ui; if not big: OS.alert(w.not_saved, NAME); return
	if lose_: lose_.queue_free()
	var shut := func() -> void: asked = false; lose_.queue_free(); lose_ = null
	lose_ = Start.ask_over(w.quit_title, w.quit_line, [[w.quit_again, func() -> void: shut.call(); _quit()], [w.quit_keep, shut], [w.quit_lose, func() -> void: asked = true; _quit()]]); add_child(lose_)
var asked := false
func _quit() -> void:
	if game and not front and (inside or not big) and not away_ and not game.save() and not asked: asked = true; _lose(); return        # a second try closes all the same
	if game and not front: (game.feature("guild") as Guild).link.close()
	if Account.one: Account.one.leave()
	if Updater.one and game and game.settings.updates: Updater.one.swap()
	get_tree().quit()
