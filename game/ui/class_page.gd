class_name ClassPage
## Pick another class at any time. Opened by clicking your face in the bar.

static func build(game: Game, panels: Panels) -> void:
	var w: Dictionary = Hud.words.class_page; panels._head(w.title, w.sub)
	if Phone.tall_: _build_tall(game, panels, w); return
	panels.custom_minimum_size.x = 780.0; var grid := PageBits.Tiles.new(3, 262.0, 12.0); var all: Array[Control] = []; panels.body.add_child(grid)
	for i in 3:
		var c: Dictionary = game.first.maker.classes[i]; var on: bool = game.me.role == i; var b := Button.new(); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; Kit.card(b, on)
		var v := Kit.col(0); v.add_child(PageBits.Medal.new("e:" + str(c.emblem), 78.0, Color("f3c98a") if on else PageBits.GOLD)); v.add_child(Kit.gap(0, 10)); v.add_child(PageBits.centred(Kit.text(c.name, 24, Pal.CREAM, "serif"))); v.add_child(Kit.gap(0, 10))
		for s: String in [c.raid, c.daily]: v.add_child(PageBits.centred(Kit.wrap(s, 15, Pal.CREAM.darkened(0.06)))); v.add_child(Kit.gap(0, 3))
		v.add_child(PageBits.down()); v.add_child(PageBits.mark(w.on, true) if on else PageBits.mark(w.pick)); PageBits.fill(b, v)
		b.pressed.connect(func() -> void: panels.wants.emit("role", i); panels.shut()); all.append(b)
	grid.put(all)


## Upright phone sheet: three full-width horizontal cards instead of three narrow columns.
static func _build_tall(game: Game, panels: Panels, w: Dictionary) -> void:
	var col := Kit.col(10); col.size_flags_horizontal = Control.SIZE_EXPAND_FILL; panels.body.add_child(col)
	for i in 3:
		var c: Dictionary = game.first.maker.classes[i]; var on: bool = game.me.role == i; var b := Button.new(); b.custom_minimum_size = Vector2(0, 112); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; Kit.card(b, on)
		var h := Kit.row(14); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(PageBits.Medal.new("e:" + str(c.emblem), 56.0, Color("f3c98a") if on else PageBits.GOLD))
		var v := Kit.col(3); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(v)
		var top := Kit.row(8); top.add_child(Kit.text(c.name, 20, Pal.CREAM, "serif")); top.add_child(Kit.push()); top.add_child(PageBits.mark(w.on, true) if on else PageBits.mark(w.pick)); v.add_child(top)
		for s: String in [c.raid, c.daily]: v.add_child(Kit.wrap(s, 14, Pal.CREAM.darkened(0.06)))
		PageBits.fill(b, h, 14, 12); b.pressed.connect(func() -> void: panels.wants.emit("role", i); panels.shut()); col.add_child(b)
