class_name Papers
extends RefCounted
## What people show and tell at the gate, and what is wrong with it. No drawing here; see papers_ui.gd.
## Everyone has a File: a card, a second paper and answers. Most are fine. Some have an honest mistake, which one more question
## clears up with a paper to prove it. Some are false, and then there is an excuse but nothing to prove it.
## Both kinds look the same until you ask, so a hunch is wrong about as often as it is right.
## Clues are only ever about papers and answers: never looks, skin, accent, name or country. Every country and office is made up.

const DAY := 86400
const START := 1797897600  # the first day at the border; the camera stamp counts from the same day
const COUNTRIES := ["Vandara", "Ostrel", "Caldova", "Merrin"]
const WOMEN := ["Ana", "Mira", "Leila", "Rosa", "Ines", "Dara", "Sofia", "Nadia", "Elena", "Amara", "Marta", "Lucia", "Tessa", "Yara"]
const MEN := ["Tomas", "Omar", "Luis", "Daniel", "Karim", "Mateo", "Josef", "Andre", "Samuel", "Rafael", "Emil", "Hassan", "Pavel", "Nico"]
const SCARF := ["Mira", "Leila", "Nadia", "Amara", "Yara", "Omar", "Karim", "Josef", "Samuel", "Hassan"]  # for the family with the headscarves, so their names go together
const FAMILY := ["Moreau", "Castell", "Haddan", "Okoro", "Varga", "Salinas", "Petrov", "Lindau", "Marques", "Rahimi", "Duval", "Santoro", "Bekele", "Novak", "Ferrand", "Quiroga"]
const TOWNS := ["Dunmore", "Alder Falls", "Westbrook", "Pine Harbor", "Redfield", "Lake Orin", "Milton Bay", "Stonebridge"]
const STAYS := ["1 day", "3 days", "2 weeks", "3 months", "5 months", "1 year"]
## the second paper, by why someone comes. "form" is how its number is built, "stamp" the shape its office uses.
const KINDS := {
	"card": {"title": "Identity card", "short": "card", "office": "Civil Registry", "stamp": "round", "form": "2 letters, 6 digits", "like": "^[A-Z]{2}-[0-9]{6}$"},
	"worker": {"title": "Work permit", "short": "permit", "office": "Labor Office", "stamp": "hexagon", "form": "W, 2 digits, 4 digits", "like": "^W-[0-9]{2}-[0-9]{4}$", "what": "Work", "who": "Employer"},
	"visitor": {"title": "Visit permit", "short": "permit", "office": "Consular Office", "stamp": "square", "form": "V, 2 digits, 4 digits", "like": "^V-[0-9]{2}-[0-9]{4}$", "what": "Purpose", "who": "Host"},
	"family": {"title": "Family letter", "short": "letter", "office": "Family Office", "stamp": "diamond", "form": "F, 2 digits, 4 digits", "like": "^F-[0-9]{2}-[0-9]{4}$", "what": "Reason", "who": "Host"},
	"asylum": {"title": "Protection letter", "short": "letter", "office": "Aid Office", "stamp": "triangle", "form": "A, 2 digits, 4 digits", "like": "^A-[0-9]{2}-[0-9]{4}$", "what": "Reason", "who": "Contact"},
}
const ASK := ["where", "who", "stay", "what", "child"]
const QUESTIONS := {"where": "Where are you going?", "who": "Who is waiting for you?", "stay": "How long will you stay?", "what": "What are you coming for?", "child": "Ask the child who is waiting"}
const FINE := ["What about it? It is right.", "That is how it should be, no?", "I do not see anything wrong with it."]  # nothing wrong there
const SAID := {"age": "Age", "where": "Going to", "who": "Waiting", "stay": "Staying", "what": "Comes for", "child": "The child says"}
## which kind of oddity comes how often. The same for honest mistakes and for false papers, so the kind itself says nothing.
const ODD := {"photo": 1.4, "expired": 1.2, "born": 1.2, "name": 1.4, "number": 1.0, "office": 0.8, "stamp": 1.0, "where": 0.7, "who": 0.7, "stay": 0.7, "what": 0.6, "alone": 0.8, "child": 1.6}
## how many of the honest have a mistake in their papers: about as many as there are false ones of that kind
const MISTAKE := {"worker": 0.40, "visitor": 0.15, "family": 0.18, "asylum": 0.18}
## how likely an agent is to see each thing that is wrong
const EYE := {false: 0.24, true: 0.8}
const CLEARS := 0.8  # how often an agent then asks the question that clears a mistake up
const MISREAD := 0.02  # and how often they see something in papers that are fine


