class_name Jail
extends RefCounted
## The small jail each area has near the gate: who is in handcuffs, who is on the way there, and who is in a cell.
## Everything goes through Trouble.arrest(). No drawing here; see cells.gd.
## Nobody under age is ever cuffed, detained or jailed. When a parent is, a care worker stays with the child until they are back together.

const PLACES := 4
const COST := 1.0  # thousands of dollars an hour for each person in a cell
const REVIEW := 1.0 * Border.HOUR  # by then someone has checked whether there is a reason to hold them
const HOLD := 6.0 * Border.HOUR  # and then they are released or handed over
const FRONT := -16.2  # the bars, in meters from the fence line
const WHY := {
	"false_papers": "false papers",
	"violence": "violence",
	"refused_order": "refusing an order",
	"doubt": "a story that does not add up",
}
const WAY_IN := [Vector2(-3.0, 0.1), Vector2(-7.6, 1.0), Vector2(-12.0, -2.2)]  # from the gate to the yard in front of it
const CUFF := 2.4  # seconds an agent takes for the handcuffs, one wrist and then the other
const TENT_V := 13.0
const CARE := Vector2(-12.6, 6.6)  # where a child waits with the care worker


class Held:
	var id := 0
	var g: Border.Group
	var area := ""
	var why := ""
	var good := false  # is there a reason to hold them
	var yours := false  # you decided it
	var led := false  # you walk them there yourself
	var on := 0.0  # seconds the agent has been putting the handcuffs on
	var by: Border.Agent  # who takes them there
	var stage := "wait"  # wait, walk, in
	var t := 0.0  # seconds in this stage
	var cell := 0
	var told := false  # it has been looked into
	var kid: Border.Group
	var carer: Border.Group


var held: Array[Held] = []
var _n := 0


static func cell_spot(i: int) -> Vector2:
	return Vector2(FRONT - 1.3, -5.6 + 1.6 * i)


## Everyone who has a place there, on the way or inside.
func of_area(k: String) -> Array[Held]:
	return held.filter(func(h: Held) -> bool: return h.area == k)


func room(k: String) -> int:
	return PLACES - of_area(k).size()


func find(g: Border.Group) -> Held:
	for h in held:
		if h.g == g or h.kid == g or h.carer == g:
			return h
	return null


## Why this person cannot be arrested right now. Empty when they can.
func why_not(b: Border, k: String, g: Border.Group, by: Border.Agent, why: String, order := false) -> String:
	if not why in WHY:
		return "No such reason"
	if g.looks.all(func(l: String) -> bool: return l.begins_with("child")):
		return "Never a child"
	if g.kind == "care" or g.kind == "press" and why != "doubt" or not g in b.areas[k].groups:
		return "Not them"
	if g.state == "custody":
		return "Already detained"
	if g.state == "down":
		return "They need help first"
	if g.car and g.car.phase == "drive":
		return "Too late"
	if not (g.state in ["line", "coming", "check", "caught", "tent", "trouble"] or by == null and not order and g.state in ["leaving", "asking", "ashore"]):
		return "Too late"
	if g.state == "trouble":
		var s := b.trouble.of(g)
		if not s or s.stage != "held" or s.who[s.hold] != g:
			return "Not under control yet"
	if by and by.floored > 0:
		return "%s is down" % by.name
	if by == null and not order and (b.player_area != k or b.trouble.you_down > 0 or b.trouble.you_blind > 0):
		return "Not right now"
	if not order and (b.player if by == null else by.pos).distance_to(g.pos) > 4.5:
		return "Too far away"
	if room(k) <= 0:
		return "The jail is full"
	return ""


## Handcuffs on. Called by Trouble.arrest(), which has the full story.
func take(b: Border, k: String, g: Border.Group, by: Border.Agent, why: String, good: bool, yours: bool) -> Held:
	var a: Border.Area = b.areas[k]
	var h := Held.new()
	_n += 1
	h.id = _n
	h.area = k
	h.why = why
	h.good = good
	h.yours = yours
	h.by = by if by != b.driven else null
	var used := of_area(k).map(func(o: Held) -> int: return o.cell)
	while h.cell in used:
		h.cell += 1
	h.g = g
	held.append(h)
	b.cars.abandon(g)  # out of the car, which an agent takes care of
	g.state = "custody"
	g.lane = -1
	g.t = 0
	g.talking = false
	g.path.clear()
	if Trouble.child(g):
		_care(b, a, h)
	b.trouble.day[k].jailed += 1
	b._note(k, "%s detained for %s." % ["Someone was" if not h.kid else "A parent was", WHY[why]], 0)
	b.happened.emit(k, "arrest", g)
	b._assign(a)
	return h


