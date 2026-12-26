class_name Panels extends PanelContainer
## A window with one page in it. In the full window there are three: the upgrades beside the town (slim), a page over the town, and a short interruption over everything. The strip has one for all of it.

signal closed
signal wants(what: String, arg: Variant)

const PAGES: Array[String] = ["yard", "company", "raid", "gear", "goals", "settings"]
var page := Vector2(952, 500)        # the room inside a page
var fixed := Vector2.ZERO            # in the window: how large the page is. Zero for a floating panel
var pop: Panels                      # in the window: where everything that is not a page opens
var back: Panels                     # and the way from there to the pages
var shop: Shop                       # the grid of upgrades while it is shown
var slim := false                    # the upgrades, beside the town
var due := ""                        # in the window: the page that main.gd is opening. Any other one is asked for there
var last: Variant = null              # and with what it was opened
static var left := {}                # page: how far down each of its lists was when you left it

var game: Game
var kind := ""
var body: VBoxContainer
var live: Array[Callable] = []       # small updates while the panel is open
var part := "sound"                  # the part of the settings that is open
var room := 330.0                    # how tall a list may grow


func setup(g: Game) -> void:
	game = g; visible = false
	add_theme_stylebox_override("panel", Kit.panel())


func open(k: String, arg: Variant = null) -> void:
	if pop and k not in PAGES: pop.open(k, arg); return
	if fixed != Vector2.ZERO and k != due: wants.emit("page", k); return
	if back and k in PAGES: shut(); wants.emit("page", k); if back.kind == k: back.open(k)
	if back and k in PAGES: return
	_leave(); var again := visible and kind == k; var from := PAGES.find(kind) if visible else -1; kind = k; last = arg; shop = null; live.clear(); var whole := fixed != Vector2.ZERO
	for c in get_children(): remove_child(c); c.queue_free()
	body = Kit.col(12)
	if whole: add_theme_stylebox_override("panel", Backing.new(Pal.area(k))); add_child(Kit.pad(body, 18 if slim else 24, 12 if slim else 16, 18 if slim else 24, 0)); custom_minimum_size = Vector2.ZERO; clip_contents = true; page = fixed - (Vector2(36, 12) if slim else Vector2(48, 16)); _tight()
	elif Phone.tall_: _as_sheet()
	else: add_child(Kit.pad(body, 24, 18, 24, 22) if not Phone.on else Kit.pad(body, 18, 8, 18, 14)); add_child(Kit.Trim.new()); custom_minimum_size = Vector2(page.x + 48.0 if k in PAGES else 456.0, 0)
	match k:
		"yard": shop = Shop.new(); body.add_child(shop); shop.setup(game, self)
		"company": _company()
		"settings": _settings()
		"class": ClassPage.build(game, self)
		"credits": _credits()
		"rebuild": var p := PrestigePage.new(); body.add_child(p); p.setup(game, self)
		"away": AwayPage.build(game, self, arg)
		"lit": _lit(arg)
		"sheet": _head(str(arg.title), str(arg.sub)); (arg.make as Callable).call(body, self)
	for f in game.features: f.panel(k, body, self)
	if left.has(k): _return(body, left[k])
	if slim and Phone.tall_: add_child(Grip.new())
	visible = true; _keep_on_screen(body); if whole: custom_minimum_size = fixed; size = fixed        # whatever is in it, a page is as large as its place
	else: reset_size()
	if again: return        # the same page, built anew because something in it has changed: no blinking
	Kit.motion = game.settings.motion; if Phone.tall_ and whole and not slim and from >= 0: _glide(body, signf(PAGES.find(k) - from))
	elif not Phone.tall_ or whole: Kit.arrive(body, 0.0, 8.0)


## On a phone held upright: more about one thing, in a sheet over the page. make gets the column to fill and the sheet itself, whose `live` keeps it up to date and whose `shut` closes it.
func sheet(title: String, sub: String, make: Callable) -> void: open("sheet", {title = title, sub = sub, make = make})
## How large the glass is, in units.
func glass() -> Vector2: var w := get_window(); return Vector2(w.size) / w.content_scale_factor
## On a phone held upright whatever is not a page comes up from the foot, as wide as the glass, with a grip to pull it down again.
func _as_sheet() -> void:
	var z := glass(); page = Vector2(z.x - 32.0, z.y - Phone.edge.y - Phone.edge.w - 96.0); custom_minimum_size = Vector2(z.x, 0); add_theme_stylebox_override("panel", Backing.new(Pal.area(kind) if kind in Pal.AREAS else Pal.AREAS.settings, 18)); add_child(Kit.pad(body, 16, 24, 16, 14 + ceili(Phone.edge.w))); add_child(Grip.new())
