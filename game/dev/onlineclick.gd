extends "res://dev/guildclick.gd"
## The Clan page with the clan server behind it and a second player, with a real mouse: godot --headless res://dev/onlineclick.tscn -- --offscreen --save=user://onlineclick.json. Each run has its own port: several may run at once.
var s: ClanServer; var ben: OnlineGuild; var on := false
func _process(_d: float) -> void:
	if s: s.poll()
	if on: ben.poll(func() -> Dictionary: return {name = "Ben", role = 1, look = {skin = 1}, room = 0, power = [30, 30, 30], worn = [0, 0, 0], can = []})
func till(f: Callable, what: String) -> void:
	for i in 60:
		if f.call(): break
		await wait(0.1)
	ok(f.call(), what)
func boot(port: int) -> void: s = ClanServer.new(); ok(s.start(port, "user://onlineclick"), "the server")
func gone(dir: String) -> void:
	for f in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir + "/" + f)
func _ready() -> void:
	for f in ["user://onlineclick.json", "user://onlineclick.json.bak"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	gone("user://onlineclick/clans"); gone("user://onlineclick"); var port := 19100 + randi() % 800; OnlineGuild.address = "ws://127.0.0.1:%d" % port
	(load("res://main.gd") as GDScript).set("inside", true); await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(0.8)
	g = main.game; gl = g.feature("guild"); g.made = true; g.me.name = "Rowan"; g.me.role = 0; g.clicks = 40; g.met.append("grown"); g.feature("events").next = 1e9; for k in 4: g.rules.lv[k] = [22, 14, 9, 3][k]
	g.rules.best = 3; g.boosts(); main.world.set_yard(main._owned(), true); main._people(); main._week(); await wait(1.0)
	# the server is not there yet
	await click(mid(main.icons.company)); await wait(0.4); ok(says("Guild rules") and says("Be respectful. No insults, hate, threats or bullying.") and page().tab == "" and not g.settings.rules, "first the rules"); await fits("the rules"); await push("I agree"); await wait(0.4); ok(g.settings.rules, "agreed, once"); ok(page().tab == "find" and says("No connection to other guilds"), "without the server it says so"); await fits("no connection"); await push("Create your own guild"); await click(mid(form().go)); await wait(0.5); ok(gl.has() and not (gl.link as OnlineGuild).remote, "a guild on this PC")
	await turn("members"); ok(but("Move this guild online") == null, "which cannot move yet"); boot(port); ben = OnlineGuild.new(); ben.me = "player-Ben"; on = true; (gl.link as OnlineGuild).wait = 0.0
	await till(func() -> bool: return gl.link.online() and ben.there, "connected"); await till(func() -> bool: return but("Move this guild online") != null, "now it can"); await fits("moving"); await push("Move this guild online"); await till(func() -> bool: return (gl.link as OnlineGuild).remote, "it is online"); await till(func() -> bool: return page().told.text == "Your guild is online.", "and says so: " + page().told.text); await till(func() -> bool: return but("Move this guild online") == null and says("Other players can find your guild"), "nothing left to move"); await fits("online, alone")
	# inviting
	var send := func(n_: String) -> void: var f: LineEdit = page().find_children("*", "LineEdit", true, false).filter(func(x: LineEdit) -> bool: return x.is_visible_in_tree())[0]; await click(mid(f)); f.text = n_; await key(KEY_ENTER)
	await push("Invite a player"); await wait(0.3); await send.call("Nobody Here"); await till(func() -> bool: return page().told.text == "No player has that name.", "nobody by that name: " + page().told.text); await push("Invite a player"); await wait(0.3); await send.call("ben"); await till(func() -> bool: return ben.called.size() == 1, "Ben has the invitation"); ok(page().told.text == "Invitation sent.", "said: " + page().told.text)
	ben.join(ben.called[0].id, {name = "Ben", role = 1}, 0); await till(func() -> bool: return st().members.size() == 2 and says("Ben"), "Ben is on the list"); await fits("two members"); await turn("chat"); ben.send("say", {text = "Hello Rowan"}, ben.now(g.now())); await till(func() -> bool: return says("Hello Rowan"), "Ben's message comes"); var talk := page().body as GuildChat; await click(mid(talk.field)); await write("Hi Ben"); await key(KEY_ENTER); await till(func() -> bool: return ben.guild.chat[-1].text == "Hi Ben", "and the answer goes"); await fits("the chat of two")
	# reporting, and being kept from writing
	await wait(0.4); var row: GuildChat.Row = talk.rows.values().filter(func(r: GuildChat.Row) -> bool: return r.who == ben.me and r.does != null)[0]; await click(mid(row.does.get_child(0))); await wait(0.2); await push("Report"); ok(says("Why?") and but("Insults or hate") != null and but("Something else") != null, "why"); await fits("a report"); await push("Insults or hate"); await till(func() -> bool: return page().told.text == "Report sent. Thank you.", "sent: " + page().told.text); ok(but("Insults or hate") == null and s.admin.last == 1, "and the server has it")
	await turn("members"); await click(mid((page().body as GuildMembers).rows[ben.me])); await wait(0.3); gl.act("promote", {who = ben.me}); gl.act("mute", {who = ben.me}); await wait(0.5); ok(but("Unmute") != null and but("Make member") != null and but("Report") != null and says("Muted for another"), "all the buttons"); var pr := (page().body as GuildMembers).find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is GuildMembers.Profile)[0] as Control; for b: Button in pr.find_children("*", "Button", true, false): ok(not b.is_visible_in_tree() or main.get_viewport().get_visible_rect().encloses(b.get_global_rect()) and page().get_global_rect().grow(2.0).encloses(b.get_global_rect()), "%s is on the page: %s in %s" % [b.text, b.get_global_rect(), page().get_global_rect()])
	await fits("the most buttons"); gl.act("unmute", {who = ben.me}); await wait(0.3); await push("Report"); ok(but("Bad name") != null and but("Remove") == null, "a player too"); await fits("a report of a player"); await push("Bad name"); await till(func() -> bool: return s.admin.last == 2, "sent"); await wait(0.2); ok(but("Remove") != null, "and the buttons are back")
	s.players[gl.link.me].silent = s.now() + 180000.0; s._you(gl.link.me); await turn("chat"); await till(func() -> bool: return says("You can't write messages at the moment. You can write again in 2d 1h"), "the owner's word stands there too"); await fits("silenced"); s.players[gl.link.me].erase("silent"); s.players[gl.link.me].given = "Somebody"; s._call(gl.link.me, "Somebody"); await turn("members"); await till(func() -> bool: return says("Other players see you as Somebody."), "another name is told"); await fits("another name"); s.players[gl.link.me].erase("given"); s._call(gl.link.me, "Rowan"); await turn("chat"); talk = page().body
	# the server is gone for a while
	s.stop(); s.tcp.stop(); s = null; await till(func() -> bool: return page().told.text == "No connection. Trying again…", "it says that there is no connection: " + page().told.text); await click(mid(talk.field)); await write("lost"); await key(KEY_ENTER); await wait(0.2); ok(talk.field.text == "lost" and page().told.text == "No connection to the guild server.", "what you wrote stays: %s, %s" % [talk.field.text, page().told.text]); await fits("no connection in a guild")
	boot(port); (gl.link as OnlineGuild).wait = 0.0; ben.wait = 0.0; await till(func() -> bool: return gl.link.online(), "back"); await wait(5.2); ok(page().told.text == "", "and no longer says so: " + page().told.text)
	main._go("settings"); await wait(0.3); await push("Game"); ok(says("Guild server: connected"), "the settings say so too"); await fits("settings, online"); main._go("company"); await wait(0.4)
	# out, and looking for one
	ben.send("leave", {}, 0.0); await till(func() -> bool: return st().members.size() == 1, "Ben has left"); ben.create({name = "Ben", role = 1}, "Silver Oak", 1, 1, 0); await till(func() -> bool: return ben.has(), "with a guild of his own"); gl.act("leave", {}); await till(func() -> bool: return page().tab == "find" and says("Silver Oak"), "Rowan finds it"); ok(says("Online now") and says("Nothing that fits?") and but("Create a guild") != null, "with somebody there, and what to do if it is not right"); await fits("finding"); ben.invite("Rowan", 0); await till(func() -> bool: return but("Block") != null and says("From Ben"), "Ben invites"); await fits("an invitation"); await push("Block"); await wait(0.2); ok(gl.muted.has(ben.me) and not says("From Ben") and says("Blocked players"), "blocked, it is not shown"); await fits("somebody blocked"); await push("Unblock"); ok(says("From Ben"), "and there again")
	# removed by somebody else, with a reward that was not collected and a raid that was won
	await push("Accept"); await till(func() -> bool: return gl.has(), "in"); ok(but("Mute for 24 hours") == null, "no buttons for what a member may not do"); var k: ClanServer.Clan = s.clans[st().id]; k.g.chest.n = 5; k.g.chest.took = {}; k.g.members[gl.link.me].week_points = 2; k.g.version += 1; s._touched(k); g.unseen = -1; var road := g.road.size()
	k.g._send([gl.link.me], {what = "quarter", n = 0, minutes = 5.0, at = s.now()}); k.g._send([gl.link.me], {what = "raid", n = 0, minutes = 60.0, at = s.now(), damage = {gl.link.me: 5.0}, hits = {gl.link.me: 1}, coins = 40, mats = 10}); k.g.act(ben.me, "remove", {who = gl.link.me}, s.now()); s._touched(k)
	await till(func() -> bool: return not gl.has() and g.road.size() == road + 1, "the win counts without the guild"); await wait(1.0); ok(not main.watching.is_empty() or main.over().kind == "lit" or g.unseen >= 0, "and is shown")
	if main.watching.is_empty(): main._show_raid(g.road[-1], false)        # a win waits while the game is minimised, and here it always counts as that
	for i in 100:
		if main.over().visible and main.over().kind == "lit": break
		if main.world.show_: main.world.show_.finish()
		await wait(0.1)
	ok(main.over().visible and main.over().kind == "lit", "to the card with what was won"); await wait(1.0); main.over().shut()
	for i in 40:
		if main.watching.is_empty(): break
		await wait(0.2)
	await wait(1.2); ok(main.watching.is_empty() and g.unseen == -1, "and closes"); if not main.panels.visible: main._go("company")
	await till(func() -> bool: return page().tab == "find" and says("Rewards from your last guild"), "the chest waits"); await fits("removed, with a reward"); await push("Collect"); ok(gl.waiting.is_empty(), "collected"); g.save(); await till(func() -> bool: return not s.players[gl.link.me].has("mail"), "and the server lets go of it")
	(page().body as GuildFind).look(); await till(func() -> bool: return says("You can join again in ") and but("Join") == null, "removed: it says when, and there is no button"); await fits("a guild that has removed you")
	k.g.barred.clear(); (page().body as GuildFind).link.found_at = -1e9; (page().body as GuildFind).look(); await wait(1.0); await till(func() -> bool: return but("Join") != null, "to be found again"); await push("Join"); await till(func() -> bool: return gl.has() and st().name == "Silver Oak" and home() != null, "and joins with one click")
	print("RESULT %d checks, %d failed" % [n, bad]); s.stop(); get_tree().quit(1 if bad else 0)
