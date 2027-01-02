extends Node
## Opens the real game without a screen and uses every tab and pop-up.
func _ready() -> void:
	var main: BTShell = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.game.wallet.add("coins", 1e9)
	for i in 9:
		main.game.build(0)
	for i in 30:
		main.view.sweep_nearest()
		await get_tree().process_frame
	main._do_zoom()
	var ok: bool = main.game.at == 1
	main.game.at = 11
	main.game.things.levels["universe"] = 10
	main._ask_bang()
	# Played by hand for a while, a surprise, goals, and the speed.
	main._queue.clear()
	main.close_popup()
	for i in 500:
		if i % 4 == 0:
			play(main)
		main._process(0.1)
		main.view._process(0.1)
		main.air._process(0.1)
		if i % 9 == 0 or main._overlay != null:
			main.view.queue_redraw()
			await get_tree().process_frame
			main.close_popup()
	ok = ok and main.game.stats.value("built") > 10
	main.air._gift = {}
	# The view turns when it is dragged.
	var yaw: float = main.view.yaw
	main.view.press(Vector2(20, 300))
	main.view.move(Vector2(60, 300))
	main.view.move(Vector2(150, 305))
	main.view.release(Vector2(150, 305))
	ok = ok and absf(main.view.yaw - yaw) > 0.1 and main.view.has_turned
	main.air.bring_gift()
	ok = ok and main.air.touch(main.air.gift_place())
	main.goals.next()
	main._update_strip()
	main.set_speed(4)
	main.set_speed(1)
	BT.settings.set_value("reduced_motion", true)
	await get_tree().process_frame
	await get_tree().process_frame
	BT.settings.set_value("reduced_motion", false)
	for t in main.tabs:
		main.open_tab(t)
		main._update()
		await get_tree().process_frame
		ok = ok and main.list.get_child_count() > 0
	main._came_back(4000.0)
	main.ask_reset()
	await get_tree().process_frame
	main.close_popup()
	BT.settings.set_value("high_contrast", true)
	BT.settings.set_value("large_text", true)
	await get_tree().process_frame
	await get_tree().process_frame
	main.open_tab("more")
	ok = ok and main.list.get_child_count() > 4
	print("SMOKE ", "ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)

## A steady player: one small step at a time, only things a player can do.
func play(main: BTShell) -> void:
	main._key(KEY_SPACE)
	for i in range(main.game.at, -1, -1):
		if main.game.things.next_cost(main.game.cfg.scales[i].id) <= main.game.wallet.get_amount("coins") * 0.12 and main.game.build(i):
			break
	buy(main, main.game.upgrades, 0.25)
	if main.game.can_zoom():
		main._do_zoom()
	if main.goals.is_done():
		main.take_goal()

## Buys the cheapest upgrade, as a player would, when it costs at most this share of the purse.
func buy(main: BTShell, levels: BTLevels, share: float) -> void:
	var best := ""
	for id in levels.defs:
		if not levels.is_maxed(id) and (best == "" or levels.next_cost(id) < levels.next_cost(best)):
			best = id
	if best != "" and levels.next_cost(best) <= main.game.wallet.get_amount("coins") * share and levels.buy(best, main.game.wallet):
		main.game.stats.add("buys")
