class_name Works
extends RefCounted
## What your money builds: towers and lights on fixed spots, another gate lane, and people you hire.
## Everything there is to buy is one row in ITEMS, and every place to build on one row in SPOTS.
## Building, upgrades and the hiring fee are paid from the building fund, which buys nothing else. What people you hired cost
## each day comes from the daily money in stakes.gd. No drawing here; see yard.gd (in the world) and shop.gd (the panel).
## Nothing in here shoots or hurts anyone, and nothing in here ever pays you for an arrest or for someone turned back.

## "at": where it goes: spot (one of SPOTS, one thing on each), gate, or crew. "most": how many an area can have.
## Each level has a "price" in thousands of dollars, "hours" to build, and "does", one line for the player. Optional:
## "a_day" what it costs every day, "range" in meters, "dark" how much of that range is left at night,
## "needs" {item: level} that must stand in the same area first.
const ITEMS := {
	"tower": {"name": "Camera tower", "at": "spot", "most": 6, "levels": [
		{"name": "Camera", "price": 60, "hours": 4.0, "range": 26.0, "dark": 0.4,
			"does": "Warns you about anyone in its circle who is going around the gate, before they reach the fence."},
		{"name": "Long lens", "price": 40, "hours": 2.0, "range": 38.0, "dark": 0.4,
			"does": "A taller tower that sees half as far again. Still nearly blind at night."},
		{"name": "Night vision", "price": 70, "hours": 2.0, "range": 38.0, "dark": 1.0,
			"does": "Sees as far at night as by day."},
	]},
	"mast": {"name": "Light mast", "at": "spot", "most": 6, "levels": [
		{"name": "Floodlight", "price": 25, "hours": 2.0, "range": 22.0, "dark": 1.0,
			"does": "At night, agents and cameras see anyone in its light as well as by day."},
	]},
	"lane": {"name": "Extra gate lane", "at": "gate", "most": 1, "levels": [
		{"name": "Lane 3", "price": 50, "hours": 3.0,
			"does": "A third desk or booth, so a long line gets shorter. An agent has to work it."},
	]},
	"agent": {"name": "New agent", "at": "crew", "most": 3, "levels": [
		{"name": "Agent", "price": 20, "a_day": 8, "hours": 1.0,
			"does": "Works like your others. Give them orders or step into their boots."},
	]},
}
## Where towers and masts can stand in each area: "at" is (u, v), "say" what the place is good for.
## In El Paso most people who go around the gate do it 24 to 42 m on one side of it, the others 37 to 45 m on the other, past the car lanes.
## "later" is why nothing can be built there yet; take it out once people come that way.
const SPOTS := {
	"tx": [
		{"at": Vector2(-5.0, -56.0), "say": "Far out on the way around the car lanes."},
		{"at": Vector2(-5.0, -41.0), "say": "Right on the way around the car lanes."},
		{"at": Vector2(-5.0, 17.0), "say": "Close to the gate, with a view of its line."},
		{"at": Vector2(-5.0, 33.0), "say": "In the middle of the long way around, which most people take."},
		{"at": Vector2(-5.0, 51.0), "say": "Beyond the long way around the gate."},
		{"at": Vector2(-17.0, 33.0), "say": "Behind the road, for people who are already past the fence."},
	],
	"ca": [
		{"at": Vector2(-5.0, -16.0), "say": "On the short way around the gate."},
		{"at": Vector2(-5.0, 33.0), "say": "By the road down, on the long way around the gate."},
		{"at": Vector2(-15.0, 24.0), "say": "On top of the bluff. Sees far, but not under its edge."},
		{"at": Vector2(-14.0, 120.0), "say": "On the beach. Sees the sand and nothing up on the bluff."},
		{"at": Vector2(-95.0, -44.0), "say": "At the far way up from the beach."},
	],
	"fl": [
		{"at": Vector2(-5.0, -16.0), "say": "On the short way around the gate."},
		{"at": Vector2(-5.0, 17.0), "say": "Close to the gate, on the land side."},
		{"at": Vector2(-5.0, 33.0), "say": "Land side of the long way around. The containers hide the quay."},
		{"at": Vector2(24.0, 50.0), "say": "On the quay by the crane. The containers hide the land side."},
		{"at": Vector2(31.5, 38.0), "say": "At the dock, where you see people first."},
	],
}
const LETTERS := "ABCDEF"
const BACK := 0.5  # what you get back of the price when you take something down
const LIT := 34.0  # how far an agent sees someone standing in the light of a mast
const UNPAID := 3.0 * Border.HOUR  # how long people you hired stay without pay
const ROAD := Vector2(-9.5, -46.0)  # where new people come from, and go back to; from the other side where cars use the road
const NAMES := [["Ibarra", true], ["Novak", false], ["Whitfield", true], ["Okafor", false], ["Tran", true], ["Salas", false], ["Brandt", true], ["Pruitt", false], ["Marsh", true], ["Delgado", false], ["Kerr", true], ["Yazzie", false]]


