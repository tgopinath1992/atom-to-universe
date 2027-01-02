class_name AtomStage
extends BTStage3D
## The view in 3D: one object at its own scale that the player can turn, smaller ones of its kind
## round it, and particles to sweep up with the same finger.

signal swept(amount: float, where: Vector2)

const SHELL := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform vec3 tint : source_color = vec3(0.55, 0.6, 1.0);
uniform float much = 1.0;
void fragment() {
	float e = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = tint;
	ALPHA = (0.07 + 0.75 * e) * much;
}"
var game: AtomGame
var motes: Array = []
var _spawn := 0.0
var _pull := 0.0
var _past := -1
var _move := 1.0
var _trail: Array = []
var _shown := 0
var _ring := 0.0
var _star := {}
var _star_wait := 2.0
var _shell := MeshInstance3D.new()
var _shell_mat := ShaderMaterial.new()

func _ready() -> void:
	super()
	models("res://assets/models.bin")
	yaw = 0.5
	pitch = 0.3
	pitch_min = -0.9
	idle_turn = 0.12
	fit = Vector2(7.6, 7.6)
	target = Vector3.ZERO
	lift = -0.035
	turn_hint_at = 0.27
	var s := Shader.new()
	s.code = SHELL
	_shell_mat.shader = s
	var ball := SphereMesh.new()
	ball.radius = 1.95
	ball.height = 3.9
	_shell.mesh = ball
	_shell.material_override = _shell_mat
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(_shell)
	_shown = game.at
	_paint_sky(1.0)
	_aim(0.0)

func zoom_to(i: int) -> void:
	_past = _shown
	_shown = i
	_move = 0.0 if BT.motion() else 1.0
	motes.clear()

func _paint_sky(k: float) -> void:
	var b: Dictionary = game.cfg.scales[_shown]
	var a: Dictionary = game.cfg.scales[_past] if _past >= 0 else b
	var near := Color(a.high).lerp(Color(b.high), k)
	var far := Color(a.low).lerp(Color(b.low), k)
	air(far, near, far.darkened(0.25), 0.5 if _shown == 7 else 0.0, 1.0 if _shown >= 8 else (0.3 if _shown < 3 else 0.0))
	if _shown in [8, 10, 11]:
		light(Vector3(-20, 48, 0), Color("fff4e0"), 0.95, Color("8a98d8"), 0.34)
	else:
		light(Vector3(-46, 34, 0), Color("fff2dc"), 0.72, Color("c2cdf4"), 0.46)

func _scene(real: float) -> void:
	var calm := 1.0 if BT.motion() else 0.0
	_ring = maxf(_ring - real * 2.2, 0.0)
	if _move < 1.0:
		_move = minf(_move + real / 1.3, 1.0)
		_paint_sky(_move)
	_space(real, calm)
	_motes(real)
	_explorer(calm)
	var k := 1.0 - pow(1.0 - _move, 3.0)
	_shell.visible = _shown == 11 or (_past == 11 and _move < 1.0)
	if _move < 1.0 and _past >= 0:
		_object(_shown, lerpf(3.4, 1.0, k), calm)
		_object(_past, lerpf(1.0, 0.02, k), calm)
	else:
		_object(_shown, 1.0 + calm * (0.014 * sin(_clock * 1.7) + 0.06 * _ring * sin(_ring * PI)), calm)
		_helpers(calm)
		if _ring > 0.0 and calm > 0.0:
			for i in 2:
				put_t("halo", Transform3D(Basis(Vector3.RIGHT, 0.5 + i * 1.2).scaled(Vector3.ONE * (1.9 + 1.5 * (1.0 - _ring))), Vector3.ZERO), Color(0, 0, 0, 0), Color(1.0, 0.95, 0.75).darkened(0.7 * (1.0 - _ring)))
	while _trail.size() > 0 and _clock - _trail[0][1] > 0.22:
		_trail.pop_front()

