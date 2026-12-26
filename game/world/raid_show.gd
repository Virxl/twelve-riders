class_name RaidShow extends Node2D
## The end of a raid, in less than half a minute: the guild walks in once more, brings the weakened boss down, and shares the gold.
## It runs on a clock of its own, so that it can be hurried, slowed down for the big blows, and stepped by a test. All of it is freed at the end; the people of the town only wait out of sight.

const RANGER := 0
const MAGE := 1
const KNIGHT := 2
const BIG := 13.6                       # the blow in the middle: the music has its high point here
const LAST := 19.6                      # and the last one
const START := 0.30                     # its health when this begins: the rest is gone already
const CAP := [[0.0, 1.0], [4.6, 1.0], [6.4, 0.88], [9.0, 0.76], [12.6, 0.60], [13.7, 0.40], [16.0, 0.32], [18.6, 0.14], [LAST, 0.0]]        # how much of that the boss has left at least

class Actor:
	var p: Person; var z := 1.0; var role := 0; var pose := "stand"; var path: Array[Vector2] = []; var speed := 120.0; var then := Callable(); var n := 0; var home := Vector2.ZERO; var busy := false; var hop := 0.0; var web := 0.0; var push: Tween

var words: Dictionary = Phone.read("res://world/raid_show.json")
var w: World
var info := {}; var shape := ""; var week := 0
var m := 1.0                             # sizes, 1 in the full window
var deep := 1.0                          # how deep the road is
var door := Vector2.ZERO                 # the middle of the boss: where blows land and the gold comes from
var edge := 0.0                          # how far it reaches towards the guild
var close_up := 1.6                      # how near the camera can go with all of the boss in the picture
var clock := 0.0
var rush := 1.0                          # how much faster than life; 0 stops it
var held := 0.0                          # a big blow takes longer: how much of that is left
var going := false
var plan: Array = []                     # [when, what], in order
var tweens: Array[Tween] = []
var gang: Array[Actor] = []
var me: Actor
var beast: Monster
var hp := START
var bags: Array[Stuff.MoneyBag] = []
var bags_left := 0
var cam := Vector3(0, 0, 1)
var cam_v := Vector3.ZERO
var aim := Vector3(0, 0, 1)
var soft := 0.5
var track := Callable()
var steps := 0.0
var jet := 0.0                           # it breathes: how long still
var rays: Rays
var glow: Sprite2D
var bar: Bar
var shots := Shots.new()
var back := Stuff.new(); var front := Stuff.new(); var cast := Node2D.new(); var bag_layer := Node2D.new(); var over := Node2D.new()
var flash := Flash.new()
var far_riders: Array = []               # nobody any more


func begin(world: World, target: Dictionary, n: int, _was_star: int, bags_: int) -> void:
	w = world; info = target; m = w.ps / 1.6; deep = 1.0 if w is Vista else 0.36; shape = info.silhouette; week = n; bags_left = bags_; back.m = m; front.m = m; shots.m = m; shots.show_ = self; going = true
	w.tower.show_state(shape, 0.0, 10, false, week); w.tower.led = true; beast = w.tower.beast; beast.moves = w.motion; beast.weak = 1.0 - START; var at := Vector2(w.tower_x, w.base); door = at + w.tower.mouth() * w.ts; edge = at.x + w.tower.span().x * w.ts; close_up = clampf(w.middle().y * 1.04 / (w.tower.top() * w.ts + 90.0), 1.20, 1.75)
	rays = Rays.new(); rays.position = door; rays.scale = Vector2.ONE * m; add_child(rays); glow = Pal.glow(door, 430.0 * m, Color("ffd27a"), 0.0); add_child(glow); add_child(back); cast.y_sort_enabled = true; add_child(cast); add_child(shots); add_child(front); add_child(bag_layer); add_child(flash); bar = Bar.new(); bar.name_ = info.tower; bar.modulate.a = 0.0; add_child(bar); add_child(over)
	cam = Vector3(w.middle().x, w.middle().y, 1.0); aim = cam; _gang(); w.cue.emit("raid"); _place_bar()
	if w.motion: _play()
	else: _still()
func _exit_tree() -> void: if w and is_instance_valid(w.tower): w.tower.led = false


# ---- the clock

func at_(t: float, f: Callable) -> void:
	var i := plan.size(); while i > 0 and plan[i - 1][0] > t: i -= 1
	plan.insert(i, [t, f])
func after(s: float, f: Callable) -> void: at_(clock + s, f)
func tween() -> Tween: var t := create_tween(); t.pause(); tweens.append(t); return t
func _process(d: float) -> void: advance(d * rush)
func advance(d: float) -> void:
	if held > 0.0: held -= d; d *= lerpf(1.0, 0.30, clampf(held / 0.5, 0.0, 1.0))
	while d > 0.0: var s := minf(d, 0.04); d -= s; _step(s)
## Straight to the end.
func finish() -> void: while going: advance(0.04)


func _step(d: float) -> void:
	clock += d
	while not plan.is_empty() and plan[0][0] <= clock: (plan.pop_front()[1] as Callable).call()
	for t: Tween in tweens.duplicate(): if not t.custom_step(d): tweens.erase(t)
	var live := w.motion; var walking := 0
	for a: Actor in gang:
		if live or not a.path.is_empty(): _move(a, d)
		if not a.path.is_empty(): walking += 1; if randf() < d * 5.0: back.dust(a.p.position, Vector2(-14, -12) * m, 5.0, 0.6)
	steps -= d; if walking > 2 and steps <= 0.0: steps = 0.19; w.cue.emit("hoof")
	if live: beast.step(d)
	if jet > 0.0: jet -= d; _breathe(d)
	back.step(d); front.step(d); shots.step(d); rays.step(d); flash.step(d); bar.step(d, hp)
	for b: Stuff.MoneyBag in bags.duplicate():
		b.step(d); if b.age >= b.life and not b.taken: bags.erase(b); b.queue_free()
	if track.is_valid(): aim = track.call()
	if live and going: _camera(d)
	_place_bar()