class Thing:
	var item := ""
	var spot := -1  # in SPOTS of its area, or -1
	var at := Vector2.ZERO  # where that is
	var level := 0  # what stands there now; 0 while the first level is being built
	var left := 0.0  # seconds until the next level is ready
	var whole := 1.0  # out of this many
	var paid := 0

	func working() -> bool:
		return left > 0.0

	func done() -> float:
		return 1.0 - left / whole


var every_morning := 0  # what the fund gets each day; how much depends on how hard the game is, see mode.gd
var fund := 0.0  # thousands of dollars, for building, upgrades and hiring only
var rate := 1.0  # what the times make of prices; a president can change it
var things := {}  # area -> Array of Thing
var coming := {}  # area -> [{"name", "woman", "left"}] hired and on the way
var going := {}  # area -> Array of Border.Agent who no longer work for you and are walking off
var hired_n := {}  # area -> how many people you hired are at work
var _names := 0
var _unpaid := 0.0


func _init(hard := Mode.of(Mode.FIRST)) -> void:
	every_morning = hard.fund
	fund = every_morning
	rate = hard.prices
	for k: String in Border.AREAS:
		things[k] = []
		coming[k] = []
		going[k] = []
		hired_n[k] = 0


# ---------------------------------------------------------------- what it costs
static func level_of(item: String, level: int) -> Dictionary:
	return ITEMS[item].levels[level - 1]


static func most_levels(item: String) -> int:
	return ITEMS[item].levels.size()


## Every price in the game comes from here.
func price(item: String, level := 1) -> int:
	return roundi(level_of(item, level).price * rate)


func a_day(item: String, level := 1) -> int:
	return level_of(item, level).get("a_day", 0)


## What everything you bought and everyone you hired costs each day.
func upkeep() -> int:
	var n := 0
	for k: String in Border.AREAS:
		n += hired_n[k] * a_day("agent")
		for q: Thing in things[k]:
			if q.level:
				n += a_day(q.item, q.level)
	return n


## The daily money in hand tomorrow morning if nothing else changes, after spending `more_a_day` from now on.
func tomorrow(b: Border, more_a_day := 0) -> int:
	var left := 1.0 - fmod(b.clock, Border.DAY) / Border.DAY
	return ceili(maxf(0.0, b.stakes.money - (b.stakes.daily_cost() + more_a_day) * left)) + b.stakes.income(b)


# ---------------------------------------------------------------- the building fund
## What comes into the fund every morning, whatever happened the day before.
func fund_a_day() -> int:
	return every_morning


## Puts extra money into the building fund and says why, as in fund_add(b, 30, "careful work with papers").
## Never call it for an arrest, for someone stopped at the fence or for someone turned back.
func fund_add(b: Border, amount: int, why: String, area := "") -> void:
	if amount <= 0:
		return
	fund += amount
	b.stakes.count("fund", amount)
	b._note(area, "$%dk more for the building fund: %s." % [amount, why], 1)


func day_start() -> void:
	fund += fund_a_day()


# ---------------------------------------------------------------- what is there
static func road(k: String) -> Vector2:
	return Vector2(ROAD.x, 60.0) if Cars.has(k) else ROAD


static func spot_at(k: String, spot: int) -> Vector2:
	return SPOTS[k][spot].at


func on_spot(k: String, spot: int) -> Thing:
	for q: Thing in things[k]:
		if q.spot == spot and spot >= 0:
			return q
	return null


## The best level of something that is ready in an area; 0 when there is none.
func has(k: String, item: String) -> int:
	var top := 0
	for q: Thing in things[k]:
		if q.item == item:
			top = maxi(top, q.level)
	return top


func count(k: String, item: String) -> int:
	if item == "agent":
		return hired_n[k] + coming[k].size()
	return things[k].filter(func(q: Thing) -> bool: return q.item == item).size()


## How many desks an area can check people at.
func lanes(k: String) -> int:
	return 2 + things[k].filter(func(q: Thing) -> bool: return q.item == "lane" and q.level > 0).size()


func hired(b: Border, k: String) -> Array:
	return b.areas[k].agents.filter(func(g: Border.Agent) -> bool: return g.hired)


## What has to be there first, in words. Empty when nothing is missing.
func missing(k: String, needs: Dictionary) -> String:
	for item: String in needs:
		if has(k, item) < needs[item]:
			return "Needs first: %s%s" % [ITEMS[item].name.to_lower(), ", " + level_of(item, needs[item]).name.to_lower() if needs[item] > 1 else ""]
	return ""


