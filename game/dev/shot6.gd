extends Node
## Every page of 0.6 in one run: shot6.tscn -- --offscreen --save=user://shot6.json [members=20] [stage=pick|prepare|fight] pages=raid,company. Writes user://shot6_<page>.png and says each file.
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): if x.contains("=") and not x.begins_with("--"): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = "user://shot6.json"; g.reset(); g.made = true; g.me.name = "Wren"; g.me.role = 1; g.met.append("grown"); var r := g.rules
	for k in 9: r.lv[k] = 60 - k * 5
	r.best = 8; r.life = 3e9; r.bank = 4e8; g.clicks = 900; g.shifts_worked = 30; g.yard_high = 8; for q: Dictionary in g.first.goals: g.met.append(q.id)
	g.boosts(); var gl: Guild = g.feature("guild"); gl.create("Iron Wolves", 3, 1); var s := gl.state(); var raid: Raid = g.feature("raid"); raid.lv.assign([24, 30, 21])
	for i in 3: g.road.append({n = i, star = 1, cash = 1e7, bags = 4, at = g.now() - 9000.0 * (3 - i), first = true, part = 1.0, drops = [], roll = 5}); s.won[str(i)] = 1; g.week_n = i + 1; r.tools += 1
	s.renown = 150; for i in range(1, int(a.get("members", "1"))): s._add("p%d" % i, {name = ["Rowan", "Clara", "Mateo", "Hanna", "Luis", "Cora"][i % 6] + str(i), role = i % 3, look = {skin = i % 6, hair = i % 6, tint = i % 5, hat = i % 4, beard = 0, cloak = i % 11, flame = 1}}, g.now() - 5000.0 * i); s.members["p%d" % i].points = 900 / i; s.members["p%d" % i].rank = "officer" if i < 3 else "member"
	for k in 6: s.lv[k] = 2 + k % 3; s.act(gl.link.me, "donate", {k = k}, g.now()); if s.members.size() > 1: s.act("p1", "donate", {k = k}, g.now()); s.act("p2", "donate", {k = k}, g.now())
	var stage: String = a.get("stage", "fight")
	if stage != "pick":
		raid.start(3); for b in 3: s._bring(gl.link.me, b, 4 + b * 2, g.now()); if s.members.size() > 1: s._bring("p1", b, 5, g.now())
		if stage == "fight": for b in 3: s._bring(gl.link.me, b, 999, g.now()); for i in 3: s.act(gl.link.me, "hit", {gear = raid.strengths()}, g.now()); if s.members.size() > 1: s.act("p1", "hit", {gear = [30, 40, 30]}, g.now())
	if a.has("store"):        # for the store page: somebody some weeks in, with equipment, in the middle of a fight. Everything on the pictures can be reached in the game.
		g.me.hat = 1; g.me.cloak = 6; g.me.hair = 4; for k in 20: r.lv[k] = [125, 120, 110, 105, 100, 95, 90, 80, 75, 70, 65, 55, 50, 45, 40, 30, 25, 20, 10, 5][k]
		r.best = 19; r.life = 4e19; g.yard_high = 19; raid.lv.assign([92, 104, 88]); var arm: Armory = g.feature("armory"); for q: Dictionary in Armory.all: if q.tier <= 4: arm.own[q.id] = arm.own.get(q.id, 1)
		arm.wear_best(); var at := 0; for m: String in Armory.mats: at += 1; arm.give(m, 7 + at * 5 % 23)
		g.boosts(); r.rate(); r.bank = r.rate() * 500.0; for i in 4: g.feature("goals").collect_all() if g.feature("goals").has_method("collect_all") else null
		if stage == "fight": s.raid.hp = s.raid.most * 0.56; s.raid.quarters = 1
		s.chest.n = 9; s._count(s.goals[0].kind, gl.link.me, 5, g.now()); s._count(s.goals[1].kind, gl.link.me, 3, g.now()); s.act(gl.link.me, "edit", {notice = "Supplies first, then we attack together."}, g.now()); r.bank = r.rate() * 500.0
	if a.has("event"): var fe: Festival = g.feature("festival"); for i in 8: if Festival.event_of(fe.slot_of(g.now()) + i).id == a.event: g.skip += Festival.start_of(fe.slot_of(g.now()) + i) - g.now() + 40000.0 if i > 0 else 0.0; g.visit(); fe.shifts(6); fe._count("click", 999); break
	if a.has("tab"): GoalsPanel.tab = int(a.tab)        # which tab of the page Goals
	if a.has("mastery"): r.rank = 6; g.yard_high = maxi(g.yard_high, 15); g.boosts(); (g.feature("improve") as Improve).learn(float(a.mastery) * 1440.0); (g.feature("improve") as Improve)._star(); g.boosts()        # so many days of it
	g.save(); if a.has("rules"): OnlineGuild.address = "ws://127.0.0.1:9"
	(load("res://main.gd") as GDScript).set("inside", true); var main: Node = load("res://main.tscn").instantiate(); add_child(main); await wait(1.4)
	for p: String in str(a.get("pages", "yard,raid,gear,company,team,goals,settings")).split(","):
		main._go(p) if p != "festival" else main.panels.open(p); if a.has("card"): await wait(0.6); main.panels.shop.point(a.card)
		await wait(float(a.get("wait", "0.7"))); var f := "user://shot6_%s.png" % p; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(f); print("SHOT ", ProjectSettings.globalize_path(f))
	get_tree().quit()
