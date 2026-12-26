extends Node
## The game with fingers only, on the glass of a phone: w8.sh NAME click phoneclick --phone [size=0..7] [part=pages|gear|start|touch|back|upright] [only=company,raid: these pages] [ui=0..2, the size of the text] (TIME=400 for all of it, in the background)
## Every page at every size: what can be tapped is on the glass, not under the camera, not under something else and large enough. Then dragging, holding, several fingers and the keyboard.
const SIZES := [[1600, 720, 320.0, 90], [2400, 1080, 420.0, 0], [2400, 1080, 420.0, 110], [2340, 1080, 391.0, 90], [2560, 1600, 320.0, 0], [1080, 2400, 420.0, 90], [720, 1520, 320.0, 50], [1600, 2560, 320.0, 0]]        # dots, dpi, and the camera hole at the left, or on top of a phone held upright
const LEAST := 46.0                  # 53 units are 44 dp. A little less is still fine where two buttons stand beside each other
const FILE := "user://phoneclick.json"
var main: Node; var bad := 0; var n := 0; var tag := ""; var pressed := []; var heard := {}; var glass := Vector2i.ZERO; var only: PackedStringArray = []
func ok(c: bool, what: String) -> void:
	n += 1; if not c: bad += 1; print("FAIL %s: %s" % [tag, what])
## By the clock on the wall as well: on a busy machine a long frame ends the timer at once, and the finger would not have rested at all.
func wait(s: float) -> void:
	var t := Time.get_ticks_msec(); await get_tree().create_timer(s).timeout; while Time.get_ticks_msec() - t < s * 1000.0: await get_tree().process_frame
func frames(k := 2) -> void: for i in k: await get_tree().process_frame


# ---- fingers

func touch(at: Vector2, down: bool, i := 0) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.pressed = down; e.position = at * main.K; Input.parse_input_event(e); await get_tree().process_frame
func slide(from: Vector2, to: Vector2, i := 0) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = to * main.K; e.relative = (to - from) * main.K; e.screen_relative = e.relative; Input.parse_input_event(e); await get_tree().process_frame
func tap(at: Vector2) -> void: await touch(at, true); await touch(at, false); await frames()
func drag(from: Vector2, by: Vector2, rest := 0.12) -> void:
	await touch(from, true); for i in 10: await slide(from + by * i / 10.0, from + by * (i + 1) / 10.0)
	await wait(rest); await touch(from + by, false); await frames()
func mid(c: Control) -> Vector2: return Fingers.seen(c).get_center()
## Pulls the lists it lies in first, as anybody would who cannot see it.
func press(c: Control) -> void: await reach(c); await tap(mid(c))
func reach(c: Control) -> void:
	if not Phone.tall_: return
	var n := c.get_parent(); while n:
		if n is ScrollContainer: (n as ScrollContainer).ensure_control_visible(c)
		n = n.get_parent()
	await frames(3)
func in_strip(c: Node) -> bool:
	while c: if c is PageBits.Strip: return true
	else: c = c.get_parent()
	return false
## Whether a dialog is on the glass. Upright it stands on the foot, and only its head has to stay under the camera.
func fits(r: Rect2) -> bool: return safe().grow(1.0).encloses(r) if not Phone.tall_ else Rect2(0, Phone.edge.y, main.W, main._tall() - Phone.edge.y).grow(1.0).encloses(r)
## Lists in it that have to be pulled up and down.
func long_lists(c: Node) -> Array: return c.find_children("*", "ScrollContainer", true, false).filter(func(x: ScrollContainer) -> bool: return not Phone.tall_ or (not x is PageBits.Strip and x.get_v_scroll_bar().max_value > x.get_v_scroll_bar().page + 1.0))
func _heard(b: BaseButton) -> void: pressed.append(b)
func listen() -> void:
	pressed.clear(); for b: BaseButton in main.find_children("*", "BaseButton", true, false): if not heard.has(b.get_instance_id()): heard[b.get_instance_id()] = true; b.pressed.connect(_heard.bind(b))


# ---- a page

func safe() -> Rect2: var e := Phone.edge; return Rect2(e.x, e.y, main.W - e.x - e.z, main._tall() - e.y - e.w)
func words(c: Control) -> String: return "%s '%s'" % [c.get_script().get_global_name() if c.get_script() and c.get_script().get_global_name() != "" else c.get_class(), str(c.get("text")) if c.get("text") else str(c.name) + " in " + (c.get_parent().get_script().get_global_name() if c.get_parent().get_script() else str(c.get_parent().name))]
## Notes come and go, and are not what this is about.
func clear() -> void:
	for t: Control in main.toasts.all: t.queue_free()
	main.toasts.all.clear()
