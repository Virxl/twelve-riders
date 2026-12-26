class_name GuildRecords extends PanelContainer
## What a guild has done since it was founded, in one line of figures on the tab Members. A figure that is still 0 is left out.

var page: GuildPage; var was := ""


func _init(p: GuildPage) -> void: page = p; mouse_filter = MOUSE_FILTER_PASS; add_theme_stylebox_override("panel", Kit.level("off", 14, 6)); refresh()
## The records as they stand: [[what, figure], ...].
static func list(g: GuildState) -> Array:
	var u := GuildBits.words(); var out := []; var beat := GuildState.total(g.won)
	for q: Array in [["raids", beat], ["tasks", int(g.sums.tasks)], ["gifts", int(g.sums.gifts)]]: if q[1] > 0: out.append([u.rec[q[0]], GuildMembers.number(q[1])])
	if g.best > 0: out.append([u.rec.best, u.rec_best % GuildMarks.place(g.best)])
	if g.made_at > 0.0: out.append([u.rec.made, day(g.made_at)])
	return out
static func day(at: float) -> String: var on := Time.get_date_dict_from_unix_time(int(at)); return "%s %d, %d" % [GuildBits.words().months[on.month - 1], on.day, on.year]
func refresh() -> void:
	var g := page.guild.state(); var all := GuildRecords.list(g); var s := str([all, g.medals]); if s == was: return
	was = s; for c in get_children(): remove_child(c); c.queue_free()
	visible = not all.is_empty(); var u := page.u; tooltip_text = u.rec_title
	if g.sums.since > g.made_at + GuildState.DAY and int(g.sums.tasks) + int(g.sums.gifts) > 0: tooltip_text += "\n" + u.rec_since % GuildRecords.day(g.sums.since)        # a guild from before this was counted
	if Phone.tall_:
		var v := Kit.col(5); add_child(v); v.add_child(Kit.text(u.rec_title, 18, Pal.CREAM, "serif"))
		for q: Array in all:
			var row := Kit.row(8); v.add_child(row); row.add_child(GuildBits.wide(Kit.text(q[0], 15, Pal.MUTED))); row.add_child(Kit.text(q[1], 15, Pal.CREAM, "bold"))
		PageBits.through(v); return
	var h := HFlowContainer.new(); h.mouse_filter = MOUSE_FILTER_IGNORE; h.add_theme_constant_override("h_separation", 22); h.add_theme_constant_override("v_separation", 2); add_child(h)
	for q: Array in all: h.add_child(GuildBits.pair(Kit.text(q[1], 16, Pal.CREAM, "bold"), Kit.text(q[0], 14, Pal.MUTED)))
