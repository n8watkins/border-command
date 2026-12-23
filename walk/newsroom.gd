class_name Newsroom
extends RefCounted
## When the news comes, and what you promise it. No drawing here; border.gd calls in.
## "Change it" is a promise that holds until the day is over at seven, and it says what it costs before you make it.

const VISITS := 4  # a day, in all three areas together
const GAP := 3 * Border.HOUR  # between one visit and the next, wherever they are
const STAY := 4 * Border.HOUR  # how long a crew waits for your answer
const MONEY := 20  # thousands of dollars, when there is nothing left to change but there is something to pay for
## What each answer does: [the public, Washington]. In a firm story a change is what Washington wants to hear.
const CHANGE := {false: [3.0, -2.5], true: [-0.5, 3.0]}
const STAND := {false: [-3.0, 2.0], true: [-3.0, -2.0]}
const NONE := [-4.0, -3.0]
const FIRM := ["slipped", "forged", "unsafe"]
const AGAIN := 0.5  # what a promise is worth when you already made the same one today
const BREAK := 2.0  # a broken promise takes back this many times what it gave
const SHAME := 3.0  # and on top of that from the public, whoever the promise was for
## How many times it has to happen again after your answer before the same question counts as a new one.
const FRESH := {"turned": 8, "crowded": 5, "slipped": 4, "collapse": 3, "closed": 1, "forged": 4, "force": 1, "unsafe": 2, "jail": 1, "sea": 2, "split": 1}


class Vow:
	var story := ""
	var area := ""
	var what := ""  # "two agents stay on the fence here"
	var who: Array[Border.Agent] = []  # the agents it ties down
	var order := ""
	var level := 0  # the rule for force it was made at
	var gave := [0.0, 0.0]


var visits := 0
var vows: Array[Vow] = []  # promises that hold today
var asked := {}  # area + story -> how often it happened since you answered, today
var more := {}  # area + story -> the same, at the moment the crew set out again
var promised := {}  # story -> true once you promised it today, in any area
var _quiet := 0.0  # no visit before this


## A new day: the promises are kept, and every question can be asked again.
func day_start(b: Border) -> void:
	for v in vows:
		_free(b, v)
	vows.clear()
	asked.clear()
	more.clear()
	promised.clear()
	visits = 0


## Something happened that the news could ask about. Do they come? fresh is false when it is still the same thing going on.
func comes(b: Border, area: String, story: String, fresh := true) -> bool:
	var key := area + story
	if key in asked:
		asked[key] += int(fresh)
		if asked[key] < FRESH[story]:
			return false
	return visits < VISITS and b.clock >= _quiet


## A crew sets out.
func sent(b: Border, area: String, story: String) -> void:
	var key := area + story
	more[key] = asked.get(key, 0)
	asked[key] = 0
	visits += 1
	_quiet = b.clock + GAP


# ---------------------------------------------------------------- the promise
static func firm(story: String) -> bool:
	return story in FIRM


