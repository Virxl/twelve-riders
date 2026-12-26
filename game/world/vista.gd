class_name Vista extends World
## The full window: a guild town in four steps up a green hillside, the next boss by the road, a bank of mist, and the towns you have helped on the horizon.
## Measured in units of a 1280 by 720 picture. Sky and land run on past every edge, so any window shape is filled.

const X0 := -420.0
const X1 := 1900.0
const SIZE := Vector2(1280, 720)
const ROWS: Array[float] = [604.0, 508.0, 408.0, 300.0]       # the road, and the three steps above it
const EACH := 5                   # places to build on each of them
const PEOPLE := 2.0               # how large somebody is in the town; in a raid it is 1.6
const GAP: Array[float] = [122.0, 117.0, 112.0, 108.0]         # from one place to the next on each step
const LARGE: Array[float] = [1.55, 1.36, 1.18, 1.08]           # and how large the houses there are
const HAZE: Array[Color] = [Color("cbe6dc"), Color("f3e3c4"), Color("dfeaf6")]        # the air between the steps
const AIR: Array[Color] = [Color(1.03, 1.01, 0.98), Color(0.98, 0.99, 1.0), Color(0.93, 0.97, 1.0), Color(0.90, 0.95, 1.0)]        # near is warm, far is cool
var far: Node2D
var hill: Hill
var town2: Town
var beacons: Node2D
var glowlight: Node2D
var layers: Array = []            # [node, how much it moves with the camera]
var cam := 0.0
var cam_to := 0.0
var land_n := -1
var trees: Array[Node2D] = []
var mists: Array[ColorRect] = []
var view_px := Vector2i(1280, 720)
var back_pic: Sprite2D
var dark_pic: Sprite2D
var flies: CPUParticles2D
var beckon: Sprite2D
var plot: Plot
var plot_k := -1
var nudge: Nudge
var banner: Banner
var shown := []
var rooks: Rooks
var near: Near
var day: Daylight                 # the light and the weather have their own files
var weather: Weather
var hush := 0.0                   # seconds of a plain day still to come, for prestige
var bugs: CPUParticles2D
var castle: Node2D
var rows: Array[Node2D] = []      # the houses of each step, the road first
var crews: Array[Node2D] = []     # and who walks there. Those on the road are in folk
var airs: Array[Relief] = []      # the haze in front of each step
var foot: Sprite2D                # the shadow of the boss
var lot: Lot                      # where the next house will stand


func setup(_width: float) -> void:
	W = 1500.0; tower_x = 800.0; ground = 604.0; base = 592.0; ts = 2.25; ps = PEOPLE; front0 = tower_x + 190.0
	back_pic = _canvas(); far = Node2D.new(); slow[0].add_child(far)
	sky = _shade("vista", Vector2(-600, -1760), Vector2(2700, 2380)); (sky.material as ShaderMaterial).set_shader_parameter("origin", sky.position); far.add_child(sky)
	town2 = Town.new(); town2.position = Vector2(tower_x + 262, 548); town2.scale = Vector2.ONE * 1.02; add_child(town2); town = Town.new(); town.position = Vector2(tower_x + 214, ground - 4); town.scale = Vector2.ONE * 1.5; add_child(town)
	rooks = Rooks.new(); add_child(rooks); hill = Hill.new(); add_child(hill); glowlight = Node2D.new(); add_child(glowlight)
	dark_pic = _canvas(); dark = _shade("dark", Vector2.ZERO, Vector2(X1 - X0, 2420)); dark.position = Vector2(X0, -1700); (dark.material as ShaderMaterial).set_shader_parameter("tall", 1.0); slow[1].add_child(dark)
	yard_back = Node2D.new(); add_child(yard_back); yard_front = Node2D.new(); add_child(yard_front); rows = [yard_front, null, null, null]; crews = [null, null, null, null]; airs = [null, null, null, null]
	for s in [3, 2, 1]: rows[s] = Node2D.new(); crews[s] = Node2D.new(); airs[s] = Relief.new(); for q: Node2D in [rows[s], crews[s], airs[s]]: yard_back.add_child(q)
	foot = Pal.shadow(Vector2(tower_x, base + 2), 330, 24, 0.75); add_child(foot); tower = Tower.new(); tower.position = Vector2(tower_x, base); tower.scale = Vector2.ONE * ts; tower.unit = 0.56; add_child(tower)
	folk = Node2D.new(); add_child(folk); fx = Node2D.new(); add_child(fx)
	flies = _motes(16, 7.0, Vector2(560, 60), Vector2(3, 10), 0.9, 1.7, [Color(1.0, 1.0, 0.85, 0), Color(1.0, 1.0, 0.85, 0.7), Color(1.0, 1.0, 0.85, 0)]); flies.position = Vector2(420, 560); flies.spread = 180; flies.gravity = Vector2(0, -0.6); fx.add_child(flies)
	beckon = Pal.glow(slot(0) + Vector2(0, -14), 58, Pal.EMBER, 0.0); fx.add_child(beckon)
	plot = Plot.new(); plot.visible = false; var sites := Node2D.new(); add_child(sites); move_child(sites, tower.get_index()); sites.add_child(plot); lot = Lot.new(); banner = Banner.new(); banner.position = Vector2(618, ground - 1); banner.visible = false; var signs := Node2D.new(); add_child(signs); move_child(signs, folk.get_index()); signs.add_child(banner); nudge = Nudge.new(); nudge.visible = false; fx.add_child(nudge);
	near = Near.new(); add_child(near); weather = Weather.new().setup(self); add_child(weather); day = Daylight.new().setup(self); add_child(day)
	(back_pic.material as CanvasItemMaterial).light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; Pal._add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED        # the sky has its own colours, and lights stay bright at night
	bugs = _motes(20, 6.0, Vector2(520, 46), Vector2(4, 12), 0.09, 0.16, [Color(0.86, 1.0, 0.45, 0), Color(0.86, 1.0, 0.45, 0.95), Color(0.86, 1.0, 0.45, 0)]); bugs.texture = Pal.glow_tex(); bugs.material = Daylight.shine(); bugs.position = Vector2(500, 588); bugs.spread = 180; bugs.gravity = Vector2.ZERO; bugs.emitting = false; bugs.visible = false; fx.add_child(bugs)
	layers = [[town2, 0.92], [town, 1.0], [hill, 1.0], [glowlight, 1.0], [yard_back, 1.0], [yard_front, 1.0], [sites, 1.0], [signs, 1.0], [tower, 1.0], [folk, 1.0], [fx, 1.0], [near, 1.25]]
	for l: Array in layers: l.append((l[0] as Node2D).position.x)
	for t: Town in [town, town2]: _light(t, 11.0)
	set_front(front0); set_lit(0.0); day.show_()


func _light(house: Node2D, soft: float, pool := 0.0) -> void: var l := Daylight.Light.new(house, soft, pool); house.add_child(l); day.lights.append(l); l.put(day.lamp)
## What else changes when it gets dark: fireflies over the grass, lamps in the street, no dust in the sun and no birds.
func at_night(lamp: float, stars: float) -> void:
	bugs.emitting = motion and stars > 0.5 and hill.land < 2 and weather.kind == "" and not playing; bugs.visible = bugs.visible or bugs.emitting; if stars <= 0.0 and bugs.visible: bugs.visible = false
	flies.emitting = motion and lamp < 0.2; rooks.fair = lamp < 0.5 and weather.grey <= 0.0
	for c in glowlight.get_children(): if c.has_meta("lamp"): c.modulate.a = c.get_meta("lamp") * (1.0 + 1.6 * lamp)
	if is_instance_valid(castle): castle.modulate.a = lamp
	for s in [1, 2, 3]: airs[s].self_modulate.a = 1.0 - 0.45 * stars        # clear air at night, so the windows shine
	folk.modulate = Color(Color.WHITE.lerp(Color(1.42, 1.26, 1.04), lamp if not playing else 0.0), folk.modulate.a); for s in [1, 2, 3]: crews[s].modulate = Color(folk.modulate, 1.0)
	for p in people: p.lamp.visible = lamp > 0.6        # they carry a light


