extends BTShell
## Screen and controls of Atom to Universe.

var game: AtomGame
var view: AtomStage
var _amount: Label
var _rate: Label
var _name: Label
var _size: Label
var _zoom: Button
var _chain: Label
var _money: PanelContainer
var _where: PanelContainer
var _seen := 0.0

func _ready() -> void:
	tabs = ["build", "boost", "journey", "more"]
	tab_icons = {"build": "scales/atom.webp", "boost": "scales/sun.webp", "journey": "scales/galaxy.webp", "more": "scales/earth.webp"}
	save_name = "atom_to_universe"
	save_version = AtomGame.SAVE_VERSION
	lively = true
	gift_icon = "scales/sun.webp"
	goal_defs = [{"stat": "motes", "step": 15, "growth": 1.4}, {"stat": "built", "step": 5, "growth": 1.3}, {"stat": "scale", "step": 1, "top": 11}]
	colors.merge({"paper": Color("dfe4f5"), "card": Color("fbfcff"), "ink": Color("191c3a"), "soft": Color("535a86"), "line": Color("bfc8e8"), "accent": Color("5a3fd0"), "good": Color("1f7a5c"), "night": Color("0b0a22")}, true)
	for s in ["collect", "buy", "zoom", "good"]:
		BT.audio.register(s, "res://audio/%s.wav" % s)
	BT.audio.register("air", "res://audio/air.wav")
	start()
	BT.audio.music("air")

func _new_game() -> void:
	game = AtomGame.new()
	game.zoomed.connect(_on_zoom)
	game.achievement.connect(func(id: String) -> void:
		BT.audio.play("good")
		toast(BT.t("ach." + id)))

func _load_game(d: Dictionary) -> void:
	game.from_dict(d)

func _save_game() -> Dictionary:
	return game.to_dict()

func _make_stage() -> Control:
	view = AtomStage.new()
	view.game = game
	view.font = heading
	view.swept.connect(func(_v: float, _p: Vector2) -> void:
		BT.audio.play("collect", 0.9 + minf(game.chain(), 24) * 0.03, 0.5)
		BT.haptics.pulse(6))
	return view

func _worth() -> float:
	return maxf(game.rate(), game.mote_value())

func _auto() -> void:
	view.gather()
	view.gather()
	var coins := game.wallet.get_amount("coins")
	# The newest thing first, until there are enough of it to zoom out.
	var id: String = game.cfg.scales[game.at].id
	if game.things.level(id) < int(game.cfg.need):
		if game.things.next_cost(id) <= coins:
			game.build(game.at)
			return
	for i in range(game.at, -1, -1):
		if game.things.next_cost(game.cfg.scales[i].id) <= coins * 0.12:
			game.build(i)
			return
	auto_buy(game.upgrades, 0.25)

func _big() -> Callable:
	return _do_zoom if game.can_zoom() and game.wallet.get_amount("coins") >= game.zoom_cost() else Callable()

func _make_hud() -> void:
	_money = dark_panel()
	hud.add_child(_money)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -10)
	_money.add_child(v)
	_amount = title("0", 40, Color.WHITE)
	v.add_child(_amount)
	_rate = BTUI.label("", 20, Color("cfd5ff"))
	v.add_child(_rate)
	_where = dark_panel()
	hud.add_child(_where)
	var w := VBoxContainer.new()
	w.add_theme_constant_override("separation", -8)
	_where.add_child(w)
	_name = title("", 28, Color.WHITE)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(_name)
	_size = BTUI.label("", 19, Color("cfd5ff"))
	_size.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(_size)
	_zoom = BTUI.button("", col("good"), Color.WHITE, 26)
	_zoom.pressed.connect(_do_zoom)
	hud.add_child(_zoom)
	_chain = title("", 30, Color("ffe08a"))
	_chain.add_theme_color_override("font_outline_color", col("night"))
	_chain.add_theme_constant_override("outline_size", 10)
	hud.add_child(_chain)

func _layout_hud(inset: float) -> void:
	_money.position = Vector2(14, 14 + inset)
	_where.reset_size()
	_where.position = Vector2(hud.size.x - _where.size.x - 14, 14 + inset)
	var w := minf(hud.size.x - 60, 460)
	_zoom.size = Vector2(w, 76)
	_zoom.position = Vector2((hud.size.x - w) * 0.5, hud.size.y - 124)
	_chain.position = Vector2(24, 130 + inset)

