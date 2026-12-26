class_name RaidBoard extends VBoxContainer
## Picking the next raid: the chosen boss large on top with everything about it and the button that starts, and all twelve as posters below.

const COLUMNS := 6
var raid: Raid; var panels: Panels; var small := false; var tall := 0.0; var hero: RaidBits.Hero; var place: Control; var posters: Array[Poster] = []; var best := 0; var cash: Label; var wait_: Button; var waited := 0.0; var u: Dictionary = GuildState.data.raid
static var picked := -1; static var picked_for := -1        # the poster you clicked, until another boss is recommended


func _init(r: Raid, p: Panels, room: Vector2, less: bool) -> void:
	raid = r; panels = p; small = less; best = raid.target(); if picked < 0 or picked_for != best: picked = best; picked_for = best
	if Phone.tall_: _upright(room); return
	var gap := 10.0 if not small else 7.0; add_theme_constant_override("separation", int(gap) + 2); var wide := floorf((room.x - gap * (COLUMNS - 1)) / COLUMNS); var high := floorf(clampf(room.y * 0.245, 100.0 if not Phone.on else 84.0, wide * 1.12)); tall = floorf(room.y - high * 2 - gap * 2 - 2)
	place = Control.new(); place.custom_minimum_size = Vector2(room.x, tall); add_child(place); var grid := GridContainer.new(); grid.columns = COLUMNS; for s in ["h_separation", "v_separation"]: grid.add_theme_constant_override(s, int(gap))
	add_child(grid)
	for n in GuildState.bosses(): var c := Poster.new(raid, n, n == best, Vector2(wide, high)); c.pressed.connect(_look.bind(n)); grid.add_child(c); posters.append(c)
	_show(); panels.live.append(_live)


var facts: VBoxContainer
var actions: HBoxContainer

func _upright(room: Vector2) -> void:
	add_theme_constant_override("separation", 8); size_flags_vertical = SIZE_EXPAND_FILL
	place = Control.new(); place.custom_minimum_size = Vector2(room.x, clampf(room.y * 0.23, 120, 210 if room.x < 640 else 250)); add_child(place)
	facts = Kit.col(3); add_child(facts)
	var cols := 3 if room.x >= 640 else 2; var grid := GridContainer.new(); grid.columns = cols
	for s in ["h_separation", "v_separation"]: grid.add_theme_constant_override(s, 10)
	var scroll := panels._scroll(grid, 0); scroll.size_flags_vertical = SIZE_EXPAND_FILL; add_child(scroll)
	var z := Vector2(floorf((room.x - 24 - 10 * (cols - 1)) / cols), 142)
	for n in GuildState.bosses():
		var c := Poster.new(raid, n, n == best, z); c.pressed.connect(_look.bind(n)); grid.add_child(c); posters.append(c)
	actions = Kit.row(10); actions.custom_minimum_size.y = 56; add_child(actions)
	_show(); panels.live.append(_live)
	ready.connect(func() -> void:        # the list has its size a moment later
		for i in 2: await get_tree().process_frame; if not is_inside_tree(): return
		scroll.ensure_control_visible(posters[picked]), CONNECT_ONE_SHOT)


func _button(title: String, kind: String, action: Callable) -> Button:
	var b := Kit.button(title, kind, 16); b.custom_minimum_size.y = 56; actions.add_child(RaidBits.grow(b))
	if action.is_valid(): b.pressed.connect(action)
	else: b.disabled = true
	return b