## Follows its aim without a jerk.
func _camera(d: float) -> void:
	var to := aim if not _slim() else _fit(aim); var o := 2.0 / soft; var x := o * d; var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x); var off := cam - to; var q := (cam_v + off * o) * d; cam_v = (cam_v - q * o) * e; cam = to + (off + q) * e; w.look(Vector2(cam.x, cam.y), cam.z)
func look(x: float, y: float, z: float, time := 0.5) -> void: track = Callable(); aim = Vector3(x, y, z); soft = time


## The health bar stays at the top of the picture, wherever the camera goes.
func _place_bar() -> void:
	if _slim(): var u := _unit(); var wide := _wide(); var k := minf(1.1, (wide - 36.0) / (Bar.WIDE + 30.0)); bar.scale = Vector2.ONE * k * u; bar.position = (w as Vista).lens.position + Vector2(wide / 2.0, Phone.edge.y + 40.0 * k) * u; return        # as wide as the glass, below the camera hole
	if w is Vista: var r: Rect2 = (w as Vista).lens; var k: float = r.size.y / (w as Vista).frame.size.y; bar.scale = Vector2.ONE * k * (w as Vista).frame.size.y / 720.0; bar.position = r.position + Vector2(r.size.x * 0.5, r.size.y * 0.052)
	else: bar.scale = Vector2.ONE * 0.5; bar.position = Vector2(w.tower_x - 330.0, 16.0)


# ---- who is there

## Knights in front, mages behind them, rangers at the back.
func _gang() -> void:
	var rows := [[], [], []]
	for i in w.gang.size():
		var q: Dictionary = w.gang[i]; var a := Actor.new(); a.n = i; a.role = clampi(int(q.get("role", KNIGHT)), 0, 2) if int(q.get("role", -1)) >= 0 else KNIGHT; a.z = w.ps * (0.95 + 0.10 * Pal.hash1(i * 5.7))
		a.p = Person.new().setup(q.name, q.cloak, q.flame, i, q.get("look", {})); a.p.lamp.visible = false; a.p.scale = Vector2(a.z, a.z); cast.add_child(a.p); gang.append(a); rows[a.role].append(a); _arm(a, true)
	me = gang[0]; _line_up(rows)
func _line_up(rows: Array) -> void:
	var x := 20.0; var i := 0
	for r: int in [KNIGHT, MAGE, RANGER]:
		for a: Actor in rows[r]: a.home = Vector2(edge - x * m, w.ground + [22.0, 7.0, 15.0][i % 3] * deep); x += [31.0, 34.0, 33.0][r]; i += 1
		if not rows[r].is_empty(): x += 26.0
	if not _slim(): return
	var back_ := edge; for a in gang: back_ = minf(back_, a.home.x)
	var f := (w as Vista).frame; var room := (f.size.x - (_right() - edge) if w.motion else edge - f.position.x) - ASIDE * m; var k := minf(1.0, (room - 20.0 * m) / maxf(1.0, edge - 20.0 * m - back_))        # many people stand closer together, so that none is outside
	for a in gang: a.home.x = edge - 20.0 * m - (edge - 20.0 * m - a.home.x) * k


# ---- on a phone held upright

const ASIDE := 56.0                      # so much is left free beside the last of them
## The glass is narrow, and high enough for anything. So the camera shows what matters now from side to side, whatever the scene asks for.
func _slim() -> bool: return Phone.tall_ and w is Vista
func _wide() -> float: var g := get_window(); return g.size.x / g.content_scale_factor
## How much of the world one unit on the glass is.
func _unit() -> float: return (w as Vista).lens.size.x / _wide()
func _right() -> float: return w.tower_x + w.tower.span().y * w.ts + 46.0
func _x(a: Actor) -> float: return a.home.x if a.path.is_empty() else a.p.position.x
## What has to be in the picture, from left to right: first the guild, then the boss, then both, and from the big blow on every place where a bag can lie.
func _needs() -> Vector2:
	var r := Vector2(edge - 20.0 * m, _right())
	if clock >= 1.9 and clock < 3.9: return r
	if clock < 1.9: r = Vector2(INF, -INF)
	for a in gang: r = Vector2(minf(r.x, _x(a) - ASIDE * m), maxf(r.y, _x(a) + ASIDE * m))
	return r if clock < 11.9 else Vector2(minf(r.x, edge - 262.0 * m), maxf(r.y, edge + 282.0 * m))
func _fit(a: Vector3) -> Vector3:
	if a.z <= 1.0005: return a        # all of it, at the end
	var f := (w as Vista).frame.size; var r := _needs(); var z := clampf(minf(minf(f.x / (r.y - r.x), a.z * 1.15), f.y / (w.tower.top() * w.ts + 240.0)), 1.001, 1.9); var half := f.x / z / 2.0
	return Vector3((r.x + r.y) / 2.0 if r.y - r.x >= half * 2.0 else clampf(a.x, r.y - half, r.x + half), a.y, z)
## The phone was turned: the same moment on the new glass. Nothing that counts changes.
func turned() -> void:
	if clock < LAST + 2.2:
		var was: Array = gang.map(func(a: Actor) -> float: return a.home.x); var rows := [[], [], []]; for a in gang: rows[a.role].append(a)
		var mine := me.home; _line_up(rows); if clock > 18.0: me.home = mine        # the last blow is on its way
		for i in gang.size():
			var a := gang[i]; if a.busy: continue
			if a.push and a.path.is_empty(): a.push.kill(); a.push = null; a.p.position.x = a.home.x; continue
			a.p.position.x += a.home.x - was[i]; if not a.path.is_empty(): a.path[-1].x += a.home.x - was[i]
	if not w.motion:
		for b in bags: if b.has_meta("place"): b.position = _lies(b.get_meta("place")); b.foot = b.position.y
	if track.is_valid(): aim = track.call()
	cam = Vector3(w.middle().x, w.middle().y, 1.0) if not w.motion or not going or aim.z <= 1.0005 else _fit(aim) if _slim() else aim
	cam_v = Vector3.ZERO; if aim.z <= 1.0005: aim = cam
	w.look(Vector2(cam.x, cam.y), cam.z); _clear_view(); _place_bar()