# ---- the twelve sizes ----
func _object(i: int, k: float, calm: float) -> void:
	var id: String = game.cfg.scales[i].id
	var t := _clock * calm
	match id:
		"atom":
			put("atom", Vector3(sin(t * 9.0), cos(t * 11.0), 0) * 0.02, 0.0, k, Color(0, 0, 0.12 + 0.1 * sin(t * 3.0), 0))
			for n in 1 + int(game.things.level("atom") > 5) + int(game.things.level("atom") > 20):
				var b := Basis(Vector3.BACK, 0.35 + n * 1.05) * Basis(Vector3.UP, t * 0.2)
				put_t("path", Transform3D(b.scaled(Vector3.ONE * k), Vector3.ZERO))
				var a := t * (2.6 - 0.4 * n) + n * 2.0
				for j in 5:
					put("electron" if j == 0 else "orb", b * Vector3(sin(a - j * 0.13), 0, cos(a - j * 0.13)) * 1.75 * k, 0.0, k * (1.0 if j == 0 else 1.1 - j * 0.2))
		"water":
			var b := Basis(Vector3.UP, t * 0.35) * Basis(Vector3.BACK, 0.16 * sin(t * 1.3))
			put_t("water", Transform3D(b.scaled(Vector3.ONE * k * 1.05), Vector3(0, 0.1, 0) * k))
		"dna":
			put_t("dna", Transform3D((Basis(Vector3.BACK, 0.22) * Basis(Vector3.UP, t * 0.5)).scaled(Vector3.ONE * k * 1.12), Vector3.ZERO))
		"cell":
			var b := Basis(Vector3.UP, t * 0.3) * Basis(Vector3.RIGHT, 0.7 + 0.25 * sin(t * 0.7))
			put_t("cell", Transform3D(b.scaled(Vector3.ONE * k), Vector3.ZERO), Color(0, 0, 0.08, 0))
		"tardigrade":
			put("moss", Vector3(0, -0.1, 0) * k, 0.0, k)
			put("tardigrade", Vector3(0, 0.06 * sin(t * 3.0) - 0.05, 0) * k, 0.9 + 0.35 * sin(t * 0.3), k * 1.05, Color(t * 3.4, calm * 0.8, 0, 0))
		"butterfly":
			put("bloom", Vector3(0, -0.15, 0) * k, 0.0, k)
			put_t("butterfly", Transform3D((Basis(Vector3.UP, 0.5 * sin(t * 0.5)) * Basis(Vector3.RIGHT, -0.35)).scaled(Vector3.ONE * k * 1.05), Vector3(0.15 * sin(t * 1.1), 0.25 + 0.15 * sin(t * 2.2), 0.1) * k), Color(t * 2.0, 0.85 * calm, 0.05, 0))
		"whale":
			put_t("whale", Transform3D((Basis(Vector3.UP, 1.0 + 0.3 * sin(t * 0.25)) * Basis(Vector3.RIGHT, 0.14 * sin(t * 0.8)) * Basis(Vector3.BACK, 0.1 * sin(t * 0.6))).scaled(Vector3.ONE * k * 1.15), Vector3(0, 0.2 * sin(t * 0.8), 0) * k), Color(t * 0.8, 0.5 * calm, 0, 0))
			if k > 0.3:
				for n in 16:
					var u := fmod(t * 0.16 + n * 0.0625, 1.0)
					put("bubble", Vector3(sin(n * 2.4 + u * 3.0) * (1.0 + n % 3), -3.0 + 6.5 * u, cos(n * 2.4) * (1.0 + n % 3)), 0.0, (0.5 + 0.1 * (n % 5)) * k)
				for n in 14:
					var a := t * 0.5 + (n % 7) * 0.16 + (n / 7) * PI
					put("fish", Vector3(sin(a) * 2.9, 0.9 * sin(n * 1.7) + 0.3 * sin(t + n), cos(a) * 2.9), a + PI * 0.5, k, Color(t * 3.0 + n, 1, 0, 0), Color("ffffff") if n < 7 else Color("8ad8ff"))
		"everest":
			put("everest", Vector3(0, -0.15, 0) * k, t * 0.05, k)
			for n in 7:
				var a := t * (0.1 + 0.02 * (n % 3)) + n * 0.9
				put("cloud", Vector3(sin(a) * 2.35, -0.25 + 0.75 * sin(n * 1.9), cos(a) * 2.35) * k, a + PI * 0.5, 0.5 * k)
			for n in 40:
				var u := fmod(t * 0.22 + n * 0.025, 1.0)
				put("bit", Vector3(sin(n * 2.4) * (0.5 + 0.06 * n), 2.4 - 3.4 * u, cos(n * 2.4) * (0.5 + 0.06 * n)) * k, n, 0.35 * k, Color(0, 0, 0.4, 0))
		"earth":
			var b := Basis(Vector3.BACK, 0.41) * Basis(Vector3.UP, t * 0.22 - 0.9)
			put_t("earth", Transform3D(b.scaled(Vector3.ONE * k), Vector3.ZERO))
			put_t("clouds", Transform3D((Basis(Vector3.BACK, 0.41) * Basis(Vector3.UP, t * 0.3)).scaled(Vector3.ONE * k), Vector3.ZERO))
			var a := t * 0.35 + 0.8
			put("moon", Vector3(sin(a) * 2.9, 0.5 * sin(a), cos(a) * 2.9) * k, a, 1.0 * k)
		"sun":
			put("sun", Vector3.ZERO, t * 0.15, k * (1.0 + 0.015 * sin(t * 5.0)), Color(0, 0, 0.08 * sin(t * 2.0), 0))
			put_t("sun", Transform3D(Basis(Vector3.RIGHT, 1.1 + t * 0.07).scaled(Vector3.ONE * k * 0.992), Vector3.ZERO))
			for n in 3:
				var a := t * (0.6 - 0.14 * n) + n * 2.2
				var r := 2.35 + 0.42 * n
				put_t("halo", Transform3D(Basis(Vector3.BACK, 0.12).scaled(Vector3.ONE * r * k), Vector3.ZERO), Color(0, 0, 0, 0), Color(0.5, 0.35, 0.25))
				put("planet%d" % (n + 1), Basis(Vector3.BACK, 0.12) * Vector3(sin(a), 0, cos(a)) * r * k, t, (0.5 + 0.12 * n) * k)
		"galaxy":
			put_t("galaxy", Transform3D((Basis(Vector3.RIGHT, 0.35) * Basis(Vector3.UP, t * 0.25)).scaled(Vector3.ONE * k * 1.2), Vector3.ZERO), Color(0, 0, 0.04 * sin(t * 1.5), 0))
		"universe":
			_shell.scale = Vector3.ONE * k
			_shell_mat.set_shader_parameter("much", clampf(2.2 - k, 0.0, 1.0))
			put_t("web", Transform3D((Basis(Vector3.BACK, 0.2) * Basis(Vector3.UP, t * 0.12)).scaled(Vector3.ONE * k), Vector3.ZERO), Color(0, 0, 0.2 + 0.2 * sin(t * 1.2), 0))
			for n in 8:
				var a := n * 2.4 + t * 0.12
				var p := Vector3(sin(a) * (0.6 + 0.12 * n), 1.2 * cos(n * 1.9), cos(a) * (0.6 + 0.12 * n)) * k
				put_t("galaxy", Transform3D((Basis(Vector3.RIGHT, n * 1.1) * Basis(Vector3.UP, t * 0.5 + n)).scaled(Vector3.ONE * 0.26 * k), p))