## The page of this kind that is open now.
## The finder with everything it can have: guilds, invitations, requests, rewards that wait and blocked players.
func full_finder() -> void:
	var gl: Guild = main.game.feature("guild"); var had := gl.link; gl.link = load("res://dev/shot_guild_link.gd").new(); gl.link.me = had.me; gl.muted.x9 = "Loud Larry"; gl.waiting.append({kind = "chest", minutes = 30.0, at = 1.0, coins = 0, mats = 0})
	guild().turn("create"); guild().turn("find"); await wait(0.4); await look("find a guild, full"); gl.link = had; gl.muted.clear(); gl.waiting.clear(); guild().turn("create"); guild().turn("find"); await wait(0.2)
func page(kind: Script) -> Node: return main.panels.find_children("*", "", true, false).filter(func(c: Node) -> bool: return is_instance_of(c, kind) and not c.is_queued_for_deletion())[0]
func guild() -> GuildPage: return page(GuildPage)
## What is wrong with what is on the glass now. top: only what lies on this, because the rest is covered.
func look(what: String, top: Node = null) -> void:
	clear(); await frames(3); var from: Node = top if top else main; var glass_ := safe().grow(1.0); var whole := Rect2(0, 0, main.W, main._tall()).grow(1.0); var all: Array = from.find_children("*", "Control", true, false).filter(Fingers.taps); var seen := {}; var open: Panels = main.panels
	if open.visible and top == null: all = all.filter(func(c: Control) -> bool: return open.is_ancestor_of(c) or not open.get_global_rect().grow(2.0).encloses(Fingers.seen(c)))        # the page lies over them
	for c: Control in all: var r := Fingers.seen(c); if r.size.x > 6.0 and r.size.y > 6.0: seen[c] = r
	ok(seen.size() > 0 or what == "window, credits", what + ": there is something to tap")
	if top == null and open.visible: var need := open.body.get_combined_minimum_size().x; ok(need <= open.page.x + 1.0, "%s: the page is not wider than its place, %.0f of %.0f" % [what, need, open.page.x])
	for c: Control in seen:
		var r: Rect2 = seen[c]; var full := c.get_global_rect(); ok(glass_.encloses(r), "%s: %s is on the glass %s" % [what, words(c), r]); var list := Fingers.list(c)
		ok((r.size.x > full.size.x - 1.5 or in_strip(c)) and (list != null or r.size.y > full.size.y - 1.5), "%s: %s is not cut off, %s of %s" % [what, words(c), r.size, full.size])
		var hit := Fingers.pick(main, r.get_center()); ok(hit != null and (hit == c or c.is_ancestor_of(hit)), "%s: %s is under %s" % [what, words(c), words(hit) if hit else "nothing"])
		if r.size.y < full.size.y - 1.0 or r.size.x < full.size.x - 1.0: continue        # half scrolled out
		for x in 2:
			var grow := maxf(0.0, Fingers.SIZE - r.size[x]) / 2.0; if grow <= 0.0: continue
			var room := [grow, grow]
			for q: Control in seen:
				if q == c: continue
				var o: Rect2 = seen[q]; var y := 1 - x; if o.end[y] <= r.position[y] + 2.0 or o.position[y] >= r.end[y] - 2.0: continue
				if o.position[x] >= r.end[x] - 1.0: room[1] = minf(room[1], maxf(0.0, (o.position[x] - r.end[x]) / 2.0))
				elif o.end[x] <= r.position[x] + 1.0: room[0] = minf(room[0], maxf(0.0, (r.position[x] - o.end[x]) / 2.0))
			room[0] = minf(room[0], r.position[x]); room[1] = minf(room[1], whole.end[x] - r.end[x]); var z: float = r.size[x] + room[0] + room[1]; ok(z >= LEAST, "%s: %s has room for a finger, %.0f of %.0f units %s" % [what, words(c), z, LEAST, "across" if x == 0 else "high"])
	var keys := seen.keys()
	for i in keys.size(): for j in range(i + 1, keys.size()): if not keys[i].is_ancestor_of(keys[j]) and not keys[j].is_ancestor_of(keys[i]): ok(not seen[keys[i]].grow(-1.0).intersects(seen[keys[j]]), "%s: %s and %s are apart, %s and %s" % [what, words(keys[i]), words(keys[j]), seen[keys[i]], seen[keys[j]]])
	for l: Label in from.find_children("*", "Label", true, false):
		if not l.is_visible_in_tree() or (open.visible and top == null and not open.is_ancestor_of(l)) or l.text.strip_edges() == "" or l.modulate.a < 0.1: continue
		var r := l.get_global_rect(); var s := Fingers.seen(l); if s.size.x < 1.0 or s.size.y < 1.0: continue
		ok(s.size.x > r.size.x - 2.0 or in_strip(l), "%s: the words '%s' are not cut off, %.0f of %.0f" % [what, l.text.left(40), s.size.x, r.size.x]); ok(whole.encloses(s), "%s: the words '%s' are on the glass" % [what, l.text.left(40)])
		if Fingers.list(l) == null and l.get_line_count() * 8 < r.size.y: ok(s.size.y > r.size.y - 3.0, "%s: the words '%s' are not cut off below, %.0f of %.0f" % [what, l.text.left(40), s.size.y, r.size.y])