func _motes(n: int, life: float, box: Vector2, v: Vector2, s0: float, s1: float, cols: Array) -> CPUParticles2D:
	var e := CPUParticles2D.new(); e.amount = n; e.lifetime = life; e.preprocess = life; e.spread = 26; e.initial_velocity_min = v.x; e.initial_velocity_max = v.y; e.scale_amount_min = s0; e.scale_amount_max = s1; e.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; e.emission_rect_extents = box
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0, 0.5, 1]); g.colors = PackedColorArray(cols); e.color_ramp = g; return e


## A small picture of its own, redrawn a few times a second: see World._slow.
func _canvas() -> Sprite2D:
	var v := SubViewport.new(); v.transparent_bg = true; v.disable_3d = true; v.size = view_px; v.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(v); slow.append(v)
	var pic := Sprite2D.new(); pic.texture = v.get_texture(); pic.centered = false; pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; pic.material = m; add_child(pic); return pic


## The part of the world the window shows, and how many pixels it covers.
var frame := Rect2(0, 0, 1280, 720)
var frame_px := Vector2i(1280, 720)
var lens := Rect2(0, 0, 1280, 720)        # what the camera shows of it; the same, unless a raid goes on
func fit(seen: Rect2, px: Vector2i) -> void:
	var still := lens == frame; var new_ := frame != seen; frame = seen; frame_px = px; if still: lens = frame
	if new_ and Phone.on and show_: show_.turned()        # a phone is turned in the middle of a raid
	weather.fit(frame); _aim()


## The camera of a raid. It stays on the land, and never looks under the road.
func look(at: Vector2, zoom: float) -> void:
	var z := frame.size / zoom; lens = Rect2(Vector2(clampf(at.x - z.x / 2, X0 + 10.0, X1 - 10.0 - z.x), minf(at.y - z.y / 2, frame.end.y - z.y)), z) if zoom > 1.0005 else frame; if zoom > 1.0005: near.trees.visible = false
	tower.close = zoom > 1.15; _aim()
func middle() -> Vector2: return frame.get_center()


## The sky and the far hills come nearer more slowly than what stands on the road, and pass by more slowly.
func _aim() -> void:
	var view := Rect2(lens.position + _jolt(), lens.size)
	var s := frame.size.x / view.size.x; var sf := lerpf(1.0, s, 0.55); var z := frame.size / sf; var x := frame.get_center().x + (view.get_center().x - frame.get_center().x) * 0.45; var back := Rect2(Vector2(x - z.x / 2, 600.0 - z.y * (600.0 - view.position.y) / view.size.y), z)
	if is_inside_tree(): get_viewport().canvas_transform = Transform2D(0.0, Vector2.ONE * s, 0.0, (frame.position - view.position * s) * scale + position * (1.0 - s))
	for i in 2:
		var v := slow[i]; var px := (Vector2(frame_px) * ((0.75 if playing else 1.0) if i == 0 else 0.5)).ceil().max(Vector2(8, 8)); if v.size != Vector2i(px): v.size = Vector2i(px)
		var r := back if i == 0 else view; var k := px / r.size; v.canvas_transform = Transform2D(0.0, k, 0.0, -r.position * k); var pic: Sprite2D = [back_pic, dark_pic][i]; pic.position = view.position; pic.scale = view.size / px; v.render_target_update_mode = SubViewport.UPDATE_ONCE


## From a place in the window to the place in the world that is seen there, and back.
func through(p: Vector2) -> Vector2: return lens.position + (p - frame.position) * lens.size / frame.size
func onto(p: Vector2) -> Vector2: return frame.position + (p - lens.position) * frame.size / lens.size


func set_front(v: float) -> void: front = v; (dark.material as ShaderMaterial).set_shader_parameter("front", v - X0 - cam)
## Over the chest, for the sign that says what a click brings.
func over_chest() -> Vector2: return slot(0) + Vector2(-7, -56 if stations.is_empty() or stations[0].step < 3 else -64) * _size(0) * Vector2(1, 1.0)
func set_lit(v: float) -> void:
	lit = v; var m := sky.material as ShaderMaterial; m.set_shader_parameter("lit", v)
	for t: Town in [town, town2]: t.modulate = Color(0.94, 0.97, 1.0).lerp(Color(1.08, 1.02, 0.94), v)
	town2.modulate = town2.modulate.lerp(Color(0.70, 0.82, 0.96), 0.55)
	for s in 4: rows[s].modulate = AIR[s].lerp(Color(1.06, 1.02, 0.96), v); hill.modulate = Color.WHITE.lerp(Color(1.06, 1.01, 0.94), v)
	if far.has_node("Hills"): (far.get_node("Hills") as Node2D).modulate = Color.WHITE.lerp(Color(1.05, 1.0, 0.94), v)
	for c in glowlight.get_children(): if c.has_meta("fire"): c.modulate.a = 0.34 * v


func set_motion(on: bool) -> void:
	super(on); rooks.go = on; if not on: weather.stop()
	day.show_()
	for m in mists: (m.material as ShaderMaterial).set_shader_parameter("motion", 1.0 if on else 0.0)


# ---- the yard climbs the hill

static func step_of(k: int) -> int: return mini(k / EACH, 3)
func slot(k: int) -> Vector2: var s := step_of(k); return Vector2(52.0 + 2.0 * s + (k - s * EACH) * GAP[s], ROWS[s] - (1.0 if s == 0 else 2.0))
func _row(k: int) -> Node2D: return rows[step_of(k)]
func _size(k: int) -> float: return LARGE[step_of(k)] if k > 0 else 1.68        # the chest is what you click, so nothing near it is larger
func _reach(k: int) -> Vector2: return Vector2(37.0, 68.0 if k < 10 else 132.0) * _size(k)
## Four people work on the steps above the road once there is work up there.
func _floor(i: int) -> float:
	if i % 3 == 0 and i > 0 and stations.size() > EACH: return ROWS[1 + (i / 3) % step_of(stations.size() - 1)] + 3.0
	return ground + 3 + (i % 3) * 4.0


## The staked-out ground where the next station can go. k is -1 for none.
func set_plot(k: int, ready_: bool) -> void:
	if k != plot_k:
		plot_k = k; plot.visible = k >= 0
		if k >= 0: plot.position = slot(k); plot.scale = Vector2.ONE * _size(k); if motion: plot.modulate.a = 0.0; create_tween().tween_property(plot, "modulate:a", 1.0, 0.8)
		_clear_lot()
	if plot.ready_ != ready_: plot.ready_ = ready_; plot.queue_redraw()


## What grows where nothing stands yet, and the ground that is made ready for the next house.
func _clear_lot() -> void:
	for s in [1, 2, 3]: airs[s].modulate.a = 0.22 + 0.78 * clampf((stations.size() - s * EACH + 2.0) / 5.0, 0.0, 1.0)        # an empty hill stays clear
	var next := stations.size(); for k in trees.size(): trees[k].visible = k > next or (k == next and next == 0)
	if lot.get_parent() != _row(next): if lot.get_parent(): lot.get_parent().remove_child(lot)
	lot.visible = next > 0 and next < Rules.STATIONS
	if lot.visible: if lot.get_parent() == null: _row(next).add_child(lot); _row(next).move_child(lot, 0)
	if lot.visible: lot.position = slot(next); lot.scale = Vector2.ONE * _size(next)


## A small arrow over the station worth working on next.
func set_nudge(k: int) -> void:
	nudge.visible = k >= 0 and not playing
	if k >= 0: nudge.position = slot(k) - Vector2(0, _reach(k).y + 18.0) if k != 0 else slot(0) + Vector2(33, -82)        # over the pick, not the stone


## A small sign over somebody who has something to tell you.


## The great fire goes out, and the dark comes back over the town.
func go_dark() -> void:
	var s := 3.2 if motion else 0.1
	if not shown.is_empty(): get_tree().create_timer(s * 0.5).timeout.connect(func() -> void: tower.show_state(shown[0], 1.0, shown[1], false, shown[2]))
	var t := create_tween().set_parallel(); t.tween_method(set_lit, 1.0, 0.0, s * 0.8); t.tween_method(set_front, W + 260.0, front0, s).set_trans(Tween.TRANS_SINE)
	for i in 24: t.tween_callback(town.set_lit.bind(23 - i)).set_delay(s * (0.15 + 0.03 * i))


