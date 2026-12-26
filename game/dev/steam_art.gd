extends Node
## Every picture for the Steam store and library, put together from the drawings of the game itself: steam_art.tscn -- --offscreen out=<folder> [only=header,main]
## Sizes from partner.steamgames.com/doc/store/assets. Nothing here is painted anew except the lettering.
var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content.json")); var out := "user://steam"; var only: Array = []
var word: Texture2D; var full: Texture2D; var shield: Texture2D


func _ready() -> void:
	get_window().size = Vector2i(320, 180); get_window().position = Vector2i(20000, 0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.trim_prefix("out=")
		if a.begins_with("only="): only = Array(a.trim_prefix("only=").split(","))
	DirAccess.make_dir_recursive_absolute(out); var i := Image.new(); i.load_svg_from_string(FileAccess.get_file_as_string("res://../tools/icon/icon.svg"), 2.0); i.generate_mipmaps(); shield = ImageTexture.create_from_image(i)
	word = _tex(await _word()); full = _tex(await _full())
	(full.get_image()).save_png(out + "/library_logo.png")
	#             name             size                 boss  boss: x, foot, times   people: x of the first, foot, times, gap, how many   logo: middle, width, with shield   dark above
	await _fight("header_capsule", Vector2i(920, 430), 5, Vector3(775, 410, 2.6), [62, 406, 4.7, 122, 4], [Vector2(296, 100), 566], 0.35)
	await _fight("library_header", Vector2i(920, 430), 5, Vector3(775, 410, 2.6), [62, 406, 4.7, 122, 4], [Vector2(296, 100), 566], 0.35)
	await _fight("small_capsule", Vector2i(462, 174), -1, Vector3.ZERO, [], [Vector2(231, 86), 448], 0.55)
	await _fight("main_capsule", Vector2i(1232, 706), 5, Vector3(990, 664, 4.1), [92, 660, 7.4, 172, 4], [Vector2(400, 150), 748], 0.35)
	await _fight("vertical_capsule", Vector2i(748, 896), 5, Vector3(430, 716, 4.0), [96, 866, 7.6, 184, 4], [Vector2(374, 122), 704], 0.4)
	await _fight("library_capsule", Vector2i(600, 900), 5, Vector3(342, 712, 3.3), [78, 868, 6.6, 146, 4], [Vector2(300, 124), 570], 0.4)
	await _fight("trailer_back", Vector2i(1920, 1080), 5, Vector3(1500, 1010, 5.2), [120, 1006, 8.0, 212, 4], [], 0.35)
	await _town("library_hero", Vector2i(3840, 1240), Rect2(130, 262, 1160, 374.6), 5, false)
	await _town("page_background", Vector2i(1438, 810), Rect2(0, 0, 1280, 721), 5, true)
	if _want("app_icon"): var v := _view(Vector2i(184, 184)); v.add_child(_rect(Vector2(184, 184), Color("16224a"))); _pic(v, shield, Rect2(5, 5, 174, 174)); await _save(v, "app_icon", true)
	# for Google Play
	await _fight("feature_graphic", Vector2i(1024, 500), 5, Vector3(842, 476, 2.9), [78, 474, 5.6, 122, 4], [Vector2(330, 112), 560], 0.35)
	if _want("icon_512"): var v := _view(Vector2i(512, 512)); v.add_child(_rect(Vector2(512, 512), Color("16224a"))); _pic(v, shield, Rect2(40, 40, 432, 432)); await _save(v, "icon_512")
	print("DONE"); get_tree().quit()


func _want(n: String) -> bool: return only.is_empty() or n in only
## Drawn twice as large and brought down, so that every edge is smooth.
func _view(z: Vector2i, times := 1) -> SubViewport: var v := SubViewport.new(); v.size = z * times; v.size_2d_override = z; v.size_2d_override_stretch = true; v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); return v
func _rect(z: Vector2, col: Color) -> ColorRect: var r := ColorRect.new(); r.size = z; r.color = col; return r
func _tex(i: Image) -> Texture2D: i.generate_mipmaps(); return ImageTexture.create_from_image(i)
func _pic(on: Node, t: Texture2D, r: Rect2) -> TextureRect: var p := TextureRect.new(); p.texture = t; p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; p.position = r.position; p.size = r.size; p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; on.add_child(p); return p
func _shot(v: SubViewport) -> Image: await get_tree().create_timer(0.7).timeout; await RenderingServer.frame_post_draw; var i := v.get_texture().get_image(); v.queue_free(); return i
func _save(v: SubViewport, n: String, jpg := false) -> void:
	var z := v.size_2d_override; var i := await _shot(v); if i.get_size() != z: i.resize(z.x, z.y, Image.INTERPOLATE_LANCZOS)
	i.convert(Image.FORMAT_RGB8); if jpg: i.save_jpg("%s/%s.jpg" % [out, n], 0.95)
	else: i.save_png("%s/%s.png" % [out, n])
	print(n, " ", i.get_size())
func _shade(on: Node, r: Rect2, a: float, down := true) -> void:
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0, 1]); g.colors = PackedColorArray([Color(0.05, 0.13, 0.42, a), Color(0.05, 0.13, 0.42, 0)]); var t := GradientTexture2D.new(); t.gradient = g; t.width = 8; t.height = 256; t.fill_from = Vector2(0, 0 if down else 1); t.fill_to = Vector2(0, 1 if down else 0); _pic(on, t, r)


# ---- the lettering: gold like the frames of the game, on its navy