## A finger on a button in a list pulls the list and presses nothing.
func pulls(what: String, top: Node = null) -> void:
	for s: ScrollContainer in (top if top else main).find_children("*", "ScrollContainer", true, false):
		var bar := s.get_v_scroll_bar(); if not s.is_visible_in_tree() or bar.max_value <= bar.page + 40.0: continue
		var r := Fingers.seen(s); if r.size.y < 60.0 or r.size.x < 40.0: continue
		bar.value = 0; await frames(3); listen(); var at := r.get_center(); for b: Control in s.find_children("*", "BaseButton", true, false): if Fingers.taps(b) and Fingers.seen(b).size.y > 20.0 and Fingers.seen(b).size.x > 20.0: at = mid(b); break
		var was := bar.value; await drag(at, Vector2(0, -minf(110.0, at.y - 4.0))); ok(bar.value > was + 20.0, "%s: a finger pulls the list, %.0f then %.0f" % [what, was, bar.value]); ok(pressed.is_empty(), "%s: and presses nothing: %s" % [what, pressed.map(words)])
		var there := bar.value; await drag(r.get_center(), Vector2(0, 90)); ok(bar.value < there, what + ": and back again")
		return


## The same page once improving has begun, and the question before old items are melted.
func old_gear() -> void:
	var p: GearPage = page(GearPage); var a := p.arm; var road: Array = p.game.road.duplicate(); for n in 2: p.game.road.append({n = n, star = 1, cash = 1.0, bags = 5, at = p.game.now(), first = true, part = 1.0, drops = []})
	for x: Dictionary in Armory.all: if x.tier < 8: a.own[x.id] = true; (p.game.feature("collection") as Collection).have["item:" + x.id] = 1
	a.plus.clear(); a.wear_best(); p.look_at_place("weapon"); p.refresh(); await wait(0.3); ok(p.says.visible and p.melt.visible, "improving and melting are there"); ok(p.says.get_line_count() * p.says.get_line_height() <= p.says.size.y + 2.0 if Phone.tall_ else Kit.sans(true).get_string_size(p.says.text, HORIZONTAL_ALIGNMENT_LEFT, -1, p.says.get_theme_font_size("font_size")).x <= p.says.size.x, "the sentence fits"); await look("equipment, improving")
	a.plus[a.worn.weapon] = 10; p.refresh(); await wait(0.2); await look("equipment, improved"); await press(p.melt); await wait(0.3); ok(p.ask != null, "a tap asks about the old items"); if p.ask: await look("equipment, melting", p.ask); await press(p.ask.no); await wait(0.2); ok(p.ask == null and a.gone.is_empty(), "no is no")
	p.game.road = road; p.refresh()


## Everything in it, one page after the other, only by tapping.
func pages() -> void:
	if only.is_empty() or "yard" in only: await yard()
	else: main._go("yard"); await wait(0.5)
	for k: String in ["company", "raid", "gear", "goals"]: if only.is_empty() or k in only: await one_page(k)
	if only.is_empty() or "settings" in only: await settings()
	if only.is_empty() or "windows" in only: await windows()
func yard() -> void:
	main._go("yard"); await wait(0.9); await look("town"); await pulls("upgrades"); var shop: Shop = main.side.shop
	for b: Button in shop.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text in [Shop.words.heads.gear, Shop.words.heads.clicks]): await press(b); await wait(0.5); await look("upgrades, " + b.text)
## What has just been opened: a sheet over the page on a phone held upright, a part of the page everywhere else.
func over(what: String) -> void:
	if not Phone.tall_: await look(what); return
	await wait(0.5); ok(main.pop.visible, what + ": the sheet is there"); if not main.pop.visible: return
	await look(what, main.pop); ok(fits(main.pop.get_global_rect()), "%s: all of it is on the glass %s" % [what, main.pop.get_global_rect()]); main.pop.shut(false); await wait(0.2)
func one_page(k: String) -> void:
		await press(main.icons[k]); await wait(0.7); ok(main.opener == k and main.panels.visible, k + " opens with a tap"); if not main.panels.visible: return
		match k:
			"company":
				var p := guild()
				for t: String in p._tabs(): await press(p.words[t]); await wait(0.3); ok(p.tab == t, "the tab %s opens" % t); await look("guild, " + t); await pulls("guild, " + t)
				p.turn("members"); await frames(); (p.body as GuildMembers)._invite(true); await over("guild, invite"); (p.body as GuildMembers).open_("p1"); await over("guild, somebody else"); p.editing = true; p._build(); await look("guild, edit"); await pulls("guild, edit"); p.editing = false; p._build()
			"raid":
				await look("raid")
				for o: Node in main.panels.find_children("*", "", true, false).filter(func(c: Node) -> bool: return c is RaidPanel.Off):
					o._ask(true); await wait(0.7 if Phone.tall_ else 0.0); await look("raid, call off", main.pop if Phone.tall_ else null)
					if Phone.tall_: main.pop.shut(false)
			"gear":
				for s: String in ["weapon", "ring"]: (page(GearPage) as GearPage).look_at_place(s); await wait(0.2); await look("equipment, " + s); await pulls("equipment, " + s)
				await old_gear()
			"goals":
				var p: GoalsPanel = (page(GoalsPanel) as GoalsPanel)
				for i in 6: p.show_tab(i); await wait(0.3); await look("goals, tab %d" % i); await pulls("goals, tab %d" % i)
				if Phone.tall_: p.show_tab(1); await wait(0.3); await press(p.log_.rows[1]); await over("goals, a set of the log")
				await trips(p)
