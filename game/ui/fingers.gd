class_name Fingers extends Node
## Fingers instead of a mouse. Everything that is different about touching stands here, so that no page has to know about it:
## a small button takes a finger that comes down beside it, dragging scrolls any list and then presses nothing, holding a finger still shows the tip of what is under it,
## nothing stays lit after a tap, more than one finger can click, and the page makes room for the keyboard.
## Godot turns the first finger into a mouse. The events of that mouse come through here first and are changed or kept back.

const SIZE := 53.0                   # what can be tapped takes a finger on at least this many units, about 44 dp
const SLOP := 12.0                   # this far a finger may slip and it is still a tap
const HOLD := 0.4
const OUT := Vector2(-9999, -9999)
static var one: Fingers

var main: Control
var state := ""                      # "": no finger. down, drag (scrolls), tip, town (on the picture), sheet (pulls a sheet up or down), free (a slider, a text), gone (this touch does nothing)
var from := Vector2.ZERO             # where the finger came down
var off := Vector2.ZERO              # and how far from there the button is that it means
var on: Control                      # what is under it
var held := 0.0
var bar: ScrollBar                   # of the list that is being dragged
var pos := 0.0
var axis := 1                        # 0: the list goes sideways
var speed := 0.0
var last := 0
var tip: Control
var sheet: Panels                    # what is being pulled
var mouse := -1                      # the finger that Godot makes a mouse of
var others := {}                     # and the rest
var own := false                     # an event from here, which nobody has to change
var up := 0.0                        # how far everything is pushed up for the keyboard


static func begin(m: Control) -> void:
	if not Phone.on: return
	if not is_instance_valid(one): one = Fingers.new(); one.name = "Fingers"; m.get_tree().root.add_child.call_deferred(one)        # beside the game, after it: so it hears of every touch first
	one.main = m; one._stop(); one.state = ""; one.off = Vector2.ZERO


# ---- what is under a finger

## The control that would get a click here, as Godot looks for it.
static func pick(n: Node, at: Vector2) -> Control:
	if n is CanvasItem and not (n as CanvasItem).visible: return null
	var c := n as Control; if c and c.clip_contents and not _has(c, at): return null
	for i in range(n.get_child_count() - 1, -1, -1): var x := pick(n.get_child(i), at); if x: return x
	return c if c and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and _has(c, at) else null