func _tick(delta: float) -> void:
	game.tick(delta)

func _update() -> void:
	air.kind = "motes" if game.at < 5 else "stars"
	_amount.text = BTNumber.short(game.wallet.get_amount("coins"))
	_rate.text = BT.t("hud.rate", {"n": BTNumber.short(game.rate())})
	_money.reset_size()
	var id: String = game.cfg.scales[game.at].id
	_name.text = BT.t("scale." + id)
	_size.text = BT.t("scale.%s.size" % id)
	_where.reset_size()
	_where.position.x = hud.size.x - _where.size.x - 14
	if game.chain() >= 3:
		_chain.text = BT.t("hud.chain", {"n": game.chain()})
	else:
		_chain.text = BT.t("hud.hint") if game.stats.value("motes") < 12 else ""
	var last: bool = game.at + 1 >= game.cfg.scales.size()
	_zoom.visible = not last
	if not last:
		var own := game.things.level(id)
		_zoom.disabled = not game.can_zoom() or game.wallet.get_amount("coins") < game.zoom_cost()
		_zoom.text = "%s · %s" % [BT.t("hud.zoom"), BTNumber.short(game.zoom_cost())] if game.can_zoom() else BT.t("hud.next", {"a": own, "b": int(game.cfg.need)})
		_zoom.add_theme_color_override("font_disabled_color", Color("e6e9ff"))
		_zoom.add_theme_stylebox_override("disabled", BTUI.box(Color(col("night"), 0.75), 18, 12))
	badge("build", not _zoom.disabled and not last)
	badge("boost", game.cfg.upgrades.any(func(u: Dictionary) -> bool: return not game.upgrades.is_maxed(u.id) and game.wallet.get_amount("coins") >= game.upgrades.next_cost(u.id)))

func _fill_tab(id: String) -> void:
	match id:
		"build": _tab_build()
		"boost": _tab_boost()
		"journey": _tab_journey()
		"more": _tab_more()

func _tab_build() -> void:
	for i in range(mini(game.at + 1, game.cfg.scales.size() - 1), -1, -1):
		var s: Dictionary = game.cfg.scales[i]
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/scales/%s.webp" % s.id), 84))
		var w := words(h, BT.t("scale." + s.id))
		var b := side_button(h, "", col("accent") if i <= game.at else col("good"), func() -> void: pass)
		b.pressed.connect(func() -> void:
			if i > game.at:
				_do_zoom()
			elif game.build(i):
				BT.audio.play("buy", randf_range(0.96, 1.06))
				bounce(b))
		live.append(func() -> void:
			var cost := game.things.next_cost(s.id)
			b.text = BTNumber.short(cost)
			if i > game.at:
				b.disabled = not game.can_zoom() or game.wallet.get_amount("coins") < cost
				w[1].text = BT.t("build.zoom") if game.can_zoom() else BT.t("build.locked", {"n": int(game.cfg.need), "name": BT.t("scale." + game.cfg.scales[game.at].id)})
			else:
				var n := game.things.level(s.id)
				b.disabled = game.wallet.get_amount("coins") < cost
				w[0].text = "%s · %d" % [BT.t("scale." + s.id), n]
				w[1].text = BT.t("build.each", {"n": BTNumber.short(game.each(i)), "m": BTEconomy.next_milestone(n)}))

func _tab_boost() -> void:
	var art := {"reach": "galaxy", "value": "sun", "flow": "water", "gravity": "earth"}
	for u in game.cfg.upgrades:
		var id: String = u.id
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/scales/%s.webp" % art[id]), 76))
		var w := words(h, "")
		var b := side_button(h, "", col("accent"), func() -> void: pass)
		b.pressed.connect(func() -> void:
			if game.buy_upgrade(id):
				BT.audio.play("buy")
				bounce(b))
		live.append(func() -> void:
			var n := {"value": game.mote_value(), "flow": game.spawn_rate(), "gravity": game.gravity()}.get(id, 0.0) as float
			w[0].text = "%s · %s" % [BT.t("up." + id), BT.t("ui.level", {"n": game.upgrades.level(id)})]
			w[1].text = BT.t("up." + id + ".info", {"n": BTNumber.short(n) if id == "value" else str(snappedf(n, 0.1))})
			b.text = BT.t("ui.max") if game.upgrades.is_maxed(id) else BTNumber.short(game.upgrades.next_cost(id))
			b.disabled = game.upgrades.is_maxed(id) or game.wallet.get_amount("coins") < game.upgrades.next_cost(id))

