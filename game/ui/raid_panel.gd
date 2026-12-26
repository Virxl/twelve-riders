class_name RaidPanel extends VBoxContainer
## The Raid page. What is on it follows the raid of the guild: no guild yet, a boss to pick (RaidBoard), supplies to gather (RaidReady), or the fight (RaidFight).
## Everything fits the room there is without scrolling. The page is built again only when it is about something else; all other changes happen in place.

const HEAD := 36.0

var raid: Raid
var panels: Panels
var room := Vector2.ZERO        # what the page may take up
var small := false              # the strip has less height
var stale := false
var was := []
var u: Dictionary = GuildState.data.raid
static var shown := 0.0         # the raid whose start you have seen


func _init(r: Raid, p: Panels) -> void:
	raid = r; panels = p; room = p.page - Vector2(0, (18 if not Phone.on else 14) if p.fixed != Vector2.ZERO else 0); small = room.y < 600.0; var gap := 12 if not small else 8; add_theme_constant_override("separation", gap); custom_minimum_size.x = room.x; size_flags_horizontal = SIZE_EXPAND_FILL; var left := room - Vector2(0, HEAD + gap); was = _now()
	if Phone.tall_:
		room = p.page; small = true; custom_minimum_size.y = room.y; left = room - Vector2(0, 52)
	match raid.phase():
		"none": _top(u.title); _none(left)
		"pick": _top(u.pick, u.pick_sub); add_child(RaidBoard.new(raid, panels, left, small))
		"prepare": _top(u.prepare, u.prepare_sub); add_child(RaidReady.new(raid, panels, left, small))
		"fight": var g := raid.state(); var fresh: bool = g.raid.hits.is_empty() and shown != float(g.raid.at); shown = float(g.raid.at); _top(u.fight); add_child(RaidFight.new(raid, panels, left, small, fresh))
	panels.live.append(_check)


## What the page is about. When this changes it is built again, once.
func _now() -> Array:
	var g := raid.state(); if g == null: return [raid.phase(), raid.open()]
	return [raid.phase(), g.raid.get("at", 0.0), g.members.size() > 1, g.may_start(raid.guild().link.me, raid.guild().now()), g.level() if g.raid.is_empty() else 0, raid.game.road.size(), raid.lost(), raid.role() if g.members.has(raid.guild().link.me) else -1, raid.game.me.role]
func _check() -> void:
	var no := raid.trouble(); if not is_instance_valid(note): note = null
	if note and note.text != no: note.text = no; note.visible = no != ""; if steps: steps.visible = no == ""
	if not stale and was != _now(): stale = true; panels.open.call_deferred("raid")


## Your class for this raid is the one you had when you first helped. After a change it is said that the bonuses stay.
static func kept(raid: Raid, hero: RaidBits.Hero) -> void: if raid.role() != int(raid.game.me.role): hero.line(null, RaidBits.u.role_kept, Pal.MUTED, 15)
var note: Label; var steps: Steps        # why something does not work stands in the place of the steps
func _top(title: String, sub := "") -> void:
	if Phone.tall_:
		var row := Kit.row(10); row.custom_minimum_size.y = 44; add_child(row)
		var label := Kit.text(title, 23, Pal.CREAM, "serif"); label.size_flags_vertical = SIZE_SHRINK_CENTER; row.add_child(label); row.add_child(Kit.push())
		note = Kit.wrap("", 14, Pal.EMBER); note.hide(); add_child(note)
		if raid.phase() in ["prepare", "fight"]:
			steps = Steps.new(0 if raid.phase() == "prepare" else 1); row.add_child(steps)
			if raid.state().officer(raid.guild().link.me): row.add_child(Off.new(raid, func() -> void: panels.wants.emit("guild", ["stop", {}]); panels.refresh()))
		return
	var h := Kit.row(16); h.custom_minimum_size.y = HEAD; add_child(h); var t := Kit.text(title, 26, Pal.CREAM, "serif"); t.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(t)
	if sub != "" and not Phone.on: var s := RaidBits.grow(RaidBits.short(Kit.text(sub, 15, Pal.MUTED))); s.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(s)
	else: h.add_child(Kit.push())
	note = Kit.text("", 15, Pal.EMBER, "bold"); note.size_flags_vertical = SIZE_SHRINK_CENTER; note.visible = false; h.add_child(note)
	if raid.phase() in ["prepare", "fight"]: steps = Steps.new(0 if raid.phase() == "prepare" else 1); h.add_child(steps); h.add_child(Kit.gap(6))
	if raid.phase() in ["prepare", "fight"] and raid.state().officer(raid.guild().link.me): h.add_child(Off.new(raid, func() -> void: panels.wants.emit("guild", ["stop", {}]); panels.refresh()))
	if panels.fixed == Vector2.ZERO: var x := Kit.Icon.new("close", "Close"); x.pressed.connect(panels.shut); h.add_child(x)


