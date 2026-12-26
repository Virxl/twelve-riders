class_name GuildRanking extends VBoxContainer
## The tab Ranking of the guild page: the guilds that did most this week. It starts again every Monday, like the weekly chest, which the same points fill. Beside it: what the places give, and how the last week ended.
## The list comes from the server, and only guilds that have a point stand in it. If yours is not among the first twenty it stands below them, with its place.

var rewards: Button
var page: GuildPage; var guild: Guild; var u: Dictionary; var hold: VBoxContainer; var side: VBoxContainer; var beside: ScrollContainer; var ends: Label; var was := ""


func setup(p: GuildPage, z: Vector2) -> void:
	page = p; guild = p.guild; u = p.u; custom_minimum_size.y = z.y; add_theme_constant_override("separation", 8 if not Phone.on else 4)
	if Phone.tall_:
		custom_minimum_size.y = 0; add_theme_constant_override("separation", 8)
		add_child(Kit.wrap(u.rank_title, 20, Pal.CREAM, "serif")); add_child(Kit.wrap(u.rank_how % int(GuildState.num.chest_raid), 14, Pal.MUTED))
		var row := Kit.row(8); add_child(row); ends = Kit.wrap("", 14, Pal.MUTED); row.add_child(GuildBits.middle(ends))
		rewards = Kit.button(u.rank_gives); rewards.custom_minimum_size.y = 46; row.add_child(rewards); rewards.pressed.connect(_rewards)
		hold = Kit.col(8); hold.size_flags_vertical = SIZE_EXPAND_FILL; add_child(hold); guild.link.changed.connect(_more); return
	var h := Kit.row(12); add_child(h); h.add_child(Kit.text(u.rank_title, 20, Pal.CREAM, "serif")); h.add_child(Kit.push()); ends = Kit.text("", 14, Pal.MUTED); h.add_child(GuildBits.middle(ends))
	add_child(Kit.wrap(u.rank_how % int(GuildState.num.chest_raid), 14, Pal.MUTED)); h = Kit.row(12); h.size_flags_vertical = SIZE_EXPAND_FILL; add_child(h); hold = GuildBits.wide(Kit.col(8)); h.add_child(hold); side = Kit.col(10); side.custom_minimum_size.x = floorf(clampf(z.x * 0.3, 250.0, 340.0)); beside = GuildBits.scroll(page.panels, side); beside.size_flags_horizontal = SIZE_FILL; beside.custom_minimum_size.x = side.custom_minimum_size.x + 10.0; h.add_child(beside)
	guild.link.changed.connect(_more)


func _rewards() -> void:
	page.sheet(u.ranking, func(v: VBoxContainer, _pop: Panels) -> void:
		side = v; _side(guild.link.ranking().get("last", {})))


func _more() -> void: if is_inside_tree() and not is_queued_for_deletion(): refresh.call_deferred()
func refresh(_first := false) -> void:
	var now := guild.now(); GuildBits.say(ends, u.rank_end % Game.span(maxf(0.0, GuildState.week_start(GuildState.week_of(now) + 1) - now)))
	var d := guild.link.ranking(); var s := str(d); if s == was: return
	was = s; for v: Control in ([hold] if Phone.tall_ else [hold, side]): for c in v.get_children(): v.remove_child(c); c.queue_free()
	if Phone.tall_: rewards.visible = d.get("last") is Dictionary
	else: beside.visible = d.get("last") is Dictionary; if d.get("last") is Dictionary: _side(d.last)        # an older server gives no rewards
	if d.is_empty(): hold.add_child(Kit.text(u.rank_wait, 15, Pal.MUTED)); return
	var all: Array = d.all.filter(func(c: Variant) -> bool: return c is Dictionary and c.has("name")); var own: Dictionary = d.mine if d.get("mine") is Dictionary else {}
	if all.is_empty(): hold.add_child(GuildBits.pane(GuildBits.pair(Kit.text(u.rank_none, 17, Pal.CREAM, "bold"), Kit.wrap(u.rank_none_line, 14, Pal.MUTED)), 18, 14)); return
	var v := Kit.col(6); hold.add_child(GuildBits.scroll(page.panels, v)); var id: String = guild.state().id; for c: Dictionary in all: v.add_child(_row(c, str(c.get("id", "")) == id))
	if own.is_empty(): hold.add_child(GuildBits.pane(Kit.wrap(u.rank_you, 14, Pal.CREAM), 14, 8)); return
	if not all.any(func(c: Dictionary) -> bool: return str(c.get("id", "")) == id): hold.add_child(_row(own, true))
	var short := int(GuildState.num.rank.least) - int(GuildState._n(own.get("points"))); if short > 0 and d.get("last") is Dictionary: hold.add_child(GuildBits.pane(Kit.wrap(u.rank_short_one if short == 1 else u.rank_short % short, 14, Pal.CREAM), 14, 8))


