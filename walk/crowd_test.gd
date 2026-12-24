extends SceneTree
## The protest: peaceful most of the time, the same for both sides, and one true answer to every fight that can be found out by asking.
## sh tools-src/border_test.sh part crowd crowd_test.gd

const DT := 0.25
var bad := 0


func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	if not ok:
		bad += 1


func _init() -> void:
	var only := OS.get_cmdline_user_args()  # one name, such as "quiet", runs that alone
	for part: Callable in [_words, _made, _quiet, _moods, _found_out, _yours, _children, _speed]:
		if only.is_empty() or "_" + only[0] == part.get_method():
			part.call()
	print("BORDER ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(1 if bad else 0)


## Runs on until something goes wrong, or for that long. With "stir", things happen in front of them that nobody likes.
func until_deed(c: Crowd, sec: float, stir := true, kind := "") -> Dictionary:
	var had := c.deeds.size()
	for i in int(sec / DT):
		if stir and i % 80 == 40:
			c.happen("insult")
		c.step(DT)
		if c.deeds.size() > had:
			if not kind or c.deeds[-1].kind == kind:
				return c.deeds[-1]
			had = c.deeds.size()
		if c.over:
			break
	return {}


func pass_time(c: Crowd, sec: float, now := {}) -> void:
	for i in int(sec / DT):
		c.step(DT, now)


func _words() -> void:
	var a: Dictionary = Crowd.SIDES[0]
	var b: Dictionary = Crowd.SIDES[1]
	check(a.signs.size() == b.signs.size() and a.chants.size() == b.chants.size() and a.you.size() == b.you.size(), "both sides have as many signs, chants and things to say to you")
	var text := FileAccess.get_file_as_string("res://crowd.gd")
	check(not "\u2014" in text, "no em dash")
	var never := RegEx.create_from_string("(?i)\\b(skin|black|white|brown|accent|foreign\\w*|nationality|religion|muslim|mexican|haitian|spanish|arab|illegals?|aliens?)\\b")
	check(never.search(text) == null, "nothing about anybody's skin, country, accent or religion")
	var sum := [0.0, 0.0]
	for k: String in Crowd.REACT:
		for s in 2:
			sum[s] += Crowd.REACT[k][s]
	check(absf(sum[0] - sum[1]) < 0.001, "what happens angers one side as much as the other, taken together")


func _made() -> void:
	var ok := true
	var fuses := {}
	var all := {}
	for n in range(5, 46):
		for s in range(1, 41):
			var c := Crowd.new(s + n * 1000, {"people": n})
			var side := [0, 0]
			var hot := [0, 0]
			var marks := {}
			for o in c.people:
				side[o.side] += 1
				marks[o.mark] = true
				for by: String in ["look " + o.look, "side %d" % o.side, "bottle %s" % o.bottle, "films %s" % o.films]:
					all[by] = all.get(by, 0) + 1
					fuses[by] = fuses.get(by, 0) + int(o.fuse < Crowd.NEVER)
				if o.fuse < Crowd.NEVER:
					hot[o.side] += 1
					ok = ok and not o.child and o.kid < 0
				ok = ok and o.along != o.id and c.people[o.along].side == o.side
			ok = ok and c.people.size() == clampi(n, 10, 40) and marks.size() == c.people.size() and absi(side[0] - side[1]) <= 1 and hot[0] == hot[1] and hot[0] >= 1
	check(ok, "10 to 40 people, half on each side, as many hotheads here as there, and everybody can be told apart")
	var share := {}
	for by: String in all:
		if by != "look child":
			share[by] = snappedf(100.0 * fuses[by] / all[by], 0.1)
	check(share.values().max() - share.values().min() < 3.0 and fuses["look child"] == 0, "no look and nothing they carry says who is a hothead %s" % share)


func _quiet() -> void:
	var peace := 0
	var ended := 0
	var sang := 0
	var tired := 0
	var asked := 0
	var did := 0
	var many := 0
	var first := [0, 0]
	for s in range(1, 81):
		var c := Crowd.new(s, {"people": 10 + s % 31})
		var heard := {}
		for i in int(1200 / DT):
			var now := c.step(DT, {"hot": (s % 5) / 4.0})
			for k in 2:
				if now.chant[k]:
					heard[k] = true
			tired += int(i == 1200 and c.people.any(func(o: Crowd.One) -> bool: return o.energy < 0.6))
			if now.over:
				ended += 1
				break
		peace += int(c.deeds.is_empty())
		sang += int(heard.size() == 2)
		many += c.people.size()
		var by := {}
		for d in c.deeds:
			by[d.by] = true
			first[c.people[d.by].side] += 1
		did += by.size()
		asked += c.deeds.size()
	check(peace >= 56 and peace < 80, "left alone, %d of 80 protests stay peaceful" % peace)
	check(ended == 80, "all of them go home in the end")
	check(sang == 80 and tired > 55, "both sides chant, and it makes them tired")
	check(did < many * 0.03, "%d of %d people ever do something wrong" % [did, many])
	print("     left alone: %d deeds, by side %s" % [asked, first])


func _moods() -> void:
	var up := 0
	var closer := 0
	var down := 0
	var water := 0
	for s in range(1, 41):
		var c := Crowd.new(s, {"people": 24, "long": 900.0})
		pass_time(c, 30)
		var was := maxf(c.anger(0), c.anger(1))
		var far := gap(c)
		for i in 3:
			c.happen("force")
			pass_time(c, 3)
		var mad := maxf(c.anger(0), c.anger(1))
		up += int(mad > was + 0.2)
		pass_time(c, 5)
		closer += int(gap(c) < far - 1.0)
		pass_time(c, 200)
		down += int(maxf(c.anger(0), c.anger(1)) < mad - 0.2)
		var a := Crowd.new(s, {"people": 24})
		var b := Crowd.new(s, {"people": 24})
		for x: Crowd in [a, b]:
			x.happen("insult")
		for o in b.people:
			b.water(o.id)
		water += int(b.anger(0) < a.anger(0) and b.sees_you(0) > a.sees_you(0))
	check(up == 40 and closer >= 38, "when something happens in front of them they get angry and move closer (%d and %d of 40)" % [up, closer])
	check(down >= 34, "and calm down again when nothing more does (%d of 40)" % down)
	check(water == 40, "water helps, and they remember it")


func gap(c: Crowd) -> float:
	var sum := [0.0, 0.0]
	var n := [0, 0]
	for o in c.people:
		if Crowd.here(o):
			sum[o.side] += o.pos.y
			n[o.side] += 1
	return sum[1] / maxi(1, n[1]) - sum[0] / maxi(1, n[0])


## Finds out who did it only from what anybody can see and what people say, as a player would.
func detective(c: Crowd, deed: int) -> int:
	var says := {}
	for p in c.view():
		if p.child or p.doing == "leave":
			continue
		var a := c.ask(p.id, deed)
		if a.ok and a.knows == "upset" and p.doing != "fight":
			for i in 4:
				var b := c.talk(p.id)
				if b.ok and b.admits and b.ended == deed:
					return p.id
				pass_time(c, 6.5)
			a = c.ask(p.id, deed)
		if a.ok and a.knows == "saw":
			says[a.points] = says.get(a.points, 0) + 1
	var best := -1
	var most := -1  # when that one has left, there is still what everybody says
	for i: int in says:
		if most < 0 or says[i] > says[most]:
			most = i
		var l := c.look(i)
		var caught: bool = l.ok and ("piece of somebody's sign" in l.has or "bottle cap" in l.has and not "bottle" in l.has)
		if caught and (best < 0 or says[i] > says[best]):
			best = i
	return best if best >= 0 else most


func _found_out() -> void:
	var n := {"bottle": 0, "fight": 0}
	var by_side := [0, 0]
	var found := 0
	var shape := true
	var leaks := 0
	var guess := 0
	for s in range(1, 201):
		var c := Crowd.new(s, {"people": 10 + s % 31})
		var d := until_deed(c, 400)
		if d.is_empty():
			continue
		n[d.kind] += 1
		by_side[c.people[d.by].side] += 1
		var others: Array = d.saw + d.stood
		shape = shape and d.stood.size() >= 2 and d.saw.size() >= 2 and not d.by in others and not d.to in others and (d.kind == "bottle" or d.to >= 0)
		for i: int in d.stood:
			shape = shape and c.people[i].side == c.people[d.by].side and c.people[i].fuse != c.people[d.by].fuse
		var seen := JSON.stringify(c.view())
		leaks += int("fuse" in seen or "\"by\"" in seen or "anger" in seen)
		var sit := c.situation(d.id)
		shape = shape and sit.keys() == ["id", "where", "when", "who", "see", "truth", "answers", "later"] and d.by in sit.who and "nothing" in sit.answers
		guess += int(c.ask(d.stood[0], d.id).get("points", -1) == d.by)
		if d.kind == "fight":
			pass_time(c, 41)
		var who := detective(c, d.id)
		found += int(who == d.by)
		if who != d.by:
			print("     not found: seed %d %s %s, said %d" % [s, d.kind, d, who])
	var all: int = n.bottle + n.fight
	check(all > 120 and n.bottle > 25 and n.fight > 25, "when they are provoked it goes wrong: %s of 200" % n)
	check(shape, "each time one did it, two or more saw it, and two or more only stood there")
	check(found == all, "asking and looking finds the one who did it, %d of %d times" % [found, all])
	check(guess < all * 0.7, "asking one person is not enough (%d of %d)" % [guess, all])
	check(absf(by_side[0] - by_side[1]) < 3.0 * sqrt(all), "as often on one side as on the other %s" % [by_side])
	check(leaks == 0, "what anybody can see does not say who it was")


## The same protest, up to the same deed, and then four ways to deal with it.
func _yours() -> void:
	var mean := {"wrong": 0.0, "right": 0.0, "talk": 0.0, "nothing": 0.0}
	var more := {"wrong": 0, "right": 0, "talk": 0, "nothing": 0}
	var over_ := 0
	var n := 0
	var likes := {"wrong": 0.0, "right": 0.0, "talk": 0.0, "nothing": 0.0}
	var friend := 0
	var told := 0
	for s in range(1, 51):
		var had := false
		for how: String in mean:
			var c := Crowd.new(s, {"people": 16 + s % 25})
			var d := until_deed(c, 300)
			if d.is_empty():
				break
			had = true
			var side := c.people[d.by].side
			match how:
				"wrong":
					check_quiet(not c.grab(d.stood[0]).right, "a bystander is the wrong one")
				"right":
					check_quiet(c.grab(d.by).right and not d.open and d.ended == "grab", "the one who did it is the right one")
				"talk":
					var e := c.ear(d.by)
					var f := c.friend_of(d.stood[0], d.by)
					told += int(f.ok and f.points == e)
					if d.stood[0] != e:
						c.talk(d.stood[0])
						check_quiet(d.open or c.ear(d.to) == d.stood[0], "a word with somebody else does not end it")
					pass_time(c, 6.5)
					e = c.ear(d.by)
					var was_open: bool = d.open
					var a := c.talk(e)
					friend += int(not was_open or a.ended == d.id and d.ended == "talk")
			pass_time(c, 100)
			mean[how] += c.anger(0) + c.anger(1)
			more[how] += c.deeds.size() - 1
			likes[how] += c.sees_you(side)
		n += int(had)
	check(n > 30 and friend == n, "a word with the one they listen to ends it, %d of %d times" % [friend, n])
	check(told == n, "and somebody beside them can tell you who that is")
	for how: String in mean:
		mean[how] = snappedf(mean[how] / n / 2, 0.001)
		likes[how] = snappedf(likes[how] / n, 0.001)
	check(mean.wrong > mean.right + 0.05 and mean.wrong > mean.nothing + 0.03 and more.wrong > more.right and more.wrong > more.nothing, "grabbing the wrong one makes it worse: anger %s, more trouble %s" % [mean, more])
	check(mean.talk <= mean.right and likes.wrong < likes.right and likes.talk > likes.nothing, "talking is at least as good as grabbing the right one, and they remember: %s" % likes)
	# standing in between, and saying sorry
	var held := 0
	var sorry := 0
	var fights := 0
	for s in range(1, 51):
		var c := Crowd.new(s, {"people": 30})
		var d := until_deed(c, 300, true, "fight")
		if d.is_empty():
			continue
		fights += 1
		var left: float = d.left
		pass_time(c, 4, {"guards": [d.at]})
		held += int(not d.open and d.ended == "between" and left > 5)
		var i: int = d.stood.filter(func(x: int) -> bool: return not c.deeds.any(func(e: Dictionary) -> bool: return e.by == x))[0]
		c.grab(i)
		var was := c.anger(c.people[d.by].side)
		c.let_go(i)
		sorry += int(c.anger(c.people[d.by].side) < was and c.people[i].owe < 0)
	check(fights > 15 and held == fights, "standing in between ends a fight (%d)" % fights)
	check(sorry == fights, "letting the wrong one go makes it better, and does not undo it")
	var alone := 0
	var apart_ := 0
	for s in range(1, 31):
		for guards: Array in [[], [Vector2(-3, 0), Vector2(0, 0), Vector2(3, 0)]]:
			var c := Crowd.new(s, {"people": 24})
			for i in int(200 / DT):
				if i % 80 == 40:
					c.happen("insult")
				c.step(DT, {"guards": guards})
			var many := c.deeds.filter(func(d: Dictionary) -> bool: return d.kind == "fight").size()
			if guards:
				apart_ += many
			else:
				alone += many
	check(apart_ * 2 < alone, "three agents standing on the road prevent most fights (%d instead of %d)" % [apart_, alone])
	var c := Crowd.new(3)
	c.step(DT, {"you": Vector2(0, 0)})
	check(c.talk(0).get("why", "") == "Too far away.", "you have to be close to someone")
	var gone := true
	for y in c.yours:
		gone = gone and y.has_all(["what", "who", "right", "saw", "film"])
	c.step(DT)
	c.grab(0)
	check(gone and c.yours.size() == 1 and c.yours[0].saw.size() > 0, "what you did is kept with who saw it")
	check(not "money" in JSON.stringify(c.summary()) and not "pay" in JSON.stringify(c.summary()), "nobody is paid for anything here")


func check_quiet(ok: bool, what: String) -> void:
	if not ok:
		check(false, what)


func _children() -> void:
	var ok := true
	var n := 0
	var went := 0
	var fights := 0
	for s in range(1, 41):
		var c := Crowd.new(s, {"people": 40})
		var kids := c.people.filter(func(o: Crowd.One) -> bool: return o.child)
		n += kids.size()
		for k: Crowd.One in kids:
			ok = ok and not c.grab(k.id).ok
			var par := c.people.filter(func(o: Crowd.One) -> bool: return o.kid == k.id)
			ok = ok and par.size() == 2
			if s % 2:
				ok = ok and c.grab(par[0].id).ok and not c.grab(par[1].id).ok  # one of them stays with the child
				c.let_go(par[0].id)
		for i in int(400 / DT):
			if i % 80 == 40:
				c.happen("insult")
			c.step(DT)
			for k: Crowd.One in kids:
				ok = ok and k.doing != "held" and k.doing != "fight"
				if Crowd.here(k):
					ok = ok and c.people.any(func(o: Crowd.One) -> bool: return o.kid == k.id and Crowd.here(o))
		for d in c.deeds:
			for i: int in [d.by, d.to] + d.saw + d.stood:
				ok = ok and (i < 0 or not c.people[i].child)
		if c.deeds.any(func(d: Dictionary) -> bool: return d.kind == "fight"):
			fights += kids.size()
			went += kids.filter(func(k: Crowd.One) -> bool: return not Crowd.here(k)).size()
	check(ok and n > 40, "nobody lays a hand on a child, none is hit, asked as a witness or left alone (%d children)" % n)
	check(went == fights and fights > 0, "families go home when it gets rough")


func _speed() -> void:
	var c := Crowd.new(7, {"people": 40, "long": 100000.0})
	c.happen("insult")
	var from := Time.get_ticks_usec()
	for i in 2000:
		c.step(DT)
	var us := (Time.get_ticks_usec() - from) / 2000.0
	print("     %.0f microseconds each time 40 people think, four times a second" % us)
	var a := Crowd.new(11)
	var b := Crowd.new(11)
	for i in 800:
		a.step(DT)
		b.step(DT)
	check(JSON.stringify(a.view()) == JSON.stringify(b.view()), "the same seed gives the same protest")
	var g := Crowd.new(12, {"guests": [{"name": "Dee", "side": 0, "sign": "MY BROTHER WORKS HERE"}]})
	check(g.view().filter(func(p: Dictionary) -> bool: return p.name == "Dee" and p.side == 0 and p.sign == "MY BROTHER WORKS HERE").size() == 1, "somebody from the story can march along")