static func _has(c: Control, at: Vector2) -> bool: return Rect2(Vector2.ZERO, c.size).has_point(c.get_global_transform().affine_inverse() * at)
static func taps(c: Node) -> bool: return (c is BaseButton and not (c as BaseButton).disabled or c is LineEdit or c is Slider) and (c as Control).is_visible_in_tree() and (c as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE
## The part of it that is not cut off by a list or a page.
static func seen(c: Control) -> Rect2:
	var r := c.get_global_rect(); var p := c.get_parent()
	while p:
		if p is Control and ((p as Control).clip_contents or p is ScrollContainer): r = r.intersection((p as Control).get_global_rect())
		p = p.get_parent()
	return r
## Where a finger may come down for it.
static func area(c: Control) -> Rect2: var r := seen(c); return r.grow_individual(maxf(0.0, SIZE - r.size.x) / 2, maxf(0.0, SIZE - r.size.y) / 2, maxf(0.0, SIZE - r.size.x) / 2, maxf(0.0, SIZE - r.size.y) / 2)
## What a finger here means, and the nearest point on it. The nearest button wins, so two never want the same place.
func meant(at: Vector2) -> Array:
	var c := pick(main, at); var x: Node = c
	while x and x != main:
		if x is BaseButton or x is LineEdit or x is Slider: return [x, at]
		x = x.get_parent()
	var best: Control = null; var near := 1e9; var spot := at
	for b: Control in main.find_children("*", "Control", true, false).filter(taps):
		if not area(b).has_point(at): continue
		var r := seen(b).grow(-1.5); if r.size.x < 4.0 or r.size.y < 4.0: continue
		var q := at.clamp(r.position, r.end); var far := q.distance_to(at); if far < near and _is(pick(main, q), b): best = b; near = far; spot = q
	return [best if best else c, spot]
static func _is(c: Node, b: Node) -> bool: return c != null and (c == b or b.is_ancestor_of(c))
## The list it lies in, if there is more of it than fits.
static func list(c: Node) -> ScrollBar:
	while c:
		if c is ScrollContainer or c is RichTextLabel: var v: ScrollBar = c.get_v_scroll_bar(); if v and v.max_value > v.page + 1.0: return v
		c = c.get_parent()
	return null


## The row it lies in that can be pulled sideways.
static func across(c: Node) -> ScrollBar:
	while c:
		if c is ScrollContainer and (c as ScrollContainer).horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED: var v := (c as ScrollContainer).get_h_scroll_bar(); if v.max_value > v.page + 1.0: return v
		c = c.get_parent()
	return null


# ---- the finger that is a mouse

func _input(e: InputEvent) -> void:
	if not is_instance_valid(main) or not main.is_inside_tree(): return
	if own: return
	if e is InputEventScreenTouch: _touch(e); main.last_input = Time.get_ticks_msec(); get_viewport().set_input_as_handled(); return
	if e is InputEventScreenDrag: get_viewport().set_input_as_handled(); return
	main.last_input = Time.get_ticks_msec()
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: _down(e)
		else: _up(e)
	elif e is InputEventMouseMotion and state != "": _move(e)
func _keep() -> void: get_viewport().set_input_as_handled()
func _put(e: InputEventMouse, at: Vector2) -> void: e.position = at; e.global_position = at; e.device = 0        # buttons do not listen to a mouse that Godot made of a finger, so it says it is a real one


## A button only answers to a mouse that is over it. So when the finger is beside it, the mouse goes there first, and then a new event takes the place of this one.
func _aim(e: InputEventMouseButton, at: Vector2) -> void:
	if off == Vector2.ZERO: _put(e, at); return
	var v := InputEventMouseMotion.new(); _put(v, at); var b: InputEventMouseButton = e.duplicate(); _put(b, at); own = true; get_viewport().push_input(v, true); get_viewport().push_input(b, true); own = false; _keep()


func _down(e: InputEventMouseButton) -> void:
	from = e.position; off = Vector2.ZERO; held = 0.0; on = null; _untip(); var ran: bool = absf(speed) > 60.0 and is_instance_valid(bar) and (bar.get_parent() as Control).get_global_rect().has_point(from); _stop(); state = "down"; last = Time.get_ticks_msec()
	if ran: state = "gone"; _keep(); return        # a finger on a list that is still running only stops it
	var q := meant(from); on = q[0]; off = q[1] - from
	var f := get_viewport().gui_get_focus_owner(); if f is LineEdit and f != on: f.release_focus()        # the keyboard goes
	if on == null and _town() and not _chest(from): state = "town"; _keep(); return
	bar = list(on) if not on is Slider and not on is LineEdit else null
	if on is ScrollBar: _keep(); return
	_aim(e, from + off)


func _move(e: InputEventMouseMotion) -> void:
	var at := e.position; if state in ["gone", "tip"]: _keep(); return
	if state in ["down", "town"] and at.distance_to(from) > SLOP:
		sheet = main.pulls(from, at - from, bar) if Phone.tall_ and state == "down" and not on is Slider and not on is LineEdit else null
		var row := across(on) if state == "down" and absf(at.x - from.x) > absf(at.y - from.y) and not on is Slider and not on is LineEdit else null
		if state == "town": state = "gone"
		elif row: state = "drag"; axis = 0; bar = row; pos = row.value; speed = 0.0; _let_go()
		elif sheet: state = "sheet"; speed = 0.0; last = Time.get_ticks_msec(); _let_go(); _untip(); main.pull(sheet, at.y - from.y); _keep(); return
		elif bar and is_instance_valid(bar):
			state = "drag"; axis = 1; pos = bar.value; speed = 0.0; _let_go(); if bar.get_parent() is ShopBits.Roll: bar.get_parent().go(pos, false)
		else: state = "free"
	if state == "sheet":
		if not is_instance_valid(sheet) or not sheet.visible: state = "gone"; _keep(); return
		var t := Time.get_ticks_msec(); main.pull(sheet, e.relative.y); speed = lerpf(speed, e.relative.y * 1000.0 / maxf(4.0, t - last), 0.4); last = t; _keep(); return
	if state == "drag":
		if not is_instance_valid(bar): state = "gone"; _keep(); return
		var t := Time.get_ticks_msec(); pos = clampf(pos - e.relative[axis], 0.0, bar.max_value - bar.page); bar.value = pos; speed = lerpf(speed, -e.relative[axis] * 1000.0 / maxf(4.0, t - last), 0.4); last = t; _keep(); return
	if state == "town": _keep(); return
	_put(e, at + off)


func _up(e: InputEventMouseButton) -> void:
	var was := state; state = ""; _untip()
	match was:
		"town": _keep(); if e.position.distance_to(from) <= SLOP and _town(): main.game.touch(); main._click_window(from)
		"drag": _put(e, OUT); if Time.get_ticks_msec() - last > 80: speed = 0.0        # it stood still before it left
		"sheet":
			_put(e, OUT); var fast := speed if Time.get_ticks_msec() - last < 90 else 0.0; speed = 0.0        # that was the sheet's: the list under it does not run on with it
			if is_instance_valid(sheet) and sheet.visible: main.pulled(sheet, fast)
		"gone", "tip": _put(e, OUT); speed = 0.0
		_: _aim(e, e.position + off); speed = 0.0
	_cool.call_deferred()


## Nothing stays lit: the mouse goes out of the window until the next touch.
func _cool() -> void:
	if state != "": return
	var v := InputEventMouseMotion.new(); v.position = OUT; v.global_position = OUT; v.device = InputEvent.DEVICE_ID_EMULATION; Input.parse_input_event(v)
## The button under the finger is not meant any more.
func _let_go() -> void:
	if not is_instance_valid(on): return
	on.notification(Control.NOTIFICATION_SCROLL_BEGIN); if _repeats(on): on.set("held", -1.0)
## Some buttons go on while they are held. Those have no tip on a phone.
static func _repeats(c: Control) -> bool: return c is RaidBits.Held or c is GuildHall.Give or c is Kit.Pill
func _stop() -> void: speed = 0.0; bar = null


# ---- the town

func _town() -> bool: return main.big and main.inside and main.front == null and main.watching.is_empty()
func _chest(at: Vector2) -> bool: return main._under(main._to_world(at), false).get("what", "") == "stone"


# ---- more fingers: each one that comes down on the chest is a click, and a second one can press a button

func _touch(e: InputEventScreenTouch) -> void:
	if e.pressed and mouse < 0: mouse = e.index; return
	if e.index == mouse: if not e.pressed: mouse = -1; return
	if e.pressed:
		var b: Control = meant(e.position)[0]; others[e.index] = [b, e.position]
		if main.big and main.inside and main.front == null and b == null:
			if not main.watching.is_empty(): main._grab(e.position)
			elif _chest(e.position): main._gather()
		elif b is Hud.Tap: main._gather()
	elif others.has(e.index):
		var q: Array = others[e.index]; others.erase(e.index); var b: Variant = q[0]
		if is_instance_valid(b) and b is BaseButton and not b is Hud.Tap and taps(b) and not (b as BaseButton).toggle_mode and e.position.distance_to(q[1]) <= SLOP and _is(meant(e.position)[0], b): (b as BaseButton).pressed.emit()


# ---- each frame

func _process(d: float) -> void:
	if not is_instance_valid(main) or not main.is_inside_tree(): return
	if state in ["down", "town"]:
		held += minf(d, 0.15); if held >= HOLD and tip == null: _hold()
	elif state == "" and absf(speed) > 8.0 and is_instance_valid(bar): pos = clampf(pos + speed * d, 0.0, bar.max_value - bar.page); bar.value = pos; speed *= exp(-d * 3.6); if pos <= 0.0 or pos >= bar.max_value - bar.page: speed = 0.0
	_room(d)


# ---- the tip

func _hold() -> void:
	held = -1e9; var s := ""; var box: Object = null; var c := on
	if state == "town": s = main._under(main._to_world(from), true).get("say", "")
	while c and s == "":
		s = c.get_tooltip(c.get_global_transform().affine_inverse() * (from + off)); if _repeats(c) or c is Slider or c is LineEdit: return
		if s != "" and c.has_method("_make_custom_tooltip"): box = c.call("_make_custom_tooltip", s)
		if c.mouse_filter == Control.MOUSE_FILTER_STOP: break
		c = c.get_parent_control()
	if s == "": return
	_let_go(); state = "tip"; show_tip(s, box as Control)
## Above the finger, or below where there is no room above.
func show_tip(s: String, box: Control = null) -> void:
	_untip(); var p := PanelContainer.new(); p.theme = main.theme; p.add_theme_stylebox_override("panel", main.theme.get_stylebox("panel", "TooltipPanel")); p.z_index = 100; tip = p; var most := minf(440.0, main.W * 0.5)
	if box == null:
		var l := Kit.text(s, 15); if l.get_minimum_size().x > most: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = most
		box = l
	p.add_child(box); PageBits.through(p); main.add_child(p); p.reset_size(); _place_tip(); p.minimum_size_changed.connect(func() -> void: if is_instance_valid(p): p.reset_size(); _place_tip(), CONNECT_DEFERRED)
func _place_tip() -> void:
	if not is_instance_valid(tip): return
	var e := Phone.edge; var z := tip.size; var t: float = main._tall(); var y := from.y - z.y - 34.0; var x := from.x - z.x / 2
	if y < 4.0: y = minf(from.y + 44.0, t - z.y - 4.0); if y < from.y + 30.0: y = clampf(from.y - z.y / 2, 4.0, maxf(4.0, t - z.y - 4.0)); x = from.x - z.x - 50.0 if from.x > main.W / 2 else from.x + 50.0        # beside it
	tip.position = Vector2(clampf(x, e.x + 4.0, maxf(e.x + 4.0, main.W - e.z - z.x - 4.0)), y).round()
func _untip() -> void:
	if is_instance_valid(tip): tip.queue_free()
	tip = null


# ---- the keyboard

## Everything moves up until the line you write in is above it.
func _room(d: float) -> void:
	var f := get_viewport().gui_get_focus_owner(); var to := 0.0
	if f is LineEdit and f.is_visible_in_tree():
		var tall: float = float(Phone.keys if Phone.keys > 0 else DisplayServer.virtual_keyboard_get_height()) / main.K
		if tall > 0.0: var r: Rect2 = f.get_global_rect(); to = clampf(r.end.y + 12.0 - (main._tall() - tall), 0.0, maxf(0.0, r.position.y - 4.0))
	if absf(to - up) < 0.5 and up == to: return
	up = to if absf(to - up) < 1.0 else lerpf(up, to, 1.0 - exp(-d * 18.0)); get_viewport().global_canvas_transform = Transform2D(0.0, Vector2(0.0, -up))