func _preview() -> void:
	for parent: Control in [facts, actions]:
		for child in parent.get_children(): parent.remove_child(child); child.queue_free()
	var n := picked; var g := raid.state(); var b := GuildState.boss(n); var unlocked := g.unlocked(n)
	wait_ = null; waited = raid.next_start()
	hero = RaidBits.Hero.new(raid, n, place.custom_minimum_size, 166, 0, [], not unlocked); place.add_child(hero); hero.weakness(raid, n)
	for c in posters: c.choose(c.n == n)
	if n == best: hero.words.add_child(Tag.new(u.best))
	for i in range(raid.game.road.size() - 1, -1, -1):
		if int(raid.game.road[i].n) % GuildState.bosses() != n: continue
		var watch := Kit.button(u.watch, "soft", 14); watch.custom_minimum_size.y = 44; watch.pressed.connect(func() -> void: panels.wants.emit("watch", i)); hero.words.add_child(watch); break
	var h := Kit.row(7); facts.add_child(h); h.add_child(Kit.Coin.new(18)); cash = Kit.text("", 15, RaidBits.GOLD, "bold"); h.add_child(cash)
	var won := RaidBits.won(raid, n); var many := g.recent(raid.guild().now())
	if unlocked:
		if not raid.beaten(n): facts.add_child(Kit.text(u.trophy % roundi(Rules.TOOL_BONUS * 100.0), 14, RaidBits.GOLD))
		elif won > 0: h.add_child(Kit.push()); h.add_child(tick()); h.add_child(Kit.text(u.beaten_one if won == 1 else u.beaten % won, 14, Pal.GOOD))
		var tries := RaidBits.each(raid, n, float(b.hp) * many)
		facts.add_child(Kit.text(u.needs % [int(b.supplies) * many, Kit.num(float(b.hp) * many)], 15))
		facts.add_child(Kit.text(u.tries_each % tries if many > 1 else u.tries_one if tries == 1 else u.tries % tries, 14, Pal.MUTED))
	else:
		facts.add_child(Kit.wrap(u.locked_tip % [int(b.level), g.level()], 15)); facts.add_child(Kit.wrap(u.locked_how, 14, Pal.MUTED))
	var guild := func() -> void: panels.wants.emit("page", "company")
	if not unlocked: _button(u.to_guild, "soft", guild)
	elif waited > 0:
		wait_ = _button("", "wait", Callable()); _button(u.tasks, "soft", guild)
	elif g.may_start(raid.guild().link.me, raid.guild().now()):
		_button(u.start, "go" if not raid.lost() else "wait", func() -> void: panels.wants.emit("raid_start", n); panels.refresh()).disabled = raid.lost()
	else:
		var who := _who(g); facts.add_child(who)
		for l: Label in who.get_children(): l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_button(u.to_guild, "soft", guild)
	_live()


func _live() -> void:
	if (waited > 0.0) != (raid.next_start() > 0.0): _show(); return
	if wait_: var s: String = u.next_in % Perks.about(raid.next_start()); if wait_.text != s: wait_.text = s
	for c in posters: c.live()
	RaidBits.say(cash, u.gives % [Kit.cash(RaidBits.gold(raid, picked)), int(GuildState.boss(picked).renown)])
func _look(n: int) -> void:
	panels.game.touch(); if n == picked: return
	panels.wants.emit("sound", "page"); picked = n; _show(); if raid.game.settings.motion: hero.modulate.a = 0.35; hero.create_tween().tween_property(hero, "modulate:a", 1.0, 0.18)