## What "Change it" would be right now: {"what", "price", "money", "who", "order"}.
func offer(b: Border, a: Border.Area) -> Dictionary:
	var out := {"what": Border.FIXES[a.story], "price": "", "money": 0, "who": [] as Array[Border.Agent], "order": ""}
	match a.story:
		"turned":
			if b.rules.family == "back" or b.rules.asylum == "back":
				out.price = "nobody asking for protection can be turned back, in any area"
			else:
				out.what = "Pay for caseworkers and keep hearing every claim"
				out.money = MONEY
		"crowded":
			if b.rules.family != "in":
				out.price = "every family that comes in leans on the towns"
			else:
				out.what = "Pay for a second tent and keep letting families in"
				out.money = MONEY
		"slipped", "collapse":
			out.order = "fence" if a.story == "slipped" else "help"
			out.who = _hands(b, a)
			var left := a.agents.size() - a.agents.filter(func(g: Border.Agent) -> bool: return g in out.who or _tied(g)).size()
			if out.who.is_empty():
				out.what = "Pay for deputies on the fence" if a.story == "slipped" else "Pay for a nurse at the line"
				out.money = MONEY
			else:
				out.what = "%s does nothing here but %s" % [out.who[0].name, "watch the fence" if a.story == "slipped" else "look after the thirsty and the weak"]
				out.price = "%d agents left for the gate and everything else" % left
		"sea":
			out.order = "spot"
			out.who = _hands(b, a)
			if out.who.is_empty():
				out.what = "Pay for a lifeguard at the water"
				out.money = MONEY
			else:
				out.what = "%s does nothing here but watch the water" % out.who[0].name
				out.price = "%d agents left for the gate and everything else" % (a.agents.size() - a.agents.filter(func(g: Border.Agent) -> bool: return g in out.who or _tied(g)).size())
		"closed":
			out.what = "Open the gate and keep it open"
			out.price = "you cannot shut it, whatever comes"
		"forged", "split":
			if not b.careful:
				out.price = "every check takes longer, in all three areas"
			else:
				out.what = "Pay for %s and keep checking carefully" % ("a document expert" if a.story == "forged" else "someone who knows how to talk to children")
				out.money = MONEY
		"force", "unsafe":
			var to := _force_rule(b, a.story)
			if to != b.trouble.rule:
				out.price = "the rule in trouble is \"%s\", in every area" % Trouble.RULE_NAMES[to].to_lower()
				if breaks("", "unsafe" if a.story == "force" else "force"):
					out.price += ", which breaks today's other promise"
			else:
				out.what = "Pay for training and keep the rule in trouble as it is"
				out.money = MONEY
		"jail":
			out.money = MONEY
	if out.money:
		out.price = "$%dk now" % out.money
	return out


func can_promise(b: Border, a: Border.Area) -> bool:
	return b.stakes.money >= offer(b, a).money


## What a change is worth today: [the public, Washington].
func worth(story: String) -> Array:
	return CHANGE[firm(story)].map(func(x: float) -> float: return x * (AGAIN if story in promised and x > 0 else 1.0))


## The promise in words, for the button: what, what it costs, what it brings.
func terms(b: Border, a: Border.Area) -> String:
	var o := offer(b, a)
	var w := worth(a.story)
	if a.story == "jail":  # done at once, so there is nothing to break
		return "Promise: %s\nPrice: %s\nPublic %s, Washington %s%s." % [_said(o), o.price if can_promise(b, a) else "$%dk, which you do not have" % o.money, signed(w[0]), signed(w[1]), " (half, promised before today)" if a.story in promised else ""]
	return "Promise until 07:00: %s\nPrice: %s\nPublic %s, Washington %s%s. Breaking it costs %s." % [_said(o), o.price if can_promise(b, a) else "$%dk, which you do not have" % o.money,
		signed(w[0]), signed(w[1]), " (half, promised before today)" if a.story in promised else "", "the public %d%s" % [roundi(_fine(w)[0]), " and Washington %d" % roundi(_fine(w)[1]) if _fine(w)[1] else ""]]


## What you say, as it goes on after a colon. A name keeps its capital.
static func _said(o: Dictionary) -> String:
	return o.what if o.who else o.what.left(1).to_lower() + o.what.substr(1)


static func signed(x: float) -> String:
	return ("%+.1f" % x).trim_suffix(".0")


static func _fine(gave: Array) -> Array:
	return [maxf(0.0, gave[0]) * BREAK + SHAME, maxf(0.0, gave[1]) * BREAK]


