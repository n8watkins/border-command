extends "res://border_test.gd"
## Groups that arrive together: the plan, the announcement, and how each was looked after.
## godot --headless --path walk -s res://waves_test.gd      Part of tools-src/border_test.sh.


func _init() -> void:
	_plans()
	_coming()
	_week()
	_ending()
	if not done:
		check(false, "the tests ran to the end")
	print("BORDER ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(1 if bad else 0)


## Every day's plan of one seed, without playing it.
func week(seed_: int, mode := Mode.FIRST) -> Array:
	var w := Waves.new(seed_, Mode.of(mode))
	var out := [w.today, w.tomorrow]
	for day in range(3, Stakes.TERM + 1):
		out.append(w._plan(day))
	return out


func words(days: Array) -> String:
	var out := ""
	for day: Array in days:
		for w: Waves.Wave in day:
			out += "%d %s %s %.3f %s\n" % [w.day, w.area, w.type, w.at, w.who]
	return out


func _plans() -> void:
	check(words(week(5)) == words(week(5)) and words(week(5)) != words(week(6)), "the same seed gives the same week, another seed another one")
	check(Border.new(1).level == Mode.of("normal") and Border.new(1, "hard").waves.level == Mode.of("hard"), "you play normal mode unless you choose")
	var n := Mode.of("normal")
	var h := Mode.of("hard")
	var harder: bool = h.slip.x + h.slip.y > n.slip.x + n.slip.y and h.fund < n.fund and h.prices >= n.prices and h.budget <= n.budget
	for d in Stakes.TERM:
		for q in ["waves", "dark", "together"]:
			harder = harder and h.week[d][q] >= n.week[d][q]
		for i in 2:
			harder = harder and h.week[d].groups[i] > n.week[d].groups[i] and h.week[d].around[i] >= n.week[d].around[i]
	check(harder, "hard mode is harder in every number")
	for mode: String in Mode.LEVELS:
		_plans_of(mode)


func _plans_of(mode: String) -> void:
	var table: Array = Mode.of(mode).week
	var fits := true
	var busy := true
	var rises := true
	var room := INF
	var first := true
	var ends := 0.0
	for s in range(1, 41):
		var days := week(s, mode)
		var was := 0
		for d in Stakes.TERM:
			var list: Array = days[d]
			fits = fits and list.size() == table[d].waves
			var groups := 0
			var pairs := 0
			for i in list.size():
				var w: Waves.Wave = list[i]
				var hours: Array = Waves.TYPES[w.type].hours
				var night := w.at >= Waves.NIGHT
				var share := w.who.filter(func(q: Dictionary) -> bool: return q.around).size() / float(w.who.size())
				groups += w.who.size()
				fits = fits and Waves.TYPES[w.type].area == w.area and (d == 0 or w.at >= hours[0] and w.at <= hours[1])
				fits = fits and absf(share - table[d].around[int(night)]) < 0.1 and w.who.all(func(q: Dictionary) -> bool: return q.by == "foot" or q.by == "car" and Cars.has(w.area) and not q.around)
				ends = maxf(ends, w.at + w.who.size() * Waves.TYPES[w.type].gap / Border.HOUR)
				if i:
					var between: float = w.at - list[i - 1].at
					if between <= Waves.TOGETHER and w.area != list[i - 1].area:
						pairs += 1
					if not table[d].together:
						room = minf(room, between)
			busy = busy and pairs >= table[d].together
			if d == 0 or table[d].waves > table[d - 1].waves:
				rises = rises and groups > was
			was = groups
		first = first and days[0][0].area == "tx" and days[0][0].at * Border.HOUR >= 60 and days[0][0].at * Border.HOUR <= 120
		fits = fits and Border.AREAS.all(func(k: String) -> bool: return days[6].any(func(w: Waves.Wave) -> bool: return w.area == k))
	check(fits, "%s: %d wave on the first day and %d on the last, each fits its area and hour, and the share the table says goes around" % [mode, table[0].waves, table[6].waves])
	check(rises, "%s: every day with more waves brings more people in them" % mode)
	check(first, "%s: the first one comes to El Paso a minute or two into the first morning" % mode)
	check(busy, "%s: as many areas need you at once as the table says" % mode)
	check(room > 0.5 and ends < 22.0, "%s: on the other days they do not start together (%.1f hours apart at least), and all are here well before the day ends (%.1f)" % [mode, room, ends])


func _coming() -> void:
	var b := Border.new(7)
	var heard := []
	b.happened.connect(func(k: String, what: String, w: RefCounted) -> void:
		if what.begins_with("wave"):
			heard.append([what, k, b.clock, w]))
	var w := b.waves.today[0]
	var k := b.waves.known(w)
	check(not k.seen and not k.called and k.keys() == ["area", "called", "seen", "hour"] and b.waves.announced("tx") == null, "before the call only the area and the rough hour")
	check("people" not in b.waves.forecast(w) and not Waves.size_name(w) in b.waves.forecast(w), "and the forecast says no more than that")
	b.works.buy(b, "tx", "tower", 3)
	run(b, 0.2)
	check(not b.waves.known(w).seen, "a tower that is still being built sees nothing")
	var tower: Works.Thing = b.works.on_spot("tx", 3)
	tower.left = 0.05
	run(b, 0.3)
	k = b.waves.known(w)
	check(k.seen and not k.called and k.people == w.people() and k.around == w.around() and k.long_way == w.long_way and "%d people" % w.people() in b.waves.forecast(w) and Waves.side_text(w) in b.waves.forecast(w), "with a camera tower there, the size and the way they take as well")
	check(not b.waves.known(b.waves.tomorrow[-1]).seen or b.waves.tomorrow[-1].area == "tx", "but only where it stands")
	b.works.remove(b, "tx", tower)
	run(b, 0.2)
	check(not b.waves.known(w).seen, "and no longer once it is taken down")
	run(b, w.at * Border.HOUR - Border.HOUR + 0.3 - b.clock)
	check(heard.size() == 1 and heard[0][0] == "wave_soon" and heard[0][1] == "tx" and b.waves.known(w).called and b.waves.known(w).seen and b.waves.announced("tx") == w, "the chief calls one hour before")
	run(b, Border.HOUR - 1.0)
	check(not b.areas.tx.groups.any(func(g: Border.Group) -> bool: return g.wave), "nobody of them is there yet")
	run(b, 1.5)
	check(heard.size() == 2 and b.areas.tx.groups.filter(func(g: Border.Group) -> bool: return g.wave).size() == 1, "and then the first of them arrives, at the time that was announced")
	var early := false
	for n in 60:
		early = early or Border.line_spot(n).x < 2.9
	check(not early and Border.line_spot(7).distance_to(Border.line_spot(8)) < 4.5 and Border.line_spot(15).distance_to(Border.line_spot(16)) < 4.5, "however long the line gets, it stays in front of the gate")


## A whole career, watched from outside: who came when, against what was announced.
func _week() -> void:
	var b := Border.new(3)
	var play: Script = load("res://balance.gd")
	var seen := {}
	var usual := []  # people who came by themselves, by day
	var many := []  # and with others
	var by := {}  # day and area and hour -> what came
	var promised := {}  # what the evening before said
	var past := []
	var around := []  # who set out to go around the gate, whether or not they were stopped
	for d in Stakes.TERM:
		around.append(0)
		usual.append(0)
		many.append(0)
		past.append(0)
	var step := 0
	var slipped := 0
	while b.stakes.over.is_empty() and step < 60000:
		step += 1
		if step % 20 == 1:
			play.act(b, "builder")
		b.tick(0.1)
		var d := b.day - 1
		if b.report and b.report.day < Stakes.TERM and not b.report.day in promised:
			promised[b.report.day] = [b.report.waves.tomorrow, b.waves.today.map(func(w: Waves.Wave) -> Dictionary: return b.waves.known(w)), b.waves.today]
		var n := 0
		for k in Border.AREAS:
			n += b.areas[k].count.slipped
			for g: Border.Group in b.areas[k].groups:
				if g.id in seen or not g.kind in Border.KINDS:
					continue
				seen[g.id] = true
				(many if g.wave else usual)[d] += 1
				if g.state == "runner":
					around[d] += 1
				if g.wave:
					var now := b.waves.today.filter(func(w: Waves.Wave) -> bool: return w.area == k and w.stage in ["coming", "here"])
					var w: Waves.Wave = now[-1]
					if not w.id in by:
						by[w.id] = {"at": fmod(b.clock, Border.DAY) / Border.HOUR, "kinds": {}, "n": 0}
					by[w.id].n += 1
					by[w.id].kinds[g.kind] = by[w.id].kinds.get(g.kind, 0) + 1
		past[d] += n - slipped
		slipped = n
	print("     by themselves %s, with others %s, went around the gate %s, got past %s" % [usual, many, around, past])
	check(b.stakes.over.good, "a sensible player lasts the week (%s)" % b.stakes.over.title)
	# one day has its own luck, so the start of the week against its end
	var start: int = usual[0] + many[0] + usual[1] + many[1]
	var finish: int = usual[5] + many[5] + usual[6] + many[6]
	check(many[6] > many[0] * 6 and finish > start * 1.1 and around[4] + around[5] + around[6] > (around[0] + around[1] + around[2]) * 1.2, "pressure rises: %d arrivals on the first two days, %d on the last two" % [start, finish])
	var ok := promised.size() == Stakes.TERM - 1
	var told := 0
	var silent := 0
	for day: int in promised:
		var list: Array = promised[day][2]
		ok = ok and promised[day][0].size() == b.level.week[day].waves
		for i in list.size():
			var w: Waves.Wave = list[i]
			var said: Dictionary = promised[day][1][i]
			var text: String = promised[day][0][i]
			var came: Dictionary = by.get(w.id, {"at": -9.0, "kinds": {}, "n": 0})
			ok = ok and w.day == day + 1 and came.n == w.who.size() and absf(wrapf(Border.DAWN + came.at - said.hour, -12.0, 12.0)) < 0.6
			ok = ok and Waves.PLACE[w.area] in text and Waves.clock_text(said.hour) in text and said.seen == ("people" in text)
			if said.seen:
				told += 1
				ok = ok and "%d people" % w.people() in text and came.kinds.get(said.kind[0], 0) == came.kinds.values().max()
			else:
				silent += 1
	check(ok and told and silent, "what the evening report forecast is what came: always the place and the hour (%d), and where a tower stood how many and who (%d)" % [told + silent, told])
	# hours with nobody announced, against the same hours before there were waves
	var calm := Border.new(8)
	calm.waves.today.clear()
	var there := {}
	for i in int(6 * Border.HOUR * 10):
		calm.tick(0.1)
		for k in Border.AREAS:
			for g: Border.Group in calm.areas[k].groups:
				there[g.id] = true
	var rush := Border.new(8)
	rush.waves.today[0].at = 0.0
	var crowd := {}
	for i in int(2 * Border.HOUR * 10):
		rush.tick(0.1)
		for g: Border.Group in rush.areas.tx.groups:
			crowd[g.id] = true
	var quiet_hour := (there.size() - 9) / 18.0  # nine were there already; per area
	var rush_hour := (crowd.size() - 3) / 2.0
	check(quiet_hour < 2.4 and rush_hour > quiet_hour * 2.0, "quiet hours are quiet: %.1f an hour in each area, and %.1f while a wave comes" % [quiet_hour, rush_hour])


## One wave with a made-up ending: out is what became of each person.
func ending(outs: Array, down := false) -> Border:
	var b := Border.new(9)
	var w := b.waves.today[0]
	for i in outs.size():
		w.here[i + 1] = {"g": null, "heads": 1, "since": 0.0, "down": down and i == 0, "around": false, "out": outs[i]}
	b.waves._close(b, w)
	b.set_meta("won", b.public - 60.0)
	return b


func _ending() -> void:
	var b := ending(["in", "process", "in", "process"])
	var r := b.waves.today[0].result
	check(r.well and r.seen == 4 and r.safe == 4 and r.in_time == 4 and b.get_meta("won") > 0.9,"everyone seen, safe and answered: the public notices (%+.1f)" % b.get_meta("won"))
	check("went well" in Waves.summary(b.waves.today) and "All 4" in Waves.result_text(b.waves.today[0]), "and it is said")
	b = ending(["back", "back", "back", "back"])
	check(not b.waves.today[0].result.well and b.get_meta("won") == 0.0, "turning everyone back earns nothing")
	b = ending(["in", "back", "in", "back"])
	check(b.get_meta("won") < 0.6, "and those turned back never add to it")
	b = ending(["apart", "apart", "apart"])
	check(not b.waves.today[0].result.well and b.get_meta("won") == 0.0, "detaining people earns nothing")
	b = ending(["in", "in", "past", "in"])
	check(not b.waves.today[0].result.well and b.waves.today[0].result.seen == 3, "someone nobody saw: not well")
	b = ending(["in", "in", "late", "in"])
	check(not b.waves.today[0].result.well and b.waves.today[0].result.in_time == 3, "someone who waited too long: not well")
	b = ending(["in", "in", "in", "in"], true)
	check(not b.waves.today[0].result.well and b.waves.today[0].result.safe == 3, "someone collapsed: not well")
	# with many people at once an agent is called away while helping someone who collapsed
	b = Border.new(12)
	b.trouble.on = false
	var ill := await_line(b, func(q: Border.Group) -> bool: return q.looks.size() == 1)
	var home := "tx"
	ill.thirst = 1.01
	run(b, 0.2)
	ill.helped = true  # someone has just reached them, and has to go
	for g: Border.Agent in b.areas[home].agents:
		b.order(home, g, "gate")
	run(b, 25)
	var fell: int = b.areas[home].count.down
	check(fell == 1 and ill.state == "down", "someone half helped stays down, and does not collapse over and over (%d times)" % fell)
	for g: Border.Agent in b.areas[home].agents:
		b.order(home, g, "auto")
	run(b, 40)
	check(b.areas[home].count.down == 1 and ill.state != "down" and ill.thirst < 0.5, "and gets up once they had water")
	# they end by themselves
	b = Border.new(10)
	var w := b.waves.today[0]
	run(b, 12 * Border.HOUR)
	check(w.stage == "done" and w.here.is_empty() and w.result.people <= w.people() and w.result.people >= w.people() - 3, "a wave has a clear end (%s)" % Waves.result_text(w))
	# people with reasons
	var text := ""
	for s in range(1, 9):
		var plan := Waves.new(s)
		for list: Array in week(s):
			for q: Waves.Wave in list:
				text += plan.forecast(q) + plan.call_text(q)
	text = text.to_lower()
	check(["enemy", "enemies", "attack", "invade", "invasion", "wave", "horde", "threat", "illegal", "flood"].all(func(word: String) -> bool: return not word in text), "the words are about people")
	done = true