## The great fire already burning, for the title.
func show_lit(on: bool, w: Dictionary, n: int, stage: int) -> void:
	shown = [w.silhouette, stage, n]; tower.show_state(w.silhouette, 1.0 if on else 0.0, stage, false, n);
	day.sun_home = Vector2(1130, 210) if on else Vector2(118, 200); day.plain(); slow[0].render_target_update_mode = SubViewport.UPDATE_ONCE        # leave room for the name
	set_front(W + 260.0 if on else front0); set_lit(1.0 if on else 0.0); town.set_lit(24 if on else 0)


func set_yard(owned: int, instant := false, lv := PackedInt32Array()) -> void:
	if owned == 0 and stations.size() > 1 and not instant and day.calm < 1.0: hush = 6.0
	super(owned, instant, lv); for st in stations: if not st.has_meta("light"): st.set_meta("light", true); _light(st, 15.0, 42.0)
	_clear_lot()
	if playing: return
	for i in people.size():
		var y := _floor(i); var p := people[i]; var far_ := absf(p.position.y - y) > 40.0 and y < ground; p.position.y = y; _house(p, i)
		if far_: _next(p)        # sent up to a new step


## Everybody walks among the houses of their own step, so that a nearer house hides them.
func _house(p: Person, i: int) -> void:
	var y := _floor(i); var s := 0 if y >= ground else step_of(ROWS.find(y - 3.0) * EACH); var to: Node2D = folk if s == 0 else crews[s]; if p.get_parent() != to: p.get_parent().remove_child(p); to.add_child(p)
	var z: float = ps * (0.95 + 0.10 * Pal.hash1(i * 5.7)) * [1.0, 0.86, 0.76, 0.70][s]; p.scale = Vector2(z * (signf(p.scale.x) if p.scale.x != 0.0 else 1.0), z)
func set_people(list: Array) -> void:
	super(list); for i in people.size(): _house(people[i], i)
	if not people.is_empty(): var m := Mark.new(); m.show_behind_parent = true; people[0].add_child(m); people[0].move_child(m, 0)


## So that you find yourself: a gold ring on the ground and a small sign over your head.
class Mark extends Art:
	func _paint() -> void:
		for q: Array in [[9.0, 2.7, Color("3a2410", 0.40), 1.8], [9.0, 2.7, Color(Pal.EMBER, 0.92), 0.8]]: var v := PackedVector2Array(); for i in 25: v.append(Vector2(cos(i * TAU / 24.0) * q[0], sin(i * TAU / 24.0) * q[1] + 0.4)); band_(v, q[2], q[3])
		poly([-4.2, -41.6, 4.2, -41.6, 0, -36.4], Color("2b1b04")); poly([-3.0, -41.0, 3.0, -41.0, 0, -37.4], Pal.EMBER)




func _next(p: Person) -> void:
	var i := people.find(p); if i < 0: return
	if _floor(i) < ground: p.position.x = clampf(p.position.x, 40, 560)        # home from the road, back onto their own step
	super(p)
	if _floor(i) < ground: 
		if p.job == Person.Job.HAUL: p.set_job(Person.Job.WALK)
		if p.job == Person.Job.WALK: p.goal = randf_range(40, 560)
		p.goal = clampf(p.goal, 40, 560); p.z_index = 0
	else: p.goal = maxf(p.goal, 132.0); if p.job in [Person.Job.HAMMER, Person.Job.REST] and p.position.x < 132.0: p.set_job(Person.Job.WALK); p.goal = 132.0 + randf() * 200.0        # nobody stands in front of the chest
	p.speed *= 1.25


# ---- the land, different every week

func _scenery(land: int, n: int) -> void:
	if land_n == n: return
	land_n = n; (sky.material as ShaderMaterial).set_shader_parameter("land", float(land)); hill.land = land; hill.plant(); hill.queue_redraw(); near.modulate = [Color.WHITE, Color(1.75, 1.05, 0.62), Color(1.35, 1.15, 1.90)][land]
	town.warm = 3 if n >= 12 else 0; town.setup(400, n, land); town2.setup(470, n + 50, land); _hills(land, n); _yard_trees(land, n)
	for c in glowlight.get_children(): c.queue_free()
	var g := Pal.glow(Vector2(tower_x, ground), 560, Color("ffb45e"), 0.0); g.scale.y *= 0.42; g.set_meta("fire", true); glowlight.add_child(g)
	for x: float in Hill.LAMPS: var bulb := Pal.glow(Vector2(x + 9, ground - 49), 52, Pal.EMBER, 0.30); bulb.set_meta("lamp", 0.30); glowlight.add_child(bulb); var pool := Pal.glow(Vector2(x + 9, ground + 8), 70, Pal.EMBER, 0.10); pool.scale.y *= 0.24; pool.set_meta("lamp", 0.12); glowlight.add_child(pool)
	slow[0].render_target_update_mode = SubViewport.UPDATE_ONCE


## What each land is painted with, far to near: two ranges (light, shade, haze), three hills, trees (light, dark).
const LANDS := [
	["d6e6f4", "9ebcdc", "c6dcec", "a3c4e0", "6e98c4", "b4d3de", "9cc9ae", "93c678", "7cb954", "b2d873", "3f8544"],
	["dcd9e6", "aab0cc", "ddd3cc", "bcb6cc", "8b8fb4", "d8c8b4", "d3c496", "dcbd72", "cf9f4c", "f2ae4a", "a9542c"],
	["ffffff", "a4bfdf", "d6e4f1", "dce9f5", "7f9fc6", "cbdcea", "b4cbdd", "d3e2ee", "e6eff7", "5c9a86", "2b5a5a"]]


