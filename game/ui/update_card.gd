class_name UpdateCard extends Control
## On the title, while a new version comes in: how far it is, and a button for those who would rather play first.

var u := Updater.one
var w: Dictionary = Hud.words.update
var box: PanelContainer
var title := Kit.text("", 30, Pal.CREAM, "serif")
var line := Kit.text("", 16, Pal.CREAM)
var small := Kit.wrap("", 14, Pal.MUTED)
var bar := Control.new()
var yes: Button
var no: Button
var start: Start
var leaving := false
var opened := false                   # Android has been asked once by itself; after that only the button does


func setup(on: Start) -> void:
	start = on; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP; visible = false; z_index = 5
	var dark := ColorRect.new(); dark.color = Color(0.02, 0.03, 0.08, 0.72); dark.mouse_filter = MOUSE_FILTER_IGNORE; add_child(dark); dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var mid: Control
	if Phone.tall_:
		var dock := VBoxContainer.new(); dock.mouse_filter = MOUSE_FILTER_IGNORE; dock.alignment = BoxContainer.ALIGNMENT_END; mid = dock
	else:
		var cc := CenterContainer.new(); cc.mouse_filter = MOUSE_FILTER_IGNORE; mid = cc
	add_child(mid); mid.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box = PanelContainer.new(); var st: StyleBox = Panels.Backing.new(Pal.AREAS.settings, 18) if Phone.tall_ else Start.board()
	box.add_theme_stylebox_override("panel", st); box.custom_minimum_size.x = 0 if Phone.tall_ else 540
	if Phone.tall_: box.size_flags_horizontal = SIZE_EXPAND_FILL
	mid.add_child(box); var v := Kit.col(12); box.add_child(Kit.pad(v, 18 if Phone.tall_ else 28, 22, 18 if Phone.tall_ else 28, (22 + ceili(Phone.edge.w)) if Phone.tall_ else 24))
	if Phone.tall_: box.add_child(Panels.Grip.new())
	title.add_theme_font_size_override("font_size", 24 if Phone.tall_ else 30)
	v.add_child(title); line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(line); bar.custom_minimum_size.y = 16; bar.draw.connect(func() -> void: PageBits.bar(bar, Rect2(Vector2.ZERO, bar.size), u.share(), Pal.GOLD)); v.add_child(bar); v.add_child(small)
	var h := Kit.row(12); v.add_child(h)
	if not Phone.tall_: h.add_child(Kit.push())
	no = Kit.button("", "soft", 16); yes = Kit.button(w["get"], "go", 16)
	for b: Button in [no, yes]:
		b.custom_minimum_size = Vector2(0 if Phone.tall_ else 130, 52 if Phone.tall_ else 42)
		if Phone.tall_: b.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(no); h.add_child(yes)
	no.pressed.connect(func() -> void: u.later = true; hide()); yes.pressed.connect(func() -> void: u.go(); if u.state == Updater.STUCK and Updater.phone and not u.asks: u.later = true; hide())
	u.changed.connect(_look); _look()


## It only comes up over the title. Whoever is already making a character or playing is left alone.
func _look() -> void:
	if u.later or leaving: return
	var stuck := u.state == Updater.STUCK
	if u.state not in [Updater.LOADING, Updater.READY, Updater.STUCK]: visible = false; return
	if start.page != "title": u.later = true; visible = false; return
	if u.state == Updater.READY and Updater.phone: _give(); return
	var was := visible; visible = true; yes.visible = stuck; yes.text = w["get"]; bar.visible = not stuck; no.text = w.not_now if stuck else w.play; title.text = w.out if stuck else w.title; small.text = w.costs % roundi(float(u.news.size) / 1e6) if stuck and u.asks else w.stuck_phone if stuck and Updater.phone else w.stuck if stuck else w.how_phone if Updater.phone else w.how
	line.text = w.version % u.version; if not was: no.grab_focus.call_deferred()
	if u.state == Updater.READY: leaving = true; line.text = w.restart; no.visible = false; small.visible = false; bar.queue_redraw(); await get_tree().create_timer(0.9).timeout; if u.restart(): get_tree().quit() 
	if leaving and u.state == Updater.FAILED: leaving = false; visible = false


## Everything is there. Android asks before it installs, and the very first time it also wants a permission, which is explained before.
func _give() -> void:
	var ok: bool = Updater.allowed.call(); visible = true; bar.visible = false; yes.visible = true; yes.text = w.install; no.text = w.not_now; title.text = w.note % u.version; line.text = w.give if ok else w.allow; small.text = w.keeps; yes.grab_focus.call_deferred()
	if ok and not opened: opened = true; u.install.call_deferred()


func _process(_d: float) -> void:
	if not visible or u.state != Updater.LOADING: return
	var most := float(u.news.size) / 1e6; line.text = w.loading % [u.version, roundi(most * u.share()), roundi(most)]; bar.queue_redraw()
