class_name RaidFight extends VBoxContainer
## The fight: the boss with the health everybody attacks, the big button, what your damage is made of, and who did how much.

var raid: Raid; var panels: Panels; var hero: RaidBits.Hero; var health: RaidBits.Health; var hit: RaidBits.Hit; var pips: RaidBits.Pips; var left: Label; var next: Label; var go_on: Label; var sum: Label; var parts: Array = []; var links: Array[Button] = []; var ranks: Array = []; var none: Label; var u: Dictionary = GuildState.data.raid; var small := false; var waits := 0.0; var shown_ := 0
const NOISE: Array[String] = ["arrow", "spell", "strike"]
const THUD: Array[String] = ["roar", "blast", "fall"]        # what a special attack sounds like when it lands
var skill: RaidBits.Skill; var mark: RaidBits.Spot; var opened: Label; var side: Control


func _init(r: Raid, p: Panels, room: Vector2, less: bool, fresh: bool) -> void:
	raid = r; panels = p; small = less; var gap := 12 if not small else 8; add_theme_constant_override("separation", gap); var n := raid.target(); var low := clampf(floorf(room.y * 0.30), 164.0 if small else 196.0, 236.0); var bar := 28.0 if not small else 24.0
	if Phone.tall_: _upright(room, n, fresh); return
	hero = RaidBits.Hero.new(raid, n, Vector2(room.x, room.y - low - gap), 0.0, bar + 40.0, RaidBits.people(raid)); add_child(hero); hero.weakness(raid, n); opened = hero.line(RaidBits.Sign.new("shield", 22.0, Pal.EMBER), " ", Pal.EMBER); RaidPanel.kept(raid, hero); hero.plate(); hero.pic.wild = true; hero.pic.steady = not raid.game.settings.shake; hero.pic.put(1.0); hero.mouse_filter = MOUSE_FILTER_STOP; hero.gui_input.connect(_on_boss)
	health = RaidBits.Health.new(bar); health.moves = raid.game.settings.motion; hero.band.add_child(health); health.set_anchors_and_offsets_preset(PRESET_TOP_WIDE); health.offset_top = 6; health.offset_bottom = 6 + health.custom_minimum_size.y
	var h := Kit.row(gap); h.custom_minimum_size.y = low; add_child(h); _attack(h); _damage(h, n); if raid.state().members.size() > 1: _ranks(h, low)
	_live(true); panels.live.append(_live); if fresh: _begin()
	if raid.state().spot(raid.guild().link.me): hero.ready.connect(func() -> void: await get_tree().process_frame; await get_tree().process_frame; if is_inside_tree() and raid.phase() == "fight": _mark(), CONNECT_ONE_SHOT)


## Keep the target and both attacks within reach while the damage list scrolls.
func _upright(room: Vector2, n: int, fresh: bool) -> void:
	add_theme_constant_override("separation", 7); size_flags_vertical = SIZE_EXPAND_FILL
	var broad := room.x >= 640; var high := clampf(room.y - 530, 150, 300) if not broad else clampf(room.y - 480, 150, 560)
	hero = RaidBits.Hero.new(raid, n, Vector2(room.x, high), 0, 0, RaidBits.people(raid)); add_child(hero)
	hero.weakness(raid, n); opened = hero.line(RaidBits.Sign.new("shield", 20, Pal.EMBER), " ", Pal.EMBER); hero.plate()
	hero.pic.wild = true; hero.pic.steady = not raid.game.settings.shake; hero.pic.put(1.0)
	hero.mouse_filter = MOUSE_FILTER_STOP; hero.gui_input.connect(_on_boss)
	health = RaidBits.Health.new(28); health.moves = raid.game.settings.motion; add_child(health)
	var list := Kit.col(8); var scroll := panels._scroll(list, 0); scroll.size_flags_vertical = SIZE_EXPAND_FILL; add_child(scroll)
	if raid.role() != int(raid.game.me.role): list.add_child(Kit.wrap(u.role_kept, 15, Pal.MUTED))
	var boards: Control = list; if broad: boards = Kit.row(10); list.add_child(boards)        # a tablet has room for both beside each other
	_damage(boards, n)
	for b in links: b.custom_minimum_size.y = 44
	if raid.state().members.size() > 1: _ranks(boards, 162 if not broad else 230)
	go_on = PageBits.centred(Kit.text("", 14, Pal.MUTED)); add_child(go_on)
	var row := Kit.row(10); add_child(row); left = Kit.text("", 15, Pal.CREAM, "bold"); row.add_child(left)
	pips = RaidBits.Pips.new(14); row.add_child(pips); next = Kit.text("", 15, Pal.MUTED); row.add_child(next)
	var two := Kit.row(10); add_child(two); hit = RaidBits.Hit.new(64); hit.size_flags_stretch_ratio = 1.55; hit.act.connect(_strike); two.add_child(hit)
	skill = RaidBits.Skill.new(64); skill.act.connect(_strike.bind("skill")); two.add_child(skill)
	_live(true); panels.live.append(_live)
	if fresh: _begin()
	if raid.state().spot(raid.guild().link.me): hero.ready.connect(func() -> void: await get_tree().process_frame; await get_tree().process_frame; if is_inside_tree() and raid.phase() == "fight": _mark(), CONNECT_ONE_SHOT)