func _hills(land: int, n: int) -> void:
	if far.has_node("Hills"): var old := far.get_node("Hills"); far.remove_child(old); old.queue_free()
	mists.clear(); var root := Node2D.new(); root.name = "Hills"; far.add_child(root)
	var z := FastNoiseLite.new(); z.seed = 11 + n * 7; z.noise_type = FastNoiseLite.TYPE_SIMPLEX; z.frequency = 0.0042; z.fractal_octaves = 5; z.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var s := FastNoiseLite.new(); s.seed = 40 + n * 3; s.frequency = 0.0032; s.fractal_octaves = 3
	var c: Array[Color] = []; for q: String in LANDS[land]: c.append(Color(q))
	var tall := [104.0, 84.0, 170.0][land] as float; var white := Color(1, 1, 1)
	var a := Relief.new(); a.peaks(func(x: float) -> float: return 416.0 - tall * (0.42 + 0.70 * z.get_noise_1d(x * 0.62 + 900.0)), X0, X1, 474, c[0], c[1], c[2], (416.0 - tall * [0.86, 1.3, 0.42][land]) as float, s); root.add_child(a.done()); _mist(root, 372, 104, c[2].lerp(white, 0.5), 0.55, 4)
	var b := Relief.new(); b.peaks(func(x: float) -> float: return 442.0 - tall * 0.66 * (0.36 + 0.72 * z.get_noise_1d(x)), X0, X1, 500, c[3], c[4], c[5], (442.0 - tall * [1.5, 1.5, 0.42][land]) as float, s); root.add_child(b.done())
	# a pale hill with the castle on it
	var crest := func(x: float) -> float: return 440.0 + 9.0 * s.get_noise_1d(x * 1.3 + 90.0) - 27.0 * exp(-pow((x - 636.0) / 74.0, 2.0))
	var d := Relief.new(); d.land(crest, X0, X1, 520, c[6], c[6].lerp(c[7], 0.5), Color(1, 1, 1, 0.35)); _castle(d, Vector2(636, 415), 1.0)
	for i in 110: var x := X0 + i * 21.0 + 12.0 * Pal.hash1(i * 2.7 + n); if absf(x - 636.0) > 44.0: d.shrub(Vector2(x, crest.call(x) + 1.0), 2.4 + 2.6 * Pal.hash1(i * 7.7 + n), c[6].darkened(0.14))
	root.add_child(d.done()); _mist(root, 414, 70, c[5].lerp(white, 0.5), 0.45, -6)
	# the ridge the towns you helped stand on
	var ridge := func(x: float) -> float: return 452.0 + 12.0 * s.get_noise_1d(x * 1.5 + 300.0) - 8.0 * sin(x * 0.0052 + n)
	var e := Relief.new(); e.land(ridge, X0, X1, 540, c[7].lightened(0.10), c[7].darkened(0.06), Color(1, 1, 0.9, 0.45))
	for i in 34: var x := X0 + i * 70.0 + 40.0 * Pal.hash1(i * 3.3 + n); e.field(ridge, x, x + 46.0, 8.0 + 7.0 * Pal.hash1(i * 1.7), 17.0 + 8.0 * Pal.hash1(i * 1.7), [c[7].lightened(0.24), c[7].darkened(0.10), Color("e9d27c") if land == 0 else c[7].lightened(0.14)][i % 3])
	for i in 130:
		var x := X0 + i * 18.0 + 11.0 * Pal.hash1(i * 3.1 + n); if Pal.hash1(floorf(i / 3.0) * 1.7 + n) < 0.35: continue
		if land == 2: e.pine(Vector2(x, ridge.call(x) + 2), 10.0 + 8.0 * Pal.hash1(i * 7.7 + n), c[9].lerp(c[7], 0.35), c[10].lerp(c[7], 0.35))
		else: e.shrub(Vector2(x, ridge.call(x) + 1), 2.8 + 3.0 * Pal.hash1(i * 7.7 + n), c[10].lerp(c[7], 0.45))
	root.add_child(e.done()); beacons = Node2D.new(); root.add_child(beacons); beacons.set_meta("ridge", ridge); _mist(root, 452, 70, c[7].lerp(white, 0.6), 0.34, 7)
	# two near hills with fields, trees, and the river between them
	for r in 2:
		var y0 := [496.0, 542.0][r] as float; var edge := func(x: float) -> float: return y0 + 14.0 * s.get_noise_1d(x * 2.0 + 700.0 * (r + 1)) + 0.012 * absf(x - 640.0)
		var col := c[8].lightened(0.06) if r == 0 else c[8].darkened(0.10); var f := Relief.new(); f.land(edge, X0, X1, 640, col.lightened(0.10), col.darkened(0.16), Color(1, 1, 0.85, 0.5))
		for i in 22: var x := X0 + i * 108.0 + 60.0 * Pal.hash1(i * 4.3 + r + n); f.field(edge, x, x + 80.0, 9.0 + 10.0 * Pal.hash1(i * 2.9), 26.0 + 10.0 * Pal.hash1(i * 2.9), [col.lightened(0.20), col.darkened(0.12), Color("e6c65c").lerp(col, 0.2) if land == 0 else col.lightened(0.12)][i % 3], 26.0)
		if r == 1: _river(f, [[930, 548, 5], [860, 556, 8], [742, 562, 11], [690, 572, 14], [712, 586, 18], [668, 602, 24], [640, 640, 34]], Color("8fd0f2") if land < 2 else Color("bfe2f4"), col)
		var h := [22.0, 40.0][r] as float; var gap_ := [15.0, 25.0][r] as float
		for i in int((X1 - X0) / gap_):
			var x := X0 + (i + Pal.hash1(i * 5.3 + r + n) * 0.9) * gap_; var kind := Pal.hash1(i * 1.9 + r); var big := 0.7 + 0.6 * Pal.hash1(i * 9.1 + r * 3 + n); var at := Vector2(x, edge.call(x) + 4); var l := c[9].lerp(col, 0.30 - 0.2 * r); var k := c[10].lerp(col, 0.30 - 0.2 * r)
			if Pal.hash1(floorf(i / 4.0) * 2.3 + r * 5.0 + n) < 0.40: continue
			if land == 2: f.pine(at, h * 1.15 * big, l, k)
			elif land == 1 and kind > 0.90: _ruin(f, at, h * 0.8 * big, col)
			elif kind > 0.86: f.cactus(at, h * 1.2 * big, l.darkened(0.12), k)
			elif kind > 0.25: f.tree(at, h * big, l.lerp(Color("f7d05a"), 0.35 * kind if land == 1 else 0.0), k)
			else: f.shrub(at - Vector2(0, 2), h * 0.2 * big, l.lerp(k, 0.4))
		root.add_child(f.done()); if r == 1: _mist(root, 486, 150, Color("16324e"), 0.36, 9)        # the shadows of clouds
		if r == 0: _mist(root, 492, 66, c[8].lerp(white, 0.55), 0.26, -5)
	castle = Node2D.new(); castle.modulate.a = day.lamp; root.add_child(castle); for q: Array in [[-7, -45], [10, -34], [-22, -24], [25, -22], [-10, -12], [14, -14]]: castle.add_child(Pal.glow(Vector2(636, 415) + Vector2(q[0], q[1]), 4.5, Color("ffc070"), 1.0))
	set_lit(lit); set_road(road_n); day.show_()


## A castle far away: pale as the air between, its left sides in the sun.
func _castle(f: Relief, at: Vector2, k: float) -> void:
	var l := Color("e6edf6"); var d := Color("a9bcd8"); var rl := Color("7fa6d6"); var rd := Color("5a82b8")
	for q: Array in [[-7, 11, 52, 15], [10, 9, 40, 13], [-22, 8, 30, 12], [25, 8, 28, 12], [-33, 7, 17, 10], [37, 7, 16, 10]]:
		var x: float = at.x + q[0] * k; var w: float = q[1] * k * 0.5; var y: float = at.y - q[2] * k; var h: float = q[3] * k; f.quad(Vector2(x - w, at.y + 4), Vector2(x, at.y + 4), Vector2(x, y), Vector2(x - w, y), l, l, l, l); f.quad(Vector2(x, at.y + 4), Vector2(x + w, at.y + 4), Vector2(x + w, y), Vector2(x, y), d, d, d, d)
		f.flat(Vector2(x - w * 1.3, y), Vector2(x, y), Vector2(x, y - h), rl); f.flat(Vector2(x, y), Vector2(x + w * 1.3, y), Vector2(x, y - h), rd); f.quad(Vector2(x - 0.9, y + 5), Vector2(x + 0.9, y + 5), Vector2(x + 0.9, y + 9), Vector2(x - 0.9, y + 9), rd, rd, rd, rd)
	for q: Array in [[-33, 37, 11], [-18, 22, 21]]: var a: Vector2 = at + Vector2(q[0], -q[2]) * k; var b: Vector2 = at + Vector2(q[1], 4) * k; f.quad(a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), l, d.lerp(l, 0.35), d.lerp(l, 0.35), l); for i in int((b.x - a.x) / 4.0): var x := a.x + i * 4.0; f.quad(Vector2(x, a.y - 2), Vector2(x + 2, a.y - 2), Vector2(x + 2, a.y), Vector2(x, a.y), l, l, l, l)


func _river(f: Relief, p: Array, col: Color, bank: Color) -> void:
	var m: Array[Vector3] = []; for i in p.size() - 1:
		for j in 6: var u := j / 6.0; u = u * u * (3.0 - 2.0 * u); m.append(Vector3(lerpf(p[i][0], p[i + 1][0], u), lerpf(p[i][1], p[i + 1][1], j / 6.0), lerpf(p[i][2], p[i + 1][2], j / 6.0)))
	for i in m.size() - 1:
		var a := m[i]; var b := m[i + 1]; for q: Array in [[1.25, bank.darkened(0.22)], [1.0, col], [0.45, col.lightened(0.45)]]: var w: float = q[0]; f.quad(Vector2(a.x - a.z * w, a.y), Vector2(a.x + a.z * w, a.y), Vector2(b.x + b.z * w, b.y), Vector2(b.x - b.z * w, b.y), q[1], q[1], q[1], q[1])


## Two columns and what is left of their arch.
func _ruin(f: Relief, at: Vector2, h: float, _col: Color) -> void:
	var l := Color("efe2c4"); var d := Color("b7a482")
	for q: Array in [[-0.42, 1.0], [0.0, 0.92], [0.42, 0.55]]: var x: float = at.x + q[0] * h; var y: float = at.y - q[1] * h; var w := h * 0.075; f.quad(Vector2(x - w, y), Vector2(x, y), Vector2(x, at.y), Vector2(x - w, at.y), l, l, l, l); f.quad(Vector2(x, y), Vector2(x + w, y), Vector2(x + w, at.y), Vector2(x, at.y), d, d, d, d)
	f.quad(at + Vector2(-0.56, -1.12) * h, at + Vector2(0.10, -1.04) * h, at + Vector2(0.12, -0.90) * h, at + Vector2(-0.54, -0.98) * h, l, d, d, l)


func _mist(root: Node2D, y: float, h: float, c: Color, a: float, speed: float) -> void:
	var m := _shade("mist", Vector2(X0, y), Vector2(X1 - X0, h)); m.color = Color(c, a); (m.material as ShaderMaterial).set_shader_parameter("speed", speed); (m.material as ShaderMaterial).set_shader_parameter("motion", 1.0 if motion else 0.0); root.add_child(m); mists.append(m)


