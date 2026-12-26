class_name GearPage extends VBoxContainer
## The page Equipment: you with what you wear on the left, what there is for one place on the right, and your materials below.
## With the mouse over an item you see it on you before you craft or wear it.
## It is built once. After that only what has changed is drawn again.

const LOSS := Color("ee9a8c")
const LEFT: Array[String] = ["helmet", "armor", "boots"]
const RIGHT: Array[String] = ["weapon", "ring", "amulet"]
const STOCK := 62.0
const GAP := 10.0
static var slot := "weapon"          # the place you looked at last

var arm: Armory
var game: Game
var panels: Panels
var ui: Dictionary = Armory.ui
var room := Vector2.ZERO
var doll: Doll
var tabs: Array[Tab] = []
var roll := ShopBits.Roll.new()
var sheet := Control.new()
var cards: Array[Card] = []
var cells: Array[Cell] = []
var sky := ShopBits.Fly.new()
var wide := 0.0
var stock: Control
var says: Label                      # what improving is, until you have done it once
var melt: Button
var _old := []                       # what the list of old items was made from
var ask: Ask                         # "Melt 12 old items?"
const SAYS := 34.0
var place: Label                     # upright: what the list below shows
var least_y := 0.0                   # upright: where the list begins without the sentence


func setup(a: Armory, p: Panels) -> void:
	arm = a; game = a.game; Armory.suit(game.me.role); panels = p; room = p.page - Vector2(0, 16.0 if p.fixed != Vector2.ZERO else 0.0); if p.fixed == Vector2.ZERO: room.y = clampf(p.get_window().size.y / p.get_window().content_scale_factor - 170.0, 440.0, room.y)
	custom_minimum_size = room; add_theme_constant_override("separation", int(GAP)); size_flags_horizontal = SIZE_EXPAND_FILL
	if Phone.tall_: _setup_tall(p); return
	var top := Control.new(); top.custom_minimum_size = Vector2(room.x, room.y - STOCK - GAP); top.mouse_filter = MOUSE_FILTER_IGNORE; add_child(top); var l := clampf(roundf(room.x * 0.30), 290.0, 400.0); wide = room.x - l - 14.0
	doll = Doll.new(self, Vector2(l, top.custom_minimum_size.y)); top.add_child(doll)
	var close := 0.0
	if p.fixed == Vector2.ZERO: var x := Kit.Icon.new("close", "Close"); x.pressed.connect(p.shut); top.add_child(x); x.size = x.custom_minimum_size; x.position = Vector2(room.x - 36.0, 4); close = 42.0
	var w := (wide - close - 5 * 6.0) / 6.0
	for i in Armory.places.size(): var t := Tab.new(self, Armory.data.slots[i]); top.add_child(t); t.position = Vector2(l + 14.0 + i * (w + 6.0), 0).round(); t.size = Vector2(floorf(w), Phone.tall(42.0)); t.pressed.connect(look_at_place.bind(t.slot_, true)); tabs.append(t)
	roll.position = Vector2(l + 14.0 - 6.0, 42 + GAP - 6.0); roll.size = Vector2(wide + 12.0 + 14.0, top.custom_minimum_size.y - 42 - GAP + 6.0); sheet.mouse_filter = MOUSE_FILTER_PASS; roll.add_child(sheet); p._thin_bar(roll.get_v_scroll_bar()); top.add_child(roll); roll.motion = game.settings.motion
	says = Kit.text(Phone.word(ui.improve_new), 15, Pal.GOLD_L, "bold"); says.position = Vector2(l + 14.0, 42.0 + GAP - 2.0); says.size = Vector2(wide, SAYS - 6.0); says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; says.clip_text = true; top.add_child(says); while says.get_theme_font_size("font_size") > 12 and says.get_minimum_size().x > 0 and Kit.sans(true).get_string_size(says.text, HORIZONTAL_ALIGNMENT_LEFT, -1, says.get_theme_font_size("font_size")).x > wide: says.add_theme_font_size_override("font_size", says.get_theme_font_size("font_size") - 1)
	sky.size = room; top.add_child(sky); add_child(_stock()); look_at_place(slot); refresh(); p.live.append(refresh)


## Upright: you between the six places on top, and below one line for each item of the chosen place. The materials are a sheet.
func _setup_tall(p: Panels) -> void:
	room = p.page; custom_minimum_size = room; var top := Control.new(); top.custom_minimum_size = room; top.mouse_filter = MOUSE_FILTER_IGNORE; add_child(top); wide = room.x - 2.0
	doll = Doll.new(self, Vector2(room.x, 316.0 if room.y > 680.0 else 286.0)); top.add_child(doll); var y := doll.size.y + 8.0
	place = Kit.text("", 21, Pal.CREAM, "serif"); place.position = Vector2(2, y); place.size = Vector2(room.x - 230.0, 44); place.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; top.add_child(place)
	var have := Kit.button(ui.materials, "soft", 14); have.pressed.connect(_materials); melt = Kit.button(ui.melt_short, "soft", 14); melt.name = "melt"; melt.pressed.connect(ask_melt); melt.visible = false; var x := room.x
	for b: Button in [have, melt]: top.add_child(b); b.size = Vector2(b.get_minimum_size().x + 6.0, 44); x -= b.size.x; b.position = Vector2(x, y).round(); x -= 8.0
	least_y = y + 52.0; says = Kit.wrap(Phone.word(ui.improve_new), 14, Pal.GOLD_L, "bold"); says.position = Vector2(2, least_y - 2.0); says.size = Vector2(room.x - 4.0, 38); top.add_child(says); says.visible = false
	roll.position = Vector2(-6.0, least_y - 6.0); roll.size = Vector2(room.x + 18.0, room.y - least_y + 6.0); sheet.mouse_filter = MOUSE_FILTER_PASS; roll.add_child(sheet); p._thin_bar(roll.get_v_scroll_bar()); top.add_child(roll); roll.motion = game.settings.motion
	sky.size = room; top.add_child(sky); look_at_place(slot); refresh(); p.live.append(refresh)
func _fit_tall() -> void:
	var on := arm.improving() and arm.plus.is_empty(); var y := least_y - 6.0 + (44.0 if on else 0.0); melt.visible = not arm.old_items().is_empty()
	if says.visible != on or roll.position.y != y: says.visible = on; roll.position.y = y; roll.size.y = room.y - y
## One under the other, or two beside each other on a tablet. A line is taller while it asks for much.
func _lay() -> void:
	var cols := 2 if wide >= 640.0 else 1; var w := floorf((wide - GAP * (cols - 1)) / cols); var y := 6.0
	for i in range(0, cards.size(), cols):
		var tall := 0.0; for c in cards.slice(i, i + cols): c.size.x = w; tall = maxf(tall, (c as Line).high())
		for k in mini(cols, cards.size() - i): var c := cards[i + k]; c.size = Vector2(w, tall); if c.no <= 0.0: c.position = Vector2(6.0 + k * (w + GAP), y).round()
		y += tall + 8.0
	sheet.custom_minimum_size = Vector2(wide + 12.0, y)
func _materials() -> void:
	panels.wants.emit("sound", "tick"); panels.sheet(ui.materials, "", func(col: VBoxContainer, to: Panels) -> void:
		var all: Array[Control] = []; for m: Dictionary in Armory.data.materials: all.append(Heap.new(arm, m.id))
		var grid := PageBits.Tiles.new(3 if to.page.x >= 640.0 else 2, 52.0, 6.0); grid.put(all); col.add_child(grid)
		to.live.append(func() -> void: for c in all: (c as Heap).refresh())
		if arm.old_items().is_empty(): return
		var b := Kit.button(ui.melt, "soft", 15); b.custom_minimum_size.y = 48; b.pressed.connect(func() -> void: to.shut(); ask_melt()); col.add_child(b))