## You make it. Returns what you said, for the log.
func promise(b: Border, a: Border.Area) -> String:
	var o := offer(b, a)
	var v := Vow.new()
	v.story = a.story
	v.area = a.key
	v.what = _said(o)
	v.gave = worth(a.story)
	b._mood(v.gave[0], v.gave[1])
	b.stakes.money -= o.money
	match a.story:
		"turned":
			for k in ["family", "asylum"]:
				if b.rules[k] == "back":
					b.set_rule(k, "process")
		"crowded":
			b.set_rule("family", "in")
		"slipped", "collapse":
			v.who = o.who
			v.order = o.order
			for g in v.who:
				b.order(a.key, g, v.order)
		"sea":
			v.who = o.who
			v.order = o.order
			for g in v.who:
				b.order(a.key, g, "spot", Sea.entry(a.key, g.pos) + Sea.up(a.key) * 8.0)
		"closed":
			b.set_open(a.key, true)
		"forged", "split":
			b.set_careful(true)
		"force", "unsafe":
			b.trouble.set_rule(b, _force_rule(b, a.story))
			v.level = Trouble.RULES.find(b.trouble.rule)
		"jail":
			b.trouble.jail.release_wrong(b, a.key)
	promised[a.story] = true
	# the newer of two promises that cannot both hold is the one that counts
	for old in vows.duplicate():
		if not _holds(b, old):
			_break(b, old)
	vows.append(v)
	return v.what


## Whoever a promise takes for the rest of the day: the one least needed at the gate, and nobody who is already tied to something.
## One is a real price. With two gone nobody brings water, and by noon the whole line collapses.
func _hands(b: Border, a: Border.Area) -> Array[Border.Agent]:
	var out: Array[Border.Agent] = []
	var free := a.agents.filter(func(g: Border.Agent) -> bool: return g != b.driven and not _tied(g))
	if free.size() > 2:
		out.append(free[-1])
	return out


func _tied(g: Border.Agent) -> bool:
	return vows.any(func(v: Vow) -> bool: return g in v.who)


## The order a promise keeps someone at, or nothing.
func post(g: Border.Agent) -> String:
	for v in vows:
		if g in v.who:
			return v.order
	return ""


func _force_rule(b: Border, story: String) -> String:
	if story == "force":
		return "calm" if b.trouble.rule == "fair" else ("fair" if b.trouble.rule == "hard" else "calm")
	return "fair" if b.trouble.rule == "calm" else "hard"


func _holds(b: Border, v: Vow) -> bool:
	match v.story:
		"turned":
			return b.rules.family != "back" and b.rules.asylum != "back"
		"crowded":
			return b.rules.family == "in"
		"slipped", "collapse":
			return v.who.all(func(g: Border.Agent) -> bool: return g.order == v.order or g == b.driven)
		"sea":
			return v.who.all(func(g: Border.Agent) -> bool: return g.order == "spot" and Sea.by_water(v.area, g.spot) or g == b.driven)
		"closed":
			return b.areas[v.area].open
		"forged", "split":
			return b.careful
		"force":
			return Trouble.RULES.find(b.trouble.rule) <= v.level
		"unsafe":
			return Trouble.RULES.find(b.trouble.rule) >= v.level
	return true


func step(b: Border) -> void:
	for v in vows.duplicate():
		if not _holds(b, v):
			_break(b, v)


func _break(b: Border, v: Vow) -> void:
	vows.erase(v)
	_free(b, v)
	var cost := _fine(v.gave)
	b._mood(-cost[0], -cost[1])
	b.stakes.push(v.area, "media", 8.0)
	asked[v.area + v.story] = FRESH[v.story]  # that is something new to ask about
	b.stakes._say(b, v.area, "News", "You promised this until seven and broke it: %s. The public -%d%s." % [v.what, roundi(cost[0]), ", Washington -%d" % roundi(cost[1]) if cost[1] else ""], -1)


## Agents a promise tied down use their own judgment again.
func _free(b: Border, v: Vow) -> void:
	for g in v.who:
		if g.order == v.order and g != b.driven:
			b.order(v.area, g, "auto")


## Is there a promise about this today, here or (without an area) anywhere?
func breaks(area: String, story: String) -> bool:
	return vows.any(func(v: Vow) -> bool: return v.story == story and (area == "" or v.area == area))


## Today's promises for the rules box.
func summary() -> String:
	return "\n".join(vows.map(func(v: Vow) -> String: return "%s: %s" % [Border.NAMES[v.area], v.what]))
