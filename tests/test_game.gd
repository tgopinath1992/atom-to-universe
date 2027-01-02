extends BTTest

func test_zoom_needs_ten() -> void:
	var g := AtomGame.new()
	g.wallet.add("coins", 1e6)
	ok(not g.zoom(), "one atom is not enough")
	for i in 9:
		ok(g.build(0), "build atom")
	ok(not g.build(1), "water is locked before zooming")
	ok(g.zoom(), "ten atoms zoom out")
	eq(g.at, 1)
	eq(g.things.level("water"), 1)

func test_chain() -> void:
	var g := AtomGame.new()
	var a := g.collect()
	for i in 10:
		g.collect()
	ok(g.collect() > a, "a chain pays more")
	g.tick(1.0)
	eq(g.chain(), 0, "chain ends")

func test_sizes_grow() -> void:
	var g := AtomGame.new()
	for i in range(1, g.cfg.scales.size()):
		ok(g.cfg.scales[i].size_m > g.cfg.scales[i - 1].size_m, "scale %d is larger" % i)

func test_bang() -> void:
	var g := AtomGame.new()
	ok(not g.bang(), "not at the start")
	g.things.levels["universe"] = 10
	g.at = 11
	ok(g.bang(), "ten universes")
	eq(g.at, 0)
	near(g.multiplier(), 3.0)
	near(g.wallet.get_amount("coins"), 0.0)

func test_save() -> void:
	var g := AtomGame.new()
	g.wallet.add("coins", 500.0)
	g.at = 3
	g.things.levels["cell"] = 4
	g.stats.add("motes", 9)
	var h := AtomGame.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(h.at, 3)
	eq(h.things.level("cell"), 4)
	near(h.wallet.get_amount("coins"), 500.0)
	near(h.stats.value("motes"), 9.0)
	var odd := AtomGame.new()
	odd.from_dict({"at": 99, "bangs": -4})
	eq(odd.at, 11)
	eq(odd.bangs, 0)

## A steady player: sweeps about two thirds of the particles and buys what pays back soonest.
func test_pacing() -> void:
	var g := AtomGame.new()
	var times := _play(g)
	print("     scales at minutes: ", times)
	ok(times.size() == 11, "reaches the universe")
	if times.size() == 11:
		ok(times[10] > 25.0 and times[10] < 70.0, "takes 25 to 70 minutes, took %.1f" % times[10])
		ok(times[0] < 2.5, "first zoom is quick, took %.1f" % times[0])
		for i in range(1, 11):
			ok(times[i] - times[i - 1] < 12.0, "no long wait before scale %d" % i)

func _play(g: AtomGame) -> Array:
	var times := []
	var t := 0.0
	var motes := 0.0
	while t < 7200.0 and g.at < 11:
		t += 0.5
		g.tick(0.5)
		motes += g.spawn_rate() * 0.5 * 0.65
		while motes >= 1.0:
			motes -= 1.0
			g.collect()
		for n in 4:
			if g.can_zoom():
				if g.zoom():
					times.append(snappedf(t / 60.0, 0.1))
				break
			var best := -1
			var score := INF
			for i in g.at + 1:
				var c := g.things.next_cost(g.cfg.scales[i].id)
				var s: float = c / g.each(i) * (0.6 if i == g.at else 1.0)
				if s < score:
					score = s
					best = i
			var bought := false
			for u in ["value", "flow", "reach", "gravity"]:
				if not g.upgrades.is_maxed(u) and g.upgrades.next_cost(u) < g.things.next_cost(g.cfg.scales[g.at].id) * 0.8:
					bought = g.buy_upgrade(u) or bought
			if not g.build(best) and not bought:
				break
	return times
