class_name GuildLog extends VBoxContainer
## What has happened in the clan, the newest first, with the face of who did it. It is built once, and only what is new is added.

var page: GuildPage; var only: Array; var rows := {}; var list: VBoxContainer; var quiet: Label; var version := -1; var minute := -1


## kinds: the ones to show, or [] for all of them.
func _init(p: GuildPage, title: String, none: String, kinds: Array = []) -> void:
	page = p; only = kinds; add_theme_constant_override("separation", 8); size_flags_vertical = SIZE_EXPAND_FILL; add_child(Kit.text(title, 16, Pal.CREAM, "bold")); list = Kit.col(10); quiet = Kit.wrap(none, 14, Pal.FAINT); list.add_child(quiet); add_child(list if Phone.tall_ else GuildBits.scroll(p.panels, list))


func refresh(first := false) -> void:
	var g := page.guild.state(); var at := int(page.guild.now() / 20.0); if g.version == version and at == minute and not first: return
	version = g.version; minute = at; var keep := {}; var i := 1; var all := g.log_.filter(func(e: Dictionary) -> bool: return only.is_empty() or e.what in only); quiet.visible = all.is_empty()
	for e: Dictionary in all.slice(0, 14):
		var key := "%s %s %d %d" % [e.who, e.what, e.k, e.n if e.who == "" else 0]; while keep.has(key): key += "+"
		var r: Row = rows.get(key); if r == null: r = Row.new(self, e); list.add_child(r); if not first and page.motion(): r.modulate.a = 0.0; r.create_tween().tween_property(r, "modulate:a", 1.0, 0.35)
		keep[key] = r; r.put(e); if r.get_index() != i: list.move_child(r, i)
		i += 1
	for key: String in rows: if not keep.has(key): list.remove_child(rows[key]); rows[key].queue_free()
	rows = keep


## What happened, in a sentence. Also for the lines of this kind in the chat.
static func line(p: GuildPage, e: Dictionary) -> String:
	var w: Dictionary = GuildState.data.log; var me: bool = e.who == p.guild.link.me; var who: String = p.u.you if me else e.name if e.name != "" else "?"; var k := int(e.k); var n := int(e.n); var boss: String = p.game.week_info(clampi(k, 0, GuildState.bosses() - 1)).tower; var house := Hall.name_(clampi(k, 0, Hall.N - 1))
	match str(e.what):
		"leads", "officer": return w["you_" + e.what] if me else w[e.what] % who
		"gave": return w.gave % [who, house] if n == 1 else w.gave_many % [who, n, house]
		"built": return w.built % [house, n]
		"start", "stop": return w[e.what] % [who, boss]
		"supply": return w.supply % [who, n, w.things[clampi(k, 0, 2)][0 if n == 1 else 1]]
		"hit": return w.hit % [who, boss] if n == 1 else w.hit_many % [who, boss, n]
		"skill": var skill: String = GuildState.data.raid.skills[clampi(k, 0, 2)].name; return w.skill % [who, skill] if n == 1 else w.skill_many % [who, skill, n]
		"fight", "won": return w[e.what] % boss
		"goal": var kinds: Array = GuildState.data.goals.keys(); return w.goal % w.goals[kinds[clampi(k, 0, kinds.size() - 1)]]
		"level", "chest": return w[e.what] % n
		"rank": return w.rank % GuildMarks.place(n)
		"pattern": return w.pattern % [who, GuildState.data.shop[clampi(k, 0, GuildState.data.shop.size() - 1)].name]
	return w[e.what] % who


## One line, with the face of who did it, or a sign when it was everybody.
class Row extends HBoxContainer:
	var tab: GuildLog; var says: Label; var when: Label
	func _init(of: GuildLog, e: Dictionary) -> void:
		tab = of; add_theme_constant_override("separation", 10); mouse_filter = MOUSE_FILTER_PASS; var z := 34.0; var f: Control
		if e.who != "": f = GuildBits.face_of(of.page.guild, e.who, z)
		elif e.what == "built": f = Thumb.new(GuildState.data.buildings[clampi(int(e.k), 0, Hall.N - 1)].pic, Vector2(z, z * 0.8))
		elif e.what == "goal": f = PageBits.Medal.new(GuildState.data.goals.values()[clampi(int(e.k), 0, GuildState.data.goals.size() - 1)].icon, z)
		else: f = PageBits.Medal.new({level = "moves", chest = "bags", rank = "gang"}.get(e.what, "guns"), z)
		if f is Thumb: f.radius = 4.0
		f.size_flags_vertical = SIZE_SHRINK_BEGIN; add_child(f); var t := Kit.col(-2); add_child(GuildBits.wide(t)); says = Kit.wrap("", 14, Pal.CREAM); says.add_theme_constant_override("line_spacing", -2); says.max_lines_visible = 3; says.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; when = Kit.text("", 14, Pal.FAINT); t.add_child(says); t.add_child(when)
	func put(e: Dictionary) -> void: GuildBits.say(says, GuildLog.line(tab.page, e)); GuildBits.say(when, GuildBits.ago(e.at, tab.page.guild.now()))