## What the places of this week give, and how the last week ended.
func _side(last: Dictionary) -> void:
	var num: Dictionary = GuildState.num.rank; var v := Kit.col(4); side.add_child(GuildBits.pane(v)); v.add_child(Kit.text(u.rank_gives, 16, Pal.CREAM, "bold"))
	for i in num.first.size() + 1:
		var rest: bool = i == num.first.size(); var h := Kit.row(8); v.add_child(h); h.add_child(GuildMarks.One.new(i + 1)); h.add_child(GuildBits.wide(Kit.text(u.rank_rest % int(num.least) if rest else u.rank_place % GuildMarks.place(i + 1), 15, Pal.CREAM))); h.add_child(GuildBits.Token.new(16)); var n := Kit.text(str(int(num.all if rest else num.first[i])), 15, GuildBits.COIN, "bold"); n.custom_minimum_size.x = 20; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; h.add_child(n)
	v.add_child(Kit.wrap(u.rank_gives_line, 14, Pal.MUTED)); PageBits.through(v)
	var all: Array = last.all.filter(func(c: Variant) -> bool: return c is Dictionary and c.has("name")) if last.get("all") is Array else []; if all.is_empty(): return
	v = Kit.col(6); side.add_child(GuildBits.pane(v)); v.add_child(Kit.text(u.rank_last, 16, Pal.CREAM, "bold"))
	for c: Dictionary in all:
		var many := int(GuildState._n(c.get("points"))); var h := Kit.row(8); v.add_child(h); h.add_child(GuildMarks.One.new(int(GuildState._n(c.get("place"))) if many >= int(num.least) else 9)); h.add_child(GuildCrest.new(Vector2(19, 28), int(GuildState._n(c.get("colour"))), int(GuildState._n(c.get("crest"))), false, str(c.get("pattern", ""))))
		h.add_child(GuildBits.middle(GuildBits.wide(RaidBits.short(Kit.text(str(c.name), 15, Pal.GOLD_L if str(c.get("id", "")) == guild.state().id else Pal.CREAM, "bold"))))); h.add_child(GuildBits.middle(Kit.text(u.rank_point if many == 1 else u.rank_points % many, 14, Pal.MUTED)))
	var own: Dictionary = last.mine if last.get("mine") is Dictionary else {}; if not own.is_empty(): var at := GuildMarks.place(maxi(1, int(GuildState._n(own.get("place"))))); var coins := int(GuildState._n(own.get("coins"))); v.add_child(Kit.wrap(u.rank_last_you % [at, coins] if coins > 0 else u.rank_last_low % [at, int(num.least)], 14, Pal.GOOD if coins > 0 else Pal.MUTED))
	PageBits.through(v)


## Place, banner, name, level and members, points.
func _row(c: Dictionary, yours: bool) -> PanelContainer:
	var box := PanelContainer.new(); var plate := Kit.level("card", 14, 6); box.mouse_filter = MOUSE_FILTER_PASS
	if yours: plate = Kit.Plate.new(); plate.shade = 0; plate.radius = 8; plate.bg = Color("2b3a68"); plate.frame = Pal.GOLD_D; plate.set_content_margin_all(6); plate.content_margin_left = 14; plate.content_margin_right = 14
	box.add_theme_stylebox_override("panel", plate); var h := Kit.row(14); h.mouse_filter = MOUSE_FILTER_IGNORE; box.add_child(h); var n := int(GuildState._n(c.get("place"))); var many := int(GuildState._n(c.get("points")))
	if Phone.tall_: h.add_theme_constant_override("separation", 8); box.custom_minimum_size.y = 64
	var at := Kit.text(str(n), 20 if n <= 3 else 17, Pal.GOLD_L if n == 1 else Pal.CREAM if n <= 3 else Pal.MUTED, "bold"); at.custom_minimum_size.x = 34; at.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(GuildBits.middle(at))
	h.add_child(GuildCrest.new(Vector2(26, 38), int(GuildState._n(c.get("colour"))), int(GuildState._n(c.get("crest"))), false, str(c.get("pattern", ""))))
	h.add_child(GuildBits.middle(GuildBits.wide(GuildBits.pair(GuildMarks.Name.new(RaidBits.short(Kit.text(str(c.name), 16, Pal.CREAM, "bold")), c.get("medals")), Kit.text("%s  ·  %s" % [u.level % int(GuildState._n(c.get("level"), 1)), (u.count_short if Phone.tall_ else u.count) % [int(GuildState._n(c.get("members"))), int(GuildState.num.members)]], 14, Pal.MUTED)))))
	h.add_child(GuildBits.middle(Kit.text(u.rank_point if many == 1 else u.rank_points % many, 17, Pal.GOLD_L if yours or n == 1 else Pal.CREAM, "bold"))); return box
