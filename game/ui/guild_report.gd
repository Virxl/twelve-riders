class_name GuildReport extends HFlowContainer
## Asks why you report a message, a player or a clan, in one line of buttons, and sends it. What is sent is only the reason: the messages come from the server's own copy.

signal closed


static func sheet(page: GuildPage, kind: String, id: String, who: String) -> void:
	page.sheet(page.u.report, func(v: VBoxContainer, pop: Panels) -> void:
		var r := GuildReport.new(page, kind, id); v.add_child(r); r.closed.connect(pop.shut)
	, who)


## kind and id are those of GuildLink.report().
func _init(page: GuildPage, kind: String, id: String) -> void:
	var u := page.u; add_theme_constant_override("h_separation", 6); add_theme_constant_override("v_separation", 6); size_flags_horizontal = SIZE_EXPAND_FILL; add_child(GuildBits.middle(Kit.text(u.report_ask, 14, Pal.MUTED)))
	if Phone.tall_: add_theme_constant_override("v_separation", 10)
	for k: String in u.report_why:
		if k == "name" and kind == "line": continue        # that is about a player, not a message
		var b := Kit.button(u.report_why[k], "soft", 14); b.custom_minimum_size.y = Phone.tall(28.0); b.pressed.connect(func() -> void: page.ask("report", {kind = kind, id = id, why = k}); closed.emit()); add_child(b)
	var no := Kit.button(u.cancel, "quiet", 14); no.custom_minimum_size.y = Phone.tall(28.0); no.pressed.connect(closed.emit); add_child(no)