func settings() -> void:
	await press(main.icons.settings); await wait(0.5)
	for k: String in ["sound", "display", "game"]: main.panels.part = k; main.panels.due = "settings"; main.panels.open("settings"); await wait(0.3); await look("settings, " + k); await pulls("settings, " + k)
	main.game.settings.buzz = false; Phone.buzz_on = false; main._do("defaults", null); await wait(0.3); ok(Phone.buzz_on and main.game.settings.buzz, "resetting the settings counts at once")
	await press(main.closer); await wait(0.3); ok(not main.panels.visible, "the x closes a page")
func windows() -> void:
	main._go("yard"); await wait(0.4)
	var fest: Festival = main.game.feature("festival"); (main.game.feature("guild") as Guild).collect(); await wait(0.6); ok(main.fest.visible, "the town event has its sign"); await look("town with the event"); await press(main.fest); await wait(0.4); ok(main.pop.visible and main.pop.kind == "festival", "a tap opens its card"); main.pop.shut(false); await frames()
	for e: Dictionary in Festival.data.events: fest.on = e; fest.done = [fest.need(0), 1, fest.need(2)] as Array[int]; fest.took = [true, false, false] as Array[bool]; main.panels.open("festival"); await wait(0.3); await look("event, " + e.name, main.pop); var r: Rect2 = main.pop.get_global_rect(); ok(fits(r), "event, %s: all of it is on the glass %s" % [e.name, r]); ok(long_lists(main.pop).is_empty(), "event, %s: without scrolling" % e.name); main.pop.shut(false); await frames()
	for q: Array in [["rebuild", null], ["class", null], ["perks", null], ["away", {hours = 9.0, supplies = 4.2e18}], ["lit", {n = 2, cash = 3.1e17, bags = 3, first = true, part = 0.42, drops = [{id = "mithril", n = 5}, {id = "iron", n = 8}, {id = "steel", n = 3}]}], ["credits", null]]:
		main.panels.open(q[0], q[1]); await wait(0.6); await look("window, " + q[0], main.pop); var r: Rect2 = main.pop.get_global_rect(); ok(fits(r), "window, %s: all of it is on the glass %s" % [q[0], r]); await pulls("window, " + q[0], main.pop); main.pop.shut(false); await frames(3)


## The expeditions: with one on its way, one that is back and one ready to go, then a place, also with all twelve pets.
func trips(p: GoalsPanel) -> void:
	var f: Trips = main.game.feature("trips"); ok(f.open(), "there are expeditions"); for k in range(3, 9): main.game.road.append({n = k, star = 1, cash = 1.0, bags = 0, at = 0.0, first = true, part = 1.0, drops = [], roll = 1})
	for q: Dictionary in Pets.all: f.pets().have[q.id] = 0.0
	p.show_tab(2); f.send(0, "village", 3, ["dog", "fox", "wolf"]); f.send(1, "cavern", 0, ["owl", "spider", "dragon"]); f.out[1].left = 0.0; f.send(2, "camp", 0, ["hen"]); f.out[2].left = 0.0; f.collect(2)
	for i in 2: p.pets_.show_part(i); await wait(0.3); await look("pets, part %d" % i); await pulls("pets, part %d" % i)
	var t := p.pets_.trips_; await wait(1.5 if Phone.tall_ else 0.0); await press(t.tiles[5]); await wait(0.4); ok(t.large != null, "a tap opens a place"); if t.large: await look("expedition, a place", main.pop if Phone.tall_ else null); if t.large and t.large.back: await press(t.large.back)
	else: main._back(); await wait(0.4)
	await wait(0.2); ok(t.large == null, "and Back closes it"); await press(t.slots[1].button); ok(f.out[1].is_empty(), "a tap collects"); f.maps.cavern = true; await look("expeditions, collected"); p.pets_.show_part(0)