## A page comes from the side its tab is on.
func _glide(c: Control, side: float) -> void:
	if not Kit.motion: return
	c.offset_transform_visual_only = true; c.offset_transform_enabled = true; c.offset_transform_position = Vector2(44.0 * side, 0); c.modulate.a = 0.0; var t := c.create_tween().set_parallel(); t.tween_property(c, "offset_transform_position", Vector2.ZERO, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); t.tween_property(c, "modulate:a", 1.0, 0.14); t.chain().tween_callback(func() -> void: c.offset_transform_enabled = false)


## The short bar on top of a sheet: here it can be pulled.
class Grip extends Control:
	const TALL := 20.0
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void: draw_style_box(Kit.flat(Color(Pal.MUTED, 0.75), 3), Rect2(size.x / 2 - 23, 8, 46, 5))


## On a phone a page has the glass from edge to edge, with little room round it, and nothing under the camera hole.
func _tight() -> void:
	if not Phone.on: return
	var e := Phone.edge; var x := 10 if slim else 14; var y := 2 if slim else 8; var m: MarginContainer = body.get_parent(); if Phone.tall_: e = Vector4(0, 0, 0, 0 if slim else 8); y = int(Grip.TALL) if slim else 10        # the tabs keep the foot free
	page = fixed - Vector2(x * 2 + e.z, y + e.w)
	for q: Array in [["left", x], ["top", y], ["right", x + ceili(e.z)], ["bottom", ceili(e.w)]]: m.add_theme_constant_override("margin_" + q[0], q[1])


## Lists stay where you scrolled them to, page by page.
func _leave() -> void:
	if kind in PAGES and kind != "yard" and body and is_instance_valid(body): left[kind] = _lists(body).map(func(s: ScrollContainer) -> int: return s.scroll_vertical)
static func _lists(of: Control) -> Array: return of.find_children("*", "ScrollContainer", true, false)
func _return(of: Control, at: Array) -> void:
	if at.max() == null or int(at.max()) <= 0: return
	for i in 3: await get_tree().process_frame
	if not is_instance_valid(of) or of != body: return
	var all := _lists(of); for i in mini(all.size(), at.size()): (all[i] as ScrollContainer).scroll_vertical = at[i]


## On a very short screen the whole panel scrolls, so its last button can always be reached.
func _keep_on_screen(of: Control) -> void:
	await get_tree().process_frame; await get_tree().process_frame
	if not is_inside_tree() or not is_instance_valid(of) or of != body or not visible: return
	var w := get_window(); var most := w.size.y / w.content_scale_factor - (112.0 if game.settings.strip else 44.0)
	if fixed != Vector2.ZERO: most = page.y
	elif Phone.tall_: most = page.y
	elif Phone.on: most = w.size.y / w.content_scale_factor - 28.0
	if of.size.y <= most + 1.0: return
	var pad := of.get_parent(); pad.remove_child(of); pad.add_child(_scroll(of, most)); reset_size()


## touched is false when nobody closed it.
func shut(touched := true) -> void:
	if not visible or fixed != Vector2.ZERO: return
	if touched: game.touch()
	_leave(); visible = false; kind = ""; live.clear(); closed.emit()


## In the window: the page goes, and what is on it.
func close() -> void:
	if not visible: return
	_leave(); visible = false; kind = ""; live.clear(); shop = null; for c in get_children(): remove_child(c); c.queue_free()


func refresh() -> void:
	if not visible: return
	for f in live: f.call()


func _head(title: String, sub := "") -> void:
	var h := Kit.row(8); var v := Kit.col(0); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(Kit.text(title, 28 if not Phone.on else 24, Pal.CREAM, "serif")); if Phone.on: v.alignment = BoxContainer.ALIGNMENT_CENTER
	if sub != "": v.add_child(Kit.wrap(sub, 14, Pal.MUTED))
	h.add_child(v); body.add_child(h); if fixed != Vector2.ZERO or Phone.tall_: return
	var x := Kit.Icon.new("close", "Close"); x.size_flags_vertical = SIZE_SHRINK_BEGIN; x.pressed.connect(shut); h.add_child(x); if Phone.on: x.custom_minimum_size = Vector2(44, 40)


