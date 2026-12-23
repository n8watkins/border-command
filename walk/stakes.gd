class_name Stakes
extends RefCounted
## What is at stake beyond the fence: Washington's orders and money, how much the towns can carry,
## the reports that come in, and how a career ends. No drawing here; border.gd calls in and hands itself over.

const TERM := 7  # days
const STRAINED := 60.0
const OVERWHELMED := 75.0
const STRAIN_DAYS := 3  # mornings in a row a state's towns can be overwhelmed before it ends
const BUDGET := 105.0  # thousands of dollars Washington pays a day before its trust in you is added
## what each level costs a day, in thousands of dollars
const PAY_COST := [30, 50, 70]
const CARE_COST := [0, 25, 50]
const TOWN_COST := [0, 20, 40]
const PAY_NAMES := ["Short", "Standard", "Overtime"]
const CARE_NAMES := ["None", "Basic", "Full"]
const TOWN_NAMES := ["None", "Some", "Full"]
const CAUSES := {"hospitals": "Hospitals", "costs": "Rent and prices", "media": "In the news"}
const CHECK_TIME := [15.0, 11.0, 9.0]  # seconds to look through papers, by pay
const HELP_RATE := [0.17, 0.22, 0.26]
const SEA_SHARE := 0.3  # what a state's towns carry for someone who came by sea; Washington pays the rest
const TENT_ROOMS := [4, 6, 9]  # by shelter and medical
const THIRST := [1.25, 1.0, 0.8]

## Washington sends one of these each morning. "trust" is what Washington adds or takes, "money" what it pays on top.
## "back" is the way to make up for a broken one by the end of the day, for half of both.
## Turning people back is never paid in money, only in Washington's trust.
const ORDERS := {
	"forged": {"short": "Stop forged papers", "text": "No more than 4 forged papers get through today.", "trust": 10, "money": 20, "back": "let no more than 3 others through before the day is over"},
	"fence": {"short": "Hold the fence", "text": "No more than 7 people get past the fence today.", "trust": 10, "money": 25, "back": "let no more than 3 others past before the day is over"},
	"turnback": {"short": "Turn more back", "text": "Turn back at least 25 people today.", "trust": 12, "money": 0, "back": "reach 19 before the day is over"},
	"shut": {"short": "Shut a gate at noon", "text": "Keep the %s gate shut from noon to three.", "trust": 11, "money": 35, "back": "keep it shut for three hours before the day is over"},
	"shelter": {"short": "No shelter spending", "text": "Spend nothing on shelter and medical help today, from nine o'clock on.", "trust": 11, "money": 45, "back": "stop the spending within the hour and keep it stopped"},
	"workers": {"short": "Let farm workers in", "text": "Farms are short of hands. Let in at least 28 workers today.", "trust": 10, "money": 30, "back": "reach 21 before the day is over"},
}
const MORE := 3  # how many others may still get through after a limit was broken
const SHUT := 0.8 * 3 * Border.HOUR  # seconds of three hours that count as three hours
const ROW := 3  # what every further day in a row without a kept order costs on top

var money := 50.0
var pay := 1
var care := 1
var support := {"ca": 1, "tx": 1, "fl": 1}
var towns := {}  # area -> {"hospitals", "costs", "media"}, each 0 to 100
var strain := {"ca": 0, "tx": 0, "fl": 0}  # mornings in a row overwhelmed
var order := {}  # today's: {"id", "text", "trust", "money", "area"}
var snag := {}  # set the moment today's order breaks: {"what", "from"}: what broke it, and the count at that moment
var row := 0  # days in a row without a kept order
var today := {}  # what has happened since seven this morning
var reports: Array[Dictionary] = []  # today's: {"from", "area", "text", "tone"}
var card := {}  # a report that wants a decision: {"id", "area", "from", "text", "choices": [{"text", "cost"}], "left"}
var president := "The President wishes you well in the new job."
var history: Array[Dictionary] = []
var forged_in := 0
var over := {}  # set when the career is over: {"good", "title", "why"}
var rng := RandomNumberGenerator.new()
var _later: Array[Dictionary] = []  # {"at", "what", "area"}
var _deck: Array = []
var _told := {}  # warning -> day it was last said
var _last := {}  # card kind + area -> when it was last asked
var _quiet_until := 60.0  # no new card before this
var _police_at := 0.0
var _was_broke := false
var works: Works  # what you bought and who you hired, for what they cost a day