# ---- your attack

func _attack(h: Control) -> void:
	var q := RaidBits.board(0, small); h.add_child(q[0]); var v: Control = q[1]; hit = RaidBits.Hit.new(84.0 if not small else 66.0); hit.act.connect(_strike); v.add_child(PageBits.down()); var two := Kit.row(gap_()); v.add_child(two); two.add_child(hit); skill = RaidBits.Skill.new(hit.custom_minimum_size.y); skill.act.connect(_strike.bind("skill")); two.add_child(skill); side = q[0]; v.add_child(PageBits.down()); var t := Kit.row(8); left = RaidBits.grow(Kit.text("", 17 if not small else 15, Pal.CREAM, "bold")); t.add_child(left); next = Kit.text("", 15, Pal.MUTED); t.add_child(next); v.add_child(t); v.add_child(Kit.gap(0, 5 if not small else 3)); pips = RaidBits.Pips.new(18.0 if not small else 14.0); v.add_child(pips)
	go_on = PageBits.centred(Kit.text("", 14, Pal.MUTED)); if not small: v.add_child(Kit.gap(0, 6)); v.add_child(go_on)
	v.add_child(PageBits.down())


func _on_boss(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and hit.can: hit.bump(); _strike()
func gap_() -> int: return 10 if not small else 8
## how: "" is a plain attack, "skill" the special one of your class, "spot" one on the weak spot.
func _strike(how := "") -> void:
	if not raid.ready(): return
	var g := raid.state(); var hp: float = g.raid.hp; var quarters := int(g.raid.quarters); var most: float = g.raid.most; var role := raid.role(); if how != "skill": hit.bump()
	panels.wants.emit("attack", how); g = raid.state()
	if raid.phase() != "fight" or not is_inside_tree(): return        # it has fallen
	var dealt := hp - float(g.raid.hp); if dealt <= 0.0: return
	var lucky: bool = raid.last.get("critical", false); how = raid.last.get("how", ""); panels.wants.emit("sound", NOISE[role if how == "skill" else int(raid.game.me.role)]); if lucky and how != "skill": panels.wants.emit("sound", "roar")
	hero.pic.weaken(1.0 - g.raid.hp / most); hero.pic.strike(lucky, _shown.bind(dealt, lucky, how, role), role if how == "skill" else -1); if how == "spot" and is_instance_valid(mark): mark.queue_free()
	if raid.last.get("spot", false): _mark()
	panels.refresh()
	for i in range(quarters, int(g.raid.quarters)): panels.wants.emit("sound", "coin"); hero.pop(u.quarter % [75 - 25 * i, Kit.cash(raid.pay(int(g.raid.n)) * float(GuildState.num.quarter))], Vector2(hero.size.x * (0.75 - 0.25 * i), hero.size.y - 120.0), 24, RaidBits.GOLD)
## The number rises before its face, each one a little beside the last, so that quick attacks can still be read.
func _shown(dealt: float, lucky: bool, how := "", role := 0) -> void:
	if how == "skill": panels.wants.emit("sound", THUD[role])
	var under: String = u.skills[role].name if how == "skill" else u.spot if how == "spot" else u.critical if lucky else ""; var large := lucky or how == "skill"
	shown_ += 1; if raid.game.settings.floats: hero.pop(Kit.num(dealt), hero.pic.beside() + Vector2([0, -52, -20][shown_ % 3], [0, 14, 34][shown_ % 3]) * (1.0 if not small else 0.7), (62 if large else 50 if how == "spot" else 42) - (10 if small else 0), Color("a9d4ff") if how == "skill" else Pal.EMBER if under != "" else Pal.CREAM, "bold", under)
## A weak spot on the body of the boss. It is there again when you come back to the page.
func _mark() -> void:
	if is_instance_valid(mark): mark.queue_free()
	if not raid.skills(): return
	mark = RaidBits.Spot.new(raid.game.settings.motion)
	if Phone.tall_: mark.custom_minimum_size = Vector2(64, 64); mark.size = mark.custom_minimum_size; mark.pivot_offset = mark.size / 2
	mark.pressed.connect(_strike.bind("spot")); hero.add_child(mark); mark.position = (hero.pic.body() - mark.size / 2).clamp(Vector2.ZERO, (hero.size - Vector2(0, hero.pic.foot) - mark.size).max(Vector2.ZERO))


# ---- what your damage is made of

func _damage(h: Control, n: int) -> void:
	var q := RaidBits.board(5 if not small else 2, small); h.add_child(q[0]); var v: Control = q[1]; var t := Kit.row(8); v.add_child(t); t.add_child(RaidBits.grow(Kit.text(u.gear, 18 if not small else 16, Pal.CREAM, "bold"))); sum = Kit.text("", 22 if not small else 18, Pal.CREAM, "bold"); t.add_child(sum); var w := RaidBits.weak(n); var best := RaidBits.best(n)
	for b in Raid.BARS:
		var r := Kit.row(9); r.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(r); var c := Pal.BEST if b == best else Pal.CREAM; r.add_child(RaidBits.Sign.new(RaidBits.ICONS[b], 24.0 if not small else 20.0, c)); var a := Kit.text(raid.words.bars[b].name, 16, c, "bold"); a.custom_minimum_size.x = 66; var num := Kit.text("", 16, c, "bold"); num.custom_minimum_size.x = 44
		var m := Kit.text(u.counts % RaidBits.times(w[b]), 14, c if b == best else Pal.MUTED); m.custom_minimum_size.x = 40; var line := RaidBits.Track.new(9.0); line.mine = 1.0; var d := Kit.text("", 15, c, "bold"); d.custom_minimum_size.x = 52; d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; for x: Control in [a, num, m, line, d]: x.size_flags_vertical = SIZE_SHRINK_CENTER; r.add_child(x)
		parts.append([num, line, d]); r.mouse_filter = MOUSE_FILTER_PASS
	var f := Kit.row(8); v.add_child(f)
	for i in 2:
		if i == 1 and raid.game.feature("armory") == null: continue
		var b := RaidBits.grow(Kit.button([u.train, u.equip][i], "soft", 15)); b.custom_minimum_size.y = 38 if not small or Phone.on else 30; b.tooltip_text = [u.to_train, u.to_equip][i]; b.pressed.connect(func() -> void: panels.wants.emit(["training", "page"][i], "gear")); f.add_child(b); links.append(b)


# ---- who did how much

func _ranks(h: Control, low: float) -> void:
	var q := RaidBits.board(5 if not small else 2, small); h.add_child(q[0]); var v: Control = q[1]; v.add_child(Kit.text(u.damage, 18 if not small else 16, Pal.CREAM, "bold")); none = Kit.text(u.damage_none, 15, Pal.MUTED); v.add_child(none)
	for i in clampi(int((low - 60.0) / 34.0), 3, 6):
		var r := Kit.row(8); v.add_child(r); r.visible = false; var hold := Control.new(); hold.custom_minimum_size = Vector2(28, 28); r.add_child(hold); var t := RaidBits.grow(Kit.col(2)); t.size_flags_vertical = SIZE_SHRINK_CENTER; r.add_child(t); var top := Kit.row(6); t.add_child(top); var name_ := RaidBits.grow(RaidBits.short(Kit.text("", 14, Pal.CREAM, "bold"))); top.add_child(name_); var num := Kit.text("", 14, Pal.CREAM, "bold"); top.add_child(num); var line := RaidBits.Track.new(6.0); t.add_child(line); ranks.append([r, hold, name_, num, line, ""])
func _live_ranks(g: GuildState, first: bool) -> void:
	var by := RaidBits.ranked(g.raid.damage, g); var me: String = raid.guild().link.me; none.visible = by.is_empty()
	if not by.is_empty(): for x: String in g.members: if not g.raid.damage.has(x): by.append([x, 0.0])        # who has not attacked yet stands below
	var at := -1; for i in by.size(): if by[i][0] == me: at = i
	for i in ranks.size():
		var e: Array = ranks[i]; var k: int = at if i == ranks.size() - 1 and at >= ranks.size() else i; e[0].visible = k < by.size(); if k >= by.size(): continue        # your own line is always there
		var id: String = by[k][0]; if id != e[5]: e[5] = id; for c: Node in e[1].get_children(): c.queue_free()
		if e[1].get_child_count() == 0 or e[1].get_child(0).is_queued_for_deletion(): e[1].add_child(Kit.Face.new(RaidBits.person(raid, id), 28.0))
		var many := int(g.raid.hits.get(id, 0)); RaidBits.say(e[2], "%d. %s" % [k + 1, g.members[id].name]); RaidBits.say(e[3], Kit.num(by[k][1]) if by[k][1] > 0.0 else "–"); e[0].modulate.a = 1.0 if by[k][1] > 0.0 else 0.62; e[2].add_theme_color_override("font_color", RaidBits.MINE if id == me else Pal.CREAM); e[4].put(by[k][1] / maxf(1.0, by[0][1]), first or not raid.game.settings.motion); e[0].tooltip_text = u.attacks_one if many == 1 else u.attacks % many


# ---- as time passes

func _process(d: float) -> void: waits += d; if waits > 0.2: waits = 0.0; _clock()
func _clock() -> void:
	if raid.phase() != "fight": return
	var n := raid.hits(); var most := raid.hits_most(); var wait_ := raid.next_hit(); var share := 1.0 - wait_ / float(GuildState.num.hit_every) if n < most else 0.0; var can := raid.skills(); skill.visible = can
	if side: for i in side.get_parent().get_child_count(): (side.get_parent().get_child(i) as Control).size_flags_stretch_ratio = [1.3, 1.08, 0.82][i] if can else 1.0
	skill.put(raid.role(), raid.skill_ready(), raid.charge(), int(GuildState.num.skill_every), raid.game.settings.motion); if is_instance_valid(mark): mark.visible = raid.ready()
	var open := raid.state().opened(); opened.get_parent().visible = open > 0; if open > 0: RaidBits.say(opened, u.open_one % int(GuildState.num.open_more) if open == 1 else u.open % [open, int(GuildState.num.open_more)])
	var can_hit := raid.ready(); hit.put(can_hit, u.hit_for % Kit.num(raid.damage_now()) if can_hit else GuildState.data.why.no_connection if n > 0 else u.hits_none % Game.span(ceilf(wait_)), share if n < 1 else 0.0, raid.game.settings.motion); pips.put(n, most, share)
	RaidBits.say(left, u.hits % [n, most]); RaidBits.say(next, "" if n >= most or n < 1 else u.hits_next % Game.span(ceilf(wait_))); for b in links: var kind := "soft" if n > 0 else "go"; if b.get_meta("kind", "") != kind: b.set_meta("kind", kind); Kit.paint(b, kind)        # without attacks left, a better one is what you can work on


func _live(first := false) -> void:
	if raid.phase() != "fight": return
	var g := raid.state(); var n := int(g.raid.n); var pays: Array[String] = []; for i in 4: pays.append(Kit.num(raid.pay(n) * (float(GuildState.num.quarter) if i < 3 else 1.0)))
	health.put(g.raid.hp / g.raid.most, u.health % [Kit.num(g.raid.hp), Kit.num(g.raid.most)], pays, int(g.raid.quarters), first); hero.pic.weaken(1.0 - g.raid.hp / g.raid.most); var more := RaidBits.attacks(raid, n, g.raid.hp); RaidBits.say(go_on, u.to_go_one if more == 1 else u.to_go_many % Kit.num(more) if more > 200 else u.to_go % more)
	var have := raid.strengths(); var all := raid.damage_now(); var w := RaidBits.weak(n); var bare := maxf(1e-9, GuildState.damage_of(have, n)); RaidBits.say(sum, Kit.num(all))
	for b in Raid.BARS: var x := GuildState.gear_worth(have[b]) * float(w[b]) / bare; RaidBits.say(parts[b][0], str(have[b])); parts[b][1].put(x * 0.998, first or not raid.game.settings.motion); RaidBits.say(parts[b][2], Kit.num(x * all))
	if none: _live_ranks(g, first)
	_clock()


## The fight begins: your side runs in, the boss roars, and its health fills up.
func _begin() -> void:
	if not raid.game.settings.motion: return
	hero.ready.connect(func() -> void:
		await get_tree().process_frame; if not is_inside_tree(): return
		hero.pic.arrive(); health.fill(); panels.wants.emit("sound", "roar"); var dark := ColorRect.new(); dark.color = Color(0.03, 0.04, 0.10, 0.55); dark.mouse_filter = MOUSE_FILTER_IGNORE; dark.set_anchors_preset(PRESET_FULL_RECT); hero.add_child(dark)
		var l := RaidBits.shade(Kit.text(u.begins, 60 if not small else 44, Pal.EMBER, "serif")); hero.add_child(l); l.reset_size(); l.pivot_offset = l.size / 2; l.position = Vector2((hero.size.x - l.size.x) / 2, hero.size.y * 0.30 - l.size.y / 2); l.scale = Vector2.ONE * 1.7; l.modulate.a = 0.0
		var t := l.create_tween(); t.tween_property(l, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.parallel().tween_property(l, "modulate:a", 1.0, 0.2); t.tween_callback(func() -> void: panels.wants.emit("sound", "goal")); t.tween_interval(1.1); t.tween_property(l, "modulate:a", 0.0, 0.35); t.parallel().tween_property(dark, "modulate:a", 0.0, 0.5); t.tween_callback(func() -> void: l.queue_free(); dark.queue_free())
		hit.scale = Vector2.ONE * 0.8; hit.create_tween().tween_property(hit, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT), CONNECT_ONE_SHOT)