## The child stays where it is, and a care worker comes for it before anyone leads the parent away.
func _care(b: Border, a: Border.Area, h: Held) -> void:
	var g := h.g
	var side := Vector2(0.75, 0) if Cars.among(h.area, g.pos) else Vector2(g.heading.y, -g.heading.x) * 0.75  # not into a car
	var make := func(looks: Array, skin: int, at: Vector2) -> Border.Group:
		var q := Border.Group.new()
		b._id += 1
		q.id = b._id
		q.kind = "care"
		q.looks = looks
		q.skin = skin
		q.state = "care"
		q.pos = at
		q.heading = g.heading
		a.groups.append(q)
		return q
	var i := 0
	while not g.looks[i].begins_with("child"):
		i += 1
	var at := g.pos + side
	if g.story and g.story.away.has(i):  # already a few steps aside
		at = g.story.away[i].at
		g.story.away.erase(i)
	h.kid = make.call([g.looks[i]], Stories.body(g, i, 3), at)
	g.looks = g.looks.filter(func(l: String) -> bool: return not l.begins_with("child"))
	h.carer = make.call(["mother"], g.skin + 1, CARE)
	b._send(h.carer, ([Vector2(-7.6, 1.0), Vector2(-3.0, 0.1), Vector2(1.5, -0.2)] if g.pos.x > 0 else []) + [h.kid.pos + side * 1.1])


## Is there someone with the child, so the parent can go?
func _cared(h: Held) -> bool:
	return h.kid == null or h.carer.path.is_empty()


# ---------------------------------------------------------------- time going on
func step(b: Border, dt: float) -> void:
	for h: Held in held.duplicate():
		h.t += dt
		if h.led and h.stage == "wait" and h.t > 1.2 and _cared(h):
			_set_off(b, h)
		if h.stage != "in":
			continue
		b.stakes.money = maxf(0.0, b.stakes.money - COST * dt / Border.HOUR)
		if h.t > REVIEW and not h.told:
			_review(b, h)
		if h.t > HOLD:
			_out(b, h)


## After an hour somebody has looked into it.
func _review(b: Border, h: Held) -> void:
	h.told = true
	var k := 1.0 if h.yours else Trouble.LEAVE
	if h.good:
		b._mood(0.2 * k, 1.0 * k)
		return
	b.trouble.day[h.area].wrong += 1
	b._mood(-3.5 * k, -0.8 * k)
	b.stakes.push(h.area, "media", 8.0 * k)
	var text := "%s held someone for %s, and there was nothing to it." % ["You" if h.yours else "An agent", WHY[h.why]]
	b.trouble.tape.append({"day": b.day, "hour": b.hour(), "area": h.area, "text": text, "over": 2, "you": h.yours})
	if h.yours:
		b.stakes._say(b, h.area, "Jail", text, -1)
	b._call_press(b.areas[h.area], "jail")


## The time is up.
func _out(b: Border, h: Held) -> void:
	var a: Border.Area = b.areas[h.area]
	if h.kid:
		_go(b, h, "family")
	elif not h.good:
		_go(b, h, "line")
		b._note(h.area, "Released from the jail with an apology.", 0)
	elif h.why == "violence":
		_go(b, h, "sheriff")
		b._note(h.area, "Handed over from the jail to the sheriff.", 0)
	else:
		_go(b, h, "back")
		a.count.back += 1
		b.stakes.count("back")
		b._note(h.area, "Released from the jail and turned back.", 0)


## You open a cell yourself. Those with nothing against them go back to their place in line.
func let_go(b: Border, h: Held) -> void:
	if not h in held:
		return
	if h.good:
		b._mood(0.0, -1.2 if h.why == "violence" else -0.6)
	elif not h.told:
		b._mood(0.3, 0.0)
	b._note(h.area, "You let someone out of the jail.", 0)
	_go(b, h, "family" if h.kid else "line")


## Everyone in an area who should not be there.
func release_wrong(b: Border, k: String) -> void:
	for h in of_area(k):
		if not h.good:
			_go(b, h, "family" if h.kid else "line")