func _show() -> void:
	if hero: place.remove_child(hero); hero.queue_free()
	if Phone.tall_: _preview(); return
	wait_ = null; waited = raid.next_start(); var n := picked; var g := raid.state(); var b := GuildState.boss(n); var open := g.unlocked(n); hero = RaidBits.Hero.new(raid, n, place.custom_minimum_size, 470.0, 0.0, [], not open); place.add_child(hero); for c in posters: c.choose(c.n == n)
	if n == best: var h := Kit.row(14); h.mouse_filter = MOUSE_FILTER_IGNORE; var name_ := hero.words.get_child(0); hero.words.remove_child(name_); h.add_child(name_); var tag := Tag.new(u.best, 15); tag.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(tag); hero.words.add_child(h)
	var won := RaidBits.won(raid, n); var many := g.recent(raid.guild().now()); var high := 52 if not hero.small else 40; var row := Kit.row(10); hero.weakness(raid, n); cash = hero.line(Kit.Coin.new(20.0), "", RaidBits.GOLD)
	if open:
		if not raid.beaten(n): hero.line(RaidBits.Cup.new(22.0), u.trophy % roundi(Rules.TOOL_BONUS * 100.0), RaidBits.GOLD)
		elif won > 0: hero.line(tick(), u.beaten_one if won == 1 else u.beaten % won, Pal.GOOD)
		var a := RaidBits.each(raid, n, float(b.hp) * many); hero.line(PageBits.Medal.new("bags", 22.0, Pal.MUTED, false), u.needs % [int(b.supplies) * many, Kit.num(float(b.hp) * many)], Pal.CREAM, 16)
		hero.line(RaidBits.Sign.new("guns", 20.0, Pal.MUTED), u.tries_each % a if many > 1 else u.tries_one if a == 1 else u.tries % a, Pal.CREAM, 16)
	else: hero.line(null, u.locked_tip % [int(b.level), g.level()]); hero.line(null, u.locked_how, Pal.MUTED, 15)
	if Phone.on and hero.small: hero.add_child(row); row.position = Vector2(roundf(hero.custom_minimum_size.x * 0.415), hero.custom_minimum_size.y - 54.0)        # beside the words: below them is no room
	else: hero.words.add_child(Kit.gap(0, 4 if not hero.small else 0)); hero.words.add_child(row)
	if not open: var go := Kit.button(u.to_guild, "soft", 16); go.custom_minimum_size = Vector2(180, high - 8); go.pressed.connect(func() -> void: panels.wants.emit("page", "company")); row.add_child(go)
	elif raid.next_start() > 0.0: wait_ = Kit.button("", "wait", 17); wait_.disabled = true; wait_.custom_minimum_size = Vector2(250, high); row.add_child(wait_); var go := Kit.button(u.tasks, "soft", 16); go.custom_minimum_size = Vector2(150, high); go.pressed.connect(func() -> void: panels.wants.emit("page", "company")); row.add_child(go)
	elif g.may_start(raid.guild().link.me, raid.guild().now()): var go := Kit.button(u.start, "go" if not raid.lost() else "wait", 20 if not hero.small else 17); go.disabled = raid.lost(); go.custom_minimum_size = Vector2(250, high); go.pressed.connect(func() -> void: panels.wants.emit("raid_start", n); panels.refresh()); row.add_child(go)
	else: row.add_child(_who(g))
	var at := -1; for i in raid.game.road.size(): if int(raid.game.road[i].n) % GuildState.bosses() == n: at = i
	if at >= 0: var again := Kit.button(u.watch, "quiet" if row.get_child(0) is Button else "soft", 15); again.custom_minimum_size.y = high if row.get_child(0) is Button else 38; again.size_flags_vertical = SIZE_SHRINK_CENTER; again.pressed.connect(func() -> void: panels.wants.emit("watch", at)); row.add_child(again)
	_live()


static func tick() -> Control: var t := Kit.Tick.new(); t.modulate = Pal.GOOD; return t


## You cannot start it: here is who can.
func _who(g: GuildState) -> Control:
	var names := []
	for id: String in g.members: if g.officer(id): names.insert(0 if g.leads(id) else names.size(), g.members[id].name)
	names = names.slice(0, 3); var v := Kit.col(2); v.add_child(RaidBits.shade(Kit.text(u.only_officers, 16, Pal.CREAM, "bold")))
	if not names.is_empty(): v.add_child(RaidBits.shade(Kit.text(u.who_one % names[0] if names.size() == 1 else u.who_many % [", ".join(names.slice(0, -1)), names[-1]], 15, Pal.MUTED)))
	if not Phone.on: v.add_child(RaidBits.shade(Kit.text(u.after_days, 15, Pal.MUTED)))
	return v


## A few words on bright gold.
class Tag extends PanelContainer:
	func _init(s: String, z := 14) -> void: mouse_filter = MOUSE_FILTER_IGNORE; size_flags_horizontal = SIZE_SHRINK_BEGIN; add_theme_stylebox_override("panel", Kit.flat(Pal.EMBER, 4, Color.TRANSPARENT, 9, 1)); add_child(Kit.text(s, z, Pal.ON, "bold"))