## All materials in one line, and at its end the button for old items while there are any.
func _stock() -> Control:
	var box := Control.new(); stock = box; box.custom_minimum_size = Vector2(room.x, STOCK); box.draw.connect(func() -> void: box.draw_style_box(Kit.level("inset"), Rect2(Vector2.ZERO, box.size))); var list: Array = Armory.data.materials; var gap := 16.0; var w := (room.x - 16.0 - gap) / list.size()
	for i in list.size(): var c := Cell.new(arm, list[i].id); box.add_child(c); c.position = Vector2(roundf(8.0 + i * w + (gap if i >= 6 else 0.0)), 3); c.size = Vector2(floorf(w), STOCK - 6.0); cells.append(c)
	melt = Kit.button(ui.melt if not Phone.on else ui.melt_short, "soft", 14); melt.name = "melt"; melt.tooltip_text = ui.melt_tip; box.add_child(melt); melt.size = Vector2(maxf(melt.get_minimum_size().x + 12.0, 84.0), Phone.tall(38.0)); melt.position = Vector2(room.x - melt.size.x - 10.0, (STOCK - melt.size.y) / 2.0).round(); melt.pressed.connect(ask_melt); melt.visible = false
	box.draw.connect(func() -> void: var x := cells[6].position.x - gap / 2.0; box.draw_line(Vector2(x, 12), Vector2(x, STOCK - 12), Pal.LINE, 1.0)); return box


## The sentence and the button for old items take their room only while they are there.
func _fit() -> void:
	if Phone.tall_: _fit_tall(); return
	var on := arm.improving() and arm.plus.is_empty(); var y := 42.0 + GAP - 6.0 + (SAYS if on else 0.0)
	if says.visible != on or roll.position.y != y: says.visible = on; roll.position.y = y; roll.size.y = room.y - STOCK - GAP - y
	var k := [arm.own.size(), arm.gone.size(), arm.worn.values(), (game.feature("collection") as Collection).have.size()]; if k == _old: return
	_old = k; on = not arm.old_items().is_empty(); if on == melt.visible: return
	melt.visible = on; var gap := 16.0; var w := (room.x - 16.0 - gap - (melt.size.x + 10.0 if on else 0.0)) / cells.size()
	for i in cells.size(): cells[i].position.x = roundf(8.0 + i * w + (gap if i >= 6 else 0.0)); cells[i].size.x = floorf(w); cells[i].queue_redraw()
	stock.queue_redraw()


func ask_melt() -> void:
	if ask != null or arm.old_items().is_empty(): return
	panels.wants.emit("sound", "tick"); ask = Ask.new(self); add_child(ask); ask.global_position = global_position; ask.size = size


## Show what there is for one place.
func look_at_place(s: String, clicked := false) -> void:
	if clicked: panels.wants.emit("sound", "tick")
	if clicked and s == slot: return
	_fit(); slot = s; doll.try_on({}); for c in cards: sheet.remove_child(c); c.queue_free()
	cards.clear(); var list := Armory.in_place(s); list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.tier < b.tier if a.tier != b.tier else a.kind < b.kind)
	var cols := 4 if not Phone.on or wide > 700.0 else 3; var rows := ceili(list.size() / float(cols)); var h := roll.size.y - 6.0; var tall := floorf((h - GAP) / 2.0) if rows <= 2 else floorf((h - GAP - 16.0) / 2.0) if h < 640.0 else floorf((h - GAP * 2.0) / 3.0); tall = clampf(tall, 190.0, 420.0); var w := (wide - GAP * (cols - 1)) / cols
	if Phone.tall_:
		place.text = str(Armory.data.slots[Armory.places.find(s)].many)
		for x: Dictionary in list: var c := Line.new(self, x); sheet.add_child(c); c.pressed.connect(press.bind(c)); cards.append(c)
		refresh(); _to_next.call_deferred(); return
	for i in list.size(): var c := Card.new(self, list[i]); sheet.add_child(c); c.pressed.connect(press.bind(c)); cards.append(c)
	if cards.any(func(c: Card) -> bool: return c.stats().size() > 2): tall = maxf(tall, 234.0)        # three lines of what it gives, a name on two lines and a bar
	for i in list.size():
		var c := cards[i]; c.position = Vector2(6.0 + (i % cols) * (w + GAP), 6.0 + i / cols * (tall + GAP)).round(); c.size = Vector2(floorf(w), tall)
	sheet.custom_minimum_size = Vector2(wide + 12.0, rows * (tall + GAP) - GAP + 8.0); refresh(); _to_next.call_deferred()


## With more rows than fit, begin where there is something to do.
func _to_next() -> void:
	if not is_inside_tree(): return        # the page is gone again already
	for i in 2: if is_inside_tree(): await get_tree().process_frame        # the bar has to know the new length first
	if not is_instance_valid(roll) or not roll.is_inside_tree(): return
	var y := 0.0; for c in cards: if c.item.id == arm.worn_id(slot) or (arm.can_craft(c.item.id) and arm.better(c.item.id)): y = c.position.y - 6.0
	roll.go(y, false)


func refresh() -> void:
	_fit(); doll.refresh(); for t in tabs: t.refresh()
	for c in cards: c.refresh()
	for c in cells: c.refresh()
	if Phone.tall_: _lay()


## One click does what the card says: craft it, or wear it.
func press(c: Card) -> void:
	var id: String = c.item.id; game.touch(); var says := Armory.lines(arm.change(id)); var m := roll.position + c.position + Vector2(c.size.x / 2.0, c.size.y / 2.0 - roll.scroll_vertical)
	if arm.can_craft(id):
		var up := arm.better(id)
		if not arm.craft(id): return
		Phone.buzz("good" if up else "buy"); panels.wants.emit("sound", "build" if up else "coin"); if game.settings.motion: sky.shine(m, c.size, says[0][0] if up and not says.is_empty() else "", ui.made % c.item.name, 0.8)
	elif arm.worn_id(c.item.slot) == id and arm.can_improve(id):
		Phone.buzz("buy"); var more := c.gain(); arm.improve(id); panels.wants.emit("sound", "build"); if game.settings.motion: sky.shine(m, c.size, more, ui.improve_done % [c.item.name, arm.level(id)], 0.8 if arm.level(id) in GearIcon.EDGE_AT or arm.level(id) == Armory.TOP else 0.45)
	elif arm.wear(id): panels.wants.emit("sound", "tick")
	else:
		if Phone.tall_: doll.try_on(c.item); Phone.buzz("no")        # there is no mouse to lay over it: a tap shows how it looks
		c.shake(); return
	panels.refresh(); if not is_inside_tree(): return
	refresh(); doll.flash(c.item.slot)


func wear_best(kind: String) -> void:
	game.touch(); var was := arm.worn.duplicate(); if not arm.wear_best(kind): return
	panels.wants.emit("sound", "build"); panels.refresh(); refresh(); for s: String in Armory.places: if was[s] != arm.worn[s]: doll.flash(s)


# ---- what everything says

## The full words for the mouse: what it is, what it does, what it takes.
static func tip(a: Armory, x: Dictionary) -> String:
	var u: Dictionary = Armory.ui; var out: Array[String] = ["%s  ·  %s" % [called(a, x), u.tier % x.tier]]; var own := a.owned(x.id); out.append_array(full(a.as_worn(x.id))); var w := a.worn_id(x.slot)
	if w != "" and w != x.id: out.append(""); out.append(u.replaces % Armory.by_id[w].name); for q: Array in Armory.lines(a.change(x.id)): out.append("   " + q[0])
	if a.gone.has(x.id): out.append(""); out.append(u.melted)
	elif w == x.id and a.improving():
		var n := a.level(w); out.append(""); if n >= Armory.TOP: out.append(u.improve_top)
		else:
			out.append(u.improve_tip % (n + 1)); for q: Array in Armory.lines(more_of(a, w)): out.append("   " + q[0])
			var need := a.step_needs(w); for m: String in need: out.append(_needed(a, m, int(need[m])))
			out.append(u.price % Kit.cash(a.step_price(w)))
		if int(x.tier) < Armory.data.tiers.size(): out.append(u.improve_next)
	if own: return "\n".join(out)
	if a.starts(x.id) > 0: var old := _older(a, x); out.append(u.starts_tip % [a.starts(x.id), Armory.by_id[old].name, a.level(old)])
	out.append("")
	if x.boss >= 0: var s := a.sure(x.boss); out.append(u.sure_tip % [Armory.boss_name(x.boss, true), roundi(s.chance * 100.0), s.of, s.now])
	else: for m: String in x.needs: out.append(_needed(a, m, int(x.needs[m])))
	if x.boss < 0: out.append(u.price % Kit.cash(a.price(x.id)))
	return "\n".join(out)
static func _needed(a: Armory, m: String, n: int) -> String: return Armory.ui.need % [Armory.name_of(m), a.count(m), n] + "  (" + str(a.source(m)).to_lower().left(1) + str(a.source(m)).substr(1) + ")"
## The item a new one gets its steps from.
static func _older(a: Armory, x: Dictionary) -> String:
	var out := ""; for y: String in a.plus: var o: Dictionary = Armory.by_id[y]; if o.slot == x.slot and o.kind == x.kind and o.tier < x.tier and (out == "" or a.level(y) >= a.level(out)): out = y
	return out
