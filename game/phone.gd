class_name Phone extends RefCounted
## Whether this runs on a phone or tablet, and what is different there. On the PC `-- --phone` pretends, for tests and pictures.

static var real := OS.get_name() == "Android"
static var on := real or "--phone" in OS.get_cmdline_user_args()

# what a PC can only pretend: --dpi=420, and how much the camera hole and the round corners take from each side, --notch=90
static var dpi := _told("--dpi=")                # 0: ask the screen
static var hole := Vector4(_told("--notch="), 0, _told("--notch="), 0)        # left, top, right, bottom, in dots
static var keys := 0                             # how tall the pretended keyboard is, in dots
static var edge := Vector4.ZERO                  # the same four sides in the units of the game: nothing you need lies there
static var tall_ := false                        # it is held upright: the tabs are at the foot, the upgrades are a sheet, and a page is one column. Never true on a PC
static func _told(what: String) -> float:
	for a in OS.get_cmdline_user_args(): if a.begins_with(what): return float(a.trim_prefix(what))
	return 0.0


# ---- words

const WORDS := [["\\bClick(s|)\\b", "Tap$1"], ["\\bclick(s|)\\b", "tap$1"], ["\\bClick(ed|ing)\\b", "Tapp$1"], ["\\bclick(ed|ing)\\b", "tapp$1"], [" Space buys it, too\\.", ""], ["\\s*\\((Esc|E|\\d)\\)$", ""], ["^Space$", ""]]
static var _find: Array = []
## The same sentence for somebody who has a finger and no mouse and no keys. All words of the game come from its json files, so this is the only place that has to know.
static func word(s: String) -> String:
	if not on: return s
	if _find.is_empty(): for q: Array in WORDS: _find.append([RegEx.create_from_string(q[0]), q[1]])
	for q: Array in _find: s = q[0].sub(s, q[1], true)
	return s
## All sentences in there. A single small word is an id, and stays.
static func words(x: Variant) -> Variant:
	if not on: return x
	if x is Dictionary or x is Array:
		for k: Variant in (x.keys() if x is Dictionary else range(x.size())):
			var v: Variant = x[k]
			if v is String: x[k] = word(v) if v.contains(" ") or v.contains("(") or v != v.to_lower() else v
			else: words(v)
	return x
static func read(path: String) -> Variant: return words(JSON.parse_string(FileAccess.get_file_as_string(path)))


## How tall a button is: on a phone never lower than a finger needs. What is around it adds the rest, see Fingers.
static func tall(h: float, least := 44.0) -> float: return maxf(h, least) if on else h


## How many dots one unit is. The words are measured against the size of the glass, not of the picture: 14 units are about 11.6 dp on a phone and 14 on a tablet.
## No window is ever lower than 480 units (458 with large text), because the pages need that much.
## Held upright the glass is 440 to 800 units wide, about 480 on most phones.
static func scale(z: Vector2i, ui := 1) -> float:
	if on and z.y > z.x: var up := (dpi if dpi > 0.0 else maxf(120.0, DisplayServer.screen_get_dpi() if real else 420.0)) / 160.0; return maxf(0.5, clampf(up * 0.86 * [0.92, 1.0, 1.08][clampi(ui, 0, 2)], z.x / 800.0, z.x / 440.0))
	var dp := (dpi if dpi > 0.0 else maxf(120.0, DisplayServer.screen_get_dpi() if real else 420.0)) / 160.0; var tall := z.y / dp
	var k: float = minf(dp * lerpf(0.83, 1.0, clampf((tall - 420.0) / 280.0, 0.0, 1.0)), z.y / 480.0) * [0.90, 1.0, 1.08][clampi(ui, 0, 2)]
	return maxf(0.5, minf(minf(k, z.x / 960.0), z.y / 458.0))


## Looks where the camera hole is, after every turn of the phone. k: dots for one unit.
static func look(z: Vector2i, k: float) -> void:
	tall_ = on and z.y > z.x; var e := hole if not tall_ else Vector4(0, maxf(hole.x, hole.y), 0, hole.w)
	if real: var r := DisplayServer.get_display_safe_area(); e = Vector4(r.position.x, r.position.y, z.x - r.end.x, z.y - r.end.y)
	edge = Vector4(clampf(e.x, 0.0, z.x * 0.12), clampf(e.y, 0.0, z.y * 0.1), clampf(e.z, 0.0, z.x * 0.12), clampf(e.w, 0.0, z.y * 0.1)) / k; if tall_: edge.w = maxf(edge.w, 14.0)        # the corners are round, and the way home starts at the foot


# ---- how it is held, and what it feels like

const TURNS := [DisplayServer.SCREEN_PORTRAIT, DisplayServer.SCREEN_SENSOR_LANDSCAPE, DisplayServer.SCREEN_SENSOR]
## 0 upright, 1 sideways, 2 as it is held.
static func turn(how: int) -> void:
	if real and DisplayServer.screen_get_orientation() != TURNS[clampi(how, 0, 2)]: DisplayServer.screen_set_orientation(TURNS[clampi(how, 0, 2)])

const FEEL := {tap = [8, 0.25], buy = [14, 0.45], turn = [10, 0.3], good = [26, 0.6], hit = [18, 0.55], hard = [42, 0.95], no = [20, 0.35]}        # how long in milliseconds, and how strong
static var buzz_on := true
static var _felt := 0
static var feels: Array[String] = []             # what was felt, for the tests
## A short shake of the phone under the finger. Never more often than the hand can tell apart.
static func buzz(what: String) -> void:
	if not on or not buzz_on: return
	var t := Time.get_ticks_msec(); if t - _felt < 45 and what == "tap": return
	_felt = t; if not real: feels.append(what); return
	Input.vibrate_handheld(int(FEEL[what][0]), float(FEEL[what][1]))