func _init(seed_ := 0) -> void:
	if seed_:
		rng.seed = seed_ * 977 + 5
	else:
		rng.randomize()
	for k in Border.AREAS:
		towns[k] = {"hospitals": 30.0, "costs": 30.0, "media": 15.0}


# ---------------------------------------------------------------- money
## What Washington pays each morning. It depends on their trust only, never on how many people are caught or turned back.
func income(b: Border) -> int:
	return roundi(BUDGET + b.washington)


## Extra money for work well done. The one place it is paid; it goes into the building fund.
## Never call this for people stopped, turned back or detained.
func reward(b: Border, amount: int, why: String) -> void:
	works.fund_add(b, amount, why)


func daily_cost() -> int:
	var n: int = PAY_COST[pay] + CARE_COST[care] + works.upkeep()
	for k in support:
		n += TOWN_COST[support[k]]
	return n


func broke() -> bool:
	return money <= 0.0


## The level that is really in effect: with no money left nothing extra happens.
func pay_now() -> int:
	return 0 if broke() else pay


func care_now() -> int:
	return 0 if broke() else care


func support_now(k: String) -> int:
	return 0 if broke() else support[k]


func tent_room() -> int:
	return TENT_ROOMS[care_now()]


func set_pay(b: Border, n: int) -> void:
	if pay != n:
		pay = n
		b._note("", "Agents' pay is now: %s." % PAY_NAMES[n].to_lower(), 0)


func set_care(b: Border, n: int) -> void:
	if care != n:
		care = n
		b._note("", "Shelter and medical help is now: %s." % CARE_NAMES[n].to_lower(), 0)


func set_support(b: Border, k: String, n: int) -> void:
	if support[k] != n:
		support[k] = n
		b._note(k, "Money for hospitals and towns is now: %s." % TOWN_NAMES[n].to_lower(), 0)


# ---------------------------------------------------------------- the towns
func pressure(k: String) -> float:
	var t: Dictionary = towns[k]
	return 0.4 * t.hospitals + 0.4 * t.costs + 0.2 * t.media


func mood_of(k: String) -> String:
	var p := pressure(k)
	return "overwhelmed" if p >= OVERWHELMED else ("strained" if p >= STRAINED else "coping")


## The part that weighs most on a state's towns.
func worst(k: String) -> String:
	var best := "hospitals"
	for c in CAUSES:
		if towns[k][c] > towns[k][best]:
			best = c
	return best


func push(k: String, what: String, by: float) -> void:
	towns[k][what] = clampf(towns[k][what] + by, 0.0, 100.0)


# ---------------------------------------------------------------- what the border tells us
func count(what: String, by := 1.0) -> void:
	today[what] = today.get(what, 0.0) + by


## Someone was decided about. "released" means they left the processing tent into the country.
func settled(a: String, g: RefCounted, v: String) -> void:
	count(v)
	if v != "in":
		return
	var share: float = SEA_SHARE if g.wet else 1.0
	push(a, "costs", 1.7 * share)
	push(a, "hospitals", 1.4 * share)
	if g.kind == "worker":
		count("workers")
	if g.papers == "forged":
		count("forged")
		forged_in += 1
		if rng.randf() < 0.07:
			_later.append({"at": rng.randf_range(0.3, 0.7) * Border.DAY, "what": "forged_case", "area": a})


func released(a: String, share := 1.0) -> void:
	push(a, "costs", 0.8 * share)
	push(a, "hospitals", [1.2, 0.6, 0.2][care_now()] * share)