# ---------------------------------------------------------------- buying
func _short(cost: int) -> String:
	return "The fund is $%dk short" % ceili(cost - fund) if fund < cost else ""


## Why something cannot be bought right now. Empty when it can. Leave out the spot to ask about the item itself.
func why_not(b: Border, k: String, item: String, spot := -1) -> String:
	var it: Dictionary = ITEMS[item]
	if b.stakes.over:
		return "Your career is over"
	if count(k, item) >= it.most:
		return "You have the most this area can use" if it.most > 1 else "You already have it here"
	if it.at == "spot":
		if spot >= SPOTS[k].size():
			return "Nothing can stand there"
		if spot >= 0 and SPOTS[k][spot].has("later"):
			return SPOTS[k][spot].later
		if spot >= 0 and on_spot(k, spot):
			return "Something stands there already"
		if range(SPOTS[k].size()).all(func(i: int) -> bool: return on_spot(k, i) != null or SPOTS[k][i].has("later")):
			return "Every spot is taken"
	var first := missing(k, it.levels[0].get("needs", {}))
	return first if first else _short(price(item))


func buy(b: Border, k: String, item: String, spot := -1) -> bool:
	if why_not(b, k, item, spot) or (ITEMS[item].at == "spot" and spot < 0):
		return false
	var cost := price(item)
	_pay(b, cost)
	if ITEMS[item].at == "crew":
		var who: Array = NAMES[_names % NAMES.size()]
		_names += 1
		coming[k].append({"name": who[0], "woman": who[1], "left": level_of(item, 1).hours * Border.HOUR})
		b._note(k, "You hired %s for $%dk. They are on the way." % [who[0], cost], 0)
		return true
	var q := Thing.new()
	q.item = item
	q.spot = spot
	q.at = spot_at(k, spot) if spot >= 0 else Vector2.ZERO
	q.paid = cost
	_start(q, 1)
	things[k].append(q)
	b._note(k, "%s for $%dk: the crew has started." % [ITEMS[item].name, cost], 0)
	b.happened.emit(k, "site", null)
	return true


func why_not_better(b: Border, k: String, q: Thing) -> String:
	if q.working():
		return "The crew is still at work"
	if q.level >= most_levels(q.item):
		return "This is the best there is"
	var first := missing(k, level_of(q.item, q.level + 1).get("needs", {}))
	return first if first else _short(price(q.item, q.level + 1))


## Pays for the next level. What stands there keeps working while the crew is on it.
func better(b: Border, k: String, q: Thing) -> bool:
	if why_not_better(b, k, q):
		return false
	var cost := price(q.item, q.level + 1)
	_pay(b, cost)
	q.paid += cost
	_start(q, q.level + 1)
	b._note(k, "%s for the %s at spot %s: $%dk." % [level_of(q.item, q.level + 1).name, ITEMS[q.item].name.to_lower(), LETTERS[q.spot], cost], 0)
	return true


func worth(q: Thing) -> int:
	return roundi(q.paid * BACK)


## Takes something down again. Half of what it cost goes back into the fund.
func remove(b: Border, k: String, q: Thing) -> void:
	if not q in things[k] or q.spot < 0:
		return
	things[k].erase(q)
	fund += worth(q)
	b.stakes.count("built", -worth(q))
	b._note(k, "%s at spot %s taken down. $%dk back into the fund." % [ITEMS[q.item].name, LETTERS[q.spot], worth(q)], 0)


func _start(q: Thing, level: int) -> void:
	q.whole = level_of(q.item, level).hours * Border.HOUR
	q.left = q.whole


func _pay(b: Border, cost: int) -> void:
	fund -= cost
	b.stakes.count("built", cost)


# ---------------------------------------------------------------- people
## Why someone cannot leave right now. Empty when they can.
func why_stay(b: Border, g: Border.Agent) -> String:
	if not g.hired:
		return "Part of the regular crew"
	if g == b.driven:
		return "That is you"
	return "Busy with someone" if g.task in ["trouble", "jail"] or g.floored > 0 else ""


func let_go(b: Border, k: String, g: Border.Agent, unpaid := false) -> bool:
	if why_stay(b, g) or not g in b.areas[k].agents:
		return false
	b._drop(g)
	b.areas[k].agents.erase(g)
	hired_n[k] -= 1
	going[k].append(g)
	g.set_meta("way", ([Vector2(1.4, 0.0), Vector2(-3.0, 0.0)] if g.pos.x > -0.5 else []) + ([Vector2(ROAD.x, 6.0), road(k)] if Cars.has(k) else [Vector2(ROAD.x, minf(g.pos.y, 3.0)), ROAD]))
	b._note(k, "%s left: there was no money to pay them." % g.name if unpaid else "You let %s go." % g.name, -1 if unpaid else 0)
	return true