static func called(a: Armory, x: Dictionary) -> String: var n: int = a.level(x.id) if a.owned(x.id) else a.starts(x.id); return str(x.name) + (" +%d" % n if n > 0 else "")
## What the next step adds, in the form of an item.
static func more_of(a: Armory, id_: String) -> Dictionary:
	var x: Dictionary = Armory.by_id[id_]; var out := {points = (x.points as Array).map(Armory.step)}; for b in Armory.BONUS: out[b] = Armory.step(int(x[b]))
	return out
static func full(x: Dictionary) -> Array[String]:
	var u: Dictionary = Armory.ui; var out: Array[String] = []; for i in 3: if int(x.points[i]) != 0: out.append("%s %s" % [Armory.signed(x.points[i]), u.bars[i]])
	for b in Armory.BONUS: if int(x[b]) != 0: out.append(u.tips[b] % (Armory.signed(x[b]) + "%"))
	return out


## A small dark sign with gold words. at is its lower right corner.
static func badge(on: CanvasItem, s: String, at: Vector2, z := 14, c := Pal.GOLD_L) -> void:
	var w := Kit.sans(true).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; var h := z + 5.0; on.draw_style_box(Kit.flat(Color(0.03, 0.05, 0.11, 0.80), 5), Rect2(at.x - w - 8.0, at.y - h, w + 8.0, h)); on.draw_string(Kit.sans(true), Vector2(at.x - w - 4.0, at.y - h * 0.24), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)


# ---- the parts

