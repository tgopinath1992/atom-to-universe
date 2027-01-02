class_name AtomGame
## All rules of Atom to Universe. No drawing and no input here, so tests can play it.

signal zoomed(scale: int)
signal achievement(id: String)

const SAVE_VERSION := 1
var cfg: Dictionary
var wallet := BTWallet.new()
var things: BTLevels
var upgrades: BTLevels
var stats := BTStats.new()
var achievements: BTAchievements
## Largest scale reached, and how many times the universe has started again.
var at := 0
var bangs := 0
var _chain := 0
var _chain_time := 0.0

func _init() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://configurations/game.json"))
	var defs := []
	for s in cfg.scales:
		defs.append({"id": s.id, "base_cost": s.cost, "growth": cfg.growth, "currency": "coins"})
	things = BTLevels.new(defs)
	upgrades = BTLevels.new(cfg.upgrades)
	achievements = BTAchievements.new(cfg.achievements)
	achievements.unlocked.connect(func(id: String) -> void: achievement.emit(id))
	things.levels["atom"] = 1

func multiplier() -> float:
	return pow(float(cfg.bang_power), bangs)

func each(i: int) -> float:
	var s: Dictionary = cfg.scales[i]
	return float(s.output) * BTEconomy.milestone_multiplier(things.level(s.id)) * multiplier()

func rate() -> float:
	var r := 0.0
	for i in cfg.scales.size():
		r += each(i) * things.level(cfg.scales[i].id)
	return r

func mote_value() -> float:
	return maxf(1.0, rate() * float(cfg.mote_share)) * (1.0 + 0.25 * upgrades.level("value"))

func spawn_rate() -> float:
	return float(cfg.spawn) * (1.0 + 0.25 * upgrades.level("flow"))

func reach() -> float:
	return 62.0 + 16.0 * upgrades.level("reach")

func gravity() -> float:
	return minf(0.5 * upgrades.level("gravity"), spawn_rate())

func chain() -> int:
	return _chain

func chain_bonus() -> float:
	return 1.0 + minf(_chain, 40) * 0.05

## One particle gathered. By hand it builds a chain; gravity does not.
func collect(by_hand := true) -> float:
	if by_hand:
		_chain += 1
		_chain_time = 0.9
		stats.raise_to("chain", _chain)
		stats.add("motes")
	var v := mote_value() * (chain_bonus() if by_hand else 1.0)
	wallet.add("coins", v)
	return v

func tick(delta: float) -> void:
	wallet.add("coins", rate() * delta)
	_chain_time -= delta
	if _chain_time <= 0.0:
		_chain = 0
	achievements.check(stats)

func can_zoom() -> bool:
	return at + 1 < cfg.scales.size() and things.level(cfg.scales[at].id) >= int(cfg.need)

func zoom_cost() -> float:
	return things.next_cost(cfg.scales[at + 1].id) if at + 1 < cfg.scales.size() else 0.0

## Buys the first of the next scale and moves the view out to it.
func zoom() -> bool:
	if not can_zoom() or not things.buy(cfg.scales[at + 1].id, wallet):
		return false
	at += 1
	stats.add("built")
	stats.raise_to("scale", at)
	zoomed.emit(at)
	return true

func build(i: int, count := 1) -> bool:
	if i > at or not things.buy(cfg.scales[i].id, wallet, count):
		return false
	stats.add("built", count)
	return true

func buy_upgrade(id: String) -> bool:
	return upgrades.buy(id, wallet)

func can_bang() -> bool:
	return things.level("universe") >= int(cfg.need)

func bang() -> bool:
	if not can_bang():
		return false
	bangs += 1
	at = 0
	wallet.clear("coins")
	things.levels.clear()
	things.levels["atom"] = 1
	upgrades.levels.clear()
	stats.add("bangs")
	return true

func apply_offline(seconds: float) -> float:
	var v := rate() * seconds
	wallet.add("coins", v)
	return v

func to_dict() -> Dictionary:
	return {"wallet": wallet.to_dict(), "things": things.to_dict(), "upgrades": upgrades.to_dict(), "stats": stats.values.duplicate(), "done": achievements.done.duplicate(), "at": at, "bangs": bangs}

func from_dict(d: Dictionary) -> void:
	wallet.from_dict(d.get("wallet", {}))
	things.from_dict(d.get("things", {"atom": 1}))
	upgrades.from_dict(d.get("upgrades", {}))
	for k in d.get("stats", {}):
		stats.values[k] = float(d.stats[k])
	achievements.from_dict(d.get("done", {}))
	at = clampi(int(d.get("at", 0)), 0, cfg.scales.size() - 1)
	bangs = clampi(int(d.get("bangs", 0)), 0, 50)