var road_n := 0
var marks: Array[Vector2] = []           # where those towns are, newest first
## Every town that got its money back has its lamps on along the horizon, the newest nearest.
func set_road(count: int) -> void:
	road_n = count
	if beacons == null: return
	marks.clear(); slow[0].render_target_update_mode = SubViewport.UPDATE_ONCE
	for c in beacons.get_children(): c.queue_free()
	var ridge: Callable = beacons.get_meta("ridge"); var shown := mini(count, 24)
	for i in shown:
		var u := float(i) / 24.0; var x := 716.0 - 1080.0 * (1.0 - pow(1.0 - u, 1.6)) if i > 0 else 716.0; var y: float = ridge.call(x); var h := lerpf(17.0, 9.0, u); var k := Relief.new()
		var wall := Color("fff0d2"); var tile := Color("4a7db5"); k.quad(Vector2(-h * 0.8, 2), Vector2(h * 0.1, 2), Vector2(h * 0.1, -h * 0.5), Vector2(-h * 0.8, -h * 0.5), wall, wall, wall, wall); k.quad(Vector2(0, 2), Vector2(h * 0.8, 2), Vector2(h * 0.8, -h * 0.8), Vector2(0, -h * 0.8), wall, wall, wall, wall); k.flat(Vector2(-h * 0.9, -h * 0.5), Vector2(h * 0.1, -h * 0.5), Vector2(-h * 0.35, -h * 0.95), tile); k.quad(Vector2(-h * 0.12, -h * 0.76), Vector2(h * 0.92, -h * 0.76), Vector2(h * 0.74, -h * 1.12), Vector2(h * 0.06, -h * 1.12), tile, tile.darkened(0.2), tile.darkened(0.1), tile.lightened(0.2))
		for q: Vector2 in [Vector2(-0.45, -0.34), Vector2(0.28, -0.56), Vector2(0.56, -0.56), Vector2(0.42, -0.2)]: var m := q * h; var e := h * 0.09; k.quad(m - Vector2(e, e), m + Vector2(e, -e), m + Vector2(e, e), m + Vector2(-e, e), Color("e8963a"), Color("e8963a"), Color("e8963a"), Color("e8963a"))
		k.done(); k.position = Vector2(x, y); marks.append(k.position); beacons.add_child(k); beacons.add_child(Pal.glow(Vector2(x, y - h * 0.4), lerpf(26, 14, u), Color("ffd27a"), 0.32))


## What grows on a place: t a tree, l a large one, s shrubs, r a rock, . nothing. Groups with air between them, so that it does not look planted in rows.
const GROWS: Array[String] = ["", "s.", ".t", "r.", "tl", "lts", "..", "m.m", "s.t", "ltl", "tl", ".s", ".m", "s", "lts", "ltt", "s", "t.", ".m", "tl"]
func _yard_trees(land: int, n: int) -> void:
	for t in trees: t.queue_free()
	trees.clear()
	for k in 20:
		var r := Relief.new(); var s := step_of(k); var l := Color(LANDS[land][9]).lerp(HAZE[land], 0.09 * s); var d := Color(LANDS[land][10]).lerp(HAZE[land], 0.15 * s); var tall_: float = [1.0, 0.95, 0.86, 0.80][s]; var what := GROWS[k]
		for i in what.length():
			var big := Pal.hash1(k * 5.1 + i * 7.0 + n); var at := Vector2((i - (what.length() - 1) * 0.5) * 46.0 + 16.0 * (Pal.hash1(k * 3.3 + i + n) - 0.5), 3)
			match what[i]:
				"t", "l":
					var h := ((66.0 if what[i] == "l" else 44.0) + 16.0 * big) * tall_
					if land == 2: r.pine(at, h * 1.15, l, d)
					elif land == 1 and k % 7 == 2: _ruin(r, at, h * 0.62, l)
					else: r.tree(at, h, l.lerp(Color("f7d05a"), 0.5 * big) if land == 1 else l, d.lerp(l, 0.15 * big))
				"s": r.shrub(at - Vector2(0, 3), (7.0 + 4.0 * big) * tall_, l.lerp(d, 0.35)); r.shrub(at + Vector2(13, -2), (5.0 + 2.0 * big) * tall_, l.lerp(d, 0.2))
				"m":        # sheep
					var z := tall_ * 0.92; var dark := Color("4a3f3a")
					for j in 2:
						var o := at + Vector2(j * 17.0 - 4.0, j * 1.5) * z
						for x: float in [-4.0, 3.4]: r.quad(o + Vector2(x, -4) * z, o + Vector2(x + 1.4, -4) * z, o + Vector2(x + 1.4, 0) * z, o + Vector2(x, 0) * z, dark, dark, dark, dark)
						r.shrub(o + Vector2(0, -6) * z, 4.6 * z, Color("f4efe2").darkened(0.05 * j)); r.shrub(o + Vector2(7.6 - 15.2 * j, -8.4) * z, 1.9 * z, dark)
				"r": var c := Hill.WALL[land].lerp(HAZE[land], 0.12 * s); r.flat(at + Vector2(-13, 0), at + Vector2(-6, -12) , at + Vector2(1, 0), c.lightened(0.12)); r.flat(at + Vector2(-6, -12), at + Vector2(9, -7), at + Vector2(1, 0), c.darkened(0.10)); r.flat(at + Vector2(9, -7), at + Vector2(14, 0), at + Vector2(1, 0), c.darkened(0.26)); r.shrub(at + Vector2(16, -2), 4.0, l.lerp(d, 0.3))
		r.done(); r.position = slot(k); _row(k).add_child(r); _row(k).move_child(r, 0); trees.append(r)
	_clear_lot(); _airs(land)


## Haze in front of a step: it hides the foot of what stands there and thins out upwards, so the roofs of the next step stand clear before it.
func _airs(land: int) -> void:
	for s in [1, 2, 3]:
		var r := airs[s]; r.v.clear(); r.c.clear(); var y := ROWS[s]; var c := HAZE[land]; var much: float = [0.0, 0.26, 0.30, 0.32][s]; var x1: float = [0.0, 598.0, 566.0, 534.0][s]; var at := [[-46.0, 0.0], [-10.0, 0.42], [12.0, 0.95], [44.0, 0.90], [102.0, 0.0]]
		for i in 4:
			var a := Color(c, much * at[i][1]); var b := Color(c, much * at[i + 1][1]); var ya: float = y + at[i][0]; var yb: float = y + at[i + 1][0]; r.quad(Vector2(X0, ya), Vector2(x1, ya), Vector2(x1, yb), Vector2(X0, yb), a, a, b, b); r.quad(Vector2(x1, ya), Vector2(x1 + 70, ya), Vector2(x1 + 100, yb), Vector2(x1, yb), a, Color(c, 0.0), Color(c, 0.0), b)
		r.done()


## While a boss only waits, all of it fits under the box of the next raid. In the fight it has its full size.
const WAITS := 225.0
func set_week(w: Dictionary, n: int, progress: float, stage: int) -> void:
	super(w, n, progress, stage); if not playing: tower.scale = Vector2.ONE * minf(ts, WAITS / maxf(1.0, tower.top()))
func play_raid(info: Dictionary, n: int, star: int) -> void:
	if playing: return
	var from := tower.position; var small := tower.scale; _arena(true); ps = 1.75; super(info, n, star); ps = PEOPLE
	if motion: tower.position = from; tower.scale = small; var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE); t.tween_property(tower, "position:x", FIGHT, 0.9); t.tween_property(tower, "scale", Vector2.ONE * ts, 0.9)
func end_raid() -> void: _arena(false); super()