func _scroll(inner: Control, tall: float) -> ScrollContainer:
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.custom_minimum_size = Vector2(0, tall); inner.size_flags_horizontal = SIZE_EXPAND_FILL; s.add_child(Kit.pad(inner, 0, 0, 10, 0)); (s.get_child(0) as Control).size_flags_horizontal = SIZE_EXPAND_FILL
	_thin_bar(s.get_v_scroll_bar())
	return s


func _thin_bar(bar: ScrollBar) -> void:
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new()); var wide := bar is HScrollBar
	for n in ["grabber", "grabber_highlight", "grabber_pressed"]: bar.add_theme_stylebox_override(n, Kit.flat(Pal.LINE, 3, Color.TRANSPARENT, 0 if wide else 3, 2 if wide else 0))


## As many levels as you can afford, stopping at the next doubling.
static func buy_count(r: Rules, k: int) -> int:
	if r.lv[k] == 0: return 1
	var n := r.to_next_doubling(k)
	while n > 1 and not r.can_afford(k, n): n -= 1
	return n


# ---- the clan

func _company() -> void:
	var p := GuildPage.new(); body.add_child(p); p.setup(game.feature("guild"), self)


# ---- moments

## How the raid went.
func _lit(e: Dictionary) -> void:
	body.add_child(RaidCard.new(e, self)); var b := Kit.button(GuildState.data.raid.next, "go", 17); b.custom_minimum_size.y = 46; b.pressed.connect(shut); body.add_child(b)


# ---- settings

const PARTS: Array[String] = ["sound", "display", "game", "keys"]
func _settings() -> void:
	var w: Dictionary = Hud.words.settings; if not Phone.on: _head("Settings")
	var tabs := Kit.row(26 if not Phone.tall_ else 0); body.add_child(tabs)
	for k in PARTS.filter(func(x: String) -> bool: return x != "keys" or not Phone.on): var t := GuildBits.Tab.new(w[k], k == part); t.pressed.connect(func() -> void: part = k; wants.emit("sound", "page"); open("settings")); t.size_flags_horizontal = SIZE_EXPAND_FILL if Phone.tall_ else SIZE_FILL; tabs.add_child(t)
	var all: BoxContainer = Kit.row(14) if not Phone.tall_ else Kit.col(12); all.custom_minimum_size.x = 780 if not Phone.tall_ else 0; all.size_flags_horizontal = SIZE_SHRINK_BEGIN
	match part:
		"sound": _set_sound(_side(all), _side(all), w)
		"display": _set_display(_side(all), _side(all), w)
		"game": _set_game(_side(all), _side(all), w)
		"keys": var v := _group(_side(all), w.keys); for q: Array in w.key_list: v.add_child(_key(q[0], q[1]))
	if fixed == Vector2.ZERO: body.add_child(_scroll(all, minf(all.get_combined_minimum_size().y, page.y - 100.0)))
	elif Phone.on: body.add_theme_constant_override("separation", 6); all.size_flags_horizontal = SIZE_EXPAND_FILL; body.add_child(_scroll(all, page.y - 50.0))        # the tabs stay where they are
	else: body.add_child(all)


func _set_sound(a: Control, b: Control, w: Dictionary) -> void:
	var s := game.settings; var v := _group(a, w.volume); for q: Array in [["master", "volume"], ["music", "music_vol"], ["effects", "sound_vol"]]: _slide(v, w[q[0]], q[1])
	v = _group(b, w.options); _yes(v, w.mute, "mute"); _yes(v, w.click_sound, "click_sound"); if not Phone.on: _pick(v, w.background, ["Off", "On"], int(not s.hush), "hush", [true, false])