## The clan page of a clan that has been going for a while: every kind of task, finished ones, long names, a won raid, more income for an hour, and the button to edit.
func clan() -> void:
	await press(main.icons.company); await wait(0.6); var gl: Guild = main.game.feature("guild"); var s := gl.state(); var now: float = main.game.now(); var kinds: Array = GuildState.data.goals.keys()
	s.renown = GuildState.renown_for(7) + 88; s.income_until = now + 3300.0; s.chest.n = 15; s.version += 1
	for way in 3:
		for i in kinds.size():
			for k in s.goals.size(): var kind: String = kinds[(i + k) % kinds.size()]; s.goals[k] = {kind = kind, need = 4000 if way == 2 else 10, by = {}, done = now - 60.0 if way == 1 and k < 2 else 0.0, at = now - 600.0 - k, bonus = GuildState.data.bonus.keys()[(i + k) % GuildState.data.bonus.size()]}
			if way == 2: s.name = "Wwwwwwwwwwwwwwwwwwww".left(int(GuildState.num.get("name", 20))); s.renown = GuildState.renown_for(19) + 1234
			s.version += 1; guild().refresh(); guild()._open("clan"); await wait(0.15); await look("guild, busy %d, %s" % [way, kinds[i]]); if i == 0: var go: Button = (guild().body as GuildHome).raid.go; ok(Fingers.seen(go).size.y > go.size.y - 1.0 and go.position.y >= 0.0, "all of the raid button is to be seen: %.0f of %.0f" % [Fingers.seen(go).size.y, go.size.y])
	var had := gl.link; var l: GuildLink = load("res://dev/shot_guild_link.gd").new(); l.me = had.me; l.guild = s; gl.link = l; guild().refresh(); ok(guild().words.has("ranking"), "online there is a ranking")
	for at in [1, 4, 23, 0]: l.own_place = at; await press(guild().words.members); await press(guild().words.ranking); await wait(0.2); ok(guild().body is GuildRanking, "the ranking opens"); await look("guild, ranking %d" % at); await pulls("guild, ranking")
	gl.link = had; guild().refresh(); await wait(0.1); ok(guild().tab == "clan" and not guild().words.has("ranking"), "and offline there is none")
	await press(guild().words.members); await look("guild, records"); var list_ := (guild().body as GuildMembers).list; list_.scroll_vertical = 99999; await wait(0.2); await look("guild, records at the end")
	var where: Node = guild()
	if Phone.tall_: await press((guild().body as GuildMembers).rows[guild().me()]); await wait(0.5); ok(main.pop.visible, "a tap on yourself opens the sheet"); where = main.pop        # there the profile is a sheet of its own
	var out: Array = where.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == guild().u.leave); ok(out.size() == 1, "a button to leave"); var by_: Node = out[0]; while by_ and not by_ is ScrollContainer: by_ = by_.get_parent()
	if by_: (by_ as ScrollContainer).ensure_control_visible(out[0]); await wait(0.2)
	await press(out[0]); await wait(0.3); await look("guild, really leave", main.pop if Phone.tall_ else null); ok(guild().guild.has() and where.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == guild().u.leave_sure and l.is_visible_in_tree()), "leaving asks first"); if Phone.tall_: main.pop.shut(false); await wait(0.2)
	guild()._open("clan"); await wait(0.1)
	if s.raid.is_empty(): return
	s.last_raid = {n = int(s.raid.n), at = now, gave = {}}; s.raid = {}; s.version += 1; guild()._open("clan"); await wait(0.2); await look("guild, raid won")


## Only what you see after being away, the statistics, and the question before a prestige with rewards waiting. "pages" has the first two as well.
func came_back() -> void:
	main.panels.open("away", {hours = 30.0, supplies = 4.2e18}); await wait(1.6); await look("away", main.pop); ok(fits(main.pop.get_global_rect()), "all of it is on the glass %s" % main.pop.get_global_rect()); ok(long_lists(main.pop).is_empty() or Phone.tall_, "without scrolling")
	var b: Button = main.pop.find_child("Way_company", true, false); ok(b != null, "the chest is offered"); if b: await press(b); await wait(0.6); ok(main.opener == "company" and not main.pop.visible, "a tap leads to it")
	(main.game.feature("guild") as Guild).waiting.append({kind = "quest", minutes = 30.0, at = 0.0, coins = 0, mats = 0}); main.panels.open("rebuild"); await wait(0.5); var p: PrestigePage = main.pop.find_children("*", "", true, false).filter(func(c: Node) -> bool: return c is PrestigePage)[0]; if main.game.can_prestige(): p.asks = true; p.refresh(); await wait(0.3); await look("prestige, are you sure", main.pop); ok(fits(main.pop.get_global_rect()), "the question is on the glass %s" % main.pop.get_global_rect())
	main.pop.shut(false); await press(main.icons.goals); await wait(0.6); (page(GoalsPanel) as GoalsPanel).show_tab(5); await wait(0.4); await look("statistics"); await pulls("statistics")


