class_name StatsPage extends VBoxContainer
## The statistics of your character, a tab of the page Goals: boards with a few numbers each, and below them a line for each boss. What there is to say comes from play/stats.gd; a number that is still nothing is not shown.

const WIDE := 300.0                  # how wide a board is at least
var of: Stats
var values := {}                     # row: its number
var cells: Array[Label] = []         # and those of the bosses, line by line
var list := Kit.col(12)
var note := Kit.text("", 14, Pal.FAINT)
var width := 800.0
var _shown := ""
var _tick := 0
func _notification(what: int) -> void: if what == NOTIFICATION_PREDELETE: for c: Node in [list, note]: if is_instance_valid(c) and c.get_parent() == null: c.free()


func setup(s: Stats, p: Panels, z: Vector2) -> void:
	of = s; width = z.x - (6.0 if Phone.tall_ else 10.0)
	var bar := p._scroll(list, z.y); bar.size_flags_vertical = SIZE_EXPAND_FILL; add_child(bar); bar.get_v_scroll_bar().custom_minimum_size.x = 5
	if Phone.tall_: (bar.get_child(0) as MarginContainer).add_theme_constant_override("margin_right", 6)
	refresh()


func refresh() -> void:
	_tick += 1; if _shown != "" and _tick % 2 == 1: return
	var all := of.groups(); var bosses := of.boss_rows(); var key := str([all.map(func(g: Array) -> Array: return g[1].map(func(r: Array) -> String: return r[0])), bosses.map(func(b: Dictionary) -> int: return b.n)])
	if key != _shown: _shown = key; _build(all, bosses)
	for g: Array in all: for r: Array in g[1]: RaidBits.say(values[r[0]], r[1])
	for i in bosses.size(): var b: Dictionary = bosses[i]; for k in 3: RaidBits.say(cells[i * 3 + k], [str(b.wins) if b.wins > 0 else "-", Kit.num(b.best) if b.best > 0.0 else "-", Kit.num(b.all) if b.all > 0.0 else "-"][k])


func _build(all: Array, bosses: Array) -> void:
	for c in list.get_children(): if c != note: c.queue_free()
	if note.get_parent(): list.remove_child(note)
	values.clear(); cells.clear(); var w: Dictionary = Stats.data; var n := (2 if width >= 640.0 else 1) if Phone.tall_ else clampi(int((width + 12.0) / (WIDE + 12.0)), 1, 3); var row := Kit.row(12); list.add_child(row); var cols: Array[VBoxContainer] = []; var tall: Array[int] = []; var late := false
	for i in n: var c := Kit.col(12); c.size_flags_horizontal = SIZE_EXPAND_FILL; c.custom_minimum_size.x = floorf((width - 12.0 * (n - 1)) / n); row.add_child(c); cols.append(c); tall.append(0)
	for g: Array in all:
		var v := Kit.col(4); v.add_child(Kit.text(w.groups[g[0]], 18, Pal.CREAM, "serif")); var at := tall.find(tall.min()); cols[at].add_child(PageBits.box(v, 16, 11)); tall[at] += g[1].size() + 2
		for r: Array in g[1]:
			var h := Kit.row(10); var star := of.late(r[0]); late = late or star; h.add_child(GuildBits.wide(Kit.text(w.rows[r[0]] + (" *" if star else ""), 15, Pal.MUTED))); var x := Kit.text(r[1], 15, Pal.CREAM, "bold"); h.add_child(x); v.add_child(h); values[r[0]] = x
	if not bosses.is_empty():
		var v := Kit.col(4); v.add_child(Kit.text(w.bosses.title, 18, Pal.CREAM, "serif")); var t := GridContainer.new(); t.columns = 4; t.add_theme_constant_override("h_separation", 8 if Phone.tall_ else 12); t.add_theme_constant_override("v_separation", 6 if Phone.tall_ else 5); v.add_child(t); list.add_child(PageBits.box(v, 12 if Phone.tall_ else 16, 11))
		for k: String in ["name", "wins", "best", "all"]: var star: bool = k in ["best", "all"] and of.since > 0.0; _cell(t, w.bosses[k] + (" *" if star else ""), Pal.FAINT, k == "name", 14); late = late or star
		for b: Dictionary in bosses: _cell(t, b.name, Pal.CREAM, true, 14 if Phone.tall_ else 15); for k in 3: cells.append(_cell(t, "", Pal.CREAM, false, 14 if Phone.tall_ else 15, "bold"))
	note.visible = late; note.text = w.since % Stats.day(of.since); if Phone.tall_: note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(note)
static func _cell(to: Control, s: String, c: Color, first: bool, z := 15, kind := "sans") -> Label:
	var l := Kit.text(s, z, c, kind); l.size_flags_horizontal = SIZE_EXPAND_FILL; l.size_flags_stretch_ratio = (1.5 if Phone.tall_ else 1.6) if first else (0.75 if Phone.tall_ and s.length() <= 6 else 1.0); if not first: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if Phone.tall_ and first: l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; l.clip_text = true
	to.add_child(l); return l
