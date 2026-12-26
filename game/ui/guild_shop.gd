class_name GuildShop extends VBoxContainer
## The tab Clan shop: what clan coins buy. Above what helps every day, below the titles and banner patterns that take a while.

var page: GuildPage; var guild: Guild; var u: Dictionary; var cards: Array[Item] = []


func setup(p: GuildPage, z: Vector2) -> void:
	page = p; guild = p.guild; u = p.u; add_theme_constant_override("separation", 8); var high := minf(z.y, 700.0); var daily: Array = GuildState.data.shop.filter(func(i: Dictionary) -> bool: return i.has("daily")); var rest: Array = GuildState.data.shop.filter(func(i: Dictionary) -> bool: return not i.has("daily")); var room := high - 2.0 * 24.0 - 3.0 * 8.0
	if Phone.tall_:
		var h := Kit.row(8); add_child(h); h.add_child(Kit.text(u.shop, 20, Pal.CREAM, "serif")); h.add_child(Kit.push()); p.coins(h)
		var v := Kit.col(10); add_child(GuildBits.scroll(p.panels, v))
		for list: Array in [daily, rest]:
			var today := list == daily; v.add_child(Kit.text(u.shop_sub if today else u.shop_more, 16, Pal.CREAM, "bold"))
			var grid := GridContainer.new(); grid.columns = (3 if z.x >= 640 else 1) if today else (3 if z.x >= 640 else 2)
			for k in ["h_separation", "v_separation"]: grid.add_theme_constant_override(k, 10)
			v.add_child(grid)
			for i: Dictionary in list:
				var c := Item.new(self, i, Vector2(0, 98 if today else 180)); cards.append(c); grid.add_child(GuildBits.wide(c))
		return
	for q: Array in [[u.shop_sub, daily, floorf(room * (0.44 if high > 430.0 else 0.5)), 12.0], [u.shop_more, rest, floorf(room * (0.56 if high > 430.0 else 0.5)), 10.0]]:
		var l := Kit.text(q[0], 16, Pal.CREAM, "bold"); l.custom_minimum_size.y = 24; add_child(l); var h := Kit.row(int(q[3])); add_child(h); var w := floorf((z.x - q[3] * (q[1].size() - 1)) / q[1].size()); for i: Dictionary in q[1]: var c := Item.new(self, i, Vector2(w, q[2])); cards.append(c); h.add_child(c)


func refresh(_first := false) -> void: for c in cards: c.refresh()


## One thing to buy.
class Item extends PanelContainer:
	var tab: GuildShop; var item: Dictionary; var id := ""; var says: Label; var left: Label; var buy: Button; var pic: Pic; var price := -1
	func _init(of: GuildShop, i: Dictionary, z: Vector2) -> void:
		tab = of; item = i; id = i.id; custom_minimum_size = z; mouse_filter = MOUSE_FILTER_PASS; var u := of.u; add_theme_stylebox_override("panel", PageBits.lit(12, 9)); buy = Buy.new(int(i.price)); buy.pressed.connect(_press)
		if Phone.tall_ and i.has("daily"):
			var row := Kit.row(10); var slim := of.page.room().x >= 640; var col := Kit.col(0)
			if slim: add_child(col); col.add_child(row); row.alignment = BoxContainer.ALIGNMENT_CENTER
			else: add_child(row); row.add_child(GuildBits.middle(col))
			pic = Pic.new(of, i, 64); row.add_child(pic); row.move_child(pic, 0); GuildBits.wide(col)
			col.add_child(Kit.wrap(i.name, 16, Pal.CREAM, "bold")); says = Kit.wrap("", 14, Pal.MUTED); col.add_child(says); left = Kit.wrap("", 14, Pal.MUTED); col.add_child(left)
			buy.custom_minimum_size.x = 108
			if slim: col.add_child(PageBits.down()); col.add_child(Kit.gap(0, 6)); col.add_child(buy)
			else: row.add_child(GuildBits.middle(buy))
		elif i.has("daily"):
			var h := Kit.row(14); add_child(h); pic = Pic.new(of, i, minf(z.y - 18.0, z.x * 0.30)); h.add_child(pic); var v := Kit.col(0); h.add_child(GuildBits.wide(v)); v.add_child(Kit.wrap(i.name, 17 if not Phone.on else 15, Pal.CREAM, "bold")); says = Kit.wrap("", 14, Pal.MUTED); v.add_child(says); v.add_child(PageBits.down()); left = Kit.text("", 14, Pal.MUTED); v.add_child(left); v.add_child(Kit.gap(0, 5)); v.add_child(buy)
		else:
			var v := Kit.col(0); add_child(v); pic = Pic.new(of, i, clampf(z.y - 116.0, 36.0, 120.0)); pic.size_flags_horizontal = SIZE_SHRINK_CENTER; v.add_child(pic); v.add_child(Kit.gap(0, 4)); v.add_child(PageBits.centred(RaidBits.short(Kit.text(i.name, 15, Pal.CREAM, "bold")))); left = PageBits.centred(RaidBits.short(Kit.text("", 14, Pal.MUTED))); v.add_child(left); v.add_child(PageBits.down()); v.add_child(buy)
			tooltip_text = u.shop_title_tip if i.kind == "title" else u.shop_pattern_tip
		PageBits.through(get_child(0))
	func _press() -> void:
		var g := tab.guild.state(); var me := tab.page.me()
		if item.kind == "title" and g.owns(me, id): tab.page.ask("title", {id = "" if g.members[me].title == id else id})
		elif tab.page.ask("buy", {id = id}):
			tab.page.panels.wants.emit("sound", "coin"); if item.kind == "attacks": tab.page.tell(tab.u.shop_got.attacks)
		tab.page.refresh()
	func refresh() -> void:
		var g := tab.guild.state(); var me := tab.page.me(); var u := tab.u; var now := tab.page.guild.now(); var why := g.why_not(me, id, now); var word := ""
		if item.has("daily"):
			var n := g.left_today(me, id, now); GuildBits.say(left, str(GuildState.data.why[why]) if why in ["no_fight", "hits_full"] else u.shop_left % [n, int(item.daily)])
			match id:
				"materials": var a: Armory = tab.page.game.feature("armory"); GuildBits.say(says, item.says % [int(item.mats), Armory.name_of(a.common()[0]).to_lower()])
				"hour": GuildBits.say(says, item.says % Kit.cash(tab.guild.goal_gold(float(item.minutes))))
				"attacks": GuildBits.say(says, item.says % g.hits_most(me))
		else:
			var own := g.owns(me, id); var worn: bool = g.members[me].title == id; GuildBits.say(left, (u.shop_worn if worn else u.shop_yours) if own and item.kind == "title" else u.shop_theirs if own else u.shop_level % int(item.level) if why == "locked" else u["shop_" + item.kind]); left.add_theme_color_override("font_color", Pal.GOOD if own else Pal.MUTED); if own: word = u.shop_wear if item.kind == "title" and not worn else "-"
			modulate = Color(0.78, 0.80, 0.88) if why == "locked" else Color.WHITE
		(buy as Buy).put(word, why == "" or (word != "" and word != "-"), GuildState.data.why.get(why, "") if word == "" else ""); buy.visible = word != "-"; pic.see(g)