func _go(b: Border, h: Held, where: String) -> void:
	held.erase(h)
	var g := h.g
	g.t = 0
	if h.kid and g.wet and g.wet.kin and not g.wet.kin.real:  # came by sea with a child that is not theirs
		b.sea.kept(b, b.areas[h.area], g)
		_meet.append({"h": h, "stays": true})
		where = "sheriff"
	var inside := g.pos.x < FRONT + 0.5
	var out: Array = [Vector2(FRONT + 1.2, g.pos.y)] if inside else []
	if where == "line" and g.kind == "press":
		where = "sheriff"
	if where == "line" and g.rest and g.rest in b.areas[h.area].groups and g.rest.state == "tent":  # the others are waiting in the tent
		g.state = "caught"
		b._settle(b.areas[h.area], g, "process", false)
		b._send(g, out + ([Vector2(-12.0, -2.2)] if g.pos.x < -12.0 else b._through(g, [])) + ([Cars.bench(h.area, g.rest.car)] if g.rest.car else [Vector2(-9.0, 7), Border.TENT + Vector2(0.6, 1.5)]))
		return
	match where:
		"line":
			if g.pos.x > 0:
				g.state = "trouble"
				b.trouble._release(g, null)
			else:
				g.state = "caught"
				b._send(g, out + ([Vector2(-12.0, -2.2), Vector2(-7.6, 1.0)] if g.pos.x < -7.6 else []) + [Vector2(-3.0, 0.1), Vector2(1.5, -0.1)])
		"back":
			g.state = "leaving"
			g.verdict = "back"
			b._send(g, out + [Vector2(-12.0, -2.2), Vector2(-7.6, 1.0), Vector2(-3.0, 0.1), Vector2(2.6, -2.6), Vector2(20, -5), Vector2(30, -1), Border.COME[h.area]])
		"sheriff":
			g.state = "leaving"
			b._send(g, out + ([Vector2(1.5, -0.1), Vector2(-3.0, 0.1), Vector2(-7.6, 1.0)] if g.pos.x > 0 else []) + ([Vector2(-12.0, -2.2), Vector2(-9.5, 4), Vector2(-9.5, 70)] if Cars.has(h.area) else [Vector2(-9.5, -7.5), Vector2(-9.5, -60)]))
		"family":  # first back to the child, then on together
			g.state = "care"
			b._send(g, out + ([Vector2(-12.0, -2.2)] if g.pos.x < -12.0 else []) + [CARE + Vector2(-0.9, 0.3)] if g.pos.x < 0 else [h.kid.pos])
			_meet.append({"h": h, "t": 0.0})


var _meet: Array[Dictionary] = []  # parents on their way back to a child


## Moves everyone who is in custody or in care. Called from border.gd.
func move(b: Border, g: Border.Group, dt: float) -> void:
	for m: Dictionary in _meet:
		var o: Held = m.h
		if g in [o.g, o.kid, o.carer]:
			return _together(b, m, g, dt)
	var h := find(g)
	if not h:
		g.state = "caught"  # cannot happen, but nobody may stay behind
		return
	if g == h.carer:
		b._walk(g, dt, Border.RUN if h.stage == "wait" else Border.WALK, b.areas[h.area])
		if g.path.is_empty():
			g.heading = (h.kid.pos - g.pos).normalized() if h.stage == "wait" else Vector2(1, -0.4).normalized()
		return
	if g == h.kid:
		return _follow(g, h.carer, dt, h.stage != "wait")
	match h.stage:
		"walk":
			if h.led and g.talking:
				g.speed = 0
			elif h.led:  # a step ahead of you, at your pace
				if b.player_area == h.area and b.player.distance_to(g.pos) < 2.6:
					b._walk(g, dt, 1.4, b.areas[h.area])
					if g.path.is_empty():
						h.stage = "in"
						h.t = 0
						h.led = false
				else:
					g.speed = 0
			elif h.by and h.by.floored <= 0 and h.by.pos.distance_to(g.pos) < 2.0:
				b._walk(g, dt, 1.15, b.areas[h.area])
				if g.path.is_empty():
					h.stage = "in"
					h.t = 0
			else:
				g.speed = 0
		"in":
			g.speed = 0
			g.heading = Vector2(1, 0)
		_:
			g.speed = 0
			if h.by and h.by.pos.distance_to(g.pos) < 1.4:  # back to whoever has the handcuffs
				g.heading = (g.pos - h.by.pos).normalized()


## A child walks beside the care worker.
func _follow(kid: Border.Group, with: Border.Group, dt: float, go: bool) -> void:
	var fwd := with.heading.normalized()
	var to := with.pos + Vector2(fwd.y, -fwd.x) * 0.7
	var d := to - kid.pos
	kid.speed = 0.0
	if go and d.length() > 0.15:
		kid.speed = minf(1.9, 0.5 + d.length() * 1.5)
		kid.pos += d.normalized() * minf(kid.speed * dt, d.length())
		kid.heading = d.normalized() if d.length() > 0.5 else fwd
	elif go:
		kid.heading = fwd