func _arrive(b: Border, k: String, who: Dictionary) -> void:
	var a: Border.Area = b.areas[k]
	var g := Border.Agent.new()
	var ids: Array = (a.agents + going[k]).map(func(o: Border.Agent) -> int: return o.id)
	g.id = 4
	while g.id in ids:
		g.id += 1
	g.name = who.name
	g.woman = who.woman
	g.hired = true
	g.pos = road(k)
	g.heading = Vector2(0, 1)
	a.agents.append(g)
	hired_n[k] += 1
	b._note(k, "%s has arrived and starts work." % g.name, 1)


# ---------------------------------------------------------------- what it sees
## How far a tower sees, or how far a mast throws its light, when nothing is in the way. `clear` is what the weather leaves of it.
func reach(q: Thing, night: bool, clear := 1.0) -> float:
	if q.level == 0:
		return 0.0
	var l := level_of(q.item, q.level)
	return l.get("range", 0.0) * (l.get("dark", 1.0) if night else 1.0) * clear


## How much of its range the weather leaves right now, 0 to 1. Fog and dust are in the way of a camera; a lamp still lights its circle.
func clear_for(b: Border, k: String, item: String) -> float:
	return b.weather.sight(k) if item == "tower" else 1.0


## Does it reach this place, or is that too far off, behind containers or under the edge of the bluff?
func covers(k: String, q: Thing, at: Vector2, night: bool, clear := 1.0) -> bool:
	return q.level > 0 and Sight.sees(k, q.at, at, reach(q, night, clear))


## Is this place in the light of a mast? Only counts at night.
func lit(k: String, at: Vector2) -> bool:
	return things[k].any(func(q: Thing) -> bool: return q.item == "mast" and covers(k, q, at, true))


## Does this tower see this place right now? In the light of a mast a camera needs no night vision.
func watches(b: Border, k: String, q: Thing, at: Vector2) -> bool:
	return q.item == "tower" and covers(k, q, at, b.dark() and not lit(k, at), clear_for(b, k, q.item))


## How far a camera of this level sees now, while fog or dust is in its way: "Fog: sees 14 m now". Empty in clear air.
func weather_line(b: Border, k: String, level: int) -> String:
	var left := clear_for(b, k, "tower")
	if left > 0.95:
		return ""
	var l := level_of("tower", level)
	var air := b.weather.now(k)
	return "%s: sees %d m now" % ["Dust" if air.dust > air.fog else "Fog", roundi(l.range * (l.dark if b.dark() else 1.0) * left)]


## The tower that sees this place, if any.
func tower_on(b: Border, k: String, at: Vector2) -> Thing:
	for q: Thing in things[k]:
		if watches(b, k, q, at):
			return q
	return null


# ---------------------------------------------------------------- time going on
func step(b: Border, dt: float) -> void:
	for k: String in Border.AREAS:
		for q: Thing in things[k]:
			if q.working():
				q.left = maxf(0.0, q.left - dt)
				if not q.working():
					q.level += 1
					b._note(k, "%s is ready%s." % [ITEMS[q.item].name if q.level == 1 else level_of(q.item, q.level).name, " at spot " + LETTERS[q.spot] if q.spot >= 0 else ""], 1)
					b.happened.emit(k, "built", null)
		for who: Dictionary in coming[k].duplicate():
			who.left -= dt
			if who.left <= 0:
				coming[k].erase(who)
				_arrive(b, k, who)
		for g: Border.Agent in going[k].duplicate():
			_leave(k, g, dt)
		if things[k]:
			for r: Border.Group in b.areas[k].groups:
				if r.state == "runner" and not r.spotted:
					var q := tower_on(b, k, r.pos)
					if q:
						r.spotted = true
						b._note(k, "Camera at spot %s: someone is going around the gate." % LETTERS[q.spot], 0)
						b.happened.emit(k, "spotted", r)
	_unpaid = _unpaid + dt if b.stakes.broke() else 0.0
	if _unpaid > UNPAID:
		for k: String in Border.AREAS:
			for g: Border.Agent in hired(b, k):
				if let_go(b, k, g, true):
					_unpaid = 0.0
					return


## Back to the road and away.
func _leave(k: String, g: Border.Agent, dt: float) -> void:
	var way: Array = g.get_meta("way")
	g.speed = Border.WALK
	g.heading = (way[0] - g.pos).normalized()
	g.pos = g.pos.move_toward(way[0], g.speed * dt)
	if g.pos.distance_to(way[0]) < 0.1:
		way.pop_front()
		if way.is_empty():
			going[k].erase(g)