## Small ones of the same kind on their own paths: one for every five things, up to seven.
func _helpers(calm: float) -> void:
	var id: String = game.cfg.scales[_shown].id
	@warning_ignore("integer_division")
	var n := clampi(1 + game.things.level(id) / 5, 1, 7)
	var what: String = {"everest": "orb", "earth": "moon", "sun": "orb", "universe": "galaxy", "atom": "atom"}.get(id, id)
	var big: float = {"everest": 1.4, "earth": 0.35, "sun": 1.4, "atom": 0.3, "galaxy": 0.18, "universe": 0.14, "cell": 0.17, "whale": 0.17, "dna": 0.17}.get(id, 0.19)
	for i in n:
		var b := Basis(Vector3.BACK, 0.5 * sin(i * 1.9)) * Basis(Vector3.RIGHT, 0.5 * cos(i * 2.3))
		var a := _clock * calm * (0.5 - 0.03 * i) * (1.0 if i % 2 else -1.0) + i * 2.1
		var p := b * Vector3(sin(a), 0, cos(a)) * (2.75 + 0.14 * (i % 3))
		put(what, p, a + (PI * 0.5 if i % 2 else -PI * 0.5), big, Color(_clock * 5.0 + i, calm, 0.0, 0))

## A small explorer in a space suit floats beside everything you see.
func _explorer(calm: float) -> void:
	var t := _clock * calm
	var at := cam.basis.x * (-2.05 + 0.12 * sin(t * 0.5)) + cam.basis.y * (-1.75 + 0.14 * sin(t * 0.9)) + cam.basis.z * 1.4
	var b := cam.basis * Basis(Vector3.BACK, 0.16 * sin(t * 0.7)) * Basis(Vector3.UP, 0.5 + 0.3 * sin(t * 0.4))
	put_t("explorer", Transform3D(b.scaled_local(Vector3.ONE * 0.62), at), Color(t * 2.0, 0.35 * calm, 0.06, 0))