class Clue:
	var id := ""
	var fields: Array[String] = []  # where it shows: "card.photo", "second.name", "say.who"
	var false_ := false  # a lie, not a mistake
	var asked := false
	var excuse := ""  # what they say when you ask about it
	var proof := {}  # the paper that clears up a mistake: {"title", "rows": [[label, value]], "stamp", "photo"}
	var why := ""  # how the report puts it


class File:
	var kind := ""
	var truth := "good"  # good, mistake, false
	var country := ""
	var card := {}
	var second := {}
	var say := {}  # answer -> what it comes down to
	var words := {}  # answer -> how they say it
	var clues: Array[Clue] = []
	# what you have done with it
	var shown := false
	var heard := {"age": true}
	var marks: Array[String] = []
	var asked: Array[String] = []  # fields you asked about
	var proofs: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()

	func clue_at(field: String) -> Clue:
		for c in clues:
			if field in c.fields:
				return c
		return null

	## What you wrote down that really does not hold: false, on the papers, and marked by you.
	func evidence() -> Array[Clue]:
		return clues.filter(func(c: Clue) -> bool: return c.false_ and c.fields.any(func(f: String) -> bool: return f in marks))

	## open: not asked yet. proof: they had a paper for it. none: asked, and they had nothing to show.
	func mark_state(field: String) -> String:
		if not field in asked:
			return "open"
		var c := clue_at(field)
		return "proof" if c and not c.false_ else "none"

	## Marked, and not explained.
	func unexplained() -> Array[String]:
		return marks.filter(func(f: String) -> bool: return mark_state(f) != "proof")


## Careful work pays: this many people judged in a day, and this share of them right.
const ENOUGH := 8
const SHARE := 0.9
const BONUS := 30  # thousands of dollars

var seed_ := 0
var day := {}  # what today's checks came to
var told := {}  # what you can know about your last judgment at once: {"n", "text", "tone"}


func _init(s := 0) -> void:
	seed_ = s if s else randi()
	_wipe()


func _wipe() -> void:
	day = {"looked": 0, "right": 0, "wrong": 0, "stopped": 0, "missed": 0, "delayed": 0, "open": 0, "open_right": 0, "open_wrong": 0}


# ---------------------------------------------------------------- dates
## The date at the border, in seconds since 1970, at midnight.
static func today(b: Border) -> int:
	return START + int((Border.DAWN + b.clock / Border.HOUR) / 24.0) * DAY