func _letters(on: Node, z: Vector2, size_: int, outline: int, col: Color, shift := 0.0) -> Label:
	var f := SystemFont.new(); f.font_names = PackedStringArray(["Palatino Linotype"]); f.font_weight = 700; f.multichannel_signed_distance_field = false; var v := FontVariation.new(); v.base_font = f; v.spacing_glyph = int(size_ * 0.012)
	var l := Label.new(); l.text = "GUILDMOOR"; l.size = z; l.position.y = shift; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.add_theme_font_override("font", v); l.add_theme_font_size_override("font_size", size_); l.add_theme_constant_override("outline_size", outline); l.add_theme_color_override("font_outline_color", col); l.add_theme_color_override("font_color", col); on.add_child(l); return l
func _word() -> Image:
	var z := Vector2(1600, 340); var v := _view(Vector2i(z)); _letters(v, z, 232, 58, Color("0b1230"), 9); _letters(v, z, 232, 52, Color("0b1230")); _letters(v, z, 232, 30, Color("c98a2b")); _letters(v, z, 232, 15, Color("4a2510")); var l := _letters(v, z, 232, 0, Color.WHITE)
	var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = "shader_type canvas_item; varying float y; void vertex() { y = VERTEX.y; } void fragment() { float u = clamp((y - 92.0) / 160.0, 0.0, 1.0); vec3 a = mix(vec3(1.0, 0.985, 0.88), vec3(1.0, 0.83, 0.40), smoothstep(0.0, 0.52, u)); a = mix(a, vec3(0.93, 0.60, 0.16), smoothstep(0.52, 1.0, u)); a += vec3(0.10) * (1.0 - step(0.50, u)); COLOR.rgb = a; }"; l.material = m
	var i := await _shot(v); return i.get_region(i.get_used_rect().grow(4))
func _full() -> Image:        # the shield over the name
	var z := Vector2(1280, 720); var v := _view(Vector2i(z)); var h := 1240.0 * word.get_height() / word.get_width(); _pic(v, shield, Rect2(400, 4, 480, 480)); _pic(v, word, Rect2(20, 440, 1240, h)); var i := await _shot(v); return i


# ---- pictures

func _fight(n: String, z: Vector2i, boss: int, b: Vector3, crowd: Array, logo: Array, dark: float) -> void:
	if not _want(n): return
	var v := _view(z, 2); v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR; var land := RaidPic.new(c.weeks[0], 0, Vector2(z), false, false, 0.0, 0.0, []); v.add_child(land); land.size = Vector2(z); await get_tree().process_frame; land.tower.visible = false; land._paint()
	_shade(v, Rect2(0, 0, z.x, z.y * 0.62), dark); var m := Monster.new().make(str(c.weeks[maxi(boss, 0)].silhouette), boss > 5); m.t = 1.2; m.step(0.0); m.do("roar"); m.step(0.62); m.moves = false
	var s := Node2D.new(); s.visible = boss >= 0; s.add_child(Pal.shadow(Vector2.ZERO, 150, 14, 0.8)); s.add_child(m); s.position = Vector2(b.x, b.y); s.scale = Vector2.ONE * b.z; v.add_child(s)
	if not crowd.is_empty():
		_shade(v, Rect2(0, z.y * 0.72, z.x, z.y * 0.28), 0.35, false)
		var who := [[0, 1, 1, 3, 2, 2], [1, 0, 4, 5, 6, 1], [0, 3, 5, 2, 0, 1], [2, 4, 2, 0, 5, 1]]        # class, skin, hair, hair color, cloak, hat
		for i: int in crowd[4]:
			var q: Array = who[i]; var p := Person.new().setup("", Pal.CLOAKS[q[4]], Pal.EMBER, i, {skin = q[1], hair = q[2], tint = q[3], hat = q[5], beard = 0, role = q[0]}); p.fine(); p.armed(); p.position = Vector2(crowd[0] + i * crowd[3], crowd[1]); p.scale = Vector2.ONE * float(crowd[2]); v.add_child(p)
	if not logo.is_empty(): var w: float = logo[1]; var h := w * word.get_height() / word.get_width(); _pic(v, word, Rect2(logo[0] - Vector2(w, h) / 2, Vector2(w, h)))
	await _save(v, n)


func _town(n: String, z: Vector2i, seen: Rect2, boss: int, quiet: bool) -> void:
	if not _want(n): return
	var v := _view(z); var w := Vista.new(); v.add_child(w); w.setup(0); var k := Vector2(z) / seen.size; w.scale = k; w.position = -seen.position * k; w.fit(seen, z); w.set_yard(20, true); var folk := []
	for i in 6: folk.append({name = "", role = i % 3, cloak = Pal.CLOAKS[i], flame = Pal.FLAMES[i], look = Person.look_of(i)})
	w.set_people(folk); w.banner.show_mark(Pal.CLOAKS[0], "sword"); var wk: Dictionary = c.weeks[boss].duplicate(); wk.land = "plains"; w.set_week(wk, boss, 1.0, 10); w.set_road(9)
	if quiet: _pic(v, _night(), Rect2(Vector2.ZERO, z)).z_index = 1000
	else:        # the logo lies here in the library
		var g := Gradient.new(); g.offsets = PackedFloat32Array([0, 0.55, 1]); g.colors = PackedColorArray([Color(0.04, 0.07, 0.2, 0.74), Color(0.04, 0.07, 0.2, 0.6), Color(0.04, 0.07, 0.2, 0)]); var t := GradientTexture2D.new(); t.gradient = g; t.fill_to = Vector2(1, 0); _pic(v, t, Rect2(0, 0, z.x * 0.46, z.y)).z_index = 1000
	await _save(v, n)
func _night() -> Texture2D:
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0, 1]); g.colors = PackedColorArray([Color(0.05, 0.08, 0.2, 0.60), Color(0.05, 0.08, 0.2, 0.80)]); var t := GradientTexture2D.new(); t.gradient = g; t.fill_to = Vector2(0, 1); return t
