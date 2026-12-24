extends SceneTree
## The director of a shift: a thousand shifts with random answers all come to an end, none is empty and none is overloaded.
## sh tools-src/border_test.sh part shift shift_test.gd

const SHIFTS := 1000
const TOP := 0.9001  # what the open situations may add up to
const LULL := 100.0  # seconds with nothing to do in a quiet world, before the big moment

var bad := 0
var done := false  # a script error stops a part halfway, which must not pass
var book := {}
var sit := {}  # id -> situation


func _init() -> void:
	book = Shift.book()
	for s: Dictionary in book.situations:
		sit[s.id] = s
	_written()
	_faults()
	_talking()
	_you()
	_truth()
	_later()
	_pace()
	_thousand()
	if not done:
		check(false, "the tests ran to the end")
	print("BORDER ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(1 if bad else 0)


func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	if not ok:
		bad += 1


# ---------------------------------------------------------------- helpers
func at_work(seed_ := 1, carry := {}) -> Shift:
	var s := Shift.new(book, "new_guy", seed_, carry)
	while s.stage != "work":
		s.skip_talk()
		s.step(0.5)
	return s


## Runs until situation `k` comes, and answers everything else with nothing. Tries other shifts when it does not come in this one.
func until(k: String, truth := "") -> Shift:
	for seed_ in range(1, 400):
		var s := at_work(seed_)
		while s.stage != "over":
			s.step(0.5)
			for o in s.open():
				if o.id == k and (not truth or s.past[-1].truth == truth):
					return s
				s.answer(o.id, "nothing")
	return null


func broken(change: Callable) -> bool:
	var b: Dictionary = book.duplicate(true)
	change.call(b)
	var out := Shift.faults_of_shift(b, "new_guy")
	for s: Dictionary in b.situations:
		out.append_array(Shift.faults(s))
	return not out.is_empty()


func of(b: Dictionary, k: String) -> Dictionary:
	return b.situations.filter(func(s: Dictionary) -> bool: return s.id == k)[0]


# ---------------------------------------------------------------- the words
func _written() -> void:
	var wrong: Array[String] = []
	for s: Dictionary in book.situations:
		wrong.append_array(Shift.faults(s))
	for r: Dictionary in book.shifts:
		wrong.append_array(Shift.faults_of_shift(book, r.id))
	for w in wrong:
		print("     ", w)
	check(wrong.is_empty(), "%d situations have all eight parts, two answers that can be defended, and a reason for doing nothing" % sit.size())
	var text := JSON.stringify(book)
	var looks := RegEx.create_from_string("(?i)\\b(skin|dark|black|white|brown|accent|foreign|foreigner|nationality|religion|scarf|hijab|muslim|mexican|haitian|spanish|arab|illegals?|aliens?)\\b")
	check(looks.search(text) == null, "nothing says how somebody looks or sounds, or where they come from")
	check(not text.contains("\u2014"), "no em dash")
	var paid := RegEx.create_from_string("(?i)(arrest|detain|turned?_back|bonus|money|pay|reward)")
	var forced := RegEx.create_from_string("(?i)(taser|spray|cuff|grab|hold|held|force)")
	var pays := false
	var child := false
	for s: Dictionary in book.situations:
		var children: Array = s.who.filter(func(q: Dictionary) -> bool: return q.get("child", false)).map(func(q: Dictionary) -> String: return q.id)
		for a: Dictionary in s.answers:
			for d: Dictionary in Shift._deeds(a):
				pays = pays or paid.search(d.deed) != null or d.has("money")
				child = child or d.to in children and forced.search(d.deed) != null
	check(not pays, "no deed is about an arrest or turning somebody back, and none brings money")
	check(not child, "no force on a child")


func _faults() -> void:
	var all := [
		broken(func(b: Dictionary) -> void: of(b, "song").erase("truth")),
		broken(func(b: Dictionary) -> void: of(b, "song").typo = 1),
		broken(func(b: Dictionary) -> void: of(b, "song").answers.pop_back()),
		broken(func(b: Dictionary) -> void: of(b, "song").answers[0].by.nobody = {}),
		broken(func(b: Dictionary) -> void: of(b, "song").answers[0].by.erase("missed")),
		broken(func(b: Dictionary) -> void: of(b, "song").later[0].after = ["nobody"]),
		broken(func(b: Dictionary) -> void: of(b, "bottle").when.lasts = 400),
		broken(func(b: Dictionary) -> void: of(b, "mangoes").when.busy = 1.0),
		broken(func(b: Dictionary) -> void: of(b, "hiker").later[0].brings = "nobody"),
		broken(func(b: Dictionary) -> void: b.shifts[0].pool = ["hiker"]),
		broken(func(b: Dictionary) -> void: b.shifts[0].pool.append("vest")),
		broken(func(b: Dictionary) -> void: b.shifts[0].fixed[1].latest = 20),
	]
	check(not broken(func(_b: Dictionary) -> void: pass) and all.all(func(q: bool) -> bool: return q), "a mistake in the file is found before anybody plays it (%d kinds tried)" % all.size())


# ---------------------------------------------------------------- one shift
func _talking() -> void:
	var s := Shift.new(book, "new_guy", 1)
	var said := 0
	var sec := 0.0
	while s.stage != "work" and sec < 300.0:
		for e in s.step(0.1):
			said += 1 if e.type == "say" else 0
		sec += 0.1
	check(s.stage == "work" and said == book.shifts[0].opening.size() + book.shifts[0].briefing.size() and sec < 90.0, "every line of the opening and the briefing is said, and it goes on by itself after %d s" % sec)
	check(s.clock() == "6:00", "work starts at six")
	var h := s.hour()
	var back := false
	while s.stage != "over":
		s.step(0.5)
		back = back or s.hour() < h
		h = s.hour()
	check(not back and s.clock() == "14:00", "the clock never goes back, and the shift is over at two")
	check(s.step(10.0).is_empty(), "after that nothing happens")
	var a := Shift.new(book, "new_guy", 7)
	var b := Shift.new(book, "new_guy", 7)
	a.step(900.0)
	while b.stage != "over":
		b.step(0.5)
	check(a.stage == "over" and JSON.stringify(a.summary()) == JSON.stringify(b.summary()), "one long step is the same shift as many short ones, and the same seed gives the same shift")


func _you() -> void:
	var s := until("mangoes")
	check(s.look("mangoes").is_empty() and s.answer("mangoes", "keep").is_empty(), "you cannot see more or answer before you are there")
	check(not s.take("nobody") and s.take("mangoes"), "you go there")
	var seen := s.look("mangoes")
	check(seen.see.size() == 4 and seen.answers.size() == 4 and not JSON.stringify(seen).contains(sit.mangoes.truth[0].is), "there you see more, but not what is really going on")
	check(s.answer("mangoes", "nonsense").is_empty(), "only the answers that are there count")
	var did := s.answer("mangoes", "eat")
	check(did.then != "" and did.deeds[0].seen == ["ortiz", "line"] and s.flags.has("mango_party"), "an answer says what follows, what you did and who saw it")
	check(s.open().is_empty() and s.answer("mangoes", "eat").is_empty() and s.on == "", "and then it is over")
	check(s.summary().log[-1].answer == "eat" and s.summary().log[-1].there, "the report knows")
	# turning away
	s = until("bottle")
	s.take("bottle")
	s.step(5.0)
	s.leave()
	var gone := []
	while s.stage == "big":
		gone += s.step(0.5).filter(func(e: Dictionary) -> bool: return e.type == "gone")
	check(gone.size() == 1 and gone[0].answer == "nothing" and gone[0].there and gone[0].then != "", "when you walk away from it, it goes on without you")
	# leaving and coming back does not stop time
	s = until("bottle")
	var sec := 0.0
	while s.stage == "big":
		if s.on:
			s.leave()
		else:
			s.take("bottle")
		s.step(0.5)
		sec += 0.5
	check(sec <= Shift.tail(sit.bottle) + 1.0, "coming and going does not stop its clock")


func _truth() -> void:
	var right := 0
	var told := {}
	for who: String in ["cooler", "drummer", "student"]:
		var s := until("bottle", who)
		s.take("bottle")
		told[JSON.stringify(s.look("bottle").see)] = true
		var did := s.answer("bottle", "hold_" + who)
		right += 1 if did.deeds[0].deed == "held_the_right_one" and s.flags.has("held_the_right_one") else 0
		s = until("bottle", who)
		s.take("bottle")
		did = s.answer("bottle", "hold_drummer" if who != "drummer" else "hold_cooler")
		right += 1 if did.deeds[0].deed == "held_the_wrong_one" and not s.flags.has("held_the_right_one") else 0
	check(right == 6 and told.size() == 3, "one of three threw the bottle, what they say gives it away, and holding another one is wrong")


func _later() -> void:
	var s := until("hiker")
	s.take("hiker")
	s.answer("hiker", "believe")
	var back := false
	var texts := []
	while s.stage != "over":
		for e in s.step(0.5):
			back = back or e.type == "call" and e.id == "hiker_again"
			if e.type == "later":
				texts.append(e.from)
	check("hiker" in texts, "something you did comes back in the same shift")
	var often := 0
	for seed_ in range(1, 60):  # in a shift with time left the second call comes as well
		s = at_work(seed_)
		while s.stage != "over":
			for e in s.step(0.5):
				if e.type == "call":
					often += 1 if e.id == "hiker_again" else 0
					s.take(e.id)
					s.answer(e.id, "believe" if e.id == "hiker" else "nothing")
	check(often > 0, "and can bring a situation of its own (%d times in 59 shifts)" % often)
	s = until("bottle")
	s.take("bottle")
	s.answer("bottle", "talk")
	s.step(200.0)
	var sum := s.summary()
	check(sum.home.any(func(l: Dictionary) -> bool: return l.from == "bottle") and sum.carry.later.any(func(l: Dictionary) -> bool: return l.at == "famous") and "talked_them_down" in sum.carry.flags, "some of it waits at home, and some for another shift")
	# the next shift gets it: the same one under another name
	var b: Dictionary = book.duplicate(true)
	b.shifts[0].id = "famous"
	var next := Shift.new(b, "famous", 3, JSON.parse_string(JSON.stringify(sum.carry)))
	next.skip_talk()
	var heard := next.step(60.0).filter(func(e: Dictionary) -> bool: return e.type == "later" and e.from == "bottle")
	check(heard.size() == 1 and next.flags.has("talked_them_down"), "and there it comes back, also from a saved game")


## The two halves of the job: more when it is quiet, nothing when it is too much.
func _pace() -> void:
	var came := {}
	for how: String in ["quiet", "busy", "full"]:
		var world: Dictionary = {"quiet": {"busy": 0.1, "tense": 0.0}, "busy": {"busy": 0.55, "tense": 0.35}, "full": {"busy": 1.0, "tense": 1.0}}[how]
		came[how] = 0.0
		for seed_ in range(1, 101):
			var s := at_work(seed_)
			while s.stage != "over":
				for e in s.step(0.5, world):
					if e.type == "call":
						came[how] += 0.01
	check(came.quiet > came.busy and came.busy > came.full, "the busier it is, the less it adds: %.1f situations in a quiet shift, %.1f in a busy one, %.1f when it is too much all day" % [came.quiet, came.busy, came.full])
	check(is_equal_approx(snappedf(came.full, 0.01), 4.0), "even then the vest, the mangoes, one more and the big moment come")
	var s := at_work(2)
	s.step(60.0, {"busy": 1.0, "tense": 1.0})
	var full := s.mood()
	s.step(4.0, {})
	var still := s.mood()
	s.step(90.0, {})
	check(full == "full" and still == "full" and s.mood() != "full", "it waits until things have really calmed down")
	s = at_work(2)
	s.step(20.0, {"busy": NAN, "tense": -3})
	check(s.busy >= 0.0 and s.busy <= 1.0 and s.tense >= 0.0 and s.tense <= 1.0, "nonsense from outside does no harm")


# ---------------------------------------------------------------- a thousand shifts
func _thousand() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 20261224
	var ended := 0
	var empty := 0
	var over := 0
	var held := 0
	var lull := 0.0
	var longest := 0.0
	var most := 0
	var many := 0
	var choices := 0
	var seen := {}
	for i in SHIFTS:
		var s := Shift.new(book, "new_guy", i + 1)
		var here := dice.randf()  # how much this player does at all
		var quick := dice.randf_range(2.0, 80.0)
		var world := {"busy": dice.randf(), "tense": dice.randf() * 0.7}
		var calm := i % 4 == 0  # in these nothing ever happens by itself
		var wild := dice.randf_range(0.0, 0.3)
		var sec := 0.0
		var next := 0.0
		var last_call := -INF
		var idle := 0.0
		var ends := 0
		var calls := 0
		var two := false
		var too_much := false
		while sec < 1200.0 and s.stage != "over":
			if calm:
				world = {"busy": 0.1, "tense": 0.05}
			elif dice.randf() < 0.05:
				world.busy = clampf(world.busy + dice.randf_range(-wild, wild), 0.0, 1.0)
				world.tense = clampf(world.tense + dice.randf_range(-wild, wild), 0.0, 1.0)
			var dt := dice.randf_range(0.05, 1.0)
			var was_full := s.mood() == "full"
			sec += dt
			for e in s.step(dt, world):
				if e.type == "end":
					ends += 1
				if e.type != "call":
					continue
				calls += 1
				seen["call " + e.id] = true
				seen["truth %s %s" % [e.id, s.past[-1].truth]] = true
				too_much = too_much or s.t - last_call < Shift.GAP - 1.01
				last_call = s.t
				if was_full and s.mood() == "full" and not _had_to(s, e):
					held += 1
			var open := s.open()
			var sum := Vector2.ZERO
			for o in open:
				sum += Vector2(sit[o.id].when.busy, sit[o.id].when.tense)
			too_much = too_much or open.size() > Shift.OPEN or sum.x > TOP or sum.y > TOP or open.size() > 1 and open.any(func(o: Dictionary) -> bool: return o.big)
			two = two or open.size() > 1
			idle = idle + dt if open.is_empty() and s.stage == "work" else 0.0
			if calm:
				lull = maxf(lull, idle)
			if sec > next and open:
				next = sec + dice.randf() * quick
				var o: Dictionary = open[dice.randi() % open.size()]
				if dice.randf() < here:
					s.take(o.id)
				if dice.randf() < 0.1:
					s.leave()
				if s.on and dice.randf() < 0.7:
					var can: Array = s.look(s.on).answers
					var a: String = can[dice.randi() % can.size()].id
					var k := s.on
					if s.answer(k, a):
						seen["answer %s %s" % [k, a]] = true
		ended += 1 if s.stage == "over" and ends == 1 and s.open().is_empty() else 0
		empty += 1 if calls < 4 or not s.past.any(func(q: Dictionary) -> bool: return q.id == "bottle") or s.past.any(func(q: Dictionary) -> bool: return not q.answer) else 0
		over += 1 if too_much else 0
		longest = maxf(longest, sec)
		most = maxi(most, calls)
		many += calls
		choices += 1 if two else 0
	check(ended == SHIFTS, "%d of %d shifts come to an end, the longest after %.1f minutes" % [ended, SHIFTS, longest / 60.0])
	check(empty == 0, "none is empty: %.1f situations on average, at most %d, and always the big moment" % [many / float(SHIFTS), most])
	check(over == 0, "none is overloaded: never more than %d at once, never too much together, never within %d seconds, and the big moment is alone" % [Shift.OPEN, Shift.GAP])
	check(held == 0, "nothing that can wait comes while it is too much")
	check(lull <= LULL, "in a quiet world there is never more than %d s with nothing to do (%d s)" % [LULL, lull])
	check(choices > SHIFTS / 20, "in %d of them you have to choose between two" % choices)
	var missing := []
	for k: String in sit:
		if not seen.has("call " + k):
			missing.append(k)
		for q: Dictionary in sit[k].truth:
			if not seen.has("truth %s %s" % [k, q.id]):
				missing.append(k + " " + q.id)
		for a: Dictionary in sit[k].answers:
			if not seen.has("answer %s %s" % [k, a.id]):
				missing.append(k + " " + a.id)
	check(missing.is_empty(), "every situation, every truth and every answer comes up%s" % ("" if missing.is_empty() else ": not " + ", ".join(missing)))
	done = true


## What comes even when it is too much: the fixed ones and the big moment at their latest, and the least there has to be.
func _had_to(s: Shift, e: Dictionary) -> bool:
	for q: Dictionary in s.row.fixed + [s.row.big]:
		if q.id == e.id:
			return s.t >= q.latest - 1.0
	return s.t >= s.row.big.at - Shift.LAST_CHANCE - 1.0 and s.past.size() == s.row.fixed.size() + 1