## A fight takes place out on the open road: the boss steps back from the town and shows its full size, the town pales behind the fighters, and the next town is farther off.
const HOME := 800.0
const FIGHT := 950.0
var veil: Relief
func _arena(on: bool) -> void:
	tower_x = FIGHT if on else HOME; ts = 2.9 if on else 2.25; tower.position = Vector2(tower_x, base); tower.scale = Vector2.ONE * (ts if on else minf(ts, WAITS / maxf(1.0, tower.top()))); foot.position.x = tower_x; foot.scale.x = (430.0 if on else 330.0) / 92.0
	front0 = tower_x + (300.0 if on else 190.0); set_front(front0); town.position.x = HOME + 214.0 + (230.0 if on else 0.0); town2.position.x = HOME + 262.0 + (230.0 if on else 0.0)
	if on and veil == null:
		veil = Relief.new(); var c := Color("b9d3e4"); var x := [X0, 420.0, 640.0, 830.0]; var a := [0.62, 0.55, 0.30, 0.0]
		for i in 3: veil.quad(Vector2(x[i], 60), Vector2(x[i + 1], 60), Vector2(x[i + 1], 604), Vector2(x[i], 604), Color(c, 0.0), Color(c, 0.0), Color(c, a[i + 1]), Color(c, a[i]))
		add_child(veil.done()); move_child(veil, yard_front.get_index() + 1)
	for s in [1, 2, 3]: crews[s].visible = not on        # those who work up there take part in the fight
	if veil: veil.visible = on; veil.modulate.a = 0.0 if motion else 1.0; if on and motion: create_tween().tween_property(veil, "modulate:a", 1.0, 1.2)
## The town comes back into the light when the boss is beaten.
func clear_veil() -> void: if veil: create_tween().tween_property(veil, "modulate:a", 0.0, 1.6)


## The clouds drift so slowly that six pictures a second are enough.
func _redraw_slow() -> void:
	if playing or not motion: super(); return
	tick += 1; if not awake: return
	if tick % maxi(1, Engine.max_fps / 6) == 0: slow[0].render_target_update_mode = SubViewport.UPDATE_ONCE
	if tick % maxi(1, Engine.max_fps / 10) == 1 % maxi(1, Engine.max_fps / 10): slow[1].render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(d: float) -> void:
	super(d)
	if absf(cam - cam_to) > 0.2:
		cam = lerpf(cam, cam_to, 1.0 - exp(-d * 5.0)) if motion else cam_to
		for l: Array in layers: (l[0] as Node2D).position.x = l[2] - cam * l[1]
		far.position.x = -cam * 0.22; set_front(front)
		for v in slow: v.render_target_update_mode = SubViewport.UPDATE_ONCE
	if beckon.modulate.a > 0.0 or beckon.has_meta("on"): beckon.modulate.a = move_toward(beckon.modulate.a, (0.42 + 0.20 * sin(Time.get_ticks_msec() * 0.004)) if beckon.get_meta("on", false) else 0.0, d * 1.5)