func touches() -> void:
	main._go("yard"); await wait(1.0); var g: Game = main.game; var chest: Vector2 = main._to_ui(main.world.slot(0) + Vector2(-16, -14)); var c := g.clicks; await tap(chest); ok(g.clicks == c + 1, "a tap on the chest counts once, %d" % (g.clicks - c)); await wait(1.1)
	c = g.clicks; for r in 2: for i in 3: await touch(chest + Vector2(i * 6 - 6, 0), true, i)
	for i in 3: await touch(chest, false, i)
	ok(g.clicks - c >= 3 and g.clicks - c <= 6, "three fingers count, each for itself: %d" % (g.clicks - c)); await wait(1.2); c = g.clicks; var t := Time.get_ticks_msec(); for i in 40: await touch(chest, true, i % 4); await touch(chest, false, i % 4)
	var took := (Time.get_ticks_msec() - t) / 1000.0; ok(g.clicks - c <= int(12.0 * (took + 1.0)) + 1 and g.clicks - c >= 8, "and never more than the game allows: %d in %.1f s" % [g.clicks - c, took]); await wait(0.5)
	# nothing stays lit
	await press(main.icons.goals); await wait(0.4); var over := get_viewport().gui_get_hovered_control(); ok(over == null or over == main, "nothing stays lit after a tap: %s" % over); if Phone.tall_: main._back()
	else: await press(main.closer)
	pass; await wait(0.5)
	# a small button takes a finger that comes down beside it
	if not Phone.tall_: var x: Control = main.side.shop.get_node("Close"); var r := Fingers.seen(x); await tap(Vector2(r.get_center().x, r.position.y + r.size.y / 2.0 - minf(24.0, r.size.y / 2.0 + 6.0))); await wait(0.7); ok(not main.side.visible, "a finger just beside a small button still means it"); await press(main.icons.yard); await wait(0.9); ok(main.side.visible, "and the dock brings the upgrades back")
	# holding shows the tip and presses nothing
	var card: Control = main.side.shop.cards.s1; main.side.shop.point("s1"); await wait(1.0); listen(); var at := mid(card); await touch(at, true); await wait(0.65); var tip := Fingers.one.tip; ok(is_instance_valid(tip) and tip.visible, "holding a card shows its tip"); if is_instance_valid(tip): var z := tip.get_global_rect(); ok(Rect2(0, 0, main.W, main._tall()).encloses(z) and not z.has_point(at), "the tip is on the glass and not under the finger %s, finger %s" % [z, at])
	var lv: int = g.rules.lv[1]; await touch(at, false); await frames(); ok(pressed.is_empty() and g.rules.lv[1] == lv and not is_instance_valid(Fingers.one.tip), "letting go presses nothing, and the tip is gone")
	g.rules.bank = 1e60; await wait(0.6); var before: int = g.rules.lv[1]; await tap(at); await wait(0.2); ok(g.rules.lv[1] > before, "a tap on the card buys, %d then %d" % [before, g.rules.lv[1]])
	at = mid(main.icons.raid); await touch(at, true); await wait(0.6); ok(is_instance_valid(Fingers.one.tip), "an icon of the dock has a tip as well"); await touch(at, false); ok(main.opener == "yard", "and does not open")
	# a finger that leaves the button presses nothing
	listen(); at = mid(main.icons.raid); await drag(at, Vector2(160, 0)); ok(main.opener == "yard", "a finger that slides away from a button presses nothing")
	# a fling runs on, and a tap stops it
	main.game.settings.motion = true; await press(main.icons.gear); await wait(0.5); (page(GearPage) as GearPage).look_at_place("ring"); await wait(0.3); var bar: ScrollBar = (page(GearPage) as GearPage).roll.get_v_scroll_bar(); bar.value = 0; at = Fingers.seen(bar.get_parent()).get_center(); await drag(at, Vector2(0, -90), 0.0); var v := bar.value; await wait(0.25); ok(bar.value > v + 3.0 or bar.value >= bar.max_value - bar.page - 1.0, "a quick pull runs on, %.0f then %.0f" % [v, bar.value])
	# the keyboard
	await press(main.icons.company); await wait(0.5); var p := guild(); await press(p.words.chat); await wait(0.4); var f: LineEdit = (p.body as GuildChat).field; await press(f); ok(f.has_focus(), "a tap on the line to write in"); Phone.keys = int(get_window().size.y * 0.52); await wait(0.7)
	var line := get_viewport().global_canvas_transform * f.get_global_rect(); ok(line.end.y <= main._tall() * 0.48 + 1.0 and line.position.y >= 0.0, "the line stays above the keyboard %s" % line); var send: Rect2 = get_viewport().global_canvas_transform * (p.body as GuildChat).send_.get_global_rect(); f.text = "Hello"; f.text_changed.emit("Hello"); await tap(send.get_center()); await wait(0.3); ok(f.text == "", "Send can be tapped while the keyboard is up, left: '%s'" % f.text)
	Phone.keys = 0; await wait(0.7); ok(get_viewport().global_canvas_transform.origin.length() < 0.5, "and everything comes back when it goes"); f.release_focus()
	# a second finger on another button
	main._go("yard"); await wait(0.8); g.rules.bank = 1e60; before = g.rules.lv[1]; await touch(chest, true, 0); await touch(mid(main.side.shop.cards.s1), true, 1); await touch(mid(main.side.shop.cards.s1), false, 1); await touch(chest, false, 0); await wait(0.2); ok(g.rules.lv[1] > before, "a second finger buys while the first is on the chest")


