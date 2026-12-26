class_name FestivalCard extends VBoxContainer
## The card of the town event: what is different now, for which businesses, its three goals with their rewards, the keepsake, and which event is next. Opened from the sign in the town.

var f: Festival
var panels: Panels
var time: Label
var rows: Array[Row] = []
var keep := Kit.wrap("", 14, Pal.MUTED)
var pic: LogIcon
var was := -1


func setup(of: Festival, box: Control, p: Panels) -> void:
	f = of; panels = p; var u: Dictionary = Festival.ui; var e := f.on; p._head(e.name, u.left % Game.span(f.left())); time = p.body.get_child(0).get_child(0).get_child(1); if not Phone.tall_: p.custom_minimum_size.x = 540.0 if not Phone.on else 800.0
	box.add_child(self); add_theme_constant_override("separation", 0)
	var both: BoxContainer = Kit.col(12) if Phone.tall_ else (Kit.row(24) if Phone.on else Kit.col(14)); add_child(both); var a := Kit.col(10); var b := Kit.col(8); for c: Control in [a, b]: c.size_flags_horizontal = SIZE_EXPAND_FILL; c.size_flags_stretch_ratio = 1.0; both.add_child(c)
	var says_ := Kit.wrap(e.says, 16 if not Phone.tall_ else 15, Pal.CREAM); says_.size_flags_horizontal = SIZE_EXPAND_FILL; a.add_child(says_)
	if not e.stations.is_empty():
		var few: bool = e.stations.size() <= 5
		if Phone.tall_:
			var row := Kit.row(8); for k: float in e.stations: row.add_child(_shop(int(k), true))
			var strip := PageBits.Strip.new(row, Pal.PAGE); strip.custom_minimum_size.y = 76; a.add_child(strip)
		else:
			var h: Container = Kit.row(8); if not few: h = GridContainer.new(); h.columns = 5 if not Phone.on else 10; h.add_theme_constant_override("h_separation", 8 if not Phone.on else 4)
			a.add_child(h); for k: float in e.stations: h.add_child(_shop(int(k), few))
	var h := Kit.row(12); pic = LogIcon.new("find:fest_" + e.id, Vector2(44, 44), not f.kept.has(e.id)); h.add_child(pic); keep.size_flags_horizontal = SIZE_EXPAND_FILL; keep.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(keep)
	b.add_child(Kit.text(u.goals, 15, Pal.CREAM, "bold")); for i in 3: var r := Row.new(); r.setup(self, i); b.add_child(r); rows.append(r)
	(a if Phone.on and not Phone.tall_ else b).add_child(h); var n := f.next(); var l := Kit.wrap(u.next % [n.name, n.short], 14, Pal.MUTED); a.add_child(l) if Phone.on and not Phone.tall_ else b.add_child(l)
	p.live.append(refresh); refresh()


## A business the event is about, dark while you do not have it.
func _shop(k: int, few: bool) -> Control:
	var v := Kit.col(2); v.size_flags_horizontal = SIZE_EXPAND_FILL if not Phone.tall_ else SIZE_SHRINK_BEGIN; var wide := 96.0 if Phone.tall_ else ((96.0 if few or not Phone.on else 34.0) if not Phone.on or not few else 68.0); var t := Thumb.new("s%d" % k, Vector2(wide, 48.0 if few else 40.0 if not Phone.on else 30.0)); t.put(f.game.rules.lv[k] == 0); t.size_flags_horizontal = SIZE_SHRINK_CENTER; v.add_child(t); if not few and Phone.on and not Phone.tall_: return v        # there is no room for ten names
	var l := PageBits.centred(Kit.wrap(f.game.content.stations[k].name, 14, Pal.CREAM if f.game.rules.lv[k] > 0 else Pal.FAINT)); l.custom_minimum_size.x = wide; if Phone.tall_: l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; l.autowrap_mode = TextServer.AUTOWRAP_OFF; l.clip_text = true
	v.add_child(l); return v


func refresh() -> void:
	if f.on.is_empty(): return
	if was >= 0 and was != f.slot: was = -1; panels.open.call_deferred("festival"); return        # the next one has begun while you look
	was = f.slot; var s: String = Festival.ui.left % Game.span(f.left()); if time.text != s: time.text = s
	var got: bool = f.kept.has(f.on.id); s = (Festival.ui.kept if got else Festival.ui.keep) % str(f.on.keep); if keep.text != s: keep.text = s; pic.put(not got)
	for r in rows: r.show_()


func take(i: int) -> void:
	if f.collect(i) <= 0.0: return
	Phone.buzz("good"); panels.wants.emit("sound", "goal" if f.took.all(func(b: bool) -> bool: return b) else "coin"); panels.wants.emit("save", null); refresh(); rows[i].flash()


## One goal: how far it is, and what it pays or the button to collect that.
class Row extends PanelContainer:
	var card: FestivalCard; var i := 0; var what := Kit.text("", 14, Pal.CREAM); var far := Kit.text("", 14, Pal.MUTED); var meter := PageBits.Meter.new(6.0, Color("6f9be0")); var pays := Kit.text("", 14, Pal.GOLD_L, "bold"); var go := Kit.button(Festival.ui.collect, "go", 14); var had := []
	func setup(c: FestivalCard, n: int) -> void:
		card = c; i = n; custom_minimum_size.y = 52.0; var h := Kit.row(12); add_child(h); var v := Kit.col(5); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(v); var up := Kit.row(8); v.add_child(up); RaidBits.short(what); what.size_flags_horizontal = SIZE_EXPAND_FILL; up.add_child(what); up.add_child(far); v.add_child(meter)
		var side := Kit.col(0); side.alignment = BoxContainer.ALIGNMENT_CENTER; side.custom_minimum_size.x = 104.0; h.add_child(side); pays.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; side.add_child(pays); go.custom_minimum_size = Vector2(104.0, 44.0 if Phone.tall_ else Phone.tall(34.0, 42.0)); go.pressed.connect(func() -> void: card.take(i)); side.add_child(go); what.text = c.f.says(i); what.tooltip_text = what.text; meter.motion = c.f.game.settings.motion
	func show_() -> void:
		var f := card.f; var ready_ := f.ready(i); var x := [f.done[i], ready_, f.took[i], Festival.ui.pays % Kit.cash(f.gold())]; if x == had: return
		meter.put(f.done[i] / float(f.need(i)), had.is_empty()); had = x; far.text = "%d / %d" % [f.done[i], f.need(i)] if not ready_ and not f.took[i] else ""; go.visible = ready_; pays.visible = not ready_; pays.text = Festival.ui.got if f.took[i] else x[3]; pays.add_theme_color_override("font_color", Pal.GOOD if f.took[i] else Pal.GOLD_L); go.tooltip_text = x[3]; meter.tint(Pal.GOOD if ready_ or f.took[i] else Color("6f9be0")); add_theme_stylebox_override("panel", Kit.level("hot" if ready_ else "card", 12, 6))
	func flash() -> void: if card.f.game.settings.motion: modulate = Color(1.7, 1.55, 1.2); create_tween().tween_property(self, "modulate", Color.WHITE, 0.9)