static func date(t: int) -> String:
	var d := Time.get_date_dict_from_unix_time(t)
	return "%d %s %d" % [d.day, ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"][d.month - 1], d.year]


static func age(born: int, now: int) -> int:
	var a := Time.get_date_dict_from_unix_time(born)
	var n := Time.get_date_dict_from_unix_time(now)
	return n.year - a.year - (1 if n.month < a.month or n.month == a.month and n.day < a.day else 0)


# ---------------------------------------------------------------- making them up
## The papers of someone. Made when first needed, and always the same for the same person.
func of(b: Border, g: Border.Group) -> File:
	if by_boat(g):
		return null
	if g.file == null and g.kind in MISTAKE and not g.looks.is_empty():
		g.file = make(g, today(b), hash([seed_, g.id]))
	return g.file


## A family from the sea has its story from sea.gd, told on the beach. A second set of papers at the gate could say something else.
static func by_boat(g: Border.Group) -> bool:
	return g.wet != null and g.kind == "family"


static func _one(r: RandomNumberGenerator, list: Array, but = null) -> Variant:
	var l := list.filter(func(x: Variant) -> bool: return x != but)
	return l[r.randi() % l.size()]


## The first names for someone who looks like that. Mothers and fathers have names that go together, everyone else any of them.
static func called(look: String, body: int) -> Array:
	var all: Array = WOMEN if look == "mother" else MEN
	return all.filter(func(n: String) -> bool: return (n in SCARF) == (body == 1)) if look in ["mother", "worker"] else all


static func make(g: Border.Group, now: int, seed_of: int) -> File:
	var f := File.new()
	var r := f.rng
	r.seed = seed_of
	f.kind = g.kind
	f.truth = "false" if g.papers == "forged" or not g.honest else ("mistake" if r.randf() < MISTAKE[g.kind] else "good")
	f.country = _one(r, COUNTRIES)
	var woman: bool = g.looks[0] == "mother"
	var years: Array = {"mother": [25, 42], "elder": [62, 78], "youth": [19, 26]}.get(g.looks[0], [27, 52])
	var old := r.randi_range(years[0], years[1])
	var d := Time.get_date_dict_from_unix_time(now)
	var born := Time.get_unix_time_from_datetime_dict({"year": d.year - old, "month": d.month, "day": mini(d.day, 28)}) - r.randi_range(12, 340) * DAY
	var name: String = "%s %s" % [_one(r, called(g.looks[0], Stories.body(g, 0, 3))), _one(r, FAMILY)]
	var year: int = d.year % 100
	f.card = {"id": "card", "kind": "card", "name": name, "born": born, "number": "%s%s-%06d" % [_letter(r), _letter(r), r.randi_range(100000, 999999)],
		"until": now + r.randi_range(60, 2200) * DAY, "office": KINDS.card.office, "stamp": KINDS.card.stamp, "photo": 0}
	var k: Dictionary = KINDS[g.kind]
	f.second = {"id": "second", "kind": g.kind, "name": name, "number": "%s-%02d-%04d" % [k.form[0], year - r.randi() % 2, r.randi_range(1000, 9999)],
		"until": now + r.randi_range(40, 330) * DAY, "office": k.office, "stamp": k.stamp}
	_story(f, g, r)
	f.say.age = old
	f.words.age = "Here. That is all I have. I am %d." % old
	for q in ["where", "who", "stay", "what"]:
		f.second[q] = f.say[q]
	if f.truth == "good":
		return f
	var n := 2 if f.truth == "false" and r.randf() < 0.4 else 1
	var pool := ODD.duplicate()
	if not Trouble.child(g):
		pool.erase("child")
	while f.clues.size() < n:
		var id: String = pool.keys()[r.rand_weighted(PackedFloat32Array(pool.values()))]
		pool.erase(id)
		if id in ["who", "alone", "child"]:  # all three are about who is waiting
			for other in ["who", "alone", "child"]:
				pool.erase(other)
		_odd(f, id, now, r)
	return f


static func _letter(r: RandomNumberGenerator) -> String:
	return "ABCDEFGHJKLMNPRSTUVWXYZ"[r.randi() % 23]


## Where they are going and why. It fits what they say out loud (data/lines.json).
static func _story(f: File, g: Border.Group, r: RandomNumberGenerator) -> void:
	var town: String = _one(r, TOWNS)
	var her: String = _one(r, WOMEN, f.card.name.get_slice(" ", 0))
	var him: String = _one(r, MEN, f.card.name.get_slice(" ", 0))
	var s := f.say
	var w := f.words
	s.where = town
	match "%s_%s" % [g.kind, g.looks[0]]:
		"worker_worker":
			var build := g.tale == 1
			s.who = _one(r, ["Brick & Sons", "Harbor Builders", "Keystone Crew"] if build else ["Halden Farms", "Sunrise Orchards", "Miller Fields"])
			s.what = "Building work" if build else "Farm work"
			s.stay = "5 months"
			w.where = "To %s. That is where the work is." % town
			w.who = "%s. They are expecting me." % s.who
			w.what = "Construction. Walls, mostly." if build else "Picking, the whole season."
			w.stay = "Five months, then home."
		"visitor_youth":
			s.who = "Cousin " + him
			s.what = "Family visit"
			s.stay = "3 days"
			w.who = "My cousin %s." % him
			w.what = "Just to see my family."
			w.stay = "Three days."
		"visitor_elder":
			s.who = "Daughter " + her
			s.what = "Family visit"
			s.stay = "2 weeks"
			w.who = "My daughter %s. And the little one." % her
			w.what = "To meet my granddaughter."
			w.stay = "Two weeks, if they can stand me."
		"visitor_mother":
			s.who = town + " Clinic"
			s.what = "Doctor's visit"
			s.stay = "1 day"
			w.who = "The clinic. They have my name."
			w.what = "For the doctor. I come every month."
			w.stay = "One day. I go back tonight."
		"asylum_elder", "asylum_youth":
			s.who = "Lawyer " + _one(r, FAMILY, f.card.name.get_slice(" ", 1))
			s.what = "Danger at home"
			s.stay = "1 year"
			w.who = "A lawyer. The name is %s." % s.who.get_slice(" ", 1)
			w.what = "Because it is not safe for me at home."
			w.stay = "A year, they told me, until it is decided."
		_:
			s.who = "Sister " + her
			s.what = "Joining family"
			s.stay = "1 year"
			w.who = "My sister %s." % her
			w.what = "To live with my sister."
			w.stay = "A year. Longer, if we may."
	if not "where" in w:
		w.where = "To %s." % town
	if Trouble.child(g):
		s.child = "Aunt " + her
		w.child = "Aunt %s!" % her


## Puts one thing wrong in the papers or the story. What you can see is the same for a mistake and a lie; the answer is not.
static func _odd(f: File, id: String, now: int, r: RandomNumberGenerator) -> void:
	var c := Clue.new()
	c.id = id
	c.false_ = f.truth == "false"
	var lie := c.false_
	# the card or the second paper
	var on: Dictionary = f.card if r.randf() < 0.5 else f.second
	var k: Dictionary = KINDS[on.kind]
	var paper: String = k.short
	var at: String = on.id + "."
	var first: String = f.card.name.get_slice(" ", 0)
	var last: String = f.card.name.get_slice(" ", 1)
	match id:
		"photo":
			f.card.photo = 1 + r.randi() % 97
			c.fields = ["card.photo"]
			c.why = "the photo on the card was of someone else" if lie else "the registry had mixed up two photos"
			c.excuse = _one(r, ["It is an old picture. People change.", "That is me. The light was bad."]) if lie else "They mixed up two pictures at the registry. Here, they gave me this."
			c.proof = {"title": "Photo correction", "rows": [["For card", f.card.number], ["Name", f.card.name], ["Right photo", ""]], "stamp": "round", "photo": 0}
		"expired":
			on.until = now - r.randi_range(15, 400) * DAY
			c.fields = [at + "until"]
			c.why = "the %s had run out and was never renewed" % paper if lie else "the %s had been renewed" % paper
			c.excuse = _one(r, ["Has it? Nobody told me.", "It is only a date. It was fine last time."]) if lie else "I renewed it. The new one comes by mail. This is the receipt."
			c.proof = {"title": "Renewal receipt", "rows": [["Paper", on.number], ["Paid", date(now - r.randi_range(3, 12) * DAY)], ["Good until", date(now + r.randi_range(200, 700) * DAY)]], "stamp": k.stamp}
		"born":
			var right: int = f.card.born
			var by := r.randi_range(9, 14) * (1 if f.say.age > 40 and r.randf() < 0.5 else -1)
			var d := Time.get_date_dict_from_unix_time(right)
			f.card.born = Time.get_unix_time_from_datetime_dict({"year": d.year + by, "month": d.month, "day": mini(d.day, 28)})
			c.fields = ["card.born", "say.age"]
			c.why = "the birth date did not fit the age they gave" if lie else "a clerk had typed the wrong birth year"
			c.excuse = _one(r, ["Did I say that? I never remember my age.", "I... let me count again."]) if lie else "The clerk typed the year wrong. I have my birth record."
			c.proof = {"title": "Birth record", "rows": [["Name", f.card.name], ["Born", date(right)]], "stamp": "round"}
		"name":
			var typo := r.randf() < 0.5
			f.second.name = "%s %s" % [first, _misspell(last, r) if typo else _one(r, FAMILY, last)]
			c.fields = ["card.name", "second.name"]
			c.why = "the two papers were in different names" if lie else ("a clerk had misspelled the name" if typo else "one paper still had the name from before the wedding")
			if lie:
				c.excuse = _one(r, ["It is the same name. Almost.", "People write it both ways."])
			else:
				c.excuse = "They typed it wrong. The office wrote me this." if typo else "I got married. One of them still has my old name."
			c.proof = {"title": "Name correction" if typo else "Marriage record", "rows": [["Written", f.second.name], ["Now read", f.card.name]] if typo else [["Name before", f.second.name], ["Name now", f.card.name]], "stamp": k.stamp if typo else "round"}
			if typo:
				c.proof.stamp = KINDS[f.kind].stamp
		"number":
			var was: String = on.number
			on.number = [was.left(-1), was + str(r.randi() % 10), was.left(-3) + "-" + was.right(2)][r.randi() % 3]
			c.fields = [at + "number"]
			c.why = "no real %s has a number like that" % paper if lie else "a clerk had copied the number wrong"
			c.excuse = _one(r, ["I do not know about numbers. The man said it was good.", "That is how I got it."]) if lie else "They copied it wrong. This is the slip with the right number."
			c.proof = {"title": "Number correction", "rows": [["Written", on.number], ["Right number", was]], "stamp": k.stamp}
		"office":
			var other: String = _one(r, KINDS.keys(), on.kind)
			on.office = KINDS[other].office
			c.fields = [at + "office"]
			c.why = "that office does not issue a %s" % paper if lie else "two offices had shared a desk that month"
			c.excuse = _one(r, ["An office is an office, no?", "I did not go there myself. A friend did."]) if lie else "Theirs was closed for repairs, so the other one did it. There is a notice."
			c.proof = {"title": "Office notice", "rows": [["Closed", k.office], ["Issued for it by", on.office]], "stamp": k.stamp}
		"stamp":
			on.stamp = _one(r, ["round", "hexagon", "square", "diamond", "triangle"], k.stamp)
			c.fields = [at + "stamp"]
			c.why = "the stamp on the %s was not that office's stamp" % paper if lie else "the clerk had picked up the wrong stamp"
			c.excuse = _one(r, ["A stamp is a stamp.", "It was like that when I got it."]) if lie else "She used the wrong stamp. They gave me this so nobody would worry."
			c.proof = {"title": "Stamp correction", "rows": [["Paper", on.number], ["Right stamp", "below"]], "stamp": k.stamp}
		"where", "stay", "what", "who":
			var true_: String = f.say[id]
			f.second[id] = _one(r, {"where": TOWNS, "stay": STAYS, "what": ["Farm work", "Building work", "Family visit", "Doctor's visit", "Shopping", "Joining family"],
				"who": ["Halden Farms", "Brick & Sons", "Cousin Bruno", "Hotel Meridian", "Lawyer Conrad"]}[id], true_)
			c.fields = ["second." + id, "say." + id]
			c.why = "the %s said something else than they did" % KINDS[f.kind].short if lie else "the plans had changed, and there was a letter to say so"
			c.excuse = _one(r, ["Does it say that? I did not read it.", "It is not important what it says."]) if lie else "That changed last week. They wrote me a letter."
			c.proof = {"title": "Letter", "rows": [["Was", f.second[id]], ["Is now", true_], ["Signed", f.say.who]], "stamp": ""}
		"alone":
			var host: String = f.say.who
			f.say.who = "Nobody"
			f.words.who = "Nobody. I will be there on my own."
			c.fields = ["say.who", "second.who"]
			if f.say.has("child"):
				c.fields.append("say.child")
			c.why = "nobody was waiting where the %s said" % KINDS[f.kind].short if lie else "the host was away and had left a note"
			c.excuse = _one(r, ["I mean... yes, somebody. I forget the name.", "Why does it matter who is there?"]) if lie else "They are away until Friday. The key is with a neighbor. Here, the note."
			c.proof = {"title": "Note", "rows": [["From", host], ["Says", "Key is next door"]], "stamp": ""}
		"child":
			var nick: String = _one(r, ["Nena", "Bibi", "Lolo", "Tati"])
			f.say.child = "Aunt " + nick
			f.words.child = "Aunt %s is waiting for us!" % nick
			c.fields = ["say.child", "say.who"]
			c.why = "mother and child named different people" if lie else "the child had used a nickname"
			c.excuse = _one(r, ["He mixes things up. Do not ask him.", "He is tired. Leave him be."]) if lie else "That is what he calls her. Look how she signs her letters."
			c.proof = {"title": "Letter", "rows": [["Signed", f.say.who.get_slice(" ", 1)], ["and below", "your aunt " + nick]], "stamp": ""}
	if lie:
		c.proof = {}
	f.clues.append(c)


## One letter off, somewhere after the first.
static func _misspell(s: String, r: RandomNumberGenerator) -> String:
	var i := r.randi_range(1, s.length() - 2)
	if s[i] != s[i + 1] and r.randf() < 0.5:
		return s.left(i) + s[i + 1] + s[i] + s.substr(i + 2)
	return s.left(i) + s.substr(i + 1)


# ---------------------------------------------------------------- checking them
## Everything that does not add up, as anyone with good eyes and enough time would find it: a list of the places it shows.
## This reads only what is on the papers and what was said, and never knows the truth. Agents and the tests use it.
static func oddities(f: File, now: int) -> Array:
	var out := []
	if f.card.photo != 0:
		out.append(["card.photo"])
	if age(f.card.born, now) != f.say.age:
		out.append(["card.born", "say.age"])
	if f.card.name != f.second.name:
		out.append(["card.name", "second.name"])
	for d: Dictionary in [f.card, f.second]:
		var k: Dictionary = KINDS[d.kind]
		if d.until < now:
			out.append([d.id + ".until"])
		if RegEx.create_from_string(k.like).search(d.number) == null:
			out.append([d.id + ".number"])
		if d.office != k.office:
			out.append([d.id + ".office"])
		if d.stamp != k.stamp:
			out.append([d.id + ".stamp"])
	for q in ["where", "who", "stay", "what"]:
		if f.second[q] != f.say[q]:
			out.append(["second." + q, "say." + q])
	if f.say.has("child") and f.say.child.get_slice(" ", 1) != f.say.who.get_slice(" ", 1):
		out.append(["say.child", "say.who"])
	return out


## You take the papers in your hands.
func show(b: Border, g: Border.Group) -> File:
	var f := of(b, g)
	if f and not f.shown:
		f.shown = true
		g.asked = true
		day.looked += 1
	return f


func mark(f: File, field: String) -> void:
	if field in f.marks:
		f.marks.erase(field)
	else:
		f.marks.append(field)


## Ask one of the questions. Returns their answer.
func question(f: File, q: String) -> String:
	f.heard[q] = true
	return f.words[q]


## Ask about something you marked. An honest mistake comes with a paper that proves it.
func explain(f: File, field: String) -> String:
	var c := f.clue_at(field)
	if not c:
		if not field in f.asked:
			f.asked.append(field)
		return FINE[f.asked.size() % 3]
	for x in c.fields:
		if not x in f.asked:
			f.asked.append(x)
	if not c.asked and c.proof:
		f.proofs.append(c.proof)
	c.asked = true
	return c.excuse


# ---------------------------------------------------------------- agents on their own
## An agent goes through the same papers with the same rules, sees some of it, and does not always ask.
## Returns what they decide: in, process, or detain.
func agent_check(b: Border, a: Border.Area, g: Border.Group) -> String:
	var f := of(b, g)
	if not f:
		return "in"
	var r := f.rng
	var found := []
	for q: Array in oddities(f, today(b)):
		if r.randf() < EYE[b.careful]:
			found.append(q)
	if found.is_empty():
		if f.truth == "false":
			day.missed += 1
		elif r.randf() < MISREAD:
			day.delayed += 1
			return "process"
		return "in"
	var open := found.filter(func(q: Array) -> bool:
		var c := f.clue_at(q[0])
		return c.false_ or r.randf() > CLEARS)
	if open.is_empty():
		return "in"
	if f.truth != "false":
		day.delayed += 1
		return "process"
	day.stopped += 1
	# on their own they never take a parent away from a child
	return "detain" if (found.size() > 1 or b.careful) and not Trouble.child(g) and r.randf() < 0.4 else "process"


# ---------------------------------------------------------------- what comes of it
## Handcuffs, and off to the jail. Returns why it was refused, or nothing. by is null for yourself.
## The jail looks for the reason you wrote down: without evidence there is none, even when they lied.
func detain(b: Border, area: String, g: Border.Group, by: Border.Agent = null) -> String:
	var no := b.trouble.arrest(b, area, g, by, "false_papers")
	if no:
		return no
	if by == null and g.file and g.file.shown:
		b.trouble.jail.find(g).good = not g.file.evidence().is_empty()
		judge(b, area, g, "detain")
	return ""


## You decided about someone whose papers you had seen. What it was worth comes out later.
func judge(b: Border, area: String, g: Border.Group, v: String) -> void:
	var f := g.file
	if not f or not f.shown:
		return
	var at: String = Border.TOWNS[area]
	var why := f.clues[0].why if f.clues else ""
	var ev := f.evidence()
	if ev:
		why = ev[0].why
	var good := sound(b, g, v)
	day["right" if good else "wrong"] += 1
	var open := _tell_now(b, f, v, good)
	var n: int = b.stakes._later.size()
	_comes_out(b, area, f, v, at, why)
	if open and b.stakes._later.size() > n:  # what you hear later settles it
		b.stakes._later[-1].open = "right" if good else "wrong"
	b.happened.emit("", "judged", g)


## What you hear about it later.
func _comes_out(b: Border, area: String, f: File, v: String, at: String, why: String) -> void:
	var ev := f.evidence()
	if f.truth == "false":
		if v == "in":
			_later(b, area, "Police", "Someone you let in at %s had false papers: %s." % [at, why], -1, -0.4, -1.2, "forged")
		elif v == "detain" and ev.is_empty():
			_later(b, area, "Records office", "You held someone at %s without writing down a reason. They had to be let go, although %s." % [at, why], -1, 1.0, 0.0)  # the jail takes the trust; this gives some of it back
		elif v == "detain":
			_later(b, area, "Records office", "You were right to hold someone at %s: %s." % [at, why], 1, 0.3, 0.0)
		elif ev:
			_later(b, area, "Records office", "False papers stopped at %s: %s." % [at, why], 1, 0.2, 0.5)
		else:
			_later(b, area, "Records office", "You missed something at %s: %s." % [at, why], -1, 0.0, 0.0)
		return
	match v:
		"detain":
			_later(b, area, "Records office", "You held someone at %s whose papers were good%s." % [at, ": " + why if why else ""], -1, 0.0, 0.0)
		"back":
			if f.truth == "mistake":
				_later(b, area, "Records office", "Someone you turned away at %s had an honest reason: %s." % [at, why], -1, -0.6, 0.0)
		"in":
			if f.truth == "mistake" and f.clues[0].asked:
				_later(b, area, "Records office", "You asked, and it checks out at %s: %s." % [at, why], 1, 0.4, 0.2)
			elif f.truth == "mistake":
				_later(b, area, "Records office", "It checks out at %s, although you did not ask: %s." % [at, why], 0, 0.0, 0.0)
		"process":
			if f.truth == "mistake" and not f.clues[0].asked:
				_later(b, area, "Records office", "Someone you sent on at %s had an honest reason: %s." % [at, why], 0, 0.0, 0.0)


## Did you judge the papers right? It is about what you saw in them: a false paper counts when you found what is wrong with it,
## and it counts the same whether you then sent them on, turned them back or detained them.
## Letting someone honest through counts exactly as much as that.
func sound(b: Border, g: Border.Group, v: String) -> bool:
	var f := g.file
	if f.truth == "false":
		return v != "in" and not f.evidence().is_empty()
	if v == "process":  # their usual way, as long as you hold nothing against them
		return b.rules[g.kind] == "process" and f.unexplained().is_empty()
	return v == "in"


## What anyone standing there could know, right away and no more: what is on the papers, and what they said when you asked.
## Something odd that you did not ask about may be a lie or a mistake, and it reads the same for both until the office has looked.
## Returns whether it is still open.
func _tell_now(b: Border, f: File, v: String, good: bool) -> bool:
	var text := ""
	var tone := 1 if good else -1
	var unasked := f.clues.any(func(c: Clue) -> bool: return not c.asked)
	var open := unasked or v == "detain" and f.evidence().is_empty()
	if open:
		day.open += 1
		day["open_right" if good else "open_wrong"] += 1
		tone = 0
		text = "Something on those papers did not match, and you did not ask about it. You will hear what it was." if unasked and v != "detain" else "The records office will look into it. You will hear from them."
	elif f.truth == "good":
		text = "Good eye. Everything on those papers was in order." if good else ("Everything on those papers was in order%s." % (", what you marked as well" if f.marks else ". The tent only holds them up") if v == "process" else "Everything on those papers was in order. That was someone you could have let in.")
	elif f.truth == "mistake":
		text = "Well asked. It was a mistake, and they could prove it." if good else "They had a paper that explained it. That was someone you could have let in."
	elif good:
		text = "Good eye. They had nothing to show for what you found."
	else:
		text = "They had no proof for something that did not match." if v == "in" else "Something did not match, and you did not write it down."
	told = {"n": told.get("n", 0) + 1, "tone": tone, "text": "%s\nToday: %s" % [text, tally()]}
	return open


## Right and wrong so far, without the ones you have not heard back about.
func tally() -> String:
	return "%d right, %d wrong%s." % [day.right - day.open_right, day.wrong - day.open_wrong, ", %d still open" % day.open if day.open else ""]


## Was today's work careful enough for the bonus?
func careful_day() -> bool:
	var n: int = day.right + day.wrong
	return n >= ENOUGH and day.right >= SHARE * n


## It comes out a while later, but always before the day's report.
func _later(b: Border, area: String, from: String, text: String, tone: int, public: float, washington: float, press := "") -> void:
	var left := Border.DAY * b.day - b.clock - 2.0
	b.stakes._later.append({"at": clampf(b.stakes.rng.randf_range(0.8, 2.5) * Border.HOUR, 0.5, maxf(0.5, left)), "what": "papers", "area": area, "from": from, "text": text, "tone": tone, "public": public, "washington": washington, "press": press})


## Called by stakes.gd when it is time.
func tell(b: Border, q: Dictionary) -> void:
	b._mood(q.public, q.washington)
	b.stakes._say(b, q.area, q.from, q.text, q.tone)
	if q.has("open") and day["open_" + q.open] > 0:
		day.open -= 1
		day["open_" + q.open] -= 1
	if q.press:
		b._call_press(b.areas[q.area], q.press)


func day_end(b: Border) -> Dictionary:
	var out := day.duplicate()
	out.bonus = BONUS if careful_day() else 0
	if out.bonus:
		b.stakes.reward(b, BONUS, "careful work with papers")
	_wipe()
	return out


## How good your own eye was today, and what it earned.
static func accuracy(d: Dictionary) -> String:
	var n: int = d.right + d.wrong
	if n == 0:
		return "You judged no papers yourself today. Judge %d or more in a day and get 9 of 10 right, and careful work puts $%dk in the building fund." % [ENOUGH, BONUS]
	var out := "Your accuracy: %d of %d right (%d%%), letting honest people in and spotting false papers alike. " % [d.right, n, roundi(100.0 * d.right / n)]
	if d.get("bonus", 0):
		return out + "Careful work earned $%dk for the building fund." % d.bonus
	return out + ("%d or more judged would have earned $%dk." % [ENOUGH, BONUS] if d.right >= SHARE * n else "9 of 10 right earns $%dk." % BONUS)


## The day's paper checks in a sentence or two.
static func summary(d: Dictionary) -> String:
	var out := ""
	if d.looked:
		out = "Papers you looked at: %d. " % d.looked
	return out + "Your agents stopped %d people with false papers, missed %d and held up %d honest ones." % [d.stopped, d.missed, d.delayed]