func start() -> void:
	main.queue_free(); await wait(0.3); (load("res://main.gd") as GDScript).set("inside", false); main = load("res://main.tscn").instantiate(); add_child(main); get_window().size = glass; await wait(1.4); if main.front == null: ok(false, "the title"); return
	await look("title", main.front); main.front._sure(range(3).filter(func(i: int) -> bool: return main.front.cast[i] != null)[0]); await frames(3); var no: Rect2 = main.front.no_.get_global_rect(); ok(safe().encloses(no) and no.size.y >= 38.0, "the question can be answered %s" % no); await tap(no.get_center()); await wait(0.2); ok(main.front.no_ == null, "and Cancel takes it back")
	main.front._new(); await wait(0.9); ok(main.front.page == "maker", "a new character"); await look("maker", main.front); for l: Control in main.front.littles: await press(l); ok(l.on, "a tap chooses " + l.label.text)
	await press(main.front.name_edit); ok(main.front.name_edit.has_focus(), "the name can be changed"); Phone.keys = int(get_window().size.y * 0.52); await wait(0.7); var line: Rect2 = get_viewport().global_canvas_transform * main.front.name_edit.get_global_rect(); ok(line.end.y <= main._tall() * 0.48 + 1.0 and line.position.y >= 0.0, "the name stays above the keyboard %s" % line); Phone.keys = 0; main.front.name_edit.release_focus(); await wait(0.7)
	await press(main.front.go); await wait(1.4); ok(main.front.page == "opening", "Start goes on"); await look("opening", main.front); var s: String = main.front.told.text; await wait(0.6); await tap(Vector2(main.W * 0.5, main._tall() * 0.6)); await wait(1.0); ok(main.front.told.text != s, "a tap goes on")


func _ready() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): if x.contains("=") and not x.begins_with("--"): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	if a.has("only"): only = str(a.only).split(",")
	if not Phone.on: print("FAIL run it with --phone"); print("RESULT 1 checks, 1 failed"); get_tree().quit(1); return
	for i in SIZES.size():
		if a.has("size") and int(a.size) != i: continue
		var z: Array = SIZES[i]; Phone.dpi = z[2]; Phone.hole = Vector4(z[3], 0, 0, 0); glass = Vector2i(z[0], z[1]); for stage: String in str(a.get("stage", "fight,prepare,pick,solo" if i == 0 else "fight")).split(","):
			for q in 3: for e in ["", ".bak", ".deleted"]: var f: String = Game.slot_path(FILE, q) + e; if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
			var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = Game.slot_path(FILE, 0); g.reset(); var by: Node = load("res://dev/shot_menus.gd").new(); by._stand(g, "late", {stage = stage} if stage != "solo" else {solo = "1"}); by.free(); g.save(); (load("res://main.gd") as GDScript).set("inside", true); main = load("res://main.tscn").instantiate(); add_child(main); get_window().size = glass; await wait(1.6); if a.has("ui"): main._do("set", ["ui", int(a.ui)]); await wait(0.6)
			tag = "%dx%d %s" % [main.W, main._tall(), stage]; print("RESULT at ", tag, ", scale %.2f" % main.K)
			var part: String = a.get("part", "")
			if stage in ["prepare", "pick", "solo"]:
				await press(main.icons.raid); await wait(0.6); await look("raid"); if stage == "solo": await press(main.icons.company); await wait(0.6); await look("find a guild"); await full_finder(); guild().turn("create"); await wait(0.3); await look("create a guild")
				if stage == "prepare": var gl: Guild = main.game.feature("guild"); var raid: Raid = main.game.feature("raid"); main.game.rules.bank = 1e60; await wait(0.4); var had := gl.state().part(0); for c: Node in main.panels.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is RaidBits.Buy): await press(c); break
				if stage == "prepare": await wait(0.3); ok((main.game.feature("guild") as Guild).state().part(0) + (main.game.feature("guild") as Guild).state().part(1) > 0, "supplies can be brought")
			else:
				if part in ["", "pages"]: await pages()
				if part == "gear": main._go("yard"); await wait(0.9); await press(main.icons.gear); await wait(0.7); ok(main.opener == "gear" and main.panels.visible, "gear opens with a tap"); await old_gear()
				if part == "back": await came_back()
				if part in ["", "upright"] and Phone.tall_: await upright()
				if part in ["", "touch"]: await touches()
				if part in ["", "start"]: await start()
				if part in ["", "clan"]: await clan()
			main.queue_free(); await wait(0.4)
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(1 if bad else 0)