## You, and the six places beside you.
class Doll extends Control:
	var page: GearPage; var spots := {}; var sums: Array[int] = [-1, -1, -1]; var bonus := ""; var raid: Button; var gold: Button; var box := Rect2(); var foot := 0.0; var pic: Person.Portrait; var niche := Rect2(); var trying := {}; var tick: Tick
	func _init(p: GearPage, z: Vector2) -> void:
		page = p; size = z; custom_minimum_size = z; mouse_filter = MOUSE_FILTER_IGNORE; box = Rect2(0, 42 + GearPage.GAP, z.x, z.y - 42 - GearPage.GAP); if Phone.on: box = Rect2(Vector2.ZERO, z)        # the page has no title there
		foot = box.end.y - (140.0 if not Phone.on else 146.0); var from := box.position.y + 14.0; var room_ := foot - 8.0 - from
		if Phone.tall_: _tall(z); return
		# all six in one column leave you the most room. In a low window there are three on each side
		var s := minf(floorf((room_ - 5 * 6.0) / 6.0), 74.0); var one := s >= 42.0; if not one: s = clampf(floorf((room_ - 16.0) / 3.0), 48.0, 74.0)
		var step := s + minf(26.0, (room_ - s * (6 if one else 3)) / (5.0 if one else 2.0)); var list: Array = Armory.places if one else GearPage.LEFT + GearPage.RIGHT
		for i in 6: var b := Spot.new(p, list[i]); add_child(b); b.position = Vector2(14.0 if one or i < 3 else z.x - 14.0 - s, from + (i if one else i % 3) * step).round(); b.size = Vector2(s, s); b.pressed.connect(p.look_at_place.bind(b.slot_, true)); spots[b.slot_] = b
		var x := 14.0 + s + 12.0; niche = Rect2(x, box.position.y + 60.0, z.x - x - (12.0 if one else x), foot - box.position.y - 68.0)
		if Phone.on: niche.position.y -= 16.0; niche.size.y += 16.0
		var y := box.end.y - (44.0 if not Phone.on else 50.0); var l := Kit.text(p.ui.best, 14, Pal.MUTED); add_child(l); l.position = Vector2(14, y + (6 if not Phone.on else 10)); var half := floorf((z.x - 28.0 - 74.0 - 6.0) / 2.0)
		raid = _best(p.ui.best_raid, p.ui.best_raid_tip, Armory.RAID, Vector2(14 + 74.0, y), half); gold = _best(p.ui.best_town, p.ui.best_town_tip, Armory.TOWN, Vector2(14 + 80.0 + half, y), half); tick = Tick.new(p); add_child(tick); tick.position = Vector2(z.x - tick.size.x, 7) if not Phone.on else Vector2((z.x - tick.size.x) / 2.0, 10)
	## Where in the picture you stand. Upright a bit to the right, so that no hat is behind the words.
	func _stand(arms: bool) -> float: return (0.38 if arms else 0.45) if not Phone.tall_ else (0.55 if arms else 0.62) if niche.size.x < 400.0 else 0.5
	func _tall(z: Vector2) -> void:
		var s := 56.0 if z.y > 300.0 else 47.0; var list: Array = GearPage.LEFT + GearPage.RIGHT; foot = 14.0 + s * 3.0 + 16.0 + 10.0
		for i in 6: var b := Spot.new(page, list[i]); add_child(b); b.position = Vector2(14.0 if i < 3 else z.x - 14.0 - s, 14.0 + i % 3 * (s + 8.0)); b.size = Vector2(s, s); b.pressed.connect(page.look_at_place.bind(b.slot_, true)); spots[b.slot_] = b
		niche = Rect2(26.0 + s, 12, z.x - 52.0 - s * 2.0, foot - 22.0); var l := Kit.text(page.ui.best, 14, Pal.MUTED); add_child(l); var y := z.y - 54.0; l.position = Vector2(14, y + 12); var half := floorf((z.x - 28.0 - 82.0 - 8.0) / 2.0)
		raid = _best(page.ui.best_raid, page.ui.best_raid_tip, Armory.RAID, Vector2(96.0, y), half); gold = _best(page.ui.best_town, page.ui.best_town_tip, Armory.TOWN, Vector2(104.0 + half, y), half); tick = Tick.new(page); add_child(tick); tick.position = Vector2(niche.position.x + 6.0, niche.position.y + 4.0)
	func _sums(z: Vector2) -> void:
		draw_line(Vector2(14, foot), Vector2(z.x - 14, foot), Pal.LINE, 1.0); var w := (z.x - 20.0) / 3.0; var y := foot + (23.0 if bonus != "" else 32.0)
		for i in 3:
			var s := "+%d" % maxi(0, sums[i]); var n: String = page.ui.bars[i]; var a := Kit.sans(true).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x; var x := 10.0 + w * (i + 0.5) - (a + 28.0 + Kit.sans().get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x) / 2.0
			Kit.emblem(self, ["sword", "staff", "shield"][i], Vector2(x + 9.0, y - 6.0), 0.62, PageBits.GOLD); draw_string(Kit.sans(true), Vector2(x + 22.0, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Pal.CREAM); draw_string(Kit.sans(), Vector2(x + 28.0 + a, y), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.MUTED)
		if bonus != "": draw_string(Kit.sans(true), Vector2(4, foot + 45.0), bonus, HORIZONTAL_ALIGNMENT_CENTER, z.x - 8, 14, ShopCard.GAIN)
	## You, once this is on the screen: a picture made before that has hard edges.
	func _ready() -> void:
		var h := niche.size.y + 4.0; var m: Dictionary = page.game.members()[0]; var arms: bool = m.role == 2; var k := minf((h - 12.0) / (38.0 if m.role == 1 else 35.0), niche.size.x / (26.5 if arms else 23.0)); var w := niche.size.x + 80.0        # a sword reaches further than a staff or a bow
		pic = Person.Portrait.new(Vector2(w, h), k, Vector2(40.0 + niche.size.x * _stand(arms), h - 9.0)); add_child(pic); move_child(pic, 0); pic.show_person(Person.new().setup(m.name, m.cloak, m.flame, 0, m.get("look", {})).armed()); pic.who.lamp.visible = false; if arms: pic.who.arm.rotation -= 0.36        # the whole blade is in the picture
		pic.size = Vector2(w, h); pic.position = Vector2(niche.position.x - 40.0, niche.end.y - h).round()
	## Show what an item looks like on you, or with {} only what you wear.
	func try_on(x: Dictionary) -> void:
		if x == trying: return
		trying = x; _dress(); queue_redraw()
	func _dress() -> void:
		if pic == null: return
		var g := page.arm.gear(); if not trying.is_empty(): g[trying.slot] = int(trying.tier)
		if g != pic.who.gear(): pic.who.dress(g)
	func _best(word: String, tip_: String, kind: String, at: Vector2, w: float) -> Button: var b := Kit.button(word, "soft", 14); b.tooltip_text = tip_; add_child(b); b.position = at; b.size = Vector2(w, Phone.tall(32.0, 40.0)); b.pressed.connect(page.wear_best.bind(kind)); return b
	func refresh() -> void:
		for s: String in spots: spots[s].refresh()
		_dress(); tick.refresh()
		var a := page.arm; for q: Array in [[raid, Armory.RAID], [gold, Armory.TOWN]]: var off := a.is_best(q[1]); if q[0].disabled != off: q[0].disabled = off; q[0].mouse_default_cursor_shape = CURSOR_ARROW if off else CURSOR_POINTING_HAND
		var b := []; var all := {income = 0, quests = 0, clicks = 0}; for s: String in Armory.places: if a.worn[s] != "": for k in Armory.BONUS: all[k] += int(a.as_worn(a.worn[s])[k])
		for k in Armory.BONUS: if all[k] > 0: b.append(page.ui[k] % ("+%d%%" % all[k]))
		var now_: Array[int] = [a.raid_points(0), a.raid_points(1), a.raid_points(2)]; var t := "  ·  ".join(b); if now_ == sums and t == bonus: return
		sums = now_; bonus = t; queue_redraw()
	func flash(s: String) -> void: if page.game.settings.motion: spots[s].lit = 1.0; spots[s].set_process(true)
	func _draw() -> void:
		var z := box.size; if not Phone.on: draw_string(Kit.serif(), Vector2(1, 31), page.ui.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Pal.CREAM)
		draw_style_box(PageBits.lit(0, 0), box)
		draw_style_box(Kit.flat(Color("3f5a96"), 9, Color("6d86c4", 0.7)), niche); draw_texture_rect(Pal.glow_tex(), niche.grow(-1), false, Color(1.0, 0.96, 0.84, 0.75)); _oval(Vector2(niche.position.x + niche.size.x * _stand(page.game.me.role == 2), niche.end.y - 9.0), Vector2(minf(niche.size.x * 0.32, 70.0), 7), Color("22325f", 0.8))
		var me: Dictionary = page.game.members()[0]; var side := niche.position.x; var wide_ := niche.size.x; var above: Array = [] if trying.is_empty() else Card._split(trying.name, 14, wide_); var c := Pal.MUTED if trying.is_empty() else Armory.tier_color(trying.tier).lerp(Pal.CREAM, 0.25)
		if above.size() < 2 and not Phone.on: draw_string(Kit.serif(), Vector2(side, box.position.y + 32.0), me.name, HORIZONTAL_ALIGNMENT_CENTER, wide_, 18, Pal.CREAM); above = ["", me.trade if trying.is_empty() else trying.name]
		if not Phone.on: for i in 2: draw_string(Kit.sans(), Vector2(side, box.position.y + 32.0 + 18.0 * i), above[i], HORIZONTAL_ALIGNMENT_CENTER, wide_, 14, c)
		if Phone.tall_: _sums(z); return
		draw_line(Vector2(14, self.foot), Vector2(z.x - 14, self.foot), Pal.LINE, 1.0); var w := (z.x - 20.0) / 3.0; var names: Array = page.ui.bars; var foot := self.foot + (0.0 if bonus != "" else 10.0)
		for i in 3:
			var x := 10.0 + w * (i + 0.5); var s := "+%d" % maxi(0, sums[i]); var tw := Kit.sans(true).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x; Kit.emblem(self, ["sword", "staff", "shield"][i], Vector2(x - tw / 2.0 - 4.0, foot + 22.0), 0.74, PageBits.GOLD); draw_string(Kit.sans(true), Vector2(x - tw / 2.0 + 13.0, foot + 30.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Pal.CREAM); draw_string(Kit.sans(), Vector2(x - w / 2.0, foot + 50.0), names[i], HORIZONTAL_ALIGNMENT_CENTER, w, 14, Pal.MUTED)
		if bonus != "": draw_string(Kit.sans(true), Vector2(4, foot + 78.0), bonus if Kit.sans(true).get_string_size(bonus, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x < z.x - 8 else bonus.replace("  ·  ", "  "), HORIZONTAL_ALIGNMENT_CENTER, z.x - 8, 14, ShopCard.GAIN)
	func _oval(m: Vector2, r: Vector2, c: Color) -> void:
		var v := PackedVector2Array(); for i in 32: v.append(m + Vector2.from_angle(i * TAU / 32) * r)
		draw_colored_polygon(v, c)


## Whether your figure shows its helmet. It is only here while you wear one.
class Tick extends Button:
	var page: GearPage; var on := true
	func _init(p: GearPage) -> void:
		page = p; mouse_default_cursor_shape = CURSOR_POINTING_HAND; tooltip_text = p.ui.helmet_tip; size = Vector2(Kit.sans().get_string_size(p.ui.helmet, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 32.0, 28); visible = false; for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		for q: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: q.connect(queue_redraw)
		pressed.connect(func() -> void: page.panels.wants.emit("sound", "tick"); page.arm.show_helmet(not page.arm.helmet); page.doll.refresh())
	func refresh() -> void: visible = page.arm.worn_id("helmet") != ""; if on != page.arm.helmet: on = page.arm.helmet; queue_redraw()
	func _draw() -> void:
		var hot := is_hovered() or has_focus(true); draw_style_box(Kit.flat(Color("0d1427"), 4, Pal.CREAM if hot else Pal.MUTED), Rect2(4, 6, 16, 16)); if on: draw_polyline(PackedVector2Array([Vector2(7.5, 14), Vector2(11, 17.5), Vector2(17, 10)]), Pal.GOLD_L, 2.2, true)
		draw_string(Kit.sans(), Vector2(26, 19), page.ui.helmet, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.CREAM if hot else Pal.MUTED)


## One place on you.
class Spot extends Button:
	var page: GearPage; var slot_ := ""; var key := []; var lit := 0.0
	func _init(p: GearPage, s: String) -> void:
		page = p; slot_ = s; mouse_default_cursor_shape = CURSOR_POINTING_HAND; set_process(false); for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		for q: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: q.connect(queue_redraw)
	func refresh() -> void:
		var id := page.arm.worn_id(slot_); var k := [id, page.arm.upgrade_in(slot_), GearPage.slot == slot_, page.arm.level(id)]; if k == key: return
		key = k; var x: Dictionary = Armory.by_id.get(id, {}); tooltip_text = page.ui.empty % Armory.data.slots[Armory.places.find(slot_)].name if id == "" else "%s  ·  %s\n%s" % [GearPage.called(page.arm, x), page.ui.tier % x.tier, "\n".join(GearPage.full(page.arm.as_worn(id)))]; queue_redraw()
	func _process(d: float) -> void: lit = maxf(0.0, lit - d / 0.8); queue_redraw(); if lit <= 0.0: set_process(false)
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); GearIcon.tile(self, r, key[0], false, 2, key[3]); if key[0] == "": GearIcon.ghost(self, slot_, size / 2, size.x - 18.0); draw_set_transform(Vector2.ZERO)
		if is_hovered() or key[2] or has_focus(true): var s := Kit.flat(Color(1, 1, 1, 0.05), 9, Pal.CREAM if key[2] or has_focus(true) else Pal.MUTED); s.set_border_width_all(2 if key[2] else 1); s.set_expand_margin_all(3); draw_style_box(s, r)
		if key[3] > 0: GearPage.badge(self, "+%d" % key[3], Vector2(size.x - 2.0, size.y - 2.0), 14 if size.x > 52.0 else 13)
		if lit > 0.0: draw_style_box(Kit.flat(Color(1.0, 0.86, 0.55, 0.55 * lit), 7), r)
		if key[1]: draw_circle(Vector2(size.x - 4, 4), 6.5, Pal.INK, true, -1, true); draw_circle(Vector2(size.x - 4, 4), 5, Pal.EMBER, true, -1, true)


## A place to look at, above the cards.
class Tab extends Button:
	var page: GearPage; var slot_ := ""; var word := ""; var key := []
	func _init(p: GearPage, s: Dictionary) -> void:
		page = p; slot_ = s.id; word = s.many; mouse_default_cursor_shape = CURSOR_POINTING_HAND; for n in ["normal", "hover", "pressed"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		var ring := Kit.flat(Color(0, 0, 0, 0), 8, Pal.CREAM); ring.draw_center = false; ring.set_border_width_all(2); add_theme_stylebox_override("focus", ring); for q: Signal in [mouse_entered, mouse_exited]: q.connect(queue_redraw)
	func refresh() -> void: var k := [GearPage.slot == slot_, page.arm.upgrade_in(slot_)]; if k != key: key = k; queue_redraw()
	func _draw() -> void:
		var on: bool = key[0]; var s := Kit.flat(Color("2b3a68") if on else Pal.CARD if is_hovered() else Color("18213c"), 8, Pal.GOLD if on else Pal.LINE); draw_style_box(s, Rect2(Vector2.ZERO, size)); var tw := Kit.sans(true).get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; var x := (size.x - tw - 28.0) / 2.0
		if Phone.on: draw_string(Kit.sans(true), Vector2(0, size.y / 2 + 5), word, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Pal.CREAM if on else Pal.MUTED)
		else: GearIcon.paint(self, "ring_raid2" if slot_ == "ring" else "amulet_raid3" if slot_ == "amulet" else slot_ + "3", Vector2(x + 10.0, size.y / 2), 24.0); draw_string(Kit.sans(true), Vector2(x + 27.0, size.y / 2 + 5), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.CREAM if on or is_hovered() else Pal.MUTED)
		if key[1]: draw_circle(Vector2(size.x - 5, 5), 5.5, Pal.INK, true, -1, true); draw_circle(Vector2(size.x - 5, 5), 4, Pal.EMBER, true, -1, true)


## A material and how many you have.
class Cell extends Control:
	var arm: Armory; var id := ""; var n := -1; var known := false; var new_ := 0.0
	func _init(a: Armory, m: String) -> void: arm = a; id = m; set_process(false); mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)
	func refresh() -> void:
		var c := arm.count(id); var k := arm.found_material(id); if c == n and k == known: return
		if n >= 0 and c > n and arm.game.settings.motion: new_ = 1.0; set_process(true)
		n = c; known = k; tooltip_text = "%s\n%s" % [arm.ui.have % [Armory.name_of(id), c] if k else Armory.name_of(id), arm.source(id)]; queue_redraw()
	func _process(d: float) -> void: new_ = maxf(0.0, new_ - d / 1.2); queue_redraw(); if new_ <= 0.0: set_process(false)
	func _draw() -> void:
		if new_ > 0.0: draw_style_box(Kit.flat(Color(0.62, 0.86, 0.54, 0.35 * new_), 7), Rect2(Vector2.ZERO, size))
		var z := minf(36.0, size.x - 8.0); GearIcon.paint(self, id, Vector2(size.x / 2, 20), z, not known); if known: draw_string(Kit.sans(true), Vector2(0, size.y - 4), Kit.num(n), HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Pal.CREAM if n > 0 else Pal.FAINT)


## One item: its picture, what changes if you wear it, what it takes, and what a click does. The whole card is the button.
class Card extends Button:
	var page: GearPage; var item: Dictionary; var key := []; var no := 0.0; var home := 0.0
	var state := ""                  # worn, wear, craft, wait (gold is missing), need (materials are missing) or drop
	var imp := ""                    # what you wear: "" (there is no improving yet), go, wait (gold is missing), need (materials are missing) or top
	var first := true                # there is nothing better to craft here, so improving gets the bright gold
	var plus := 0                    # how often it was improved, or how often it would be if you got it now
	var asks := {}                   # the materials it takes
	var up := false                  # better than what you wear, so it is worth the bright gold
	func _init(p: GearPage, x: Dictionary) -> void:
		page = p; item = x; name = "gear_" + str(x.id); set_process(false); for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		for q: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: q.connect(queue_redraw)
		for q: Signal in [mouse_entered, focus_entered]: q.connect(func() -> void: page.doll.try_on(item))
		for q: Signal in [mouse_exited, focus_exited]: q.connect(func() -> void: if page.doll.trying == item: page.doll.try_on({}))
	func refresh() -> void:
		var a := page.arm; var id: String = item.id; var w := a.worn_id(item.slot); up = a.better(id) or (a.owned(id) and w != "" and Armory.by_id[w].kind != item.kind and int(Armory.by_id[w].tier) < int(item.tier))
		state = "worn" if w == id else "gone" if a.gone.has(id) else "wear" if a.owned(id) else "drop" if int(item.boss) >= 0 else "need" if not a.has_materials(id) else "craft" if a.can_craft(id) else "wait"
		plus = a.level(id) if a.owned(id) else a.starts(id); asks = item.needs; imp = ""; first = not a.upgrade_in(item.slot)
		if state == "worn" and a.improving(): asks = a.step_needs(id); imp = "top" if asks.is_empty() else "need" if not a.step_missing(id).is_empty() else "go" if a.can_improve(id) else "wait"
		var k := [state, up, w, imp, first, plus, a.level(w)]
		if imp in ["go", "wait"]: k.append(Kit.cost(a.step_price(id))); k.append(int(clampf(page.game.rules.bank / a.step_price(id), 0.0, 1.0) * 60.0))
		if imp == "need": for m: String in asks: k.append(mini(a.count(m), int(asks[m]))); k.append(a.opened(m))
		match state:
			"drop": k.append(a.sure(item.boss).now); k.append(a.wins[item.boss] > 0)
			"need": for m: String in item.needs: k.append(mini(a.count(m), int(item.needs[m]))); k.append(a.found_material(m)); k.append(a.opened(m))
			"craft", "wait": k.append(Kit.cost(a.price(id))); k.append(int(clampf(page.game.rules.bank / a.price(id), 0.0, 1.0) * 60.0))
		if k == key: return
		key = k; tooltip_text = GearPage.tip(a, item); mouse_default_cursor_shape = CURSOR_POINTING_HAND if state in ["craft", "wear"] or imp == "go" else CURSOR_ARROW; queue_redraw()
	## What the next step adds in a few words, for the moment it happens.
	func gain() -> String: var l := Armory.lines(GearPage.more_of(page.arm, item.id)); return l[0][0] if not l.is_empty() else ""
	func shake() -> void: if page.game.settings.motion and no <= 0.0: home = position.x; no = 1.0; set_process(true)
	func _process(d: float) -> void:
		if no <= 0.0: set_process(false); return        # nothing moves until it is shaken
		no = maxf(0.0, no - d * 4.0); position.x = home + sin(no * 18.0) * 4.0 * no; if no <= 0.0: position.x = home; set_process(false)
	func _get_tooltip(_at: Vector2) -> String: return GearPage.tip(page.arm, item)        # counts and prices move on
	## Whether you have come across everything it takes.
	func _known() -> bool: var a := page.arm; return a.owned(item.id) or (a.wins[item.boss] > 0 if int(item.boss) >= 0 else item.needs.keys().all(func(m: String) -> bool: return a.found_material(m)))
	const PAD := 10.0
	const FOOT := 32.0
	## What it gives: [[the number, what of, how much more or less than what you wear]].
	func stats() -> Array:
		var a := page.arm; var u := page.ui; var out := []; var better: bool = imp not in ["", "top"]; var now_ := a.as_worn(item.id); var c := GearPage.more_of(a, item.id) if better else a.change(item.id); var free: bool = not better and (state in ["worn", "gone"] or a.worn_id(item.slot) == ""); var p: Array = now_.points; var d: Array = c.points; var word := func(s: String) -> String: return s.replace("%s", "").strip_edges()
		var alike: bool = p[0] == p[1] and p[1] == p[2] and d[0] == d[1] and d[1] == d[2]
		if alike and (p[0] != 0 or d[0] != 0): out.append([Armory.signed(p[0]) if p[0] != 0 else "", word.call(u.all), 0 if free else int(d[0]), ""])
		if not alike: for i in 3: if p[i] != 0 or d[i] != 0: out.append([Armory.signed(p[i]) if p[i] != 0 else "", u.bars[i], 0 if free else int(d[i]), ""])
		for b in Armory.BONUS: if int(now_[b]) != 0 or int(c[b]) != 0: out.append([Armory.signed(now_[b]) + "%" if int(now_[b]) != 0 else "", word.call(u[b]), 0 if free else int(c[b]), "%"])
		out.sort_custom(func(x: Array, y: Array) -> bool: return x[0] != "" and y[0] == ""); return out.slice(0, 3)
	func _draw() -> void:
		var a := page.arm; var z := size; var known := _known(); var over := is_hovered() and (state in ["craft", "wear"] or imp == "go"); var bright := (up and state in ["craft", "wear"]) or (imp == "go" and first); if state == "gone": known = false
		var tier := Armory.tier_color(item.tier); var in_ := z.x - PAD * 2.0; var bold := Kit.sans(true); var mid := HORIZONTAL_ALIGNMENT_CENTER
		var s := Kit.level("raised" if state == "worn" or bright else "card" if known else "off"); if over: s.bg = s.bg.lightened(0.07); s.frame = Pal.GOLD
		s.thick = 2 if state == "worn" else 1; draw_style_box(s, Rect2(Vector2.ZERO, z)); if has_focus(true): var f := Kit.flat(Color(0, 0, 0, 0), 9, Pal.CREAM); f.draw_center = false; f.set_border_width_all(2); f.set_expand_margin_all(3); draw_style_box(f, Rect2(Vector2.ZERO, z))
		var full_name: String = GearPage.called(a, item) if a.owned(item.id) else item.name
		# the picture, in the light of its tier. It is as tall as the longest card of this place leaves it, so all are alike
		var tall := z.y >= 300.0; var ns := 17 if tall else 15; var set_: bool = item.kind == Armory.SET; var need := 52.0 if set_ else 32.0; var stage := Rect2(s.thick, 1.0, z.x - s.thick * 2.0, clampf(z.y - FOOT - need - (54.0 if set_ else 94.0), 58.0, z.y * 0.50)); _stage(stage, tier, known)
		var y := stage.end.y + ns + 5.0; for l: String in _split(full_name, ns, in_): draw_string(bold, Vector2(PAD, y), l, mid, in_, ns, Pal.MUTED if not known else Pal.GOLD_L if state == "worn" and plus > 0 else Pal.CREAM); y += ns + 3.0
		var foot := Rect2(8.0, z.y - FOOT - 7.0, z.x - 16.0, FOOT); var low := foot.position.y
		if state == "drop" and known: var q := a.sure(item.boss); draw_string(Kit.sans(), Vector2(PAD, low - 20.0), page.ui.sure % [q.now, q.of], mid, in_, 14, Pal.MUTED); PageBits.bar(self, Rect2(PAD, low - 14.0, in_, 8), float(q.now) / q.of, Color("7da6ec")); low -= 36.0
		elif state in ["need", "wait", "craft"] or imp in ["need", "wait", "go"]: low = _needs(a, low - 5.0, known, tall)
		_stats(y - ns + 1.0, low - 2.0, known); _foot(a, foot, over, known)
	## Behind the picture: the colour of its tier, darker towards the foot, and a line of it below.
	func _stage(r: Rect2, c: Color, known: bool) -> void:
		var dark := Color("111930"); var up_ := dark.lerp(c, 0.46 if known else 0.10); var low := dark.lerp(c, 0.13 if known else 0.03); var b := Kit.flat(up_, 7); b.corner_radius_bottom_left = 0; b.corner_radius_bottom_right = 0; draw_style_box(b, r)
		draw_polygon(PackedVector2Array([Vector2(r.position.x, r.position.y + 8), Vector2(r.end.x, r.position.y + 8), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([up_, up_, low, low])); var m := r.get_center() + Vector2(0, 1); var k := r.size.y
		if known: draw_texture_rect(Pal.glow_tex(), Rect2(m - Vector2(k, k) * 0.72, Vector2(k, k) * 1.44).intersection(r), false, Color(c.lightened(0.35), 0.42))
		draw_rect(Rect2(r.position.x, r.end.y - 2.0, r.size.x, 2.0), Color(c, 0.95 if known else 0.32)); GearIcon.paint(self, item.id, m, minf(k - 14.0, r.size.x * 0.62), not known, plus if state != "gone" else 0)
		var t: String = page.ui.tier % item.tier; var w := Kit.sans(true).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; draw_style_box(Kit.flat(Color(0.03, 0.05, 0.11, 0.66), 6), Rect2(r.position.x + 5, r.position.y + 5, w + 12, 21)); draw_string(Kit.sans(true), Vector2(r.position.x + 11, r.position.y + 20), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c.lerp(Pal.CREAM, 0.45) if known else Pal.FAINT)
		if imp != "": GearPage.badge(self, page.ui.worn, Vector2(r.end.x - 4.0, r.position.y + 25.0), 14)
		elif plus > 0 and not page.arm.owned(item.id): GearPage.badge(self, page.ui.starts % plus, Vector2(r.end.x - 4.0, r.end.y - 5.0), 14)
	## What it gives, and beside that an arrow with how much more or less that is.
	func _stats(top: float, low: float, known: bool) -> void:
		var list := stats(); var n := list.size(); if n == 0: return
		var fs := clampi(int((low - top) / n * 0.62), 15, 22 if size.y >= 300.0 or n == 1 else 18); var bold := Kit.sans(true); var in_ := size.x - PAD * 2.0; var step := minf((low - top) / n, fs + 9.0); var y := (top + low) / 2.0 - step * (n - 1) / 2.0 + fs * 0.36; var left := HORIZONTAL_ALIGNMENT_LEFT
		while fs > 14 and list.any(func(q: Array) -> bool: return _wide(q, fs) > in_): fs -= 1
		for q: Array in list:
			var x := (size.x - _wide(q, fs)) / 2.0; var c := Pal.MUTED if not known else Pal.CREAM
			if q[0] != "": draw_string(bold, Vector2(x, y), q[0], left, -1, fs, c); x += bold.get_string_size(q[0], left, -1, fs).x + 5.0
			draw_string(Kit.sans(), Vector2(x, y), q[1], left, -1, 14, Pal.MUTED if known else Pal.FAINT); x += Kit.sans().get_string_size(q[1], left, -1, 14).x + 9.0
			if q[2] != 0:
				var g := (ShopCard.GAIN if q[2] > 0 else LOSS) if known else Pal.FAINT; var d := -1.0 if q[2] > 0 else 1.0; draw_colored_polygon(PackedVector2Array([Vector2(x, y - 5 - 3.6 * d), Vector2(x + 9, y - 5 - 3.6 * d), Vector2(x + 4.5, y - 5 + 4.4 * d)]), g); draw_string(bold, Vector2(x + 12, y), _more(q), left, -1, 15, g)
			y += step
	static func _more(q: Array) -> String: return "%d%s" % [absi(q[2]), q[3]]
	static func _wide(q: Array, fs: int) -> float: var f := Kit.sans(true); var l := HORIZONTAL_ALIGNMENT_LEFT; return (f.get_string_size(q[0], l, -1, fs).x + 5.0 if q[0] != "" else 0.0) + Kit.sans().get_string_size(q[1], l, -1, 14).x + (21.0 + f.get_string_size(_more(q), l, -1, 15).x if q[2] != 0 else 0.0)
	## Each material: a tick when there is enough of it, or how much there is so far. In one line if that fits, or else with the numbers below. Returns where it begins.
	func _needs(a: Armory, low: float, known: bool, tall: bool) -> float:
		var w := size.x - 16.0; var bold := Kit.sans(true); var list := []; var sum := 0.0; var n: int = asks.size()
		for m: String in asks: var of := int(asks[m]); var ok := a.count(m) >= of; var t := str(of) if ok else "%d/%d" % [mini(a.count(m), of), of]; var tw := bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; list.append([m, t, ok, tw]); sum += 23.0 + tw
		var flat: bool = sum + 6.0 * (n + 1) <= w and item.kind != Armory.SET; var h := 26.0 if flat else 58.0 if tall else 47.0; var r := Rect2(8.0, low - h, w, h); draw_style_box(Kit.level("inset"), r); var gap := (w - sum) / (n + 1); var x := r.position.x + gap
		for i in n:
			var q: Array = list[i]; var c := (Pal.CREAM if q[2] else LOSS) if known else Pal.FAINT; var dim: bool = not a.found_material(q[0])
			if flat: GearIcon.paint(self, q[0], Vector2(x + 10.0, r.get_center().y), 21.0, dim); draw_string(bold, Vector2(x + 23.0, r.get_center().y + 5), q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c); x += 23.0 + q[3] + gap; continue
			var one := w / n; var m := r.position.x + one * (i + 0.5); if i > 0: draw_line(Vector2(r.position.x + one * i, r.position.y + 8), Vector2(r.position.x + one * i, r.end.y - 8), Color(Pal.SOFT, 0.8), 1.0)
			GearIcon.paint(self, q[0], Vector2(m, r.position.y + (18.0 if tall else 14.5)), 32.0 if tall else 25.0, dim); draw_string(bold, Vector2(r.position.x + one * i, r.end.y - (8.0 if tall else 6.0)), q[1], HORIZONTAL_ALIGNMENT_CENTER, one, 14, c)
		return r.position.y
	## What a click does, or where to get what is missing.
	func _foot(a: Armory, r: Rect2, over: bool, known: bool) -> void:
		var mid := r.get_center().y + 5.0; var c := HORIZONTAL_ALIGNMENT_CENTER; var u := page.ui
		match "worn" if imp == "top" else imp if imp != "" else state:
			"go": _buy(r, u.improve, a.step_price(item.id), true, over, first); return
			"wait" when imp != "": _buy(r, u.improve, a.step_price(item.id), false, over, true); return
		match "need" if imp == "need" else state:
			"gone": draw_string(Kit.sans(), Vector2(r.position.x, mid), u.melted, c, r.size.x, 14, Pal.MUTED)
			"worn": var tw := Kit.sans(true).get_string_size(u.worn, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; var x := r.get_center().x - tw / 2.0; draw_polyline(PackedVector2Array([Vector2(x - 11, mid - 5), Vector2(x - 7, mid - 1), Vector2(x + 1, mid - 10)]), Pal.GOLD_L, 2.0, true); draw_string(Kit.sans(true), Vector2(x + 9, mid), u.worn, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.GOLD_L)
			"wear": draw_style_box(Kit.plate("go" if up else "soft", "hover" if over else "normal"), r); draw_string(Kit.sans(true), Vector2(r.position.x, mid), u.wear, c, r.size.x, 14, Pal.ON if up else Pal.CREAM)
			"craft", "wait": _buy(r, u.craft, a.price(item.id), state == "craft", over, up)
			_:
				var s: String = u.from % Armory.boss_name(item.boss) if state == "drop" else ""
				if s == "": var l := a.step_missing(item.id) if imp == "need" else a.missing(item.id); l.sort_custom(func(m: String, n: String) -> bool: return _rank(a, m) > _rank(a, n)); s = a.source(l[0], true)
				var f := 14; draw_style_box(Kit.flat(Color(0.75, 0.84, 1.0, 0.07 if known else 0.035), 7), r); draw_string(Kit.sans(), Vector2(r.position.x + 2, mid), s, c, r.size.x - 4, f, Pal.CREAM if known else Pal.MUTED)
	func _buy(r: Rect2, word: String, price: float, can: bool, over: bool, gold: bool) -> void:
		var mid := r.get_center().y + 5.0; draw_style_box(Kit.plate(("go" if gold else "soft") if can else "wait", "hover" if over else "normal"), r); var col := (Pal.ON if gold else Pal.CREAM) if can else Pal.MUTED
		if not can: draw_rect(Rect2(r.position.x + 6, r.end.y - 4, (r.size.x - 12) * clampf(page.game.rules.bank / price, 0.0, 1.0), 2), Pal.GOLD)
		draw_string(Kit.sans(true), Vector2(r.position.x + 10, mid), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col); Kit.priced(self, Vector2(r.end.x - 10, mid), Kit.cost(price), 14, col)
	## A boss is the first thing to say, then a business that is not there yet.
	static func _rank(a: Armory, m: String) -> int: return 2 if Armory.mats[m].has("boss") else 1 if not a.opened(m) else 0
	static func _split(s: String, z: int, w: float) -> Array:
		var out := [""]
		for q in s.split(" "):
			var t: String = (out[-1] + " " + q).strip_edges()
			if out[-1] == "" or Kit.sans(true).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x <= w: out[-1] = t
			else: out.append(q)
		return out.slice(0, 2)


## Upright: the same as one line across the glass, with what a tap does at its right end.
class Line extends Card:
	const SIDE := 124.0
	func _asks() -> bool: return state in ["need", "wait", "craft"] or imp in ["need", "wait", "go"]
	func _low() -> bool: return _asks() and _long() > size.x - 104.0 - SIDE
	func _long() -> float:
		var out := 0.0; for q: Array in _list(): out += 32.0 + float(q[3])
		return out
	func high() -> float: return 114.0 + (32.0 if _low() else 0.0)
	func _list() -> Array:
		var out := []; for m: String in asks: var of := int(asks[m]); var ok := page.arm.count(m) >= of; var t := str(of) if ok else "%d/%d" % [mini(page.arm.count(m), of), of]; out.append([m, t, ok, Kit.sans(true).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x])
		return out
	func _draw() -> void:
		var a := page.arm; var z := size; var known := _known() and state != "gone"; var bold := Kit.sans(true); var left := HORIZONTAL_ALIGNMENT_LEFT; var bright := (up and state in ["craft", "wear"]) or (imp == "go" and first); var tier := Armory.tier_color(item.tier)
		var s := Kit.level("raised" if state == "worn" or bright else "card" if known else "off"); s.thick = 2 if state == "worn" else 1; draw_style_box(s, Rect2(Vector2.ZERO, z)); if has_focus(true): var f := Kit.flat(Color(0, 0, 0, 0), 9, Pal.CREAM); f.draw_center = false; f.set_border_width_all(2); draw_style_box(f, Rect2(Vector2.ZERO, z))
		var tile := Rect2(10, 10, 66, 66); var dark := Color("111930"); draw_style_box(Kit.flat(dark.lerp(tier, 0.34 if known else 0.08), 8, Color(tier, 0.9 if known else 0.3)), tile); if known: draw_texture_rect(Pal.glow_tex(), tile.grow(-2), false, Color(tier.lightened(0.35), 0.42))
		GearIcon.paint(self, item.id, tile.get_center(), 52.0, not known, plus if state != "gone" else 0)
		var x := 88.0; var w := z.x - x - SIDE - 20.0; var full_name: String = GearPage.called(a, item) if a.owned(item.id) else item.name; var c := Pal.MUTED if not known else Pal.GOLD_L if state == "worn" and plus > 0 else Pal.CREAM; var low := _low(); var plain: bool = not _asks() and not (state == "drop" and known) or low
		var rows: Array = Card._split(full_name, 16, w); var one: bool = bold.get_string_size(full_name, left, -1, 14).x <= w
		if plain and rows.size() > 1: for i in 2: draw_string(bold, Vector2(x, 37.0 + 20.0 * i), Kit.cut(rows[i], w, 16, true), left, -1, 16, c)
		else: draw_string(bold, Vector2(x, 49.0 if plain else 29.0), Kit.cut(full_name, w, 14 if rows.size() > 1 else 16, true) if not one or rows.size() > 1 else full_name, left, -1, 14 if rows.size() > 1 else 16, c)
		if _asks(): _take(Rect2(12, 80, z.x - 24, 28) if low else Rect2(x, 43, w, 30), known)
		elif state == "drop" and known: var q := a.sure(item.boss); draw_string(Kit.sans(), Vector2(x, 52), page.ui.sure % [q.now, q.of], left, -1, 14, Pal.MUTED); PageBits.bar(self, Rect2(x, 61, w, 8), float(q.now) / q.of, Color("7da6ec"))
		var y := z.y - 15.0; var t: String = (page.ui.worn + "  ·  " if state == "worn" else "") + page.ui.tier % item.tier; if plus > 0 and not a.owned(item.id): t = page.ui.starts % plus
		var tw := bold.get_string_size(t, left, -1, 14).x; draw_string(bold, Vector2(z.x - 12.0 - tw, y), t, left, -1, 14, Pal.GOLD_L if state == "worn" else tier.lerp(Pal.CREAM, 0.45) if known else Pal.FAINT); x = 14.0; var most := z.x - 26.0 - tw; var list := stats(); var gap := 16.0; var sum := 0.0; for q: Array in list: sum += _wide(q, 16) + gap
		if sum > most + gap: list = list.slice(0, 2)
		for q: Array in list:
			if q[0] != "": draw_string(bold, Vector2(x, y), q[0], left, -1, 16, Pal.CREAM if known else Pal.MUTED); x += bold.get_string_size(q[0], left, -1, 16).x + 5.0
			draw_string(Kit.sans(), Vector2(x, y), q[1], left, -1, 14, Pal.MUTED if known else Pal.FAINT); x += Kit.sans().get_string_size(q[1], left, -1, 14).x + 7.0
			if q[2] != 0: var g := (ShopCard.GAIN if q[2] > 0 else LOSS) if known else Pal.FAINT; var d := -1.0 if q[2] > 0 else 1.0; draw_colored_polygon(PackedVector2Array([Vector2(x, y - 5 - 3.6 * d), Vector2(x + 9, y - 5 - 3.6 * d), Vector2(x + 4.5, y - 5 + 4.4 * d)]), g); draw_string(bold, Vector2(x + 12, y), _more(q), left, -1, 15, g); x += 12.0 + bold.get_string_size(_more(q), left, -1, 15).x
			x += gap
		_do(Rect2(z.x - SIDE - 10.0, 17.0, SIDE, 52.0), known)
	## The materials it takes, one after the other.
	func _take(r: Rect2, known: bool) -> void:
		var x := r.position.x; for q: Array in _list():
			var c := (Pal.CREAM if q[2] else LOSS) if known else Pal.FAINT; GearIcon.paint(self, q[0], Vector2(x + 11.0, r.get_center().y), 23.0, not page.arm.found_material(q[0])); draw_string(Kit.sans(true), Vector2(x + 25.0, r.get_center().y + 5), q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c); x += 32.0 + float(q[3])
	func _do(r: Rect2, known: bool) -> void:
		var a := page.arm; var u := page.ui; var hot := is_hovered(); var mid := r.get_center().y + 5.0; var c := HORIZONTAL_ALIGNMENT_CENTER; var bold := Kit.sans(true); var what := "worn" if imp == "top" else imp if imp != "" else state
		match what:
			"go", "wait", "craft":
				var better := imp != ""; var can := what != "wait"; var gold := first if better else up; var price := a.step_price(item.id) if better else a.price(item.id); draw_style_box(Kit.plate(("go" if gold else "soft") if can else "wait", "hover" if hot else "normal"), r); var col := (Pal.ON if gold else Pal.CREAM) if can else Pal.MUTED
				if not can: draw_rect(Rect2(r.position.x + 7, r.end.y - 5, (r.size.x - 14) * clampf(page.game.rules.bank / price, 0.0, 1.0), 2), Pal.GOLD)
				var s := Kit.cost(price); draw_string(bold, Vector2(r.position.x, r.position.y + 22), u.improve if better else u.craft, c, r.size.x, 15, col); Kit.priced(self, Vector2(r.get_center().x + (bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 17.0) / 2.0, r.position.y + 41), s, 14, col)
			"wear": draw_style_box(Kit.plate("go" if up else "soft", "hover" if hot else "normal"), r); draw_string(bold, Vector2(r.position.x, mid), u.wear, c, r.size.x, 15, Pal.ON if up else Pal.CREAM)
			"worn": var tw := bold.get_string_size(u.worn, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x; var x := r.get_center().x - tw / 2.0; draw_polyline(PackedVector2Array([Vector2(x - 11, mid - 5), Vector2(x - 7, mid - 1), Vector2(x + 1, mid - 10)]), Pal.GOLD_L, 2.0, true); draw_string(bold, Vector2(x + 9, mid), u.worn, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Pal.GOLD_L)
			"gone": draw_string(Kit.sans(), Vector2(r.position.x, mid), u.melted, c, r.size.x, 14, Pal.MUTED)
			_:
				var s: String = u.from % Armory.boss_name(item.boss) if state == "drop" else ""; if s == "": var l := a.step_missing(item.id) if imp == "need" else a.missing(item.id); l.sort_custom(func(m: String, n: String) -> bool: return _rank(a, m) > _rank(a, n)); s = a.source(l[0], true)
				draw_style_box(Kit.flat(Color(0.75, 0.84, 1.0, 0.07 if known else 0.035), 7), r); var rows: Array = Card._split(s, 14, r.size.x - 10.0); for i in rows.size(): draw_string(Kit.sans(), Vector2(r.position.x + 4, mid + (i - (rows.size() - 1) / 2.0) * 17.0), Kit.cut(rows[i], r.size.x - 8, 14), c, r.size.x - 8, 14, Pal.CREAM if known else Pal.MUTED)


## Upright, in the sheet of the materials: one of them, how many you have, and where it comes from.
class Heap extends Control:
	var arm: Armory; var id := ""; var key := []
	func _init(a: Armory, m: String) -> void: arm = a; id = m; mouse_filter = MOUSE_FILTER_PASS; refresh()
	func refresh() -> void: var k := [arm.count(id), arm.found_material(id), arm.source(id, true)]; if k != key: key = k; queue_redraw()
	func _draw() -> void:
		var known: bool = key[1]; var n := Kit.num(key[0]); var tw := Kit.sans(true).get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x; draw_style_box(Kit.level("inset"), Rect2(Vector2.ZERO, size)); GearIcon.paint(self, id, Vector2(24, size.y / 2.0), 34.0, not known); var w := size.x - 58.0 - tw
		draw_string(Kit.sans(true), Vector2(46, 22), Kit.cut(Armory.name_of(id), w, 14, true), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.CREAM if known else Pal.MUTED); draw_string(Kit.sans(), Vector2(46, 40), Kit.cut(key[2], w + 4.0, 13), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Pal.MUTED); draw_string(Kit.sans(true), Vector2(size.x - 8.0 - tw, size.y / 2.0 + 6.0), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Pal.CREAM if key[0] > 0 else Pal.FAINT)


## "Melt 12 old items?": which ones, what you get for them, and two buttons. It lies over the whole page.
class Ask extends Control:
	var page: GearPage; var yes: Button; var no: Button
	func _init(p: GearPage) -> void:
		page = p; name = "ask_melt"; top_level = true; mouse_filter = MOUSE_FILTER_STOP; var ids := p.arm.old_items(); var gives := p.arm.melts(ids); var u := p.ui; var in_ := minf(p.room.x - 48.0, 560.0)
		var v := Kit.col(8); v.custom_minimum_size.x = in_; v.add_child(Kit.text(u.melt_title[0] if ids.size() == 1 else u.melt_title[1] % ids.size(), 24 if not Phone.on else 20, Pal.CREAM, "serif")); v.add_child(Kit.wrap(u.melt_says, 15, Pal.MUTED))
		var z := 40.0; var cols := int((in_ + 4.0) / (z + 4.0)); while ceili(ids.size() / float(cols)) > 2 and z > 22.0: z -= 2.0; cols = int((in_ + 4.0) / (z + 4.0))
		ids.sort_custom(func(a: String, b: String) -> bool: return Armory.by_id[a].tier > Armory.by_id[b].tier if Armory.by_id[a].tier != Armory.by_id[b].tier else Armory.places.find(Armory.by_id[a].slot) < Armory.places.find(Armory.by_id[b].slot)); var grid := GridContainer.new(); grid.columns = cols; grid.add_theme_constant_override("h_separation", 4); grid.add_theme_constant_override("v_separation", 4); v.add_child(grid)
		for x: String in ids: var i := GearIcon.new(x, z); i.mouse_filter = MOUSE_FILTER_PASS; i.tooltip_text = GearPage.called(p.arm, Armory.by_id[x]); grid.add_child(i)
		v.add_child(Kit.rule()); v.add_child(Kit.text(u.melt_gives, 15, Pal.CREAM, "bold")); var row := HFlowContainer.new(); row.add_theme_constant_override("h_separation", 18); row.add_theme_constant_override("v_separation", 4); v.add_child(row)
		for m: String in gives: var h := Kit.row(6); h.add_child(GearIcon.new(m, 30)); h.add_child(Kit.text("+%d %s" % [gives[m], Armory.name_of(m)], 15, ShopCard.GAIN, "bold")); row.add_child(h)
		var two := Kit.row(10); v.add_child(Kit.gap(0, 2)); v.add_child(two); two.alignment = BoxContainer.ALIGNMENT_END; no = Kit.button(u.cancel, "soft", 15); yes = Kit.button(u.melt_do, "go", 15)
		for b: Button in [no, yes]: b.custom_minimum_size = Vector2(130, Phone.tall(38.0)); two.add_child(b)
		no.pressed.connect(shut); yes.pressed.connect(func() -> void: p.game.touch(); p.arm.melt(); p.panels.wants.emit("sound", "coin"); shut(); p.panels.refresh(); if p.is_inside_tree(): p.refresh())
		var box := PageBits.box(v, 20, 16 if not Phone.on else 12); var mid := CenterContainer.new(); mid.set_anchors_preset(PRESET_FULL_RECT); add_child(mid); mid.add_child(box)
	func _ready() -> void: yes.grab_focus()
	func shut() -> void: page.ask = null; queue_free()
	func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: accept_event(); shut()
	func _draw() -> void: draw_rect(Rect2(Vector2.ZERO, size).grow(20.0 if not Phone.on else 8.0), Color(0.02, 0.03, 0.08, 0.72))