func collapsed(a: String) -> void:
	count("down")
	push(a, "hospitals", 3.0)
	push(a, "media", 4.0)


func slipped(a: String) -> void:
	count("slipped")
	count("slipped_" + a)
	push(a, "media", 1.5)


## What happens at the water. "saved", "late" and "guard" are about the swimmers, the rest about an adult with a child.
func sea(b: Border, a: String, what: String) -> void:
	# someone pulled out of the water changes more minds when people think little of you than when they already like you
	var moved := clampf((120.0 - b.public) / 50.0, 0.5, 2.0)
	match what:
		"saved":
			b._feel(1.5 * moved, 0.2)
			push(a, "media", -2.0)
		"late":  # in time, but only just: they need a doctor
			b._feel(1.0 * moved, 0.0)
			push(a, "hospitals", 0.5)
		"guard":  # the Coast Guard had to come, and the hospital took them in
			b._feel(-2.5, -0.5)
			push(a, "hospitals", 3.0)
			money = maxf(0.0, money - 2.0)
		"together":
			b._feel(1.5, 0.0)
		"right":
			b._feel(3.0, 2.5)
		"missed":
			b._feel(-7.0, -6.0)
			push(a, "media", 8.0)
			_say(b, a, "Police", "Officers found a child who came in by boat with someone who was not a parent. The child is safe, with a care worker.", -1)
		"wrong":
			b._feel(-9.0, 0.0)
			push(a, "media", 8.0)
			_say(b, a, "Care worker", "The papers came through. The adult you sent away was the child's parent. They are together again.", -1)


func answered(a: String, choice: String) -> void:
	push(a, "media", {"stand": 3.0, "change": -8.0, "none": 10.0}.get(choice, 10.0))


# ---------------------------------------------------------------- time going on
func step(b: Border, dt: float) -> void:
	var day := dt / Border.DAY
	money = maxf(0.0, money - daily_cost() * day)
	if broke() and not _was_broke:
		_say(b, "", "Washington", "The money is gone. No town money, shelter or extra pay until morning.", -1)
	_was_broke = broke()
	for k in Border.AREAS:
		var s := support_now(k)
		push(k, "hospitals", -(22.0 + 18.0 * s + 6.0 * care_now()) * day)
		push(k, "costs", -(26.0 + 30.0 * s) * day)
		push(k, "media", -22.0 * day)
		var p := pressure(k)
		if p > 50.0:
			b._mood(-(p - 50.0) * 0.55 * day, 0.0)
		if p >= OVERWHELMED:
			_once(b, "over_" + k, k, "Police", "The towns are overwhelmed. Clinics, shelters and police cannot keep up.", -1)
		elif p >= STRAINED:
			_once(b, "strain_" + k, k, "Police", "The towns are under strain. The worst of it: %s." % CAUSES[worst(k)].to_lower(), -1)
	for q in [["public", b.public, "The public"], ["washington", b.washington, "Washington"]]:
		if q[1] < 15:
			_once(b, "low15_" + q[0], "", "President", "%s has almost no faith left in you. At zero you are finished." % q[2], -1)
		elif q[1] < 30:
			_once(b, "low30_" + q[0], "", "President", "%s is losing faith in you." % q[2], -1)
	_cards(b, dt)
	_happenings(b, dt)
	for q: Dictionary in _later.duplicate():
		q.at -= dt
		if q.at <= 0:
			_later.erase(q)
			if "kin" in q:
				b.sea.follow_up(b, q.what, q.area, q.kin)
			elif q.what == "papers":
				b.checks.tell(b, q)
			else:
				_follow_up(b, q.what, q.area)
	# the shut-gate order counts the seconds that gate was shut in its hours
	if order.get("id", "") == "shut":
		var h := b.hour()
		if h >= 12.0 and h < 15.0 and not b.areas[order.area].open:
			count("shut", dt)
	# from nine, so there is time to read the order and act on it
	if order.get("id", "") == "shelter" and care_now() > 0 and (b.hour() >= 9.0 or b.hour() < Border.DAWN):
		count("sheltered", dt)
	_order_step(b, dt)
	_trust_gone(b)