## The large tree at the side would stand in front of the last bag.
func _clear_view() -> void: if _slim(): (w as Vista).near.trees.visible = false


## What they fight with. A sword or a bow only if Person knows how to draw it.
func _arm(a: Actor, on: bool) -> void: a.p.hold(["bow", "staff", "shield"][a.role] if on and a.p.has_method("armed") else "arm")


func _move(a: Actor, d: float) -> void:
	if a.web > 0.0: a.web -= d
	if a.path.is_empty():
		if not a.busy: a.p.position.y = a.home.y - (absf(sin(a.p.t * 5.5)) * 6.0 * m if a.pose == "cheer" else 0.0) - a.hop
		a.p.pose(a.pose, d); return
	var to := a.path[0]; var v := to - a.p.position; var far := a.speed * m * d
	if v.length() > far: a.p.position += v.normalized() * far
	else:
		a.p.position = to; a.path.pop_front()
		if a.path.is_empty(): a.home.y = to.y; var f := a.then; a.then = Callable(); if f.is_valid(): f.call()
	if absf(v.x) > 1.0: a.p.scale.x = a.z * signf(v.x)
	a.p.pose("run", d)


func walk(a: Actor, to: Array[Vector2], speed: float, then := Callable()) -> void: a.path = to; a.speed = speed; a.then = then
func face(a: Actor, way: float) -> void: a.p.scale.x = absf(a.p.scale.x) * way
func shout(s: String, who: Node2D, up: float, long := 1.2) -> void:
	var b := Shout.new(); b.s = s; b.who = who; b.up = up * m; b.k = m if not _slim() else maxf(m, 1.25 * _unit()); over.add_child(b); b.place(self); var t := tween(); b.scale = Vector2.ZERO; t.tween_property(b, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_interval(long); t.tween_property(b, "modulate:a", 0.0, 0.2); t.tween_callback(b.queue_free)
func part(i: int, line := "") -> void: w.scene_line.emit(words.parts[i], line)
## A sound by its new name, or an older one while the new one is not there.
func cue(k: String, or_: String) -> void: w.cue.emit(k if k in Sound.KINDS else or_)
func spot(p: Vector2) -> Vector2: return w.tower.position + p * w.tower.scale


# ---- blows

## Everybody strikes once: a sword, an arrow, a bolt of light.
func volley(t: float) -> void:
	for i in gang.size(): at_(t + 0.13 * ((i * 5) % 7), attack.bind(gang[i], 0))
func attack(a: Actor, strong: int) -> void:
	if a.web > 0.0 or a.busy or not a.path.is_empty() or hp <= 0.0: return
	a.pose = ["shoot", "cast", "strike"][a.role]; if a.p.has_method("swing"): a.p.call("swing")
	after(0.55, _release.bind(a, strong)); after(1.05, func() -> void: if a.pose in ["shoot", "cast", "strike"]: a.pose = "stand")
func _release(a: Actor, strong: int) -> void:
	if hp <= 0.0: return
	var goal := door + Vector2(randf_range(-22, 26), randf_range(-34, 26)) * m; var from := a.p.position + Vector2(13, -24) * a.z
	match a.role:
		RANGER: shots.add("arrow", from, goal, 0.34, Color("f3e6c4"), 1.0 + strong); cue("arrow", "page")
		MAGE: shots.add("bolt", a.p.position + Vector2(12, -40) * a.z, goal, 0.42, _light(a), 1.0 + strong * 0.9); cue("spell", "flame")
		_:
			var x := Vector2(edge + 30.0 * m, a.p.position.y - 40.0 * m); front.slash(Vector2(minf(a.p.position.x + 40.0 * m, x.x), x.y), 24.0 * m, Color("ffffff")); hit(x); cue("strike", "stone")
func _light(a: Actor) -> Color: return [Color("7fd4ff"), Color("c79bff"), Color("ffe08a"), Color("8dffc4")][a.n % 4]


## Something reached the boss.
func hit(at: Vector2, strong := 0.0, c := Color("fff0b0")) -> void:
	if hp <= 0.0: return
	hp = minf(hp, _cap()); beast.weak = 1.0 - hp
	beast.power = 0.35 + strong * 0.65
	if beast.act in ["", "hurt"]: beast.do("hurt")
	for i in 9 + int(strong * 14.0): front.add("spark", at, Vector2.from_angle(randf_range(-PI * 1.2, PI * 0.2)) * randf_range(90, 300 + 260 * strong) * m, randf_range(0.2, 0.5), c, randf_range(1.4, 2.6), 1, 420.0 * m)
	front.add("burst", at, Vector2.ZERO, 0.16, c, 10.0 * m, (25.0 + 26.0 * strong) * m).rot = randf() * TAU
func _cap() -> float:
	for i in range(1, CAP.size()): if clock < CAP[i][0]: return START * lerpf(CAP[i - 1][1], CAP[i][1], inverse_lerp(CAP[i - 1][0], CAP[i][0], clock))
	return 0.0


func guard(on: bool) -> void: for a in gang: if a.role == KNIGHT and not a.busy: a.pose = "block" if on else "stand"
## They are pushed back, the knights least, and step up again.
func shove(far: float) -> void:
	for a in gang:
		if a.busy or not a.path.is_empty(): continue
		var x := a.home.x - far * m * (0.7 if a.role == KNIGHT else 0.35) * (0.7 + 0.6 * Pal.hash1(a.n * 2.3)); if "kick" in a.p: a.p.kick = 1.0
		var t := tween(); a.push = t; t.tween_property(a.p, "position:x", x, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); t.tween_interval(0.35); t.tween_property(a.p, "position:x", a.home.x, 0.5)
		for i in 3: front.dust(a.p.position, Vector2(randf_range(10, 60), randf_range(-20, -4)) * m, 7.0, 0.6)
func shake(a: float) -> void: w.shake = a if w is Vista else a * 0.4


## The boss strikes with what it has in its hand, or bites.
func strike() -> void:
	beast.do("strike"); guard(true); cue("roar", "wood")
	after(Monster.BLOW, func() -> void:
		var at := spot(beast.fist()); at = Vector2(clampf(at.x, edge - 30.0 * m, edge + 60.0 * m), w.ground + 8.0 * deep); shake(8.0); cue("blast", "blast"); shove(26.0); front.slash(spot(beast.fist()), 60.0 * m, Color("ffe6c0"))
		for i in 18: var q := 1.0 if i % 3 == 0 else -1.0; front.dust(at + Vector2(randf_range(-20, 20), randf_range(-4, 8)) * m, Vector2(q * randf_range(60, 330), randf_range(-60, -4)) * m, randf_range(10, 20), 1.0)
		for i in 9: front.add("rock", at, Vector2(randf_range(-190, 90), randf_range(-330, -120)) * m, randf_range(0.8, 1.3), Color("8b8372").darkened(0.3 * randf()), randf_range(1.6, 4.0), 4, 760.0 * m).foot = w.ground + randf_range(4, 24) * deep
		front.add("ring", at, Vector2.ZERO, 0.5, Color("ffe9c4"), 8.0 * m, 120.0 * m))
	after(1.25, guard.bind(false))


## What only this kind can do: fire, water, a web, a rock, cold flames, or a blow that shakes the ground.
func special() -> void:
	guard(true); shout(words.get_down, me.p, 46.0, 1.0)
	match shape:
		"dragon", "serpent", "skeleton": beast.do("breath"); cue("roar", "blast"); after(0.45, func() -> void: jet = 1.35; cue("spell", "flame")); after(1.0, shove.bind(16.0)); after(1.9, guard.bind(false))
		"spider":
			beast.do("breath"); cue("roar", "wood"); var i := 0
			for a in gang: if a.n % 2 == 0 and a != me: after(0.55 + 0.09 * i, func() -> void: shots.add("web", spot(beast.mouth()), a.p.position - Vector2(0, 20) * a.z, 0.45, Color("eef2f7"), 1.0, func() -> void: a.web = 1.9; var k := Net.new(); k.life = 1.9; a.p.add_child(k); cue("page", "page"))); i += 1
			after(2.2, guard.bind(false))
		"troll":
			beast.do("strike"); cue("roar", "wood"); after(0.5, func() -> void: shots.add("boulder", spot(beast.fist()), Vector2(edge - 96.0 * m, w.ground + 10.0 * deep), 0.62, Color("8b9187") if not beast.grim else Color("a9c6e0"), 1.0, _crash)); after(1.8, guard.bind(false))
		_:
			beast.do("strike"); cue("roar", "wood"); after(Monster.BLOW, func() -> void: _crash(); var t := tween(); t.tween_method(func(u: float) -> void: var x := edge - u * 330.0 * m; if randf() < 0.8: front.dust(Vector2(x, w.ground + randf_range(2, 20) * deep), Vector2(-60, randf_range(-130, -50)) * m, 15.0, 0.8), 0.0, 1.0, 0.6)); after(1.6, guard.bind(false))
func _crash() -> void:
	var at := Vector2(edge - 70.0 * m, w.ground + 10.0 * deep); shake(11.0); cue("blast", "blast"); shove(40.0); front.add("ring", at, Vector2.ZERO, 0.55, Color("ffe9c4"), 8.0 * m, 170.0 * m)
	for i in 26: front.dust(at + Vector2(randf_range(-24, 24), 0) * m, Vector2(randf_range(-320, 320), randf_range(-110, -4)) * m, randf_range(12, 24), 1.2)
	for i in 14: front.add("rock", at, Vector2(randf_range(-260, 200), randf_range(-420, -140)) * m, randf_range(0.8, 1.5), Color("8b8372").darkened(0.3 * randf()), randf_range(1.6, 5.0), 4, 760.0 * m).foot = w.ground + randf_range(4, 24) * deep
	for a in gang: if a.role != KNIGHT and not a.busy: var t := tween(); t.tween_property(a, "hop", 13.0 * m, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); t.tween_property(a, "hop", 0.0, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## Fire, water or cold flames out of the mouth. The shields hold it back.
func _breathe(d: float) -> void:
	var c: Color = {dragon = Color("ff8a2c"), serpent = Color("58b8e8"), skeleton = Color("6fe3ff")}.get(shape, Color.WHITE); if beast.grim: c = {dragon = Color("a24bff"), serpent = Color("7f8dff"), skeleton = Color("c06bff")}.get(shape, c)
	var from := spot(beast.mouth()); var to := Vector2(edge - lerpf(250.0, 50.0, clampf(jet / 1.35, 0.0, 1.0)) * m, w.ground - 6.0 * m); var way := (to - from).normalized(); var much := d * 110.0; w.shake = maxf(w.shake, 2.5 if w is Vista else 1.0)
	while much > 0.0:
		if randf() < much: var v := way.rotated(randf_range(-0.16, 0.16)); var b := front.add("jet", from, v * randf_range(420, 680) * m, randf_range(0.45, 0.70), c, 5.0 * m, randf_range(17, 34) * m, 0.0, 0.8); b.foot = w.ground + randf_range(2, 24) * deep
		much -= 1.0
	if randf() < d * 26.0: front.add("spark", to + Vector2(randf_range(-26, 20), randf_range(-40, 6)) * m, Vector2(randf_range(-190, 60), randf_range(-260, -60)) * m, 0.5, c.lightened(0.5), 2.2, 1, 380.0 * m)
	glow.position = to; glow.modulate = Color(c, 0.55 * smoothstep(0.0, 0.3, jet)); if jet <= 0.0: glow.position = door; glow.modulate = Color("ffd27a", 0.0)


# ---- the show

func _play() -> void:
	var gone := tween(); gone.tween_property(w.folk, "modulate:a", 0.0, 0.45); gone.tween_callback(w.folk.hide)
	var mid := edge - 40.0 * m; var z := close_up; var x0: float = gang.reduce(func(q: float, a: Actor) -> float: return minf(q, a.home.x), edge)
	# one: they come running, and it waits for them
	for a in gang: a.p.position = a.home - Vector2(590.0 * m, 0); walk(a, [a.home], 190.0 + 14.0 * Pal.hash1(a.n * 3.1))
	look(x0 - 190.0, 486, 1.5, 0.55); at_(0.35, part.bind(0, info.tower)); at_(0.5, func() -> void: soft = 0.6; track = func() -> Vector3: var lead: float = gang.reduce(func(q: float, a: Actor) -> float: return maxf(q, a.p.position.x), -9999.0); return Vector3(minf(lead - 40.0 * m, mid), 484, lerpf(1.5, 1.34, smoothstep(x0, edge, lead))))
	at_(1.9, look.bind(door.x - 30.0 * m, door.y + 12.0, z * 1.12, 0.6)); at_(2.35, func() -> void: beast.do("roar"); cue("roar", "blast"); shake(7.0); tween().tween_property(bar, "modulate:a", 1.0, 0.4))
	at_(3.9, func() -> void: shout(words.hands_up, me.p, 50.0, 1.0); part(1); look(mid, 478, minf(z, 1.42), 0.6))
	# two: blow for blow
	volley(4.4); volley(5.5); at_(6.5, strike); volley(7.7); at_(8.7, func() -> void: look(edge - 10.0 * m, 484, z, 0.7)); at_(9.0, special); volley(11.0)
	at_(11.9, func() -> void: look(edge - 110.0 * m, 500, minf(z * 1.05, 1.6), 0.6))
	for a in gang: at_(12.35 + 0.05 * (a.n % 3), attack.bind(a, 1))
	at_(12.9, func() -> void: look(door.x - 70.0 * m, 484, z, 0.45)); at_(BIG, _big)
	at_(14.9, func() -> void: look(mid, 478, minf(z, 1.42), 0.8)); volley(15.1); at_(16.1, strike); at_(17.3, func() -> void: beast.do("roar"); cue("roar", "wood")); volley(17.2); at_(18.15, _leap); at_(LAST, _last)


## Everything lands at once: it staggers, and gold falls out of its hoard.
func _big() -> void:
	hit(door, 1.0); beast.act = ""; beast.do("hurt"); held = 0.85; shake(12.0); flash.a = 0.42; cue("blast", "blast"); glow.position = door; glow.modulate = Color("fff0c0", 0.9); tween().tween_property(glow, "modulate:a", 0.0, 1.2)
	front.add("ring", door, Vector2.ZERO, 0.6, Color("fff3d0"), 14.0 * m, 230.0 * m)
	for i in 30: front.add("spark", door, Vector2.from_angle(randf() * TAU) * randf_range(200, 700) * m, randf_range(0.4, 0.9), Color("fff0b0"), randf_range(1.6, 3.0), 1, 480.0 * m, 0.6)
	_coins(26, 1.0); after(0.2, func() -> void: cue("cheer", "cheer"))
	for i in ceili(bags_left / 2.0): _bag(door, Vector2(edge + [-215.0, 40.0, -110.0, 120.0, -30.0][i % 5] * m, w.ground + [27.0, 24.0, 31.0, 30.0, 33.0][i % 5] * deep), 0.95 + 0.12 * i, 9.0)


func _coins(many: int, wide: float) -> void:
	for i in many: var u := randf_range(-PI * 0.92, -PI * 0.08); var b := front.add("coin" if i % 6 else "gem", door, Vector2.from_angle(u) * randf_range(180, 560) * wide * m, randf_range(4.0, 7.0), [Color("d6455a"), Color("58b8e8"), Color("7fd08a"), Color("b58af0")][i / 6 % 4], 4, 4, 640.0 * m); b.rot = randf() * TAU; b.foot = w.ground + randf_range(2, 30) * deep


## The last blow is yours: a leap with the sword, one golden arrow, or all the light you have.
func _leap() -> void:
	me.busy = true; me.path.clear(); look(edge - 40.0 * m, 470, z_near(), 0.5); var c := Color("ffd870")
	if me.role == KNIGHT:
		var from := Vector2(edge - 90.0 * m, w.ground + 24.0 * deep); walk(me, [from], 260.0, func() -> void: me.pose = "block"); after(0.75, func() -> void:
			me.path.clear(); from = me.p.position; face(me, 1.0); me.pose = "strike"; if "every" in me.p: me.p.every = 1.4
			if me.p.has_method("swing"): me.p.call("swing")
			var to := Vector2(door.x - 26.0 * m, door.y + 12.0 * m); var t := tween(); t.tween_method(func(u: float) -> void: me.p.position = from.lerp(to, u) - Vector2(0, 150.0 * m * u * (1.0 - u)); if randf() < 0.6: front.add("spark", me.p.position - Vector2(0, 26) * m, Vector2(-60, 20) * m, 0.4, c, 2.4), 0.0, 1.0, LAST - clock)
			t.tween_method(func(u: float) -> void: me.p.position = to.lerp(Vector2(edge - 46.0 * m, me.home.y), u) - Vector2(0, 60.0 * m * u * (1.0 - u)), 0.0, 1.0, 0.5); t.tween_callback(func() -> void: me.home.x = me.p.position.x; me.busy = false; me.pose = "stand"))
	else:
		walk(me, [Vector2(edge - 112.0 * m, w.ground + 26.0 * deep)], 260.0, func() -> void:
			face(me, 1.0); me.pose = "cast" if me.role == MAGE else "shoot"; if "every" in me.p: me.p.every = 1.5
			if me.p.has_method("swing"): me.p.call("swing"))
		var orb := Pal.glow(me.p.position, 70.0 * m, c, 0.0); add_child(orb); var t := tween(); t.tween_method(func(u: float) -> void: orb.position = me.p.position + Vector2(16, -30) * me.z; orb.modulate.a = u; orb.scale = Vector2.ONE * m * (0.3 + 1.3 * u); if randf() < 0.7: var q := Vector2.from_angle(randf() * TAU) * 70.0 * m; front.add("spark", orb.position + q, -q * 2.4, 0.38, c, 2.0), 0.0, 1.0, LAST - 0.3 - clock)
		t.tween_callback(func() -> void: orb.queue_free(); shots.add("arrow" if me.role == RANGER else "bolt", me.p.position + Vector2(16, -30) * me.z, door, 0.28, c, 2.8); cue("arrow" if me.role == RANGER else "spell", "flame"))
		after(LAST - clock + 0.9, func() -> void: me.home.x = me.p.position.x; me.busy = false; me.pose = "stand")
func z_near() -> float: return minf(close_up * 1.12, 1.8)


func _last() -> void:
	hit(door, 1.0, Color("ffe28a")); hp = 0.0; beast.do("fall"); held = 1.05; shake(14.0); flash.a = 0.62; cue("blast", "blast"); cue("roar", "wood"); after(0.2, func() -> void: cue("fall", "blast")); front.add("ring", door, Vector2.ZERO, 0.7, Color("fff3d0"), 14.0 * m, 280.0 * m); glow.position = door; glow.modulate = Color("ffd27a", 1.0); tween().tween_property(glow, "modulate:a", 0.16, 2.0); look(edge + 10.0 * m, 480, close_up, 0.5)
	for i in 40: front.add("spark", door, Vector2.from_angle(randf() * TAU) * randf_range(200, 800) * m, randf_range(0.4, 1.1), Color("ffe28a"), randf_range(1.6, 3.2), 1, 520.0 * m, 0.6)
	# its full weight comes down on the road
	after(0.95, func() -> void:
		var p := Vector2(w.tower_x, w.ground + 4.0 * deep); shake(10.0); cue("blast", "blast"); front.add("ring", p, Vector2.ZERO, 0.6, Color("ffe9c4"), 20.0 * m, 300.0 * m)
		for i in 22: var way := -1.0 if i % 2 == 0 else 1.0; front.dust(p + Vector2(way * randf_range(40, 130), 0) * m, Vector2(way * randf_range(80, 320), randf_range(-70, -6)) * m, randf_range(12, 24), 1.2))
	# it turns to dust from the top down
	var tall := w.tower.top() * w.ts; var wide := w.tower.span() * w.ts; var foot := w.tower.position
	for i in 46: after(0.85 + 0.034 * i, func() -> void: var u := i / 46.0; var p := foot + Vector2(randf_range(wide.x, wide.y) * 0.7, -tall * (1.0 - u) * randf_range(0.5, 0.9)); back.add("smoke", p, Vector2(randf_range(20, 80), randf_range(-70, -10)) * m, randf_range(0.8, 1.5), Color("c9bfb4", 0.5), 6.0 * m, randf_range(16, 30) * m, 0.0, 1.2); front.add("spark", p, Vector2(randf_range(-20, 90), randf_range(-120, -20)) * m, 0.8, Color("ffd27a"), 1.8, 1, -30.0 * m))
	after(1.0, func() -> void: w.cue.emit("cheer"); for a: Actor in gang: if not a.busy: a.pose = "cheer")
	after(1.25, func() -> void: cue("win", "bell"); _coins(70, 1.25); rays.a = 0.0; tween().tween_property(rays, "a", 1.0, 0.8))
	after(1.9, func() -> void: w.tower.show_state(shape, 1.0, 10, true, week); front.dust(foot, Vector2(0, -20) * m, 26.0, 1.2); _coins(26, 0.8); tween().tween_property(bar, "modulate:a", 0.0, 0.5))
	var second := bags_left - ceili(bags_left / 2.0); for i in second: after(1.3 + 0.24 * i, func() -> void: _bag(door, Vector2(edge + [150.0, -70.0, 235.0, 60.0, -160.0][i % 5] * m, w.ground + [30.0, 25.0, 33.0, 27.0, 31.0][i % 5] * deep), 0.85, 99.0))
	after(2.2, _home)


# three: gold for everybody
func _home() -> void:
	part(2, info.tower); w.town.set_lit(24); if w is Vista: (w as Vista).clear_veil()
	tween().tween_method(w.set_lit, w.lit, 1.0, 2.0); tween().tween_method(w.set_front, w.front, w.W + 260.0, 2.0); look(edge - 20.0 * m, 500, 1.55, 0.8)
	for a in gang: _arm(a, a.n % 3 != 1); a.web = 0.0
	var i := 0
	for a: Actor in gang:
		if a == me: continue
		var to := Vector2(w.tower_x + (([-1.0, 1.0][i % 2]) * (112.0 + 34.0 * (i / 2)) - 8.0) * m, w.ground + [22.0, 8.0, 15.0][i % 3] * deep); a.busy = false; walk(a, [to], 210.0 + 20.0 * (i % 3), func() -> void: a.home = to; face(a, signf(w.tower_x - to.x)); a.pose = "cheer"); i += 1
	me.busy = false; walk(me, [Vector2(w.tower_x - 62.0 * m, w.ground + 27.0 * deep)], 170.0, func() -> void: me.home = me.p.position; face(me, 1.0); me.pose = "cheer"; cue("cheer", "cheer"))
	after(1.8, look.bind(w.tower_x - 10.0 * m, 510, 1.75, 0.8)); for q: float in [1.6, 2.5]: after(q, func() -> void: _coins(12, 0.7))
	after(4.1, look.bind(w.middle().x, w.middle().y, 1.0, 0.9)); after(5.2, _done)


func _done() -> void:
	if not going: return
	going = false; track = Callable(); for b in bags: b.life = minf(b.life, b.age + 0.4)
	w.scene_done.emit()


## With moving pictures off: three still ones, long enough to click the bags.
func _still() -> void:
	w.folk.hide(); bar.modulate.a = 1.0; _clear_view()
	for a in gang: a.p.position = a.home; a.pose = ["shoot", "cast", "block"][a.role]
	_show_still(); at_(0.2, part.bind(0, info.tower)); at_(1.4, func() -> void: hp = START * 0.4; part(1))
	at_(2.6, func() -> void:
		part(2, info.tower); hp = 0.0; bar.hide(); w.tower.show_state(shape, 1.0, 10, true, week); w.cue.emit("blast"); cue("win", "bell"); glow.modulate.a = 0.30; rays.a = 1.0; w.set_front(w.W + 260.0); w.set_lit(1.0); w.town.set_lit(24)
		for a in gang: a.pose = "cheer"
		for i in bags_left: _bag(door, _lies(i), 0.0, 99.0); bags[-1].set_meta("place", i)
		_show_still())
	at_(11.0, _done)
## Where a bag lies then. Upright they have all of the glass, in two rows, so that a finger finds each of them.
func _lies(i: int) -> Vector2:
	if not _slim(): return Vector2(w.tower_x + (-250.0 + 62.0 * i) * m, w.ground + (24.0 + 7.0 * (i % 2)) * deep)
	var f := (w as Vista).frame; return Vector2(lerpf(f.position.x + 62.0, f.end.x - 62.0, i / 9.0), w.ground + (18.0 + 34.0 * (i % 2)) * deep)
func _show_still() -> void: for a: Actor in gang: a.p.pose(a.pose, 0.3)


# ---- bags of gold

func _bag(from: Vector2, to: Vector2, long: float, life: float) -> void:
	var b := Stuff.MoneyBag.new(); b.m = m; b.foot = to.y; b.life = life; b.motion = w.motion; bag_layer.add_child(b); bags.append(b)
	if long <= 0.0: b.position = to; b.still = true; b.step(0.3); return
	b.position = from; var g := 720.0 * m; b.v = Vector2((to.x - from.x) * 0.72 / long, (to.y - from.y - 0.5 * g * long * long) / long)        # it bounces the rest of the way


## The bag at this place, or null.
func bag_at(p: Vector2) -> Stuff.MoneyBag:
	var best: Stuff.MoneyBag = null; var near := Stuff.MoneyBag.EASY if not _slim() else maxf(Stuff.MoneyBag.EASY, 26.5 * _unit())        # a finger is as large on every glass
	for b in bags: var far := (p - b.position - Vector2(0, -13.0 * b.m)).length(); if far < near and not b.taken: best = b; near = far
	return best


func take(b: Stuff.MoneyBag) -> void:
	b.taken = true; b.still = true; bags.erase(b); var at := b.position - Vector2(0, 14) * m; var t := create_tween().set_parallel(); t.tween_property(b, "position:y", b.position.y - 30.0 * m, 0.22).set_ease(Tween.EASE_OUT); t.tween_property(b, "modulate:a", 0.0, 0.22); t.chain().tween_callback(b.queue_free)
	if w.motion: for i in 12: var c := front.add("coin", at, Vector2.from_angle(randf_range(-PI, 0.0)) * randf_range(110, 300) * m, randf_range(0.5, 0.9), Color.WHITE, 4, 4, 700.0 * m); c.rot = randf() * TAU


# ---- things

## What flies through the air: arrows, bolts of light, a web, a rock.
class Shots extends Node2D:
	var all: Array[Dictionary] = []; var m := 1.0; var show_: RaidShow
	func add(kind: String, from: Vector2, to: Vector2, long: float, c: Color, big := 1.0, then := Callable()) -> void: all.append({kind = kind, a = from, b = to, long = long, t = 0.0, c = c, big = big, then = then, arc = {arrow = 0.10, bolt = 0.06, web = 0.10, boulder = 0.5}[kind] * from.distance_to(to)})
	func at(s: Dictionary, u: float) -> Vector2: return (s.a as Vector2).lerp(s.b, u) - Vector2(0, 4.0 * s.arc * u * (1.0 - u))
	func step(d: float) -> void:
		if all.is_empty(): return
		var left: Array[Dictionary] = []
		for s in all:
			s.t += d / s.long
			if s.t < 1.0:
				left.append(s); if s.kind == "bolt" and randf() < d * 50.0 * s.big: show_.back.add("jet", at(s, s.t), Vector2(randf_range(-20, 20), randf_range(-20, 20)) * m, 0.32, s.c, 7.0 * m * s.big, 2.0 * m)
			elif s.then.is_valid(): s.then.call()
			else: show_.hit(s.b, 0.25 if s.kind == "bolt" else 0.0, s.c.lightened(0.4))
		all = left; queue_redraw()
	func _draw() -> void:
		for s in all:
			var p := at(s, s.t); var way := (at(s, minf(1.0, s.t + 0.04)) - at(s, maxf(0.0, s.t - 0.04))).normalized(); var k: float = m * s.big
			match s.kind:
				"arrow": if s.big > 1.5: draw_line(p - way * 74 * k, p, Color(s.c, 0.35), 5.0 * k, true)
				"bolt": draw_circle(p, 9.0 * k, Color(s.c, 0.28), true, -1, true); draw_circle(p, 5.6 * k, s.c, true, -1, true); draw_circle(p, 3.0 * k, Color("ffffff"), true, -1, true)
				"web":
					for i in 8: var v := Vector2.from_angle(i * TAU / 8.0 + s.t * 3.0) * 13.0 * k; draw_line(p, p + v, s.c, 1.4 * m, true); draw_line(p + v * 0.6, p + v.rotated(TAU / 8.0) * 0.6, s.c, 1.1 * m, true); draw_line(p + v, p + v.rotated(TAU / 8.0), s.c, 1.1 * m, true)
				"boulder": _rock(p, k, s.c, s.t * 5.0)
			if s.kind == "arrow": var n := way.orthogonal(); draw_line(p - way * 24 * k, p, Color("6b4630"), 2.0 * k, true); draw_colored_polygon(PackedVector2Array([p + way * 6 * k, p + n * 3 * k, p - n * 3 * k]), Color("dfe6ee") if s.big < 1.5 else s.c); draw_colored_polygon(PackedVector2Array([p - way * 26 * k + n * 3 * k, p - way * 18 * k, p - way * 26 * k - n * 3 * k]), Color("c94b4b"))
	func _rock(p: Vector2, k: float, c: Color, a: float) -> void:
		var v := PackedVector2Array(); var q := PackedVector2Array()
		for i in 9: v.append(p + Vector2.from_angle(i * TAU / 9.0 + a) * (15.0 + 4.0 * Pal.hash1(i * 3.3)) * k); q.append(p + Vector2(-2.4, -3.0) * k + Vector2.from_angle(i * TAU / 9.0 + a) * (11.0 + 3.0 * Pal.hash1(i * 3.3)) * k)
		draw_colored_polygon(v, c.darkened(0.35)); draw_colored_polygon(q, c.lightened(0.08)); v.append(v[0]); draw_polyline(v, Limb.INK, 1.6 * k, true)


## Caught in a web for a moment.
class Net extends Node2D:
	var life := 1.9
	func _process(d: float) -> void: life -= d; modulate.a = clampf(life * 3.0, 0.0, 1.0); if life <= 0.0: queue_free()
	func _draw() -> void:
		var c := Color("f2f6fb", 0.92)
		for i in 9: var v := Vector2.from_angle(i * TAU / 9.0) * Vector2(9.6, 14.0); var n := Vector2.from_angle((i + 1) * TAU / 9.0) * Vector2(9.6, 14.0); draw_line(Vector2(0, -14), Vector2(0, -14) + v, c, 0.8, true); for q: float in [0.45, 0.75, 1.0]: draw_line(Vector2(0, -14) + v * q, Vector2(0, -14) + n * q, c, 0.8, true)


## The name of the boss and how much health it has left.
class Bar extends Node2D:
	const WIDE := 520.0
	var name_ := ""; var v := START; var late := START; var shown := -1.0; var jolt := 0.0
	func step(d: float, hp: float) -> void:
		if hp < v - 0.001: jolt = minf(1.0, jolt + 0.5)
		v = hp; late = maxf(v, late - d * 0.16) if late - v < 0.3 else late - d * 0.5; jolt = move_toward(jolt, 0.0, d * 5.0)
		var now := snappedf(v + late * 3.0 + jolt * 7.0, 0.001); if now != shown: shown = now; queue_redraw()
	func _draw() -> void:
		var f := Kit.serif(); var gold := Color("d9a94a"); var h := 20.0; var x := -WIDE / 2.0; draw_string_outline(f, Vector2(x, -4), name_, HORIZONTAL_ALIGNMENT_CENTER, WIDE, 24, 7, Color("0d1220", 0.85)); draw_string(f, Vector2(x, -4), name_, HORIZONTAL_ALIGNMENT_CENTER, WIDE, 24, Pal.CREAM)
		draw_style_box(Kit.flat(Color("0d1220", 0.92), 6, gold), Rect2(x - 4, 4, WIDE + 8, h + 8)); draw_rect(Rect2(x, 8, WIDE * late, h), Color("f3d9a6")); draw_rect(Rect2(x, 8, WIDE * v, h), Color("c23a3f").lerp(Color("ff8f7a"), jolt * 0.6)); draw_rect(Rect2(x, 8, WIDE * v, h * 0.34), Color(1, 1, 1, 0.20)); draw_rect(Rect2(x, 8 + h * 0.76, WIDE * v, h * 0.24), Color(0.1, 0, 0.1, 0.25))
		for i in range(1, 4): draw_line(Vector2(x + WIDE * i / 4.0, 8), Vector2(x + WIDE * i / 4.0, 8 + h), Color("0d1220", 0.6), 1.4)
		for q: float in [-1.0, 1.0]: var c := Vector2(q * (WIDE / 2.0 + 6.0), 18); draw_colored_polygon(PackedVector2Array([c + Vector2(0, -11), c + Vector2(9, 0), c + Vector2(0, 11), c + Vector2(-9, 0)]), gold); draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(5, 0), c + Vector2(0, 6), c + Vector2(-5, 0)]), Color("27407a"))


