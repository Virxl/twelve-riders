extends "res://dev/winhands.gd"
## Logging in, with a real mouse: godot --headless res://dev/accountclick.tscn -- --offscreen --save=user://accountclick.json [--phone --window=1600x720]
## With a screen it also writes a picture of each page: user://account_<page><tag>.png
var s: ClanServer; var dir := "user://accountclick"; var b: Account; var tag := ""
func _process(_d: float) -> void: if s: s.poll()
func w() -> Dictionary: return Hud.words.account
func snap(k: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await wait(0.5); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("user://account_%s%s.png" % [k, tag])
func till(f: Callable, what: String, sec := 10.0) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000)
	while not f.call() and Time.get_ticks_msec() < end: await wait(0.05)
	ok(f.call(), what)
func on() -> Node: return main.away_ if is_instance_valid(main.away_) else main.front if main.front else main
func all(k: String) -> Array: return on().find_children("*", k, true, false).filter(func(c: Control) -> bool: return c.is_visible_in_tree() and not c.is_queued_for_deletion())
func has(t: String) -> bool: return all("Label").any(func(l: Label) -> bool: return l.text.contains(t))
func but(t: String) -> Button: var a := all("Button").filter(func(x: Button) -> bool: return x.text == t); return a[-1] if not a.is_empty() else null
func push(t: String) -> void:
	var x := but(t); ok(x != null, "there is a button: " + t); if x == null: return
	ok(not x.disabled, "which can be pressed: " + t); await click(mid(x)); await wait(0.7)
func fill(i: int, t: String) -> void:
	var f: LineEdit = all("LineEdit")[i]; await click(mid(f)); f.select_all(); await write(t); ok(f.text == t, "typed: %s" % f.text)
## Everything is on the glass, and nothing is cut off.
func fits(k: String) -> void:
	await wait(0.3); var z: Vector2 = main.front.size if main.front else main.away_.size
	for c: Control in all("Button") + all("LineEdit") + all("Label"):
		var r := c.get_global_rect(); ok(r.position.x >= -1.0 and r.position.y >= -1.0 and r.end.x <= z.x + 1.0 and r.end.y <= z.y + 1.0, "%s: on the screen: %s %s of %s" % [k, c.get("text"), r, z])
		if c is Button and Phone.on: ok(r.size.y >= 41.5, "%s: large enough for a finger: %s %.0f" % [k, c.get("text"), r.size.y])
	var a := all("Button") + all("LineEdit")
	for i in a.size(): for j in i: if not is_instance_valid(main.front.over_ if main.front else null): ok(not a[i].get_global_rect().grow(-1).intersects(a[j].get_global_rect().grow(-1)), "%s: apart: %s, %s" % [k, a[i].get("text"), a[j].get("text")])
	await snap(k)
func scene() -> void: await settled(); main = get_tree().current_scene
func _ready() -> void:
	for x in OS.get_cmdline_user_args(): if x.begins_with("tag="): tag = x.trim_prefix("tag=")
	var base := "user://accountclick.json"; for i in 3: for e in ["", ".bak", ".moved", ".bak.moved"]: var f: String = Game.slot_path(base, i) + e; if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	if FileAccess.file_exists("user://accountclick_account.json"): DirAccess.remove_absolute("user://accountclick_account.json")
	var port := 19950 + randi() % 700; OnlineGuild.address = "ws://127.0.0.1:%d" % port; dir = ProjectSettings.globalize_path("user://accountclick_%d" % Time.get_ticks_usec()); s = ClanServer.new(); ok(s.start(port, dir), "the server")
	var g := Game.new(JSON.parse_string(FileAccess.get_file_as_string("res://content.json"))); g.path = base; g.reset(); g.made = true; g.me.name = "Wren"; g.rules.lv[0] = 12; g.save(); g.let_go()
	await get_tree().process_frame; main = load("res://main.tscn").instantiate(); get_parent().add_child(main); get_tree().current_scene = main; await wait(1.6)
	await signing(); await playing(); await settings_(); await twice(); await leaving(); print("RESULT %d checks, %d failed" % [n, bad]); print("DONE"); get_tree().quit(1 if bad else 0)