## Only for a phone held upright: the tabs at the foot, the sheet with the upgrades, dialogs that are pulled down, and turning the phone while something is open.
func upright() -> void:
	main._go("yard"); await wait(0.8); var t: float = main._tall(); var side: Panels = main.side; var x: float = main.W / 2.0
	var tabs: Rect2 = main.dock.get_global_rect(); ok(absf(tabs.end.y - t) < 1.5 and absf(tabs.size.x - main.W) < 1.5, "the tabs lie along the foot %s" % tabs); ok(main.stop == 1 and side.visible and absf(side.get_global_rect().end.y - tabs.position.y) < 2.0, "the upgrades stand on them, half up: %d, %s" % [main.stop, side.get_global_rect()])
	var chest: Vector2 = main._to_ui(main.world.slot(0) - Vector2(0, 20)); ok(chest.y < side.position.y and chest.y > main.TOP, "the chest is in sight"); var had: int = main.game.clicks; Phone.feels.clear(); await tap(chest); ok(main.game.clicks == had + 1 and "tap" in Phone.feels, "a tap on it counts, and is felt")
	var beast: Vector2 = main._to_ui(Vector2(main.world.tower_x, main.world.base - 40)); ok(beast.x < main.W and beast.y < side.position.y, "so is the boss")
	await drag(Vector2(x, side.position.y + 12), Vector2(0, -260), 0.0); await wait(0.5); ok(main.stop == 2 and side.position.y < main.TOP + 30.0, "pulled up it takes all of the page: %d, %.0f; finger %s, sheet %s, on %s, offer %s, pop %s, open %s" % [main.stop, side.position.y, Fingers.one.state, Fingers.one.sheet, Fingers.one.on, main.visits.offer.visible, main.pop.visible, main.opener]); await look("upgrades, all the way up", side)
	var s: Shop = side.shop; var at := s.roll.get_global_rect().get_center(); await drag(at, Vector2(0, -200)); await wait(0.3); ok(main.stop == 2 and s.roll.scroll_vertical > 60, "a finger on the list pulls the list"); s.roll.go(0.0, false); await frames(3)
	await drag(at, Vector2(0, 240), 0.0); await wait(0.5); ok(main.stop < 2, "at the top of the list the sheet comes down: %d, list at %.0f, sheet %.0f of %.0f %.0f %.0f" % [main.stop, s.roll.get_v_scroll_bar().value, main.sheet_h, main.stop_tall(0), main.stop_tall(1), main.stop_tall(2)]); main.sheet_to(1); await wait(0.5)
	await drag(Vector2(x, side.position.y + 12), Vector2(0, 260), 0.0); await wait(0.5); ok(main.stop == 0 and side.get_global_rect().end.y > tabs.position.y - 2.0, "pulled down only the next purchase is left"); await look("upgrades, let down")
	await press(main.icons.yard); await wait(0.5); ok(main.stop == 1, "the tab Town brings it back")
	main.panels.open("class"); await wait(0.5); var r: Rect2 = main.pop.get_global_rect(); ok(main.pop.visible and absf(r.end.y - t) < 1.5 and absf(r.size.x - main.W) < 1.5, "a dialog stands on the foot %s" % r); await drag(Vector2(x, r.position.y + 12), Vector2(0, 40)); await wait(0.4); ok(main.pop.visible and main.fell < 1.0, "pulled a little it goes back")
	await drag(Vector2(x, r.position.y + 12), Vector2(0, r.size.y * 0.6), 0.0); await wait(0.4); ok(not main.pop.visible, "pulled down it closes"); main.panels.open("class"); await wait(0.4); await tap(Vector2(x, main.TOP + 20)); await wait(0.3); ok(not main.pop.visible, "a tap on the dark closes it, too")
	await press(main.icons.raid); await wait(0.4); ok(main.opener == "raid" and not main.closer.visible, "a page has no x"); main._back(); await wait(0.4); ok(main.opener == "yard", "the back button goes to the town")
	for k: String in ["yard", "gear"]:
		main._go(k); await wait(0.4); get_window().size = Vector2i(glass.y, glass.x); await wait(0.6); ok(not Phone.tall_ and main.W > main._tall() and main.dock.size.y > main.dock.size.x, "turned sideways: the menu is at the left again"); await look("turned, " + k); get_window().size = glass; await wait(0.6); ok(Phone.tall_ and absf(main.dock.size.x - main.W) < 1.5, "and back"); await look("turned back, " + k)
	main._go("yard"); await wait(0.4)


## slow=MS: every frame takes up to this much longer, as on a slow phone that stutters.
var slow := -1
func _process(_d: float) -> void:
	if slow < 0: slow = 0; for a in OS.get_cmdline_user_args(): if a.begins_with("slow="): slow = int(a.get_slice("=", 1))
	if slow > 0: OS.delay_msec(randi_range(0, slow))