## Before there is a guild: what raids are, and the way to one.
func _none(left: Vector2) -> void:
	if Phone.tall_:
		var v := Kit.col(10); var scroll := panels._scroll(v, 0); scroll.size_flags_vertical = SIZE_EXPAND_FILL; add_child(scroll)
		var pic := RaidPic.new(raid.game.week_info(0), 0, Vector2(left.x - 24, clampf(left.y - 415, 170, 360 if left.x < 640 else 540)), false, false, 0, 0, RaidBits.people(raid), true)
		pic.moves = raid.game.settings.motion; pic.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(pic); pic.put(1.0)
		v.add_child(Kit.text(u.none, 28, Pal.CREAM, "serif")); v.add_child(Kit.wrap(u.none_sub, 16, Pal.MUTED))
		for i in 3:
			var r := Kit.row(14); v.add_child(PageBits.box(r, 14, 10)); r.add_child(PageBits.Medal.new(["horses", "bags", "guns"][i], 46))
			var lines := Kit.col(2); r.add_child(RaidBits.grow(lines)); lines.add_child(Kit.text("%d. %s" % [i + 1, u.none_steps[i][0]], 17, Pal.CREAM, "bold")); lines.add_child(Kit.wrap(u.none_steps[i][1], 15, Pal.MUTED))
		var unlocked := raid.open(); var join := Kit.button(GuildState.data.ui.make if unlocked else raid.words.ui.small % maxi(1, Game.CLAN_FROM - raid.game.upgrades()), "go" if unlocked else "wait", 18)
		join.disabled = not unlocked; join.custom_minimum_size.y = 56; join.pressed.connect(func() -> void: panels.wants.emit("page", "company")); add_child(join)
		return
	var gap := get_theme_constant("separation"); var low := 118.0 if not small else 92.0; var hero := RaidBits.Hero.new(raid, 0, Vector2(left.x, left.y - low - gap), 460.0, 0.0, RaidBits.people(raid)); add_child(hero); hero.pic.put(1.0); var name_: Label = hero.words.get_child(0); name_.text = u.none
	var l := RaidBits.shade(Kit.wrap(u.none_sub, 18 if not small else 16)); l.custom_minimum_size.x = 380; hero.words.add_child(l); hero.words.add_child(Kit.gap(0, 10)); var ok := raid.open(); var b := Kit.button(GuildState.data.ui.make if ok else raid.words.ui.small % maxi(1, Game.CLAN_FROM - raid.game.upgrades()), "go" if ok else "wait", 20 if ok else 16); b.disabled = not ok; b.custom_minimum_size = Vector2(260, 56 if not small else 46); b.size_flags_horizontal = SIZE_SHRINK_BEGIN; b.pressed.connect(func() -> void: panels.wants.emit("page", "company")); hero.words.add_child(b)
	var h := Kit.row(gap); h.custom_minimum_size.y = low; add_child(h)
	for i in 3:
		var q := RaidBits.board(3, small); h.add_child(q[0]); var r := Kit.row(14); r.size_flags_vertical = SIZE_EXPAND_FILL; q[1].add_child(r); r.add_child(PageBits.Medal.new(["horses", "bags", "guns"][i], 46.0)); var v := Kit.col(1); v.size_flags_vertical = SIZE_SHRINK_CENTER; RaidBits.grow(v); r.add_child(v); v.add_child(Kit.text("%d. %s" % [i + 1, u.none_steps[i][0]], 17, Pal.CREAM, "bold")); var w := Kit.wrap(u.none_steps[i][1], 14, Pal.MUTED); w.custom_minimum_size.x = floorf((left.x - gap * 2) / 3.0) - 96.0; v.add_child(w)        # its width is known at once: a narrow first try would be so tall that the page scrolls