func signing() -> void:
	ok(but("Log in") != null and has("Wren"), "the title, not logged in"); await fits("title_out"); await push("Log in"); ok(has("Login name") and all("LineEdit").size() == 2 and all("LineEdit")[1].secret, "a name and a password"); ok(but("Log in").disabled, "nothing to send yet"); await fits("login")
	await fill(0, "Rowan"); await fill(1, "wrongpass1"); await push("Log in"); await till(func() -> bool: return has(w().why.wrong), "nobody has this name"); ok(all("LineEdit")[0].text == "Rowan" and all("LineEdit")[1].text == "", "the name stays, the password goes"); await fits("login_wrong")
	await push("Create account"); await fits("signup"); await push("Show"); await fill(1, "short"); ok(not all("LineEdit")[1].secret, "it can be looked at"); await push("Hide"); ok(all("LineEdit")[1].secret, "or not"); await push("Create account"); ok(has(w().why.pass_short), "too short"); await fits("signup_short"); await fill(1, "longenough1"); await push("Create account"); await till(func() -> bool: return main.front.page == "spare", "a recovery code"); await fits("code")
	await push(w().noted); await till(func() -> bool: return main.front.page == "bring", "the characters here"); ok(has("Wren"), "Wren is listed"); await fits("bring"); await push("Add to account"); await till(func() -> bool: return main.front.page == "title" and but("Rowan") != null, "back on the title"); await wait(0.8); ok(has("Wren") and has(w().linked), "Wren is there, and synced"); await fits("title_in")


func playing() -> void:
	await push("Play"); await till(func() -> bool: return main.front == null, "in the town"); await wait(0.8); var a := Account.one; ok(a.holding and a.game == main.game and main.game.me.name == "Wren" and Account.owns(main.game.path), "with the character of the account")
	b = Account.new(); b.plain = dir + "/phone/save.json"; DirAccess.make_dir_recursive_absolute(dir + "/phone"); add_child(b); var r := await b.enter("login", "rowan", "longenough1"); ok(r.ok, "the phone logs in"); main.game.act(); main.game.rules.lv[0] = 17
	r = await b.open(0); ok(r.how in ["ok", "newer"], "and opens Wren: " + r.how); ok(int(Account._read(b.path(0)).rules.lv[0]) == 17, "as the PC left them"); await till(func() -> bool: return is_instance_valid(main.away_), "the PC says so"); ok(has(w().elsewhere), "in words"); await fits("elsewhere"); var t: float = main.game.rules.life; await wait(0.5); ok(main.game.rules.life == t, "and stands still")
	var d := Account._read(b.path(0)); d.rules.lv[0] = 21; d.sync.mark = "phone-1"; d.sync.dirty = true; b._say({op = "put", slot = 0, base = int(d.sync.rev), mark = "phone-1", ver = Updater.now_(), data = JSON.stringify(Game.travels(d), "", true, true)}); await wait(0.5)
	b._say({op = "left", slot = 0}); await push("Play here"); await scene(); await till(func() -> bool: main = get_tree().current_scene; return main != null and main.game != null and not is_instance_valid(main.away_) and int(main.game.rules.lv[0]) == 21, "here again, with what the phone did"); await wait(0.6); ok(main.front == null and Account.one.holding, "in the town, not on the title")


