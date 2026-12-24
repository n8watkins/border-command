extends SceneTree
## Trouble, money, rest and how people see him: every row of the tables in docs/DESIGN.md, and a thousand careers of random deeds.
## godot --headless --path walk -s res://record_test.gd      sh tools-src/border_test.sh part record record_test.gd

const CROWD := [{"who": "ortiz", "group": "partners"}, {"who": "mother", "group": "line"}, {"who": "man", "group": "line"}]

var bad := 0
var done := false  # a script error stops a part halfway, which must not pass


func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	if not ok:
		bad += 1


func _init() -> void:
	_known()
	_marks()
	_child_moment()
	_child_held()
	_child_trigger()
	_child_evening()
	_child_again()
	_child_later()
	_child_behind()
	_child_sorry()
	_no_force()
	_report()
	_money()
	_never_paid()
	_rest()
	_views()
	_kept()
	_careers()
	done = true
	print("BORDER ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(1 if bad else 0)


func fresh() -> Record:
	var r := Record.new()
	r.morning()
	return r


## The rest of the day and the next morning.
func next(r: Record, e := {}) -> Dictionary:
	var got := r.evening(e)
	r.home()
	r.morning()
	return got


func ids(cues: Array) -> Array:
	return cues.map(func(c: Dictionary) -> String: return c.id)


func says(cues: Array, id: String) -> String:
	for c: Dictionary in cues:
		if c.id == id:
			return c.who + ": " + c.say
	return ""


## The taser on a child for that long, in steps of a frame, and then away.
func point(r: Record, sec: float, more := {}) -> Array:
	var cues := []
	var a := {"child": "boy", "family": "mother", "seen": CROWD, "sec": 0.05}
	a.merge(more, true)
	for i in int(sec / 0.05):
		var got := r.aim(a)
		if got.fires:
			check(false, "it never fires at a child")
		cues.append_array(got.cues)
	r.aim({"away": true})
	return cues


func _known() -> void:
	var r := fresh()
	r.camera_on = false
	var got := r.deed({"what": "force"})
	check(got.ok and not got.counts and r.marks == 0 and r.view.line == 0.0, "nobody saw it, no film, no word: it does not count")
	check(r.evening().clean and r.marks == 0, "and not in the evening either")
	for how: String in ["seen", "filmed", "reported", "admitted"]:
		r = fresh()
		r.camera_on = false
		var id: int = r.deed({"what": "force"}).id
		check(r.learn(id, how).marks == 1 and r.marks == 1 and not r.learn(id, "filmed").ok and r.marks == 1, "it counts when it is %s, and once" % how)
	r = fresh()
	check(r.deed({"what": "force", "seen": ["line"]}).how == "seen" and r.deed({"what": "force", "filmed": true}).how == "filmed" and r.deed({"what": "force", "reported": true}).how == "reported" and r.marks == 3, "or when it is known from the start")
	r = fresh()
	r.deed({"what": "force"})
	check(r.marks == 0 and r.today()[0].tape and r.evening().marks == 1, "what only his own camera saw comes out in the evening")
	r = fresh()
	r.camera_on = false
	var old: int = r.deed({"what": "force_hard", "tool": "spray"}).id
	next(r)
	r.learn(old, "filmed")
	check(r.marks == 2 and r.evening().why == ["force_hard"], "an old deed can come out days later, and the evening says which")


func _marks() -> void:
	var r := fresh()
	check(r.deed({"what": "force", "seen": ["line"]}).marks == 1, "force without a reason is trouble")
	check(r.deed({"what": "force_hard", "seen": ["line"], "reason": true}).marks == 0, "force with a reason is not")
	check(r.deed({"what": "bad_video"}).marks == 1, "a bad video is trouble")
	r = fresh()
	check(r.camera(false).marks == 1 and not r.camera(true).ok and not r.camera(false).ok and r.marks == 1, "switching the camera off is a mark by itself, once a shift")
	var steps := []
	for n in range(1, 6):
		r = fresh()
		for k in n:
			r.deed({"what": "force", "seen": ["line"], "tool": "cuffs"})
		var e := r.evening()
		steps.append(e.step)
		if n == 3:
			check(r.file.size() == 1 and r.file[0].step == "writeup" and r.locker.keys() == ["cuffs"], "three marks: it is in the file, and a tool stays in the locker")
			r.home()
			check(r.morning().locker == ["cuffs"], "for the next shift")
			next(r)
			check(r.locker.is_empty() and r.marks == 2, "and for no longer")
		if n == 4:
			r.home()
			var was := r.money
			var day := r.morning()
			e = r.evening({"extra": 3})
			check(not day.works and e.paid == 0 and r.money == was and not e.clean and r.marks == 4, "four marks: a shift without pay, and it is not a clean one")
			r.home()
			check(r.money == was - 85 and r.morning().works, "the bills still come, and after that he works again")
		if n == 5:
			check(r.ended == "fired" and r.home().is_empty() and r.morning().is_empty() and not r.deed({"what": "helped", "seen": ["line"]}).ok, "five marks: fired, and that is an ending")
			check(r.again().shift == 1 and r.ended == "" and r.marks == 0 and r.deeds.is_empty() and r.phase == "shift", "and he can go back to the start of that shift")
			check(r.evening().clean, "and play it another way")
	check(steps == ["look", "talk", "writeup", "suspended", "fired"], "the five steps in their order")
	r = fresh()
	r.deed({"what": "force_hard", "seen": ["line"]})
	next(r)
	var clean := r.evening()
	check(clean.clean and r.marks == 1 and clean.step == "", "a clean shift takes a mark off, and nothing follows twice")
	r = fresh()
	for n in 9:
		r.deed({"what": "force_hard", "seen": ["line"]})
	check(r.marks == 5, "never more than five")


func _child_moment() -> void:
	var r := fresh()
	var cues := point(r, 0.4)
	check(ids(cues) == ["flicker", "warned"] and says(cues, "warned") == "ortiz: Watch where you point that", "a moment: the light flickers and Ortiz says it")
	check(r.marks == 0 and r.aimed == 0 and r.evening().step == "" and r.locker.is_empty() and r.later.is_empty(), "and nothing else")
	r = fresh()
	check(ids(point(r, 0.4, {"seen": []})) == ["flicker"], "Ortiz only says it when he is there")


func _child_held() -> void:
	var r := fresh()
	var cues := point(r, 1.5)
	check(ids(cues) == ["flicker", "warned", "gasps", "between", "pushed_down", "filmed"], "held: gasps, a parent steps in between, Ortiz pushes the arm down, somebody films")
	check(says(cues, "between") == "mother: " and r.deeds.size() == 1 and r.aimed == 1, "each of them once")
	check(r.view.line < -0.3 and r.view.news < -0.3 and r.view.partners < -0.3, "and everybody thinks less of him")
	r = fresh()
	r.camera_on = false
	point(r, 1.5, {"seen": [], "family": ""})
	check(r.deeds[0].how == "seen" and r.evening().step == "writeup", "with nobody around the child still saw it")
	r = fresh()
	for n in 3:  # off and on again within two seconds
		r.aim({"child": "boy", "sec": 0.5, "seen": CROWD})
		r.aim({"sec": 0.5})
	check(r.aimed == 1, "back and forth over a child is one time, and it adds up")


func _child_trigger() -> void:
	var r := fresh()
	var got := r.aim({"child": "boy", "family": "mother", "sec": 0.05, "trigger": true, "seen": CROWD})
	check(not got.fires and says(got.cues, "lowers") == "eddie: What am I doing?", "the trigger: nothing fires, and Eddie lowers it himself")
	check(r.aimed == 1 and "gasps" in ids(got.cues), "it is no moment, however short")
	for n in 200:
		if r.aim({"child": "boy", "sec": 0.05, "trigger": true, "seen": CROWD}).fires:
			check(false, "however often he presses it")
	check(r.aimed == 1, "pressing on is still the same time")
	check(r.aim({"sec": 0.05, "trigger": true}).fires, "and it does fire at an adult")


func _child_evening() -> void:
	for how: String in ["held", "trigger"]:
		var r := fresh()
		if how == "held":
			point(r, 1.5)
		else:
			point(r, 0.05, {"trigger": true})
		var e := r.evening()
		check(e.step == "writeup" and e.marks == 2 and r.file.size() == 1 and r.file[0].why == ["taser_child"], how + ", the same evening: a write-up at once, two marks")
		r.home()
		check(r.morning().locker == ["taser"], "the taser stays in the locker for a shift")
		next(r)
		check(r.locker.is_empty(), "and is back for the one after")


func _child_again() -> void:
	var r := fresh()
	point(r, 1.5)
	next(r)
	next(r)
	next(r)
	check(r.marks == 0, "clean shifts take the marks off")
	point(r, 1.5)
	var e := r.evening()
	check(e.step == "suspended" and e.marks == 4, "it happens again, long after: suspended")
	r.home()
	check(not r.morning().works, "the next shift is not his")
	for n in 5:
		next(r)
	check(r.marks == 0 and r.morning().is_empty(), "and that wears off as well")
	point(r, 1.5)
	check(r.evening().step == "fired" and r.ended == "fired", "the third time: fired")
	r = fresh()
	point(r, 1.5)
	point(r, 1.5)
	check(r.evening().step == "suspended", "twice in one shift is again")
	r = fresh()
	for n in 3:
		point(r, 1.5)
	check(r.evening().step == "fired", "and three times is the third time")


func _child_later() -> void:
	var r := fresh()
	point(r, 1.5)
	var due := []
	for n in 3:
		r.evening()
		r.home()
		due.append(r.morning().due.map(func(d: Dictionary) -> String: return d.what + " " + d.who))
	check(due == [["complaint mother"], ["meet mother"], []], "later: the parent files a complaint, and you meet that family again")
	check(r.marks == 0, "the complaint is about the same thing and is no new trouble")


func _child_behind() -> void:
	var r := fresh()
	var got := r.aim({"behind": "boy", "trigger": true, "sec": 0.05, "seen": CROWD})
	check(not got.fires and ids(got.cues) == ["child_behind"], "a child behind the adult: the shot does not go off")
	check(r.aimed == 0 and r.marks == 0 and r.evening().clean, "and that is no trouble")
	check(fresh().aim({"trigger": true, "sec": 0.05}).fires, "with the child away it does")


func _child_sorry() -> void:
	var r := fresh()
	point(r, 1.5)
	var was: Dictionary = r.view.duplicate()
	check(not r.amends({"away": true, "knee": true, "sec": 1.0}) and not r.amends({"away": true, "knee": true, "sorry": true, "sec": 20.0}) and r.view == was, "only a part of it, or late, does not help")
	check(r.amends({"away": true, "knee": true, "sorry": true, "sec": 1.0}) and not r.amends({"away": true, "knee": true, "sorry": true, "sec": 1.0}), "away at once, on one knee and sorry helps, once")
	check(r.view.line > was.line and r.view.line < 0.0, "it makes it better")
	var e := r.evening()
	r.home()
	var day := r.morning()
	check(e.step == "writeup" and e.marks == 2 and day.locker == ["taser"], "and does not undo it")
	check(day.due[0].what == "complaint" and day.due[0].sorry, "the family remembers both")
	point(r, 1.5)
	check(r.evening().step == "suspended", "and the next time is still the second")


func _no_force() -> void:
	var r := fresh()
	check(not r.deed({"what": "force", "on": "child", "seen": ["line"]}).ok and not r.deed({"what": "force_hard", "on": "child", "reason": true}).ok and r.deeds.is_empty(), "no force ever lands on a child")
	check(not r.deed({"what": "taser_child"}).ok and not r.deed({"what": "nonsense"}).ok, "and only aiming makes that deed")


func _report() -> void:
	var r := fresh()
	var id: int = r.deed({"what": "force", "seen": ["line"]}).id
	var got := r.report({"told": [id]})
	check(got.owned and r.marks == 0 and not r.report({"told": [id]}).ok, "owning up takes a mark off, once")
	check(not r.evening().clean and r.view.line < 0, "but it was no clean shift, and people still saw it")
	r.home()
	r.morning()
	id = r.deed({"what": "force", "seen": ["line"]}).id
	check(not r.report({"told": [id]}).owned and r.marks == 1, "for the same kind of thing it works only one time")
	r = fresh()
	r.camera_on = false
	id = r.deed({"what": "force"}).id
	check(not r.report({"told": [id]}).owned and r.marks == 1 and r.deeds[0].how == "admitted", "admitting what nobody knew is trouble")
	r = fresh()
	id = r.deed({"what": "force"}).id
	got = r.report({"lied": [id]})
	check(got.caught and r.marks == 2, "a lie his own camera disagrees with: the deed and the lie")
	r = fresh()
	var two: Array = [r.deed({"what": "force", "seen": ["line"]}).id, r.deed({"what": "force"}).id]
	check(r.report({"lied": two}).caught and r.marks == 3, "one report is one lie")
	r = fresh()
	r.camera_on = false
	id = r.deed({"what": "force"}).id
	check(not r.report({"lied": [id]}).caught and r.marks == 0, "a lie nobody can know of is not trouble")
	next(r)
	check(r.learn(id, "filmed").trouble == 2, "until it comes out")
	r = fresh()
	r.deed({"what": "force"})
	check(not r.report({}).caught and r.marks == 0 and r.evening().marks == 1, "left out is not a lie, but the camera has it")
	r = fresh()
	point(r, 1.5)
	r.report({"told": [0]})
	check(r.evening().marks == 2, "owning up does not undo the taser on a child")


func _money() -> void:
	var r := fresh()
	var had := r.money
	check(r.evening().paid == Record.PAY and r.money == had + Record.PAY, "a shift is paid")
	had = r.money
	var h := r.home()
	check(had - r.money == 85 and h.unpaid.is_empty() and h.bed == "home", "rent, food and the truck cost money")
	r.morning()
	check(r.evening({"extra": 2}).paid == Record.PAY + 2 * Record.EXTRA, "extra hours are paid")
	had = r.money
	h = r.home({"favor": 50, "owed": 100})
	check(r.money == had - 235 and r.owed == 2300, "a favor for a friend, and some of the old rent")
	r.morning()
	r.money = 0
	r.off = true
	r.evening()
	h = r.home()
	check(h.bed == "truck" and r.money == 0 and r.owed == 2340 and h.unpaid.size() == 3, "with nothing left he sleeps in the truck, and owes the rent")
	var day := r.morning()
	check(day.bed == "truck" and day.late, "and it shows at work")


## Whoever is arrested or turned back, and however many: no money, no marks off, no better name.
func _never_paid() -> void:
	var a := fresh()
	var b := fresh()
	for n in 50:
		for what: String in ["arrest", "turned_back", "let_in", "processed"]:
			a.deed({"what": what, "seen": CROWD, "filmed": true, "reported": true})
	check(a.money == b.money and a.view == b.view and a.marks == b.marks and a.rest == b.rest, "arrests and turning people back change nothing, and neither does letting them in")
	check(a.evening({"arrests": 50, "turned_back": 50}) == b.evening() and a.home() == b.home() and a.money == b.money, "and the pay is the same")
	var paid := 0
	for what: String in Record.DEEDS:
		for how: Dictionary in [{}, {"seen": Record.GROUPS}, {"filmed": true}, {"reported": true}, {"reason": true, "seen": ["line"]}]:
			var r := fresh()
			var had := [r.money, r.owed]
			var d := {"what": what, "money": 100, "marks": -1}
			d.merge(how)
			r.deed(d)
			paid += int([r.money, r.owed] != had or r.marks < 0 or r.evening().paid != Record.PAY)
	check(paid == 0, "no deed of any kind earns money")


func _rest() -> void:
	var r := fresh()
	r.rest = 0.5
	next(r)
	check(r.rest > 0.5, "going home on time is rest")
	for w: Array in [["extra hours", {"extra": 3}], ["a bad day", {"bad_day": true}]]:
		r = fresh()
		var was := r.rest
		next(r, w[1])
		check(r.rest < was, w[0] + " cost rest")
	r = fresh()
	var full := r.tired()
	r.rest = 0.0
	var none := r.tired()
	check(full.slow == 1.0 and full.names == 0.0 and full.miss == 0.0 and none.slow > 1.3 and none.names > 0.2 and none.miss > 0.2, "without rest: slower hands, wrong names, a missed detail")


func _views() -> void:
	for g: String in Record.GROUPS:
		var r := fresh()
		r.deed({"what": "kept_word", "seen": [g]})
		var others := Record.GROUPS.filter(func(o: String) -> bool: return o != g).all(func(o: String) -> bool: return r.view[o] == 0.0)
		var up: float = r.view[g]
		r.deed({"what": "helped", "seen": [g]})
		var more: float = r.view[g]
		r.deed({"what": "broke_word", "seen": [g]})
		check(up > 0 and more > up and r.view[g] < more and others, "%s: keeping your word and helping go up, breaking it goes down, and only for them" % g)
	var r := fresh()
	r.deed({"what": "force", "filmed": true})
	check(r.view.news < r.view.locals and r.view.locals < 0, "a video reaches everybody, and the news most")


## Through JSON and back in the middle of a day, and both go on the same way.
func _kept() -> void:
	var a := fresh()
	point(a, 1.5)
	next(a)
	a.camera_on = false
	a.deed({"what": "force", "tool": "spray"})
	a.rest = 1.0
	var b := Record.new()
	b.load_data(JSON.parse_string(JSON.stringify(a.data(), "", true, true)))
	for r: Record in [a, b]:
		r.learn(1, "filmed")
		point(r, 1.5)
		r.evening({"extra": 1})
		r.home()
		r.morning()
	check(JSON.stringify(a.data(), "", true, true) == JSON.stringify(b.data(), "", true, true) and a.ended == "fired" and b.ended == "fired", "saved and loaded, it goes on the same way")
	b.again()
	check(b.shift == 2 and b.ended == "" and b.marks == 2, "also back to the start of the shift")


func _careers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var wrong := 0
	var fired := 0
	var truck := 0
	for n in 1000:
		var r := Record.new()
		for day in 7:
			if r.morning().is_empty():
				break
			for k in rng.randi_range(0, 3):
				var what: String = Record.DEEDS.keys()[rng.randi() % Record.DEEDS.size()]
				var before := r.money
				var was := r.marks
				var got := r.deed({"what": what, "seen": [Record.GROUPS[rng.randi() % 5]] if rng.randf() < 0.4 else [], "filmed": rng.randf() < 0.1, "reason": rng.randf() < 0.5})
				wrong += int(r.money != before or r.marks < was or not got.counts and r.marks != was)
			if rng.randf() < 0.05:
				point(r, rng.randf_range(0.1, 2.0))
			var all := r.today().map(func(o: Dictionary) -> int: return o.id)
			r.report([{}, {"told": all}, {"lied": all}][rng.randi() % 3])
			var off := r.off
			var e := r.evening({"extra": rng.randi_range(0, 5)})
			wrong += int(e.paid > Record.PAY + Record.HOURS * Record.EXTRA or off and e.paid != 0 or (r.marks == 5) != (r.ended == "fired"))
			r.home({"pay": [["rent", "food", "truck"], ["food"], []][rng.randi() % 3], "favor": rng.randi_range(0, 200), "owed": rng.randi_range(0, 200)})
			truck += int(r.bed == "truck")
			wrong += int(r.money < 0 or r.owed < 0 or r.rest < 0 or r.rest > 1 or r.marks < 0 or r.marks > 5 or r.view.values().any(func(v: float) -> bool: return absf(v) > 1))
		fired += int(r.ended != "")
	check(wrong == 0, "a thousand careers of random deeds stay inside the rules (%d fired, %d nights in the truck)" % [fired, truck])
	check(fired > 0 and fired < 1000, "some are fired, and not all")