## The way of a raid: supplies, the attack, the rewards. A tick on what is done, bright what is on now.
class Steps extends Control:
	var at := 0
	func _init(n: int) -> void: at = n; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; custom_minimum_size = Vector2(_wide(3), 28)
	func _word(i: int) -> String: return RaidBits.u.steps[i]
	func _wide(n: int) -> float:
		if Phone.tall_: return n * 34.0
		var x := 0.0; for i in n: x += 32.0 + Kit.sans(true).get_string_size(_word(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + (38.0 if i < 2 else 0.0)
		return x
	func _draw() -> void:
		for i in 3:
			var x := _wide(i); var m := Vector2(x + 12, 14); var now := i == at; var done := i < at; var c := Pal.GOOD if done else Pal.EMBER if now else Color("66739f"); draw_circle(m, 11.0, c if now else Pal.DEEP, true, -1, true); draw_arc(m, 11.0, 0, TAU, 36, c, 1.6, true)
			if done: draw_polyline(PackedVector2Array([m + Vector2(-5, 0), m + Vector2(-1.2, 4), m + Vector2(5.4, -4)]), c, 2.2, true)
			elif i == 2: Kit.coin(self, m, 6.5, 1.0 if now else 0.7)
			else: draw_string(Kit.sans(true), Vector2(m.x - 11, 19.5), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 22, 15, Pal.ON if now else Pal.MUTED)
			if Phone.tall_:
				if i < 2: draw_line(m + Vector2(11, 0), m + Vector2(23, 0), c, 1.6)
				continue
			draw_string(Kit.sans(true), Vector2(x + 30, 19.5), _word(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Pal.CREAM if now else Pal.GOOD if done else Pal.MUTED); if i < 2: var e := _wide(i + 1); draw_line(Vector2(e - 29, 14), Vector2(e - 8, 14), Color(Pal.GOOD if done else Color("66739f"), 0.8), 1.6, true)


## Ends the raid, but only when you say so twice.
class Off extends HBoxContainer:
	var act: Callable; var raid: Raid
	func _init(r: Raid, f: Callable) -> void: act = f; raid = r; add_theme_constant_override("separation", 8); _ask(false)
	func _ask(sure: bool) -> void:
		var u: Dictionary = GuildState.data.raid; for c in get_children(): remove_child(c); c.queue_free()
		if Phone.tall_ and sure:
			var page := get_parent().get_parent() as RaidPanel; var delay := _wait(); asked = delay > 0.0
			var start: float = raid.state().raid.at
			page.panels.sheet(u.stop, "", func(v: VBoxContainer, pop: Panels) -> void:
				v.add_child(Kit.wrap(u.stop_sure, 18)); v.add_child(Kit.wrap(u.stop_wait % Perks.about(delay) if asked else u.stop_again, 16, Pal.MUTED))
				var row := Kit.row(10); v.add_child(row); var no := Kit.button(u.stop_keep, "soft", 16); var yes := Kit.button(u.stop, "go", 16)
				for b: Button in [no, yes]: b.custom_minimum_size.y = 54; row.add_child(RaidBits.grow(b))
				no.pressed.connect(pop.shut); yes.pressed.connect(func() -> void:
					pop.shut()
					if raid.state() and raid.state().raid.get("at") == start: _yes())
				pop.live.append(func() -> void: if not is_instance_valid(page) or not page.is_inside_tree() or not raid.state() or raid.state().raid.get("at") != start: pop.shut(false)))
			return
		if get_parent(): for c in get_parent().get_children(): if c is Steps or (Phone.on and c is Label and c.text != ""): c.visible = not sure and (not c is Steps or raid.trouble() == "")        # the question needs the room
		if not sure: var b := _one(u.stop, "quiet"); b.tooltip_text = u.stop_tip; b.pressed.connect(_ask.bind(true)); return
		var g := raid.state(); var wait := _wait(); asked = wait > 0.0; var after: String = u.stop_again if wait <= 0.0 else u.stop_wait % Perks.about(wait)
		var l := Kit.text(u.stop_sure + "  " + after, 15); l.size_flags_vertical = SIZE_SHRINK_CENTER; l.tooltip_text = u.stop_tip; add_child(l); _one(u.stop, "soft").pressed.connect(_yes); _one(u.stop_keep, "soft").pressed.connect(_ask.bind(false))
	## Until the next raid could start if this one is called off now. It changes when the first gold has been paid: then it asks again.
	var asked := false
	func _yes() -> void: _ask(true) if not raid.state().raid.is_empty() and (_wait() > 0.0) != asked else act.call()
	func _wait() -> float: var g := raid.state(); return 0.0 if int(g.raid.get("quarters", 0)) == 0 else g.next_raid(raid.guild().now())
	func _one(s: String, kind: String) -> Button: var b := Kit.button(s, kind, 14); b.size_flags_vertical = SIZE_SHRINK_CENTER; add_child(b); return b