func _together(b: Border, m: Dictionary, g: Border.Group, dt: float) -> void:
	var h: Held = m.h
	if g == h.kid:
		return _follow(g, h.carer, dt, h.stage != "wait" if m.has("stays") else h.carer.speed > 0.1)
	b._walk(g, dt, Border.WALK, b.areas[h.area])
	if m.has("stays"):
		if h.carer.path.is_empty() and h.carer.pos.distance_to(h.kid.pos) < 2.0:  # off together
			_meet.erase(m)
			for q: Border.Group in [h.kid, h.carer]:
				var side := Vector2(0.4 if q == h.kid else -0.4, 0)
				q.state = "leaving"
				b._send(q, ([Vector2(1.5, -0.2), Vector2(-3.0, 0.1), Vector2(-7.6, 1.0)] if q.pos.x > 0 else []) + [Vector2(-9.5, 20) + side, Vector2(-9.5, 70) + side])
		return
	if g != h.g or not g.path.is_empty() or not h.carer.path.is_empty():
		return
	# together again
	var a: Border.Area = b.areas[h.area]
	_meet.erase(m)
	g.looks = g.looks + h.kid.looks
	g.heading = h.kid.heading
	a.groups.erase(h.kid)
	h.carer.state = "leaving"
	b._send(h.carer, [Vector2(-13.4, 11.0)])
	b._note(h.area, "A parent and child are back together, and go to the tent.", 1)
	b._settle(a, g, "process", false)


# ---------------------------------------------------------------- the agents who take them there
## Someone free comes for whoever is waiting in handcuffs. Called from Trouble.staff().
func staff(b: Border, a: Border.Area, taken: Array, give: Callable) -> void:
	for h in of_area(a.key):
		if h.stage == "in":
			continue
		if h.led:
			if b.player_area == h.area and b.player.distance_to(h.g.pos) < 9.0:
				continue
			h.led = false  # you walked off, so somebody else has to
		if h.by and (h.by == b.driven or h.by.order != "auto" or h.by in taken or h.by.floored > 0):
			h.by = null
		if not h.by:
			var top := INF
			for g in a.agents:
				# those with an order of their own come only when nobody else does
				if g == b.driven or g in taken or g.floored > 0 or (g.order != "auto" and (h.t < 25.0 or g.order in ["you", "follow", "off"])):
					continue
				var far: float = g.pos.distance_to(h.g.pos) + (9.0 if g.task == "gate" else 0.0) + (40.0 if g.order != "auto" else 0.0)
				if far < top:
					top = far
					h.by = g
		if h.by:
			give.call(h.by, "jail", h.g, -1)


## Off to the cell, whoever walks behind them.
func _set_off(b: Border, h: Held) -> void:
	var q := h.g
	h.stage = "walk"
	h.t = 0
	var way: Array = []
	if q.pos.x > 0:
		way = ([Trouble.OUT[1], Trouble.OUT[0]] if q.pos.y < -1.2 else [Vector2(1.5, 0.2)]) + WAY_IN
	elif q.pos.x > -7.6:
		way = WAY_IN.slice(1)
	elif q.pos.x < -14.2 and absf(q.pos.y - TENT_V) < 6.0:  # from the tent, around its corner
		way = [Vector2(-9.0, 7.0), Vector2(-12.0, -2.2)]
	var c := cell_spot(h.cell)
	b._send(q, way + [Vector2(FRONT + 1.2, c.y), c])
	if h.carer:
		b._send(h.carer, ([Vector2(1.5, -0.2), Vector2(-3.0, 0.1), Vector2(-7.6, 1.0)] if h.carer.pos.x > 0 else []) + [CARE])


## You put the handcuffs on yourself, and take them there yourself.
func lead(b: Border, g: Border.Group) -> void:
	var h := find(g)
	if h:
		h.led = true
		h.on = -1.0
		h.by = null


## You hand them to whoever is free.
func hand_over(b: Border, g: Border.Group) -> void:
	var h := find(g)
	if h:
		h.led = false
		b._assign(b.areas[h.area])


## What that agent does this moment, as in Trouble.work().
func work(b: Border, g: Border.Agent) -> Dictionary:
	var h := find(g.target) if g.target else null
	if not h or h.by != g or h.stage == "in":
		g.task = ""
		return {"to": g.pos, "face": g.heading, "fast": false, "busy": ""}
	var q := h.g
	if h.stage == "walk":
		return {"to": q.pos - q.heading * 0.62, "face": q.heading, "fast": g.pos.distance_to(q.pos) > 1.2, "busy": "escort"}
	var side := (g.pos - q.pos).normalized()
	if g.pos.distance_to(q.pos) < 1.0 and (h.on >= CUFF or h.yours and h.on < 0) and _cared(h):
		_set_off(b, h)
	elif g.pos.distance_to(q.pos) < 1.0 and h.on >= 0:
		h.on += Border.STEP
	return {"to": q.pos + side * 0.62, "face": -side, "fast": g.pos.distance_to(q.pos) > 4.0, "busy": "hold"}