func _set_display(a: Control, b: Control, w: Dictionary) -> void:
	var s := game.settings; var v := _group(a, w.screen); if not Phone.on: _pick(v, "View", ["Window", "Desktop strip"], int(s.strip), "strip", [false, true])
	if s.strip: _pick(v, w.size, ["Small", "Medium", "Large"], s.size, "size", [0, 1, 2]); _yes(v, w.top, "top")
	else:
		if not Phone.on: _yes(v, w.full, "full")
		_pick(v, w.size, ["Small", "Normal", "Large"], s.ui, "ui", [0, 1, 2])
	var rate_ := "fps" if s.strip else "win_fps"; var rates := [15, 30, 60] if s.strip else [30, 60] if Phone.on else [30, 60, 120]; _pick(v, w.rate, rates.map(func(x: int) -> String: return str(x)), rates.find(s[rate_]), rate_, rates)
	if Phone.on: _pick(v, Hud.words.phone.turn, Hud.words.phone.turns, int(s.turn), "turn", [0, 1, 2])
	if DisplayServer.get_screen_count() > 1 and not Phone.on: var o := _do_it("Move to the other screen", "screen", null); o.size_flags_horizontal = SIZE_SHRINK_BEGIN; v.add_child(o)
	v = _group(b, w.effects); if Phone.on: _yes(v, Hud.words.phone.buzz, "buzz")
	_yes(v, w.motion, "motion"); if not s.strip: _yes(v, w.daytime, "daytime"); _yes(v, w.weather, "weather")
	_yes(v, w.shake, "shake"); _yes(v, w.floats, "floats"); _yes(v, w.notes, "notes"); _pick(v, w.numbers, ["1.50 M", "1.50e6"], int(not s.short), "short", [true, false])


func _set_game(a: Control, b: Control, w: Dictionary) -> void:
	var v := _group(a, w.playing); var h := Kit.row(10); v.add_child(h); if not game.settings.strip: h.add_child(_do_it("Change character", "leave", null))
	var cl := Kit.button(Hud.words.class_page.change, "soft", 14); cl.custom_minimum_size.y = Phone.tall(38.0); cl.pressed.connect(open.bind("class")); h.add_child(cl); if not Phone.tall_: h.add_child(_do_it("Quit", "quit", null))        # a phone has its own ways out
	if Account.one: var o: Dictionary = Hud.words.account; v = _group(a, o.setting); v.add_child(Kit.wrap(o.setting_out if Account.one.user == "" else o.setting_in % Account.one.shown, 14, Pal.MUTED)); h = Kit.row(10); v.add_child(h); h.add_child(_do_it(o.login if Account.one.user == "" else o.setting, "account", null))
	v = _group(a, w.saves); v.add_child(Kit.wrap(w.saves_line if not Phone.on else Hud.words.phone.saves, 14, Pal.MUTED)); if not Phone.on: h = Kit.row(10); v.add_child(h); h.add_child(_do_it(w.folder, "folder", null))
	v = _group(a, w.feedback_name); v.add_child(Kit.wrap(w.feedback_line, 14, Pal.MUTED)); h = Kit.row(10); v.add_child(h); var say := Kit.button(w.feedback, "soft", 14); say.custom_minimum_size.y = Phone.tall(38.0); say.pressed.connect(func() -> void: OS.shell_open(feedback_url())); h.add_child(say)
	v = _group(b, w.reset); v.add_child(Kit.wrap(w.reset_line, 14, Pal.MUTED)); h = Kit.row(10); v.add_child(h); h.add_child(_do_it(w.reset_go, "defaults", null))
	v = _group(b, w.about); h = Kit.row(10); v.add_child(h); var l := Kit.text(w.version % ProjectSettings.get_setting("application/config/version"), 15); l.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(l); h.add_child(Kit.push()); var c := Kit.button(w.credits, "soft", 14); c.custom_minimum_size.y = Phone.tall(38.0); c.pressed.connect(open.bind("credits")); h.add_child(c)
	h = Kit.row(10); v.add_child(h); for q: Array in [[Hud.words.account.privacy, "privacy.html"], [Hud.words.account.rules, "rules.html"]]: var link := Kit.button(q[0], "soft", 14); link.custom_minimum_size.y = Phone.tall(38.0); link.pressed.connect(func() -> void: OS.shell_open(SITE + q[1])); h.add_child(link)
	var link := (game.feature("guild") as Guild).link
	if link is OnlineGuild and OnlineGuild.address != "":
		var on := Kit.text("", 15); v.add_child(on); var put := func() -> void: GuildBits.say(on, w.linked if link.online() else str(GuildState.data.why.get((link as OnlineGuild).why, w.unlinked))); on.add_theme_color_override("font_color", Pal.GOOD if link.online() else GuildBits.BAD)
		put.call(); live.append(put)
	if not Updater.steam:        # Steam keeps its own copy up to date
		_yes(v, Hud.words.update.auto, "updates"); var up := Kit.text("", 14, Pal.MUTED); v.add_child(up); var get_ := Kit.button(Hud.words.update["get"], "go", 14); get_.custom_minimum_size.y = Phone.tall(38.0); get_.size_flags_horizontal = SIZE_SHRINK_BEGIN; get_.visible = false; get_.pressed.connect(func() -> void: if Updater.one: Updater.one.go()); v.add_child(get_); var tell := func() -> void: GuildBits.say(up, _update_line()); up.visible = up.text != ""; get_.visible = Updater.one != null and (Updater.one.state == Updater.STUCK or Updater.phone and Updater.one.state == Updater.READY); get_.text = Hud.words.update.install if get_.visible and Updater.one.state == Updater.READY else Hud.words.update["get"]
		tell.call(); live.append(tell)
	if not OS.is_debug_build(): return
	var grid := GridContainer.new(); grid.columns = 2; _group(b, w.tools).add_child(grid)
	for q: Array in [["+1 hour", "skip", 3600.0], ["+8 hours", "skip", 28800.0], ["+1 day", "skip", 86400.0], ["Raid: next step", "ready", null]]: var o := _do_it(q[0], q[1], q[2]); o.size_flags_horizontal = SIZE_EXPAND_FILL; grid.add_child(o)