## Dust far away that moves past as the view turns, and a shooting star now and then.
func _space(real: float, calm: float) -> void:
	var k := 1.0 + (1.0 - _move) * 1.6
	for i in 36:
		var y := 1.0 - (i + 0.5) / 18.0
		var q := sqrt(maxf(0.0, 1.0 - y * y))
		var p := Vector3(sin(i * 2.4) * q, y, cos(i * 2.4) * q) * (4.2 + 1.1 * (i % 5)) * k
		if (p - target).dot(cam.basis.z) < 4.5:
			put("bit", p, i, 0.16 + 0.07 * (i % 4), Color(0, 0, 0.5 + 0.4 * sin(_clock * 1.5 * calm + i), 0))
	_star_wait -= real
	if _star_wait <= 0.0 and calm > 0.0:
		_star_wait = randf_range(2.5, 6.0)
		var s := cam.basis.x * (1.0 if randf() < 0.5 else -1.0)
		_star = {"p": -cam.basis.z * 5.0 - s * 5.0 + Vector3(0, randf_range(1.5, 4.0), 0), "v": s * 7.0 - Vector3(0, 2.4, 0), "t": 0.0}
	if not _star.is_empty():
		_star.t += real
		_star.p += _star.v * real
		for i in 9:
			put("bit", _star.p - _star.v * 0.035 * i, 0.0, (1.1 - i * 0.11) * sin(minf(_star.t, 1.0) * PI), Color(0, 0, 1.0, 0))
		if _star.t > 1.0:
			_star = {}

# ---- particles ----
func _add_mote() -> void:
	var m := {"r": randf_range(2.35, 3.35), "angle": randf() * TAU, "speed": randf_range(0.15, 0.45) * (1 if randf() < 0.5 else -1), "tilt": Basis(Vector3.BACK, randf_range(-1.2, 1.2)) * Basis(Vector3.RIGHT, randf_range(-1.2, 1.2)), "life": 0.0, "taken": false, "auto": false, "hue": randf()}
	_place(m)
	motes.append(m)

func _place(m: Dictionary) -> void:
	var b: Basis = m.tilt
	var a: float = m.angle
	var r: float = m.r
	m["at"] = b * Vector3(sin(a), 0, cos(a)) * r
	m["pos"] = spot(m.at)

func _motes(real: float) -> void:
	_spawn += real * game.spawn_rate()
	while _spawn >= 1.0:
		_spawn -= 1.0
		if motes.size() < 36:
			_add_mote()
	_pull += real * game.gravity()
	while _pull >= 1.0:
		_pull -= 1.0
		if not motes.is_empty():
			motes[0].taken = true
			motes[0].auto = true
			motes.push_back(motes.pop_front())
	var left := []
	for m in motes:
		m.life += real
		if m.taken:
			m.at = m.at.lerp(Vector3.ZERO, 1.0 - exp(-real * 8.0))
			m.pos = spot(m.at)
			if m.at.length() < 0.9:
				if m.auto:
					game.collect(false)
				continue
		else:
			if BT.motion():
				m.angle += real * m.speed
			_place(m)
		var life: float = m.life
		var hue: float = m.hue
		put("mote", m.at, _clock * 2.0 + hue * 6.0, minf(life * 3.0, 1.0) * (1.25 + 0.2 * sin(_clock * 5.0 + hue * 20.0)) * (0.7 if m.taken else 1.0), Color(0, 0, 0.4, 0), Color.from_hsv(0.10 + hue * 0.08 if hue < 0.7 else 0.5, 0.45, 1.0))
		left.append(m)
	motes = left

func sweep(p: Vector2) -> void:
	_trail.append([p, _clock])
	for m in motes:
		if not m.taken and m.pos.distance_to(p) < game.reach():
			m.taken = true
			_ring = 1.0
			burst(m.at, Color(1.0, 0.93, 0.65), 6, 1.6, 0.0)
			swept.emit(game.collect(), m.pos)

## The autopilot takes one light. Chains are only for your own hand.
func gather() -> void:
	for m in motes:
		if not m.taken:
			m.taken = true
			_ring = 1.0
			burst(m.at, Color(1.0, 0.93, 0.65), 5, 1.4, 0.0)
			# Steady hands count double, a good chain of your own counts more.
			game.collect(false)
			game.collect(false)
			game.stats.add("motes")
			return

## Keyboard play: gather the three nearest the centre.
func sweep_nearest(most := 3) -> void:
	var n := 0
	for m in motes:
		if not m.taken and n < most:
			n += 1
			sweep(m.pos)

# ---- fingers: one finger turns the view and sweeps at the same time ----
func _gui_input(event: InputEvent) -> void:
	super(event)
	if event is InputEventMouseMotion and not _pressed and not DisplayServer.is_touchscreen_available():
		sweep(event.position)

func press(at: Vector2) -> void:
	super(at)
	sweep(at)

func move(at: Vector2) -> void:
	super(at)
	if _pressed:
		sweep(at)

func _over() -> void:
	for m in motes:
		if not m.taken:
			over.draw_circle(m.pos, 17.0, Color(1, 0.95, 0.7, 0.10 * minf(m.life * 3.0, 1.0)))
	for i in range(1, _trail.size()):
		over.draw_line(_trail[i - 1][0], _trail[i][0], Color(1, 1, 1, clampf(0.5 * (1.0 - (_clock - _trail[i][1]) / 0.22), 0.0, 1.0)), 7.0, true)