## The near ground: four green steps held by stone, stairs, the road, the ground of the boss and lamp posts.
class Hill extends Build:
	const LAMPS: Array[float] = [-170.0, 640.0, 1010.0, 1330.0]
	const GRASS: Array[Color] = [Color("93c853"), Color("deb75c"), Color("f1f6fb")]
	const DEEP: Array[Color] = [Color("3c7c3f"), Color("93622f"), Color("8ba5c4")]
	const DIRT: Array[Color] = [Color("dcc18d"), Color("dbb47c"), Color("cfd6e2")]
	const WALL: Array[Color] = [Color("bdb5a8"), Color("c8b18c"), Color("a9b4c8")]
	const TALL := 108.0              # from one step down to the next
	var land := 0
	var shrubs: Relief
	## Bushes along the foot of each bank, all in one shape.
	func plant() -> void:
		if shrubs: shrubs.queue_free()
		shrubs = Relief.new(); var col := GRASS[land].lerp(DEEP[land], 0.62)
		for q: Array in [[406.0, 556.0, 3.0], [506.0, 590.0, 5.0], [602.0, 650.0, 9.0]]:
			var x := X0; var j := 0
			while x < q[1]:
				if Pal.hash1(j * 1.3 + q[2] * 2.0) < 0.35: x += 60.0; j += 1; continue
				var h := Pal.hash1(j * 2.9 + q[2]); shrubs.shrub(Vector2(x, q[0]), 5.0 + 6.0 * h, col.lightened(0.12 * h))
				if land == 0 and j % 3 == 0: for i in 5: var at := Vector2(x + 11.0 * (Pal.hash1(i * 3.0 + j) - 0.5), q[0] - 2.0 - 8.0 * Pal.hash1(i * 7.0 + j)); var fc := [Color("fff6e0"), Color("ff8fa3"), Color("ffd45e")][j % 9 / 3] as Color; shrubs.quad(at, at + Vector2(1.6, 0), at + Vector2(1.6, 1.6), at + Vector2(0, 1.6), fc, fc, fc, fc)
				x += 20.0 + 66.0 * Pal.hash1(j * 5.7 + q[2]); j += 1
		add_child(shrubs.done())


	func _paint() -> void:
		var top := GRASS[land]; var low := DEEP[land]
		var h := Vista.HAZE[land]; _woods(h); _step(300, 540, 612, top.lerp(h, 0.20), low.lerp(h, 0.22), 2.0, 0.55); _step(408, 572, 646, top.lerp(h, 0.10), low.lerp(h, 0.12), 5.0, 0.38); _step(508, 630, 706, top.lerp(h, 0.02), low.lerp(h, 0.03), 9.0, 0.20)
		# trodden ground under the next boss
		poly([560, 612, 604, 590, 1200, 590, 1250, 612], DIRT[land].darkened(0.20)); poly([560, 612, 604, 590, 800, 590, 780, 612], DIRT[land].darkened(0.08)); line(604, 590.6, 1200, 590.6, DIRT[land].lightened(0.35), 1.6)
		for i in 45: var x := 590.0 + i * 13.6; dot(x + 6 * Pal.hash1(i * 3.1), 596 + 11 * Pal.hash1(i * 7.7), 1.4 + 1.5 * Pal.hash1(i * 1.3), WALL[land].darkened(0.30 * Pal.hash1(i * 5.9)))
		_road(top, low)


	## far: how much of the detail the air takes away.
	func _step(y: float, x1: float, x2: float, c: Color, low: Color, s: float, far: float) -> void:
		var v := PackedVector2Array(); var cols := PackedColorArray(); var x := X0; var mid := c.lerp(low, 0.30); var foot := c.lerp(low, 0.52)
		while x <= x1: v.append(Vector2(x, y - 1.6 * sin(x * 0.021 + s) - 1.2)); cols.append(c); x += 20.0
		for i in 9: var u := i / 8.0; v.append(Vector2(lerpf(x1, x2, u), y + TALL * u * u * (3.0 - 2.0 * u))); cols.append(c.lerp(low, u * 0.45))
		var lip := v.duplicate(); v.append(Vector2(x2, y + TALL + 4)); cols.append(foot); v.append(Vector2(X0, y + TALL + 4)); cols.append(foot); shades(v, cols)
		# the grass falls away below, darker towards the foot, with a few broad lights on it
		grad(X0, y + 16, x1 - 6 - X0, 44, mid, mid); grad(X0, y + 60, x1 + 16 - X0, 48, mid, foot)
		var q0 := X0 + 40.0 + 90.0 * Pal.hash1(s); var i_ := 0
		while q0 < x1 - 60.0:
			var w := 84.0 + 70.0 * Pal.hash1(i_ * 5.1 + s); var kind := int(Pal.hash1(i_ * 2.3 + s * 1.7) * 3.99); if kind < 3: _field(q0, minf(q0 + w, x1 - 14.0), y, [c.lightened(0.10), c.lerp([Color("e9cf6a"), Color("f3cf72"), Color("ffffff")][land], 0.55), c.lerp(low, 0.55)][kind], mid, far)
			q0 += w + 14.0 + 60.0 * Pal.hash1(i_ * 7.9 + s); i_ += 1
		# the wall that holds it, in the shade of the grass that hangs over
		var wall_ := WALL[land].lerp(mid, 0.18 + far * 0.55); grad(X0, y + 8, x1 - 10 - X0, 14, wall_.darkened(0.30), wall_.darkened(0.24)); x = X0; var n := 0
		while x < x1 - 8: var w := 20.0 + 15.0 * Pal.hash1(n * 3.7 + s); box(x, y + 10, w - 1.4, 11.0, wall_.darkened(0.02 + (0.12 * (1.0 - far)) * Pal.hash1(n * 7.3 + s))); box(x, y + 10, w - 1.4, 1.3, wall_.lightened(0.16)); x += w; n += 1
		grad(X0, y + 8, x1 - 10 - X0, 9, Color(0.10, 0.12, 0.30, 0.34), Color(0.10, 0.12, 0.30, 0.0))
		# the path along the houses
		grad(X0, y - 2, x1 - 4 - X0, 7, DIRT[land].lerp(c, 0.25 + far * 0.3), DIRT[land].lerp(c, 0.45 + far * 0.3)); box(X0, y - 2, x1 - 4 - X0, 1.0, DIRT[land].lerp(c, far * 0.4).lightened(0.20))
		var under := PackedVector2Array(); for q in lip: under.append(q + Vector2(0, 6.5))
		band_(under, c.darkened(0.14), 7.0); for q in under.size(): under[q].y -= 2.4
		band_(under, c.lightened(0.16), 2.4); x = X0; var j := 0
		while x < x1: _tuft(x, y + 13, 3.0 + 4.0 * Pal.hash1(j * 4.3 + s), c.darkened(0.16)); x += 17.0 + 40.0 * Pal.hash1(j * 9.9 + s); j += 1
		# stairs down
		for i in 11: var sx := x1 - 34 + i * 6.0; box(sx, y + 1 + i * 9.4, 26, 3.6, wall_.lightened(0.34).darkened(0.02 * i)); box(sx, y + 4.6 + i * 9.4, 26, 6.2, wall_.darkened(0.22))


	## A field on the slope, with its furrows running down it.
	func _field(a: float, b: float, y: float, c: Color, mid: Color, far: float) -> void:
		c = c.lerp(mid, 0.25 + 0.30 * far); var lean := 16.0; var y0 := y + 33.0; var y1 := y + 80.0
		fan([a, y0 + 2, (a + b) * 0.5, y0 - 1, b, y0 + 2, b + lean, y1, (a + b) * 0.5 + lean, y1 + 3, a + lean, y1], [c, c, c, Color(c, 0.35), Color(c, 0.35), Color(c, 0.35)])
		var n := int((b - a) / 9.0); for i in range(1, n): var x := lerpf(a, b, float(i) / n); fan([x - 0.9, y0 + 2, x + 0.9, y0 + 2, x + lean + 1.6, y1, x + lean - 1.6, y1], [c.darkened(0.12), c.darkened(0.12), Color(c.darkened(0.12), 0.0), Color(c.darkened(0.12), 0.0)])


	## A far wood behind the town, pale as the air before it: the end of the hill.
	func _woods(h: Color) -> void:
		for q: Array in [[0.74, 262.0, 26.0, 7.0], [0.56, 279.0, 21.0, 3.0]]:
			var c := DEEP[land].lerp(GRASS[land], 0.35).lerp(h, q[0]); var v := PackedVector2Array(); var x := X0; var i := 0; v.append(Vector2(X0, 304))
			while x < 566.0:
				var top := lerpf(q[1], 300.0, smoothstep(330.0, 575.0, x)) - 9.0 * sin(x * 0.007 + q[3]); var w: float = q[2] * (0.6 + 0.6 * Pal.hash1(i * 3.1 + q[3])); var up := w * (0.9 + 0.5 * Pal.hash1(i * 7.7)) * (1.0 - 0.6 * smoothstep(400.0, 566.0, x))
				if land == 2: v.append(Vector2(x, top)); v.append(Vector2(x + w * 0.5, top - up * 1.5)); v.append(Vector2(x + w, top))
				else: for a in 6: v.append(Vector2(x + w * 0.5, top) - Vector2(cos(a * PI / 5.0) * w * 0.5, sin(a * PI / 5.0) * up * 0.8))
				x += w; i += 1
			v.append(Vector2(x, 304)); flat_(v, c)


	func _shade_band(y0: float, y1: float, x1: float) -> void: var a := Color(0.05, 0.16, 0.26, 0.0); var b := Color(0.05, 0.16, 0.26, 0.26); shades(PackedVector2Array([Vector2(X0, y0), Vector2(x1, y0), Vector2(x1 + 40, y1), Vector2(X0, y1)]), PackedColorArray([a, a, b, b]))
	func _tuft(x: float, y: float, h: float, c: Color) -> void: line(x, y + 1, x - 2.4, y - h, c, 1.2); line(x + 1.5, y + 1, x + 2, y - h * 1.15, c, 1.2); line(x + 3, y + 1, x + 6, y - h * 0.8, c, 1.2)


	func _road(top: Color, low: Color) -> void:
		var y := 602.0; var d := DIRT[land]; grad(X0, y, X1 - X0, 60, top.darkened(0.06), low.lerp(top, 0.25)); grad(X0, y + 60, X1 - X0, 98, low.lerp(top, 0.25), low.darkened(0.55))
		grad(X0, y, X1 - X0, 25, d.lightened(0.10), d.darkened(0.06)); box(X0, y, X1 - X0, 1.8, d.lightened(0.45)); var x := X0; var i := 0
		for q: Array in [[7.0, 3.2], [17.0, 3.8]]: box(X0, y + q[0], X1 - X0, q[1], d.darkened(0.13)); box(X0, y + q[0] + q[1], X1 - X0, 0.9, d.lightened(0.30))
		while x < X1:
			var r := Pal.hash1(i * 5.1); band_(PackedVector2Array([Vector2(x, y + 3 + 20 * r), Vector2(x + 7 + 16 * Pal.hash1(i * 2.3), y + 3 + 20 * r)]), d.darkened(0.10) if i % 2 == 0 else d.lightened(0.24), 1.1)
			if i % 4 == 0: dot(x, y + 4 + 18 * Pal.hash1(i * 8.3), 1.3 + r, WALL[land].darkened(0.12))
			x += 9.0 + 14.0 * Pal.hash1(i * 6.1); i += 1
		x = X0; i = 0
		while x < X1: _tuft(x, y + 28, 6.0 + 6.0 * Pal.hash1(i * 3.3), top.lightened(0.06) if i % 2 == 0 else top.darkened(0.16)); x += 7.0 + 22.0 * Pal.hash1(i * 9.9); i += 1
		x = X0; i = 0
		while x < X1 and land < 2:
			var fc := [Color("fff6e0"), Color("ff8fa3"), Color("ffd45e"), Color("9fb8ff")][int(Pal.hash1(i * 1.7) * 3.99)] as Color
			for j in 2 + int(4.0 * Pal.hash1(i * 6.1)): var q := Vector2(x + 26.0 * Pal.hash1(i * 3.9 + j * 5.0), y + 32 + 30 * Pal.hash1(i * 2.7 + j * 3.0)); line(q.x, q.y, q.x - 1, q.y + 5, low, 0.9); dot(q.x, q.y, 1.3 + 0.8 * Pal.hash1(i + j * 2.2), fc)
			x += 40.0 + 130.0 * Pal.hash1(i * 4.4); i += 1
		var iron := Color("343b52")
		for lx: float in LAMPS: line(lx, y + 2, lx, y - 58, iron, 3.0); line(lx, y - 56, lx + 10, y - 56, iron, 2.2); box(lx + 5.5, y - 53, 7, 9, Color("ffe49a")); box(lx + 4.5, y - 55, 9, 2.4, iron); box(lx + 4.5, y - 44.4, 9, 2, iron)


## Dark leaves and grass close to the eye, to give the picture depth.
class Near extends Relief:
	var trees := Relief.new()        # out of the way when a raid comes past the town
	func _init() -> void:
		var c0 := Color("12302f"); var c1 := Color("1d4a38"); var c2 := Color("2f6b42"); var edge := func(x: float) -> float: return 700.0 - 46.0 * pow(clampf(absf(x - 640.0) / 700.0, 0.0, 1.6), 2.2) + 4.0 * sin(x * 0.03)
		var back := func(x: float) -> float: return edge.call(x) - 15.0 - 6.0 * sin(x * 0.011 + 2.0)
		land(back, X0, X1, 780, c2, c1)
		for i in 90: var x := X0 + i * 26.0 + 20.0 * Pal.hash1(i * 7.3); var y: float = back.call(x) + 2; var h := 6.0 + 12.0 * Pal.hash1(i * 3.7); for j in 3: flat(Vector2(x + j * 3 - 1.2, y), Vector2(x + j * 3 + 1.2, y), Vector2(x + j * 5 - 4, y - h * (0.7 + 0.3 * (j % 2))), c2)
		land(edge, X0, X1, 780, c1, c0)
		for i in 210:
			if Pal.hash1(floorf(i / 4.0) * 3.1) < 0.42: continue
			var x := X0 + i * 11.0 + 7.0 * Pal.hash1(i * 1.3); var y: float = edge.call(x) + 3; var h := 9.0 + 20.0 * Pal.hash1(i * 2.9); var l := 9.0 * (Pal.hash1(i * 4.1) - 0.45); flat(Vector2(x - 1.7, y), Vector2(x + 1.7, y), Vector2(x + l, y - h), c1)
		done()
		for q: Array in [[-235, 420], [-350, 480], [1450, 400], [1580, 470]]: trees.tree(Vector2(q[0], 740), q[1], c2, c0)
		add_child(trees.done())