## The pages about the rules, privacy and deleting an account: the folder docs of the project.
const SITE := "https://virxl.github.io/Guildmoor/"
## The page where anybody can write to us. It says which version and which system, and nothing about the player.
static func feedback_url() -> String:
	var body: String = Hud.words.settings.feedback_body % [ProjectSettings.get_setting("application/config/version"), OS.get_name()]; return "https://github.com/Virxl/Guildmoor/issues/new?title=%s&body=%s" % [str(Hud.words.settings.feedback_title).uri_encode(), body.uri_encode()]
func _side(row: Control) -> VBoxContainer: var v := Kit.col(14); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.custom_minimum_size.x = 380 if not Phone.tall_ else 0; row.add_child(v); return v
func _update_line() -> String:
	var u: Dictionary = Hud.words.update; var o := Updater.one; if not game.settings.updates: return u.off
	if o == null or o.state == Updater.OFF: return ""
	return [u.off, u.looking, u.newest, u.getting % o.version, (u.note if Updater.phone else u.ready) % o.version, (u.is_out if Updater.phone else u.can_not) % o.version, u.failed][o.state]
func _do_it(word: String, what: String, arg: Variant) -> Button: var b := Kit.button(word, "soft", 14); b.custom_minimum_size.y = Phone.tall(38.0); b.pressed.connect(func() -> void: wants.emit(what, arg)); return b
func _group(col: Control, name_: String) -> VBoxContainer: var v := Kit.col(10); v.add_child(Kit.text(name_, 19, Pal.CREAM, "serif")); col.add_child(PageBits.box(v, 18, 14 if not Phone.on else 10)); return v
func _yes(box: Control, name_: String, key: String) -> void: _pick(box, name_, ["Off", "On"], int(game.settings[key]), key, [false, true])
func _key(k: String, what: String) -> Control:
	var h := Kit.row(14); var l := Kit.text(k, 15, Pal.CREAM, "bold"); l.custom_minimum_size.x = 80; h.add_child(l); h.add_child(Kit.text(what, 15, Pal.MUTED)); return h
## A volume: its name, the slider and the number.
func _slide(box: Control, name_: String, key: String) -> void:
	var h := Kit.row(14); h.custom_minimum_size.y = Phone.tall(34.0, 48.0); var l := Kit.text(name_, 15); l.custom_minimum_size.x = 110; l.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(l); var n := Kit.text("", 15, Pal.CREAM, "bold"); n.custom_minimum_size.x = 48; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; n.size_flags_vertical = SIZE_SHRINK_CENTER
	var s := PageBits.Slide.new(clampi(game.settings[key], 0, 100)); s.set_meta("key", key); h.add_child(s); h.add_child(n); box.add_child(h); n.text = "%d%%" % s.value
	s.value_changed.connect(func(x: float) -> void: n.text = "%d%%" % x; wants.emit("vol", [key, int(x), not s.held]))
	s.drag_started.connect(func() -> void: s.held = true)
	s.drag_ended.connect(func(_c: bool) -> void: s.held = false; wants.emit("vol", [key, int(s.value), true]))