## Gold light where the boss stood.
class Rays extends Node2D:
	var a := 0.0; var t := 0.0
	func _init() -> void: var x := CanvasItemMaterial.new(); x.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; material = x
	func step(d: float) -> void: visible = a > 0.0; t += d; if visible: queue_redraw()
	func _draw() -> void:
		var c := Color(1.0, 0.78, 0.40, 0.17 * a); var o := Color(1.0, 0.65, 0.25, 0.0)
		for i in 11: var u := -PI * 0.98 + PI * 0.96 * (i + 0.5) / 11.0 + 0.07 * sin(t * 0.7 + i * 1.9); var s := 0.055 + 0.035 * sin(t * 0.9 + i * 2.3); var l := 250.0 + 80.0 * sin(i * 2.7 + t * 0.4); draw_polygon(PackedVector2Array([Vector2.from_angle(u) * 6.0, Vector2.from_angle(u - s) * l, Vector2.from_angle(u + s) * l]), PackedColorArray([c, o, o]))


class Flash extends Node2D:
	var a := 0.0
	func step(d: float) -> void: a = move_toward(a, 0.0, d * 5.5); visible = a > 0.0; queue_redraw()
	func _draw() -> void: draw_rect(Rect2(-2000, -2400, 6000, 4000), Color(1.0, 0.95, 0.82, a))


class Shout extends Node2D:
	var s := ""; var who: Node2D; var up := 50.0; var k := 1.0
	func place(on: Node2D) -> void: if is_instance_valid(who): position = on.to_local(who.global_position) - Vector2(0, up)
	func _draw() -> void:
		var f := Kit.serif(); var long := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * 0.25 * k; var h := 17.0 * k; draw_colored_polygon(PackedVector2Array([Vector2(-4, -1) * k, Vector2(4, -1) * k, Vector2(0, 5) * k]), Color("f7efdc")); draw_style_box(Kit.flat(Color("f7efdc"), int(5 * k)), Rect2(-long / 2 - 6 * k, -h, long + 12 * k, h)); draw_set_transform(Vector2(-long / 2, -4.6 * k), 0.0, Vector2.ONE * 0.25 * k); draw_string(f, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color("1a2138")); draw_set_transform(Vector2.ZERO)