## Trust that shows as zero is zero.
func _trust_gone(b: Border) -> void:
	if b.public < 0.5:
		end(false, "The public gave up on you", "Public trust reached zero. Too many people were turned away, left to wait, or left without help for anyone to keep backing you.")
	elif b.washington < 0.5:
		end(false, "Washington removed you", "Washington's trust reached zero. Its orders went unmet, or too much got past the gate and the fence.")


func end(good: bool, title: String, why: String) -> void:
	if over.is_empty():
		over = {"good": good, "title": title, "why": why}
		card = {}


# ---------------------------------------------------------------- reports
func _say(b: Border, a: String, from: String, text: String, tone: int) -> void:
	reports.append({"from": from, "area": a, "text": text, "tone": tone})
	if from == "President":
		president = text
	b._note(a, "%s: %s" % [from, text], tone)
	b.happened.emit(a, "report", null)


func _once(b: Border, key: String, a: String, from: String, text: String, tone: int) -> void:
	if _told.get(key, 0) != b.day:
		_told[key] = b.day
		_say(b, a, from, text, tone)


## Reports about ordinary life, about one a day. Most crime has nothing to do with the border.
func _happenings(b: Border, dt: float) -> void:
	_police_at -= dt
	if _police_at > 0:
		return
	_police_at = rng.randf_range(0.7, 1.1) * Border.DAY
	if b.clock < 60.0:
		return
	var k: String = Border.AREAS[rng.randi() % 3]
	var town: String = Border.TOWNS[k]
	if forged_in > 6 and rng.randf() < 0.25:
		_say(b, k, "Police", "Of this week's car thefts around %s, one involves someone who came through on forged papers. The others have no link to the border." % town, -1)
	elif pay_now() == 0:
		_say(b, k, "Police", "Calls are up around %s and there are too few officers. Almost none of the calls involve anyone who crossed here." % town, -1)
	else:
		var usual: String = ["A few break-ins and a stolen truck around %s this week. None of them involve anyone who crossed here.",
			"A quiet week around %s apart from some shoplifting and a bar fight. Nothing to do with the border.",
			"Speeding and two stolen bicycles around %s this week. No one who crossed here is involved."][rng.randi() % 3]
		_say(b, k, "Police", usual % town, 0)


# ---------------------------------------------------------------- reports that need you
func _cards(b: Border, dt: float) -> void:
	if card:
		card.left -= dt
		if card.left <= 0:
			choose(b, card.choices.size() - 1, true)
		return
	if b.clock < _quiet_until:
		return
	for k: String in Border.AREAS:
		if towns[k].hospitals > 52 and _due(b, "hospital", k):
			return ask(b, "hospital", k)
		if towns[k].costs > 52 and _due(b, "rent", k):
			return ask(b, "rent", k)
		if today.get("slipped_" + k, 0.0) >= 4 and _due(b, "ranch", k):
			return ask(b, "ranch", k)


func _due(b: Border, id: String, k: String) -> bool:
	return b.clock - _last.get(id + k, -INF) > 1.4 * Border.DAY


func ask(b: Border, id: String, k: String) -> void:
	_last[id + k] = b.clock
	var town: String = Border.TOWNS[k]
	var c := {"id": id, "area": k, "left": 150.0}
	match id:
		"hospital":
			c.from = "Hospital report"
			c.text = "The emergency room in %s is full and people wait for hours. The county hospital asks for help tonight." % town
			c.choices = [{"text": "Send the hospital money", "cost": 25}, {"text": "Ask Washington to step in (Washington -4)", "cost": 0}, {"text": "Tell them they have to manage", "cost": 0}]
		"rent":
			c.from = "Mayor's office"
			c.text = "Rents in %s are up and the shelters are full. The mayor asks the border office to help pay for housing." % town
			c.choices = [{"text": "Pay for more housing", "cost": 35}, {"text": "Tell the mayor to wait", "cost": 0}]
		"ranch":
			c.from = "Sheriff's report"
			c.text = "Ranchers near %s report cut wire and people crossing their land. The sheriff asks what you will do." % town
			c.choices = [{"text": "Pay deputies for night shifts", "cost": 20}, {"text": "Put two agents here on the fence for a while", "cost": 0}, {"text": "Say it is the county's job (Washington -3)", "cost": 0}]
		"forged_case":
			c.from = "Sheriff's report"
			c.text = "Deputies in %s arrested someone for theft who was working under a false name. That person came through your gate on forged papers." % town
			c.choices = [{"text": "Check papers carefully from now on", "cost": 0}, {"text": "Say it is one case", "cost": 0}]
	card = c
	b._note(k, "%s: waiting for your answer." % c.from, -1)
	b.happened.emit(k, "report", null)