## A boss as a poster: its picture, its name, what it is weak to, the gold it gives and how often it was beaten. One your guild has not reached is a dark shape.
class Poster extends Button:
	var raid: Raid; var n := 0; var open := false; var best := false; var on := false; var cash: Label; var rim: Control
	func _init(r: Raid, at: int, is_best: bool, z: Vector2) -> void:
		raid = r; n = at; best = is_best; var g := raid.state(); open = g.unlocked(n); var w := raid.game.week_info(n); custom_minimum_size = z; size_flags_horizontal = SIZE_EXPAND_FILL; clip_contents = true; mouse_default_cursor_shape = CURSOR_POINTING_HAND; Kit.card(self, false); var less := z.y < 130.0; var low := 46.0 if not less else 40.0; var u: Dictionary = RaidBits.u; var b := RaidBits.best(n); var won := RaidBits.won(raid, n)
		var pic := RaidPic.new(w, n, Vector2(z.x - 2, z.y - low), false, not open); add_child(pic); pic.set_anchors_and_offsets_preset(PRESET_TOP_WIDE); pic.offset_left = 1; pic.offset_top = 1; pic.offset_right = -1; pic.offset_bottom = z.y - low; pic.put(0.0)
		var v := Kit.col(-1 if not less else -3); v.mouse_filter = MOUSE_FILTER_IGNORE; v.position = Vector2(10, z.y - low + (2 if not less else 0)); v.size = Vector2(z.x - 20, low - 4); add_child(v); v.add_child(RaidBits.short(Kit.text(w.tower, 16 if not less else 15, Pal.CREAM if open else Pal.FAINT, "bold")))
		var h := Kit.row(5); h.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(h)
		if open:
			h.add_child(Kit.Coin.new(15.0)); cash = Kit.text("", 14, RaidBits.GOLD, "bold"); h.add_child(cash); h.add_child(Kit.push())
			if not raid.beaten(n): h.add_child(RaidBits.Cup.new(18.0))
			elif won > 0: h.add_child(RaidBoard.tick()); h.add_child(Kit.text("×%d" % won, 14, Pal.GOOD, "bold"))
			var disc := Control.new(); disc.mouse_filter = MOUSE_FILTER_IGNORE; disc.custom_minimum_size = Vector2(28, 28); disc.size = disc.custom_minimum_size; disc.position = Vector2(6, 6); disc.draw.connect(func() -> void: disc.draw_circle(Vector2(14, 14), 13.5, Color(Pal.DEEP, 0.85), true, -1, true); Kit.emblem(disc, ["sword", "staff", "shield"][b], Vector2(14, 14), 0.60, Pal.BEST)); add_child(disc)
			tooltip_text = "\n".join([w.tower, u.weak % raid.words.bars[b].name, u.needs % [int(GuildState.boss(n).supplies) * RaidBits.size_of(raid), Kit.num(float(GuildState.boss(n).hp) * RaidBits.size_of(raid))], u.trophy % roundi(Rules.TOOL_BONUS * 100.0) if not raid.beaten(n) else u.beaten_one if won == 1 else u.beaten % won])
		else: h.add_child(Kit.text(u.locked % int(GuildState.boss(n).level), 14, Pal.FAINT, "bold")); tooltip_text = u.locked_tip % [int(GuildState.boss(n).level), g.level()]
		if best: var t := Tag.new(u.best); add_child(t); t.reset_size(); t.position = Vector2((z.x - t.size.x) / 2, z.y - low - 25)
		rim = Control.new(); rim.set_anchors_preset(PRESET_FULL_RECT); rim.mouse_filter = MOUSE_FILTER_IGNORE; rim.draw.connect(_rim); add_child(rim); for q: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: q.connect(rim.queue_redraw)
		live()
	func live() -> void: if cash: RaidBits.say(cash, Kit.num(RaidBits.gold(raid, n)))
	func choose(yes: bool) -> void: on = yes; rim.queue_redraw()
	func _rim() -> void:
		var over := is_hovered(); var s := Kit.flat(Color(0, 0, 0, 0), 8, Pal.CREAM if has_focus(true) or on else Pal.EMBER if best else Color("97a2c0") if over else Pal.LINE if open else Color("2a3558")); s.draw_center = false; s.set_border_width_all(2 if on or best or over or has_focus(true) else 1); rim.draw_style_box(s, Rect2(Vector2.ZERO, rim.size))
		if over: rim.draw_rect(Rect2(Vector2(2, 2), rim.size - Vector2(4, 4)), Color(1.0, 0.85, 0.6, 0.06))