## Ground made ready for the next house: bare earth, the first stones of its foot and some wood.
class Lot extends Build:
	func _paint() -> void:
		var d := Color("b8935f"); oval(1, -2.6, 41, 6.4, Color(d.darkened(0.12), 0.55)); oval(1, -3.0, 36, 5.2, d); oval(-3, -3.8, 28, 3.4, d.lightened(0.14)); var s := Color("c3bdb2")
		for q: Array in [[-31, -5, 9], [-20, -5.6, 8], [-10, -5.8, 9], [14, -5.6, 9], [24, -5, 8]]: box(q[0], q[1] - 3.0, q[2], 4.4, s.darkened(0.22)); box(q[0], q[1] - 3.0, q[2], 1.6, s.lightened(0.14))
		for q: Array in [[-33, 0.6, 10], [-21, 1.2, 9], [23, 1.0, 10]]: box(q[0], q[1] - 4.4, q[2], 5.0, s.darkened(0.12)); box(q[0], q[1] - 4.4, q[2], 1.7, s.lightened(0.22))
		for x: float in [-36.0, 38.0]: line(x, 0, x, -13, Pal.WOOD, 2.8); line(x - 0.7, 0, x - 0.7, -13, Pal.WOOD_L, 1.0); line(x * 0.8, -6, x * 0.8, -17, Pal.WOOD, 2.2); line(x, -11, x * 0.8, -15.5, Color("d8c69c"), 0.9)
		line(-28.8, -15.5, 0, -12.8, Color("d8c69c"), 0.9); line(0, -12.8, 30.4, -15.5, Color("d8c69c"), 0.9)
		for i in 3: box(-6 + i * 1.6, 0.2 - i * 2.4, 25 - i * 3.0, 2.0, Color("a5743f").darkened(0.06 * i)); box(-6 + i * 1.6, 0.2 - i * 2.4, 25 - i * 3.0, 0.7, Color("d6a86c"))


## Four stakes, a rope and a small sign: room for one more station.
class Plot extends Art:
	var ready_ := false
	func _paint() -> void:
		var rope := Color("c9b48a") if not ready_ else Color("f1ddb0"); poly([-29, -1, -24, -13, 25, -13, 30, -1], Color("8a6a44", 0.85)); poly([-22, -3, -19, -11, 20, -11, 23, -3], Color("a9845a", 0.9))
		for x: Array in [[-24, -13, 12], [25, -13, 12]]: line(x[0], x[1], x[0], x[1] - x[2], Pal.WOOD, 2.6); line(x[0] - 0.6, x[1], x[0] - 0.6, x[1] - x[2], Pal.WOOD_L, 1.0)
		line(-24, -22, 0, -19, rope, 1.0); line(0, -19, 25, -22, rope, 1.0); line(-29, -12, -24, -22, rope, 1.0); line(30, -12, 25, -22, rope, 1.0)
		for x in [-29, 30]: line(x, 0, x, -15, Pal.WOOD, 3.2); line(x - 0.8, 0, x - 0.8, -15, Pal.WOOD_L, 1.1)
		line(-29, -12, 0, -8.5, rope, 1.1); line(0, -8.5, 30, -12, rope, 1.1)
		line(0, 0, 0, -30, Pal.WOOD, 2.8); line(-0.8, 0, -0.8, -30, Pal.WOOD_L, 1.0); poly([-11, -40, 10, -41, 11, -28, -10, -27], Color("4a3222")); poly([-9.8, -38.8, 9, -39.8, 9.8, -29.2, -9, -28.2], Color("cfa877") if not ready_ else Color("f0c98e")); line(-3.8, -34, 3.8, -34.2, Color("4a3222"), 1.8); line(0, -37.8, 0, -30.4, Color("4a3222"), 1.8)


## A few swallows cross the sky now and then, by day and when it is dry. Every flight is a little different.
class Rooks extends Node2D:
	var go := true; var fair := true; var t := 70.0; var many := 5; var high := 252.0; var way := 1.0
	func _process(d: float) -> void:
		visible = go and t > 95.0
		if go and (fair or visible): t += d
		if t > 95.0 + 46.0: t = randf_range(0.0, 60.0); many = randi_range(3, 7); high = randf_range(170.0, 290.0); way = [1.0, -1.0].pick_random()
		if visible: queue_redraw()
	func _draw() -> void:
		var u := (t - 95.0) / 46.0; var x := lerpf(-460.0, 1500.0, u); var y := high + 40.0 * sin(u * 5.0); draw_set_transform(Vector2(1040.0 if way < 0.0 else 0.0, 0), 0.0, Vector2(way, 1))
		for i in many:
			var m := Vector2(x - i * 25.0 - 9.0 * sin(i * 2.1), y + 13.0 * sin(i * 1.9 + t * 0.35) + i * 3.0); var w := 5.5 + (i % 3) * 1.4; var f := sin(t * (7.0 + i * 0.6) + i * 1.7) * (1.0 if fmod(t * 0.4 + i * 0.37, 1.0) < 0.62 else 0.12)        # they glide between beats
			draw_polyline(PackedVector2Array([m + Vector2(-w, -w * 0.62 * f), m + Vector2(-w * 0.45, -w * 0.45 * f - 1.0), m, m + Vector2(w * 0.45, -w * 0.45 * f - 1.0), m + Vector2(w, -w * 0.62 * f)]), Color("34405e"), 1.7, true); draw_line(m + Vector2(-1.6, 0.3), m + Vector2(2.6, 0.2), Color("34405e"), 2.0, true)


class Nudge extends Node2D:
	var t := 0.0
	func _process(d: float) -> void: if visible: t += d; offset = 3.0 * sin(t * 3.0); queue_redraw()
	var offset := 0.0
	func _draw() -> void:
		var m := Vector2(0, offset); draw_circle(m, 11.5, Color("141b30", 0.90), true, -1, true); draw_arc(m, 11.5, 0, TAU, 28, Pal.EMBER, 1.6, true); draw_polyline(PackedVector2Array([m + Vector2(-4.6, 0.6), m + Vector2(0, -4.6), m + Vector2(4.6, 0.6)]), Pal.EMBER, 2.4, true); draw_line(m + Vector2(0, -3.6), m + Vector2(0, 5.4), Pal.EMBER, 2.4, true)


## The banner of your clan: its colour, its sign and a gold edge. Not there before you have one.
class Banner extends Build:
	var cloth := Color("b0483c"); var mark := "loaf"
	func show_mark(c: Color, m: String) -> void:
		cloth = c; mark = m; visible = true; Build.dye(c); queue_redraw()
		if is_inside_tree(): get_tree().call_group("cloth", "set_self_modulate", Build.guild)
	func _paint() -> void:
		var c := cloth.lightened(0.10); c.s = minf(1.0, c.s * 1.25); var gold := Color("f0bd52")
		box(-2, -92, 4, 92, Pal.WOOD_D); box(-2, -92, 1.4, 92, Pal.WOOD_L); dot(0, -94, 3, gold); box(-3, -87, 46, 3.0, Pal.WOOD_D); box(-3, -87, 46, 1.0, Pal.WOOD_L); dot(43, -85.6, 2, gold)
		poly([4, -84, 38, -84, 38, -42, 21, -33, 4, -42], gold); fan([5.6, -84, 36.4, -84, 36.4, -43, 21, -34.8, 5.6, -43], [c.lightened(0.14), c, c.darkened(0.16), c.darkened(0.10), c.lightened(0.04)]); poly([28, -84, 36.4, -84, 36.4, -43, 28, -38.6], Color(0.10, 0.08, 0.30, 0.18))
		dot(21, -61, 12.4, Color("fff3d8")); ink.lay(self); Kit.emblem(self, mark, Vector2(21, -61), 0.74, c.darkened(0.45))