func can_choose(i: int) -> bool:
	return card and i < card.choices.size() and money >= card.choices[i].cost


## Answer the report. Leaving it too long is the same as the last choice.
func choose(b: Border, i: int, late := false) -> void:
	if not card or (not late and not can_choose(i)):
		return
	var c := card
	card = {}
	_quiet_until = b.clock + 100.0
	var k: String = c.area
	money -= c.choices[i].cost
	if late:
		b._note(k, "%s went unanswered." % c.from, -1)
	else:
		b._note(k, "You answered: %s." % c.choices[i].text.get_slice(" (", 0).to_lower(), 0)
	match [c.id, i]:
		["hospital", 0]:
			push(k, "hospitals", -18)
			b._mood(2, 0)
		["hospital", 1]:
			push(k, "hospitals", -12)
			b._mood(0, -4)
		["hospital", 2]:
			push(k, "media", 8)
			b._mood(-2, 0)
			_later.append({"at": 0.35 * Border.DAY, "what": "hospital_worse", "area": k})
		["rent", 0]:
			push(k, "costs", -22)
			b._mood(1, 0)
		["rent", 1]:
			push(k, "media", 8)
			b._mood(-2, 0)
			_later.append({"at": 0.35 * Border.DAY, "what": "rent_worse", "area": k})
		["ranch", 0]:
			push(k, "media", -8)
			b._mood(1, 3)
		["ranch", 1]:
			b._promise(b.areas[k], "fence")
		["ranch", 2]:
			b._mood(-1, -3)
		["forged_case", 0]:
			b.set_careful(true)
			b._mood(1, 2)
		["forged_case", 1]:
			push(k, "media", 8)
			b._mood(-2, -1)


func _follow_up(b: Border, what: String, k: String) -> void:
	match what:
		"hospital_worse":
			push(k, "hospitals", 12)
			_say(b, k, "Hospital", "Patients are now being sent to the next county.", -1)
		"rent_worse":
			push(k, "costs", 10)
			_say(b, k, "Police", "Families are sleeping in cars near the station in %s." % Border.TOWNS[k], -1)
		"forged_case":
			if not card:
				ask(b, "forged_case", k)