func settings_() -> void:
	await click(mid(main.icons.settings)); await wait(0.4); await click(mid(find("Game"))); await wait(0.4); ok(box().find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Logged in as Rowan"), "the settings say who is logged in"); await snap("settings"); var x := find("Account"); ok(x != null, "a way to the account"); await click(mid(x)); await scene(); await till(func() -> bool: return main.front != null and main.front.page == "account", "the account"); await wait(0.6); await fits("account")
	await push("Change password"); ok(all("LineEdit").size() == 2, "the old and the new one"); await fits("password"); await fill(0, "notthis11"); await fill(1, "another22"); await push("Save new password"); await till(func() -> bool: return has(w().why.wrong_old), "the old one is wrong"); await fill(0, "longenough1"); await fill(1, "another22"); await push("Save new password"); await till(func() -> bool: return has(w().why.pass_changed), "changed"); await fits("changed"); await push("OK"); await till(func() -> bool: return b.user == "", "the phone is logged out: %s" % [[b.linked, b.wait - Account.now(), b.ended, b.tries, b.asking]])
	await push("Log out"); await till(func() -> bool: return main.front.page == "title" and but("Log in") != null, "logged out"); ok(not has("Wren"), "and Wren is not on this device now"); await push("Log in"); await push(w().links.recover); ok(all("LineEdit").size() == 3, "forgotten: name, code, new password"); await fits("recover"); await push("Back"); await fill(0, "rowan"); await fill(1, "another22"); await key(KEY_ENTER); await till(func() -> bool: return main.front.page == "title" and has("Wren"), "Enter logs in too"); await wait(0.5)


## The phone plays, saves and lets go.
func other(lv: int) -> void:
	var r := await b.open(0); ok(r.how in ["ok", "newer"], "the phone opens Wren: " + r.how); var d := Account._read(b.path(0)); d.rules.lv[0] = lv; var rev := s.accounts._rev("rowan", 0); b._say({op = "put", slot = 0, base = rev, mark = "phone-%d" % lv, ver = Updater.now_(), data = JSON.stringify(Game.travels(d), "", true, true)}); await wait(0.4); b._say({op = "left", slot = 0}); b.holding = false; await wait(0.3); ok(s.accounts._rev("rowan", 0) == rev + 1, "and saves")
func starts(t: String) -> String: var a := all("Button").filter(func(x: Button) -> bool: return x.text.begins_with(t)); return a[0].text if not a.is_empty() else t
## Played on both without a connection: it asks before you play.
func twice() -> void:
	var r := await b.enter("login", "rowan", "another22"); ok(r.ok, "the phone is in again"); await other(30); var p := Account.one.path(0); var d := Account._read(p); d.rules.lv[0] = 25; d.sync.dirty = true; d.sync.mark = "pc-only"; Account._put_file(p, JSON.stringify(d, "", true, true))
	await push("Play"); await till(func() -> bool: return has(w().two), "which one?"); await fits("two"); await push(starts("This device:")); await till(func() -> bool: return main.front == null, "in the town"); await wait(0.5); ok(int(main.game.rules.lv[0]) == 25, "with the one from here"); main._do("leave", null); await scene(); await till(func() -> bool: return main.front != null and main.front.page == "title", "the title"); await wait(0.6)


func leaving() -> void:
	# without a connection the copy here can be played, and nobody is made or deleted
	s.stop(); s.tcp.stop(); await till(func() -> bool: return not Account.one.linked, "the server is gone"); await wait(0.3); ok(has(w().unlinked), "it says so"); await push("Create" if not Phone.tall_ else "New character"); ok(has(w().why.no_connection), "a new one needs the server"); await fits("no_connection"); await push("OK"); await push("Play"); await till(func() -> bool: return main.front == null, "but Wren can be played", 16.0); ok(int(main.game.rules.lv[0]) == 25, "as they were"); main.game.act(); main.game.rules.lv[0] = 26; main.game.save()
	s = ClanServer.new(); ok(s.start(int(OnlineGuild.address.get_slice(":", 2)), dir), "the server is back"); Account.one.wait = INF; b.wait = 0.0; await till(func() -> bool: return b.linked, "the phone is first"); await other(33); Account.one.wait = 0.0; await till(func() -> bool: return is_instance_valid(main.away_) and has(w().two), "both have played: it asks in the town, too"); await fits("two_town"); await push(starts("Other device:")); await scene(); await till(func() -> bool: main = get_tree().current_scene; return main.game != null and int(main.game.rules.lv[0]) == 33 and Account.one.holding, "the other one goes on"); main._do("account", null); await scene(); await till(func() -> bool: return main.front != null and main.front.page == "account", "the account"); await wait(0.6)
	await push("Delete account"); await fits("delete"); await fill(0, "another22"); await push("Delete account"); await wait(0.2); await fits("really"); ok(s.accounts.all.size() == 1, "it asks once more"); await push("Cancel"); await wait(0.2); ok(s.accounts.all.size() == 1 and but("Delete account") != null, "and can be cancelled"); await push("Delete account"); await wait(0.2); await push("Yes, delete everything"); await till(func() -> bool: return main.front.page == "title" and but("Log in") != null, "deleted"); await wait(0.4); ok(not has("Wren") and s.accounts.all.is_empty() and s.players.values().all(func(p: Dictionary) -> bool: return not p.has("account")), "with everything in it")
