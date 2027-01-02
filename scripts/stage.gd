class_name AtomStage
extends Control
## The view: one object at its own scale, with particles to sweep up around it.

signal swept(amount: float, where: Vector2)

var game: AtomGame
var motes: Array = []
var _art: Array = []
var _glow: GradientTexture2D
var _sky := GradientTexture2D.new()
var _time := 0.0
var _spawn := 0.0
var _pull := 0.0
var _from := -1
var _move := 1.0
var _trail: Array = []
var _dust: Array = []
var _shown := 0
var _touching := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	for s in game.cfg.scales:
		_art.append(load("res://assets/scales/%s.webp" % s.id))
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.5))
	_glow = GradientTexture2D.new()
	_glow.gradient = g
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(0.5, 0.0)
	_glow.width = 96
	_glow.height = 96
	_sky.gradient = Gradient.new()
	_sky.fill = GradientTexture2D.FILL_RADIAL
	_sky.fill_from = Vector2(0.5, 0.52)
	_sky.fill_to = Vector2(0.5, -0.25)
	_sky.width = 256
	_sky.height = 256
	for i in 70:
		_dust.append([Vector2(randf(), randf()), randf_range(1.0, 3.2), randf_range(0.15, 0.6)])
	_shown = game.at
	_paint_sky(1.0)

func zoom_to(i: int) -> void:
	_from = _shown
	_shown = i
	_move = 0.0 if BT.motion() else 1.0
	motes.clear()

func _paint_sky(k: float) -> void:
	var b: Dictionary = game.cfg.scales[_shown]
	var a: Dictionary = game.cfg.scales[_from] if _from >= 0 else b
	_sky.gradient.set_color(0, Color(a.high).lerp(Color(b.high), k))
	_sky.gradient.set_color(1, Color(a.low).lerp(Color(b.low), k))

func middle() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.53)

func _process(delta: float) -> void:
	_time += delta
	if _move < 1.0:
		_move = minf(_move + delta / 1.1, 1.0)
		_paint_sky(_move)
	_spawn += delta * game.spawn_rate()
	while _spawn >= 1.0:
		_spawn -= 1.0
		if motes.size() < 36:
			_add_mote()
	_pull += delta * game.gravity()
	while _pull >= 1.0:
		_pull -= 1.0
		if not motes.is_empty():
			motes[0].taken = true
			motes[0].auto = true
			motes.push_back(motes.pop_front())
	for m in motes:
		m.life += delta
		if m.taken:
			m.pos = m.pos.lerp(middle(), 1.0 - exp(-delta * 9.0))
		elif BT.motion():
			m.angle += delta * m.speed
			m.pos = middle() + Vector2(cos(m.angle) * m.r, sin(m.angle) * m.r * 0.86)
	var left := []
	for m in motes:
		if m.taken and m.pos.distance_to(middle()) < 46.0:
			if m.auto:
				game.collect(false)
			continue
		left.append(m)
	motes = left
	while _trail.size() > 0 and _time - _trail[0][1] > 0.22:
		_trail.pop_front()
	queue_redraw()

func _add_mote() -> void:
	var r := randf_range(0.27, 0.46) * minf(size.x, size.y * 1.1)
	var a := randf() * TAU
	motes.append({"r": r, "angle": a, "speed": randf_range(0.12, 0.4) * (1 if randf() < 0.5 else -1), "pos": middle() + Vector2(cos(a), sin(a) * 0.86) * r, "life": 0.0, "taken": false, "auto": false, "hue": randf()})

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_touching = event.pressed
		if event.pressed:
			sweep(event.position)
	elif event is InputEventMouseMotion and (_touching or not DisplayServer.is_touchscreen_available()):
		sweep(event.position)

func sweep(p: Vector2) -> void:
	_trail.append([p, _time])
	for m in motes:
		if not m.taken and m.pos.distance_to(p) < game.reach():
			m.taken = true
			swept.emit(game.collect(), m.pos)

## Keyboard play: gather the three nearest the centre.
func sweep_nearest() -> void:
	var n := 0
	for m in motes:
		if not m.taken and n < 3:
			n += 1
			sweep(m.pos)

func _draw() -> void:
	draw_texture_rect(_sky, Rect2(Vector2.ZERO, size), false)
	var k := 1.0 - pow(1.0 - _move, 3.0)
	for d in _dust:
		var p: Vector2 = (d[0] - Vector2(0.5, 0.5)) * (1.0 + (1.0 - k) * 1.5) + Vector2(0.5, 0.5)
		draw_circle(p * size, d[1], Color(1, 1, 1, d[2] * (0.7 + 0.3 * sin(_time * 1.5 + d[0].x * 30.0))))
	var s := minf(size.x, size.y) * 0.5
	draw_texture_rect(_glow, Rect2(middle() - Vector2.ONE * s * 0.95, Vector2.ONE * s * 1.9), false, Color(1, 1, 1, 0.22))
	if _move < 1.0 and _from >= 0:
		_object(_shown, s * lerpf(3.2, 1.0, k), smoothstep(0.1, 0.7, k))
		_object(_from, s * lerpf(1.0, 0.02, k), 1.0 - smoothstep(0.75, 1.0, k))
	else:
		_object(_shown, s * (1.0 + 0.018 * sin(_time * 1.7)), 1.0)
	for i in range(1, _trail.size()):
		draw_line(_trail[i - 1][0], _trail[i][0], Color(1, 1, 1, 0.5 * (1.0 - (_time - _trail[i][1]) / 0.22)), 7.0, true)
	for m in motes:
		var a: float = minf(m.life * 3.0, 1.0)
		var r := 30.0 if not m.taken else 20.0
		var c := Color.from_hsv(0.10 + m.hue * 0.08 if m.hue < 0.7 else 0.5, 0.45, 1.0, a)
		draw_texture_rect(_glow, Rect2(m.pos - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, c)
		draw_circle(m.pos, 7.5, Color(1, 1, 1, a))

func _object(i: int, s: float, alpha: float) -> void:
	var t: Texture2D = _art[i]
	draw_set_transform(middle(), 0.05 * sin(_time * 0.6), Vector2.ONE)
	draw_texture_rect(t, Rect2(-Vector2.ONE * s * 0.5, Vector2.ONE * s), false, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)