## The button with the price in clan coins.
class Buy extends Button:
	var cost := 0; var can := false; var word := ""
	func _init(n: int) -> void: cost = n; custom_minimum_size = Vector2(80, 46.0 if Phone.tall_ else Phone.tall(36.0, 40.0)); mouse_default_cursor_shape = CURSOR_POINTING_HAND; Kit.paint(self, "wait")
	func put(s: String, ok: bool, tip: String) -> void:
		tooltip_text = tip; if s == word and ok == can: return
		word = s; can = ok; Kit.paint(self, "soft" if s != "" else "pay" if ok else "wait"); queue_redraw()
	func _draw() -> void:
		var f := Kit.sans(true); var c := Pal.CREAM if word != "" or can else Pal.MUTED; var y := size.y / 2 + 5.5; if word != "": draw_string(f, Vector2(0, y), word, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, c); return
		var s := GuildMembers.number(cost); var a: String = GuildBits.words().shop_buy + "  "; var w := f.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x; var all := w + 22.0 + f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x; var x := (size.x - all) / 2.0; draw_string(f, Vector2(x, y), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, c); GuildBits.coin(self, Vector2(x + w + 8.0, y - 5.5), 8.5, 1.0 if can else 0.7); draw_string(f, Vector2(x + w + 22.0, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, c)


## What it looks like: a picture, a sign for a title, or your own banner with the pattern on it.
class Pic extends Control:
	var kind := ""; var id := ""; var cloth := []
	func _init(of: GuildShop, i: Dictionary, z: float) -> void:
		kind = i.kind; id = i.id; custom_minimum_size = Vector2(z, z); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_filter = MOUSE_FILTER_IGNORE; var g := of.guild.state(); cloth = [g.colour, g.crest]
		if kind == "materials" or kind == "income": var t := Thumb.new({materials = "h_workshop", income = "h_treasury"}[kind], Vector2(z, z * 0.8)); t.radius = 7.0; add_child(t); t.size = t.custom_minimum_size; t.position.y = z * 0.1
	func see(g: GuildState) -> void: if cloth != [g.colour, g.crest]: cloth = [g.colour, g.crest]; queue_redraw()
	func _draw() -> void:
		var m := size / 2; var r := size.x / 2
		match kind:
			"pattern": GuildCrest.paint(self, Rect2(m.x - r * 0.68, 0, r * 1.36, size.y), cloth[0], cloth[1], 0.0, id)
			"attacks": draw_circle(m, r * 0.9, Pal.DEEP, true, -1, true); draw_arc(m, r * 0.9, 0, TAU, 48, Pal.GOLD, 2.0, true); for s: float in [-1.0, 1.0]: draw_set_transform(m, 0.0, Vector2(s, 1)); Kit.emblem(self, "sword", Vector2.ZERO, r / 24.0, Pal.GOLD_L)
			"title": var n := ["t_guard", "t_bearer", "t_champion"].find(id); var c: Color = [Color("c08a5a"), Color("c6d2e6"), Color("f2c65c")][maxi(0, n)]; draw_circle(m, r * 0.86, c.darkened(0.55), true, -1, true); draw_arc(m, r * 0.86, 0, TAU, 48, c, maxf(2.0, r * 0.09), true); Kit.emblem(self, ["shield", "bow", "sword"][maxi(0, n)] if n != 1 else "shield", m, r / 25.0, c)
		draw_set_transform(Vector2.ZERO)
