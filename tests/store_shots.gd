extends Node
## Real gameplay pictures for the website and stores. Needs a window:
## BT_GALLERY=out_folder godot --path . res://tests/store_shots.tscn
const POPUPS := [3]
var main: BTShell

func _ready() -> void:
	var out := OS.get_environment("BT_GALLERY")
	seed(8)
	for s in [["desktop", Vector2i(1600, 1000)], ["phone", Vector2i(720, 1480)]]:
		DisplayServer.window_set_size(s[1])
		for i in 5:
			if main:
				main.queue_free()
				await get_tree().process_frame
			main = load("res://scenes/main.tscn").instantiate()
			add_child(main)
			await get_tree().process_frame
			await scene(i)
			if not (i in POPUPS):
				main._queue.clear()
				main.close_popup()
			main.game.achievements.check(main.game.stats)
			for c in main.hud.get_children():
				if c.get_meta("toast", false):
					c.free()
			await get_tree().create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/screen-%s%s.png" % [out, s[0], "" if i == 0 else "-%d" % (i + 1)])
	get_tree().quit()

func scene(i: int) -> void:
	var g: AtomGame = main.game
	var at: int = [6, 8, 10, 1, 0][i]
	for k in at + 1:
		g.things.levels[g.cfg.scales[k].id] = maxi(8, 42 - (at - k) * -3) if k < at else 7
	g.at = at
	g.stats.raise_to("scale", at)
	g.stats.values["motes"] = 400 if at > 0 else 0
	g.upgrades.levels = {"reach": 2, "value": 4, "flow": 5, "gravity": 1} if at > 0 else {}
	g.wallet.add("coins", g.zoom_cost() * 2.4 if at > 0 else 3.0)
	if at == 0:
		g.things.levels["atom"] = 1
	main.view._shown = at
	main.view._paint_sky(1.0)
	main.open_tab(["build", "boost", "journey", "build", "build"][i])
	main.view.motes.clear()
	for n in 14:
		main.view._add_mote()
	if i == 3:
		g.things.levels["water"] = 10
		main._do_zoom()
		await get_tree().create_timer(2.0).timeout
