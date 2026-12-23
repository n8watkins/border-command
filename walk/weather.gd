class_name Weather
extends RefCounted
## The weather over each area: what the day brings, how strong it is right now, and the little it changes. No drawing here.
## A day's weather only depends on the seed, the area and the day, so it never touches the dice that decide who arrives.

const KINDS := ["heat", "dust", "fog", "rain", "storm", "wind"]
const NAMES := {"heat": "Hot", "dust": "Dust storm", "fog": "Sea fog", "rain": "Light rain", "storm": "Heavy rain", "wind": "Strong wind"}
## what the player reads while it lasts
const LINES := {
	"heat": "Hot: people get thirsty faster",
	"dust": "Dust storm: harder to see the fence",
	"fog": "Sea fog: harder to see the fence",
	"rain": "Light rain",
	"storm": "Heavy rain: the line is slower",
	"wind": "Strong wind",
}
const EASE := 0.9  # hours in which weather comes up, and goes away again
const SHOWN := 0.4  # from here it counts as the weather you are having
const DRYING := 2.5  # hours until the ground is dry again


## One stretch of weather. From and to are hours since the day started at seven; before zero is the night before.
class Spell:
	var kind := ""
	var from := 0.0
	var to := 0.0
	var power := 1.0

	func _init(kind_: String, from_: float, to_: float, power_: float) -> void:
		kind = kind_
		from = from_
		to = to_
		power = power_

	func level(h: float) -> float:
		return power * smoothstep(from - EASE, from, h) * (1.0 - smoothstep(to, to + EASE, h))

	func wet(h: float) -> float:
		if kind not in ["rain", "storm"]:
			return 0.0
		return (0.75 if kind == "rain" else 1.0) * smoothstep(from - EASE * 0.6, from + 0.5, h) * (1.0 - smoothstep(to, to + DRYING, h))


var fixed := {}  # area -> {kind: level}: holds the weather still, for tests and pictures
var _seed := 0
var _plans := {}
var _now := {}


func _init(seed_ := 0) -> void:
	_seed = seed_ if seed_ else randi()
	step(0.0)


## The spells of a day (the first is 0).
func plan(area: String, day: int) -> Array[Spell]:
	var key := [area, day]
	if key in _plans:
		return _plans[key]
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed, "weather", area, day])
	var first := day == 0  # the first day shows what each place is like
	var out: Array[Spell] = []
	match area:
		"tx":
			var dusty := r.randf() < 0.55 or first
			var at := r.randf_range(13.5, 18.5) - Border.DAWN
			var long := r.randf_range(2.0, 3.5)
			if r.randf() < 0.65 or first:
				out.append(Spell.new("heat", 11.0 - Border.DAWN, minf(at - EASE, 17.0 - Border.DAWN) if dusty else 17.0 - Border.DAWN, r.randf_range(0.7, 1.0)))
			if dusty:
				out.append(Spell.new("dust", at, at + long, r.randf_range(0.75, 1.0)))
		"ca":
			if r.randf() < 0.75 or first:
				out.append(Spell.new("fog", r.randf_range(-3.0, -1.5), r.randf_range(9.0, 11.0) - Border.DAWN, r.randf_range(0.75, 1.0)))
			if r.randf() < 0.45 or first:
				var at := r.randf_range(14.0, 20.0) - Border.DAWN
				out.append(Spell.new("rain", at, at + r.randf_range(2.0, 4.0), r.randf_range(0.8, 1.0)))
		"fl":
			var at := r.randf_range(14.0, 19.0) - Border.DAWN
			if r.randf() < 0.65 or first:
				var end := at + r.randf_range(1.8, 3.2)
				out.append(Spell.new("wind", at - r.randf_range(1.5, 2.5), end + 1.0, r.randf_range(0.8, 1.0)))
				out.append(Spell.new("storm", at, end, r.randf_range(0.8, 1.0)))
			elif r.randf() < 0.5:
				out.append(Spell.new("wind", at, at + 4.0, r.randf_range(0.7, 1.0)))
	_plans[key] = out
	return out


## Works out the weather for this moment of the border's clock, in seconds.
func step(clock: float) -> void:
	var day := floori(clock / Border.DAY)
	for k: String in Border.AREAS:
		var q := {"wet": 0.0}
		for kind: String in KINDS:
			q[kind] = 0.0
		for d in range(maxi(0, day - 1), day + 2):
			var h := (clock - d * Border.DAY) / Border.HOUR
			for s in plan(k, d):
				q[s.kind] = maxf(q[s.kind], s.level(h))
				q.wet = maxf(q.wet, s.wet(h))
		if k in fixed:
			for kind: String in q:
				q[kind] = fixed[k].get(kind, 0.0)
		_now[k] = q


## How strong each kind is here, 0 to 1, and "wet" for the ground.
func now(area: String) -> Dictionary:
	return _now[area]


## The weather in one word, or "" when it is clear.
func kind(area: String) -> String:
	for k: String in ["storm", "dust", "fog", "rain", "heat", "wind"]:
		if _now[area][k] >= SHOWN:
			return k
	return ""


## One short line for the player, or "".
func line(area: String) -> String:
	return LINES.get(kind(area), "")


# ---------------------------------------------------------------- what it changes
## How much faster people in line get thirsty.
func thirst(area: String) -> float:
	return 1.0 + 0.25 * _now[area].heat - 0.2 * _now[area].storm


## How far agents see someone at the fence.
func sight(area: String) -> float:
	return 1.0 - 0.35 * maxf(_now[area].dust, _now[area].fog)


## How much longer it takes to check papers.
func slow(area: String) -> float:
	return 1.0 + 0.3 * _now[area].storm


# ---------------------------------------------------------------- the forecast
## The day ahead in one sentence. Days count from 1, as they do for the player.
func forecast(day: int) -> String:
	var said: Array[String] = []
	for k: String in Border.AREAS:
		var here: Array[String] = []
		for s in plan(k, day - 1):
			if s.kind == "wind" and plan(k, day - 1).any(func(o: Spell) -> bool: return o.kind == "storm"):
				continue  # it comes with the rain
			var from := _clock(s.from)
			here.append({"heat": "hot from %s" % from, "dust": "a dust storm around %s" % from, "fog": "sea fog until %s" % _clock(s.to),
				"rain": "light rain from %s" % from, "storm": "heavy rain from %s" % from, "wind": "strong wind from %s" % from}[s.kind])
		said.append("%s %s" % [Border.NAMES[k], " and ".join(here) if here else "clear"])
	return "Forecast: %s." % ", ".join(said)


func _clock(h: float) -> String:
	return "%d:00" % (roundi(h + Border.DAWN) % 24)
