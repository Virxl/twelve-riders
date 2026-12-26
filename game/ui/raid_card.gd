class_name RaidCard extends VBoxContainer
## The card after a raid: the gold the boss guarded, counted up, the trophy of a first win, what the guild got, and what was found.

const WIDE := 480.0
const SHOWN := 6                # so many things found have room
var u: Dictionary = GuildState.data.raid


func _init(e: Dictionary, panels: Panels) -> void:
	var game := panels.game; var w := game.week_info(e.n); var n := int(e.n) % GuildState.bosses(); var moves: bool = game.settings.motion; panels.custom_minimum_size.x = WIDE + 48.0; add_theme_constant_override("separation", 0); size_flags_horizontal = SIZE_EXPAND_FILL
	if Phone.tall_: panels.custom_minimum_size.x = panels.page.x + 32
	elif Phone.on: panels.custom_minimum_size.x = 640.0        # wide and low, without the picture
	_mid(u.won, 32 if not Phone.on else 26, Pal.CREAM, "serif"); _mid(w.tower, 16, Pal.MUTED); add_child(Kit.gap(0, 10)); var pic: RaidPic = null; var steps: Array[Control] = []
	if Phone.tall_:
		var art := PanelContainer.new(); art.add_theme_stylebox_override("panel", Kit.flat(Color("111829"), 5, Pal.LINE, 1, 1))
		pic = RaidPic.new(w, e.n, Vector2(panels.page.x - 18, 120), true); art.add_child(pic); add_child(art); add_child(Kit.gap(0, 8))
	elif not game.settings.strip and not Phone.on: var rim := PanelContainer.new(); rim.add_theme_stylebox_override("panel", Kit.flat(Color("111829"), 2, Color("8c7641"), 1, 1)); pic = RaidPic.new(w, e.n, Vector2(WIDE - 2, 122), true); rim.add_child(pic); add_child(rim); add_child(Kit.gap(0, 12))
	var bags: float = e.cash * int(e.bags) * Raid.BAG; var h := Kit.row(12); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(Kit.Bundle.new()); var cash := Kit.text("+" + Kit.cash(e.cash + bags), 38 if not Phone.on else 32, Pal.EMBER, "serif"); h.add_child(cash); add_child(h)
	var extra: Label = null; if int(e.bags) > 0: extra = _mid(u.bag % Kit.cash(bags) if int(e.bags) == 1 else u.bags % [int(e.bags), Kit.cash(bags)], 14, Pal.MUTED)
	add_child(Kit.gap(0, 10))
	if e.get("first", false): steps.append(_line(RaidBits.Cup.new(26.0), u.trophy_won % roundi(Rules.TOOL_BONUS * 100.0), RaidBits.GOLD, 18))
	steps.append(_line(Kit.Mark.new("shield", Pal.BEST, 20.0), u.renown_won % int(GuildState.boss(n).renown), Pal.CREAM, 16))
	if float(e.get("part", 1.0)) < 0.995: steps.append(_line(Kit.Mark.new("sword", Pal.MUTED, 20.0), u.your_part % roundi(float(e.part) * 100.0), Pal.CREAM, 16))
	if e.get("drops", []) is Array and not e.get("drops", []).is_empty(): add_child(Kit.gap(0, 10)); steps.append(_found(e.drops, game))
	add_child(Kit.gap(0, 8 if not Phone.on else 0)); if not moves: return
	for c: Control in [h] + steps + ([extra] if extra else []): c.modulate.a = 0.0
	if pic: pic.modulate = Color(3.0, 2.4, 1.6)
	cash.custom_minimum_size.x = cash.get_minimum_size().x; var count := func(x: float) -> void: cash.text = "+" + Kit.cash(x)        # its place is kept, so that nothing moves while it counts
	ready.connect(func() -> void:
		if pic: pic.create_tween().tween_property(pic, "modulate", Color.WHITE, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		var t := create_tween(); t.tween_interval(0.3); t.tween_property(h, "modulate:a", 1.0, 0.1); t.tween_method(count, 0.0, float(e.cash), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.tween_callback(func() -> void: panels.wants.emit("sound", "coin"))
		if extra: t.tween_property(extra, "modulate:a", 1.0, 0.2); t.tween_method(count, float(e.cash), e.cash + bags, 0.5); t.tween_callback(func() -> void: panels.wants.emit("sound", "coin"))
		for i in steps.size(): t.tween_property(steps[i], "modulate:a", 1.0, 0.25); if i == 0: t.parallel().tween_callback(func() -> void: panels.wants.emit("sound", "goal")), CONNECT_ONE_SHOT)


func _mid(s: String, z: int, c: Color, kind := "sans") -> Label: var l := PageBits.centred(Kit.text(s, z, c, kind)); add_child(l); return l
func _line(sign_: Control, s: String, c: Color, z: int) -> Control: var h := Kit.row(10); h.custom_minimum_size.y = 28; h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(sign_); var l := Kit.text(s, z, c, "bold"); l.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(l); add_child(h); return h


## What the boss dropped: whole pieces first, then materials.
func _found(drops: Array, game: Game) -> Control:
	var v := Kit.col(8); var box := PageBits.box(v, 14, 11); add_child(box); v.add_child(Kit.text(u.found, 15, Pal.MUTED, "bold")); var names := {}; var whole := {}; var a := game.feature("armory")
	if a: for x: Dictionary in a.call("materials"): names[str(x.id)] = x.name
	if a: for x: Dictionary in a.call("items"): names[str(x.id)] = x.name; whole[str(x.id)] = true
	var all := drops.filter(func(d: Variant) -> bool: return d is Dictionary and str(d.get("id", "")) != ""); var one := all.filter(func(d: Dictionary) -> bool: return whole.has(str(d.id))) + all.filter(func(d: Dictionary) -> bool: return not whole.has(str(d.id)))
	var grid := GridContainer.new(); grid.columns = 1 if one.size() == 1 else 2; for q in ["h_separation", "v_separation"]: grid.add_theme_constant_override(q, 8)
	if Phone.on and not Phone.tall_ and one.size() > 2: grid.columns = 3
	v.add_child(grid)
	for d: Dictionary in one.slice(0, SHOWN if one.size() <= SHOWN else SHOWN - 1):
		var id := str(d.id); var gem: bool = whole.has(id); var p := PanelContainer.new(); RaidBits.grow(p); p.add_theme_stylebox_override("panel", _box(gem)); grid.add_child(p); var h := Kit.row(10); p.add_child(h); var icon := _icon(id); if icon: h.add_child(icon)
		var l := RaidBits.grow(RaidBits.short(Kit.text(names.get(id, id.capitalize()), 15, RaidBits.GOLD if gem else Pal.CREAM, "bold"))); l.size_flags_vertical = SIZE_SHRINK_CENTER; l.custom_minimum_size.y = 24; h.add_child(l)
		if Phone.tall_: l.clip_text = false; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; h.add_theme_constant_override("separation", 6)
		if int(d.get("n", 1)) > 1: var k := Kit.text("×%d" % int(d.n), 15, Pal.CREAM, "bold"); k.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(k)
	if one.size() > SHOWN: var m := PageBits.centred(Kit.text("+%d" % (one.size() - SHOWN + 1), 16, Pal.MUTED, "bold")); RaidBits.grow(m); m.size_flags_vertical = SIZE_SHRINK_CENTER; grid.add_child(m)
	return box
## The picture of a thing you can wear or work with, once there are any.
static func _icon(id: String) -> Control:
	if not ResourceLoader.exists("res://ui/gear_icon.gd"): return null
	var c: Variant = (load("res://ui/gear_icon.gd") as GDScript).call("make", id, 38.0); return c as Control


static func _box(gem: bool) -> StyleBox: var s := Kit.level("inset", 8, 6); s.frame = RaidBits.GOLD if gem else s.frame; return s