func _tab_journey() -> void:
	var far := maxi(game.at, int(game.stats.value("scale")))
	list.add_child(title(BT.t("journey.done", {"a": far + 1, "b": game.cfg.scales.size()}), 26, col("ink")))
	for i in game.cfg.scales.size():
		var id: String = game.cfg.scales[i].id
		var h := card()
		var ic := BTUI.icon(load("res://assets/scales/%s.webp" % id), 92)
		h.add_child(ic)
		if i <= far:
			words(h, BT.t("scale." + id), BT.t("scale.%s.size" % id) + "\n" + BT.t("scale.%s.fact" % id))
		else:
			ic.modulate = Color(0.1, 0.1, 0.25, 0.35)
			words(h, "?", BT.t("journey.unknown"))

func _tab_more() -> void:
	var h := card()
	h.add_child(BTUI.icon(load("res://assets/scales/universe.webp"), 84))
	var w := words(h, BT.t("bang.title"))
	var b := side_button(h, BT.t("bang.button"), col("good"), _ask_bang)
	live.append(func() -> void:
		b.visible = game.can_bang()
		w[1].text = BT.t("bang.info", {"n": int(game.cfg.bang_power)}) if game.can_bang() else (BT.t("bang.count", {"n": game.bangs + 1, "m": BTNumber.short(game.multiplier())}) if game.bangs > 0 else BT.t("bang.locked", {"n": int(game.cfg.need)})))
	list.add_child(title("%s  %d/%d" % [BT.t("more.achievements"), game.achievements.count(), game.cfg.achievements.size()], 26, col("ink")))
	var flow := HFlowContainer.new()
	flow.mouse_filter = MOUSE_FILTER_PASS
	list.add_child(flow)
	for a in game.cfg.achievements:
		var got := game.achievements.done.has(a.id)
		var p := PanelContainer.new()
		p.mouse_filter = MOUSE_FILTER_PASS
		p.add_theme_stylebox_override("panel", BTUI.box(col("good") if got else Color(col("line"), 0.6), 22, 12))
		p.add_child(BTUI.label(BT.t("ach." + a.id), 20, Color.WHITE if got else col("soft")))
		flow.add_child(p)
	fill_settings()

func _do_zoom() -> void:
	if game.zoom():
		store()

func _times(i: int) -> String:
	var r := float(game.cfg.scales[i].size_m) / float(game.cfg.scales[i - 1].size_m)
	return BTNumber.short(snappedf(r, 0.1) if r < 10.0 else roundf(r))

func _on_zoom(i: int) -> void:
	var id: String = game.cfg.scales[i].id
	view.zoom_to(i)
	BT.audio.play("zoom")
	BT.haptics.pulse(40)
	open_tab(tab)
	await get_tree().create_timer(1.3 if BT.motion() else 0.1).timeout
	var art: Texture2D = load("res://assets/scales/%s.webp" % id)
	later(popup.bind(art, BT.t("bigger", {"n": _times(i)}), BT.t("scale." + id), BT.t("scale.%s.size" % id) + "\n" + BT.t("scale.%s.fact" % id)))
	if i == game.cfg.scales.size() - 1:
		later(popup.bind(art, "", BT.t("win.title"), BT.t("win.info", {"n": int(game.cfg.need)})))

func _ask_bang() -> void:
	popup(load("res://assets/scales/universe.webp"), "", BT.t("bang.title"), BT.t("bang.info", {"n": int(game.cfg.bang_power)}), [[BT.t("bang.button"), "good", func() -> void:
		if game.bang():
			view.zoom_to(0)
			BT.audio.play("zoom", 0.7)
			store()
			open_tab("build")], [BT.t("ui.cancel"), "line", null]])

func _came_back(seconds: float) -> void:
	var v := game.apply_offline(seconds)
	later(popup.bind(load("res://assets/scales/%s.webp" % game.cfg.scales[game.at].id), "", BT.t("offline.title"), BT.t("offline.info", {"t": BTNumber.duration(seconds), "n": BTNumber.short(v)})))

func _key(code: Key) -> void:
	if code == KEY_SPACE:
		view.sweep_nearest()
	elif code == KEY_Z:
		_do_zoom()