## What the game is made with. The license of the engine asks for its text to be in the program.
func _credits() -> void:
	var w: Dictionary = Hud.words.settings; _head(w.credits); body.add_child(Kit.wrap(w.engine, 15)); var s: String = Engine.get_license_text() + "\n\n" + w.parts + "\n"
	for c: Dictionary in Engine.get_copyright_info():
		s += "\n" + str(c.name) + "\n"; for p: Dictionary in c.parts: s += "  (c) " + "; ".join(p.copyright) + "\n  License: " + str(p.license) + "\n"
	var all := Engine.get_license_info(); for k: String in all: s += "\n\n" + k + "\n\n" + str(all[k])
	for f: Array in [["Selawik", "selawik"], ["TeX Gyre Pagella", "pagella"]]: s += "\n\n%s (font)\n\n%s" % [f[0], FileAccess.get_file_as_string("res://fonts/%s.txt" % f[1])]
	var r := RichTextLabel.new(); r.threaded = true; r.text = s; r.selection_enabled = true; r.custom_minimum_size = Vector2(560, clampf(page.y - 170.0, 170.0, 380.0) if not Phone.on else get_window().size.y / get_window().content_scale_factor - 160.0); if Phone.tall_: r.custom_minimum_size = Vector2(0, get_window().size.y / get_window().content_scale_factor - 300.0)
	r.add_theme_font_size_override("normal_font_size", 13); r.add_theme_color_override("default_color", Pal.MUTED); r.add_theme_font_override("normal_font", Kit.sans()); body.add_child(r)


## One setting: its name, and what it can be.
func _pick(box: Control, name_: String, opts: Array, now_: int, key: String, values: Array) -> void:
	var h := Kit.row(4); var l := Kit.text(name_, 15); l.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(l); h.add_child(Kit.push()); h.add_child(PageBits.Choice.new(opts, now_, func(i: int) -> void: wants.emit("set", [key, values[i]]))); box.add_child(h)


## Behind a page: deep navy from edge to edge, a thin gold line on top, and below it a little light in the colour of the page.
class Backing extends StyleBox:
	const LIGHT := 132.0
	var c := Pal.AREAS.settings as Color; var round_ := 0        # a sheet has round shoulders, and nothing under it
	func _init(of := Pal.AREAS.settings as Color, r := 0) -> void: c = of; round_ = r
	func _draw(ci: RID, r: Rect2) -> void:
		if round_ > 0: _shoulders(ci, r); return
		Kit.flat(Color(0, 0, 0, 0.35), 9).draw(ci, r.grow(6)); Kit.flat(Pal.PAGE, 5).draw(ci, r); var a := Color(Color("4a63b8").lerp(c, 0.55), 0.20); var b := Color(a, 0.0); var x := r.position + Vector2(1, 1); var e := r.end.x - 1.0
		RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([x, Vector2(e, x.y), Vector2(e, x.y + LIGHT), x + Vector2(0, LIGHT)]), PackedColorArray([a, a, b, b]))
		RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(x - Vector2(r.size.x * 0.10, 0), Vector2(r.size.x * 0.60, LIGHT)).intersection(r), Pal.glow_tex().get_rid(), Rect2(22, 64, 106, 64), Color(c, 0.15))        # the lower half of a soft light
		var line := Kit.flat(Color(0, 0, 0, 0), 5, Color(Pal.GOLD, 0.8)); line.draw_center = false; line.draw(ci, r)
	func _shoulders(ci: RID, r: Rect2) -> void:
		var s := Kit.flat(Color(0, 0, 0, 0.30), round_ + 5); s.corner_radius_bottom_left = 0; s.corner_radius_bottom_right = 0; s.draw(ci, Rect2(r.position - Vector2(0, 5), r.size + Vector2(0, 5)))
		s = Kit.flat(Pal.PAGE, round_, Color(Pal.GOLD, 0.8)); s.corner_radius_bottom_left = 0; s.corner_radius_bottom_right = 0; s.set_border_width_all(0); s.border_width_top = 2; s.draw(ci, r)
		var a := Color(Color("4a63b8").lerp(c, 0.55), 0.16); var b := Color(a, 0.0); var x := r.position + Vector2(0, round_); RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([x, x + Vector2(r.size.x, 0), x + Vector2(r.size.x, LIGHT), x + Vector2(0, LIGHT)]), PackedColorArray([a, a, b, b]))