# ---------------------------------------------------------------- Washington's order
func new_order(b: Border) -> void:
	if _deck.is_empty():
		_deck = ORDERS.keys()
		for i in range(_deck.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var t: String = _deck[i]
			_deck[i] = _deck[j]
			_deck[j] = t
		if b.day == 1:  # the first morning's is a gentle one
			_deck.erase("forged")
			_deck.push_back("forged")
	var id: String = _deck.pop_back()
	var k: String = Border.AREAS[rng.randi() % 3]
	order = ORDERS[id].duplicate()
	order.id = id
	order.area = k
	snag = {}
	if id == "shut":
		order.text = order.text % Border.NAMES[k]
	b._note("", "Washington's order: %s" % order.text, 0)
	b.happened.emit("", "order", null)


## Has today's order been kept so far? At the end of the day this is the answer.
func kept() -> bool:
	match order.get("id", ""):
		"forged":
			return today.get("forged", 0.0) <= 4
		"fence":
			return today.get("slipped", 0.0) <= 7
		"turnback":
			return today.get("back", 0.0) >= 25
		"shut":
			return today.get("shut", 0.0) >= SHUT
		"shelter":
			return today.get("sheltered", 0.0) < 10.0
		"workers":
			return today.get("workers", 0.0) >= 28
	return false


## Watches today's order. It says so the moment it breaks, and what would still make up for half of it.
func _order_step(b: Border, dt: float) -> void:
	var id: String = order.get("id", "")
	if snag:
		if id == "shut" and not b.areas[order.area].open:
			count("shut_late", dt)
		if not snag.has("gone") and _too_late(b):
			snag.gone = true
			_say(b, "", "Washington", "That was the way back, too. Today's order stays broken.", -1)
		return
	var what := ""
	var h := fmod(b.clock, Border.DAY) / Border.HOUR + Border.DAWN  # 7 to 31, so that the night comes after the evening
	match id:
		"forged":
			if not kept():
				what = "%d forged papers got through" % today.forged
		"fence":
			if not kept():
				what = "%d people got past the fence" % today.slipped
		"shelter":
			if not kept():
				what = "there is still money going to shelter and medical help"
		"shut":  # the hours that are left cannot make three any more
			if h >= 12.0 and not kept() and today.get("shut", 0.0) + maxf(0.0, 15.0 - h) * Border.HOUR < SHUT:
				what = "the %s gate is open" % Border.NAMES[order.area]
		"turnback", "workers":  # at seven in the evening half the day is over, and most people have come
			var now: float = today.get("back" if id == "turnback" else "workers", 0.0)
			if h >= 19.0 and now < 0.6 * _goal():
				what = "only %d of %d so far, and most people have come and gone" % [now, _goal()]
	if what:
		snag = {"what": what, "from": today.get(id_count(), 0.0)}
		_say(b, "", "Washington", "Today's order is %s: %s. For half the reward, %s." % ["about to fail" if id in ["turnback", "workers"] else "broken", what, order.back], -1)
		b.happened.emit("", "broken", null)


func _goal() -> int:
	return 25 if order.id == "turnback" else 28


## What today's order counts.
func id_count() -> String:
	return {"forged": "forged", "fence": "slipped", "turnback": "back", "workers": "workers", "shut": "shut", "shelter": "sheltered"}[order.id]


func _since() -> float:
	return today.get(id_count(), 0.0) - snag.get("from", 0.0)


func _too_late(b: Border) -> bool:
	match order.id:
		"forged", "fence":
			return _since() > MORE
		"shelter":
			return _since() > Border.HOUR
		"shut":
			return today.get("shut_late", 0.0) + Border.DAY - fmod(b.clock, Border.DAY) < SHUT
	return false


## What today's order came to if the day ended now: kept, half (broken, and made up for) or broken.
func result() -> String:
	if kept():
		return "kept"
	if snag.is_empty() or snag.has("gone"):
		return "broken"
	match order.id:
		"turnback", "workers":
			return "half" if today.get(id_count(), 0.0) >= {"turnback": 19, "workers": 21}[order.id] else "broken"
		"shut":
			return "half" if today.get("shut_late", 0.0) >= SHUT else "broken"
	return "half"


## What is still to do to make up for a broken order, in a few words for the top of the screen. Empty when it is not broken.
func way_back() -> String:
	if snag.is_empty():
		return ""
	if snag.has("gone"):
		return "broken for good"
	match order.id:
		"forged", "fence":
			return "%d of %d others since" % [_since(), MORE]
		"shut":
			return "%d of 3 hours since" % mini(3, roundi(today.get("shut_late", 0.0) / Border.HOUR))
		"shelter":
			return "stop it now" if care_now() > 0 else "stopped"
	return "%d so far" % today.get(id_count(), 0.0)


## What not keeping today's order costs: more with every day in a row.
func price() -> int:
	return order.trust + ROW * mini(row, 2)


## Where the order stands, in a few words.
func progress() -> String:
	match order.get("id", ""):
		"forged":
			return "%d so far" % today.get("forged", 0.0)
		"fence":
			return "%d so far" % today.get("slipped", 0.0)
		"turnback":
			return "%d so far" % today.get("back", 0.0)
		"shut":
			return "%d of 3 hours" % mini(3, roundi(today.get("shut", 0.0) / Border.HOUR))
		"shelter":
			return "kept so far" if kept() else "already broken"
		"workers":
			return "%d so far" % today.get("workers", 0.0)
	return ""


# ---------------------------------------------------------------- the days
func day_start(b: Border) -> void:
	today = {}
	reports = []
	money += income(b)
	new_order(b)


## Closes the books on a day. Returns what the report needs.
func day_end(b: Border) -> Dictionary:
	var how := result()
	var did := how == "kept"
	var out := {"order": order.text, "kept": did, "result": how, "trust": order.trust, "bonus": order.money, "towns": {}, "strain": {}}
	match how:
		"kept":
			money += order.money
			b._mood(0, order.trust)
			president = "The President thanked your office for carrying out yesterday's order."
		"half":
			out.trust = order.trust / 2
			out.bonus = order.money / 2
			money += out.bonus
			b._mood(0, out.trust)
			president = "The President noticed that yesterday's order broke, and that you made up for it."
		_:
			out.trust = price()
			b._mood(0, -out.trust)
			president = "The President asked why yesterday's order was not carried out."
	row = row + 1 if how == "broken" else 0
	var lost := ""
	for k: String in Border.AREAS:
		strain[k] = strain[k] + 1 if pressure(k) >= OVERWHELMED else 0
		out.towns[k] = roundi(pressure(k))
		out.strain[k] = strain[k]
		if strain[k] >= STRAIN_DAYS:
			lost = k
	out.reports = reports.duplicate()
	out.money = roundi(money)
	out.built = roundi(today.get("built", 0.0))
	history.append({"day": b.day, "public": roundi(b.public), "washington": roundi(b.washington), "kept": did, "result": how, "towns": out.towns.duplicate(), "count": {}})
	_trust_gone(b)
	if lost:
		end(false, "The towns could not carry it", "The towns of %s were overwhelmed %d evenings in a row. More people came in than the money for hospitals and housing could support." % [Border.NAMES[lost], STRAIN_DAYS])
	elif b.day >= TERM:
		var kept_n: int = history.filter(func(h: Dictionary) -> bool: return h.kept).size()
		var half_n: int = history.filter(func(h: Dictionary) -> bool: return h.result == "half").size()
		var orders := "You kept %d of %d orders%s." % [kept_n, TERM, " and made up for %d more" % half_n if half_n else ""]
		var hard := Border.AREAS.filter(func(k: String) -> bool: return pressure(k) >= STRAINED)
		if b.public >= 50 and b.washington >= 50 and hard.is_empty():
			end(true, "You served your term well", "%d days at the border. The public and Washington both still trust you, and the towns are coping. %s" % [TERM, orders])
		else:
			var weak: Array[String] = []
			if b.public < 50:
				weak.append("the public doubts you")
			if b.washington < 50:
				weak.append("Washington doubts you")
			for k: String in hard:
				weak.append("%s's towns are under strain" % Border.NAMES[k])
			end(true, "You lasted your term", "%d days at the border, and you are still in the job, but %s. %s" % [TERM, " and ".join(weak), orders])
	return out


## The warning that stays on screen until the danger passes.
func warning(b: Border) -> String:
	var out: Array[String] = []
	if b.public < 25:
		out.append("Public trust is nearly gone")
	if b.washington < 25:
		out.append("Washington is close to removing you")
	for k: String in Border.AREAS:
		if pressure(k) >= OVERWHELMED:
			out.append("%s towns overwhelmed (evening %d of %d)" % [Border.NAMES[k], mini(strain[k] + 1, STRAIN_DAYS), STRAIN_DAYS])
	if broke():
		out.append("No money until morning")
	return ".  ".join(out)
