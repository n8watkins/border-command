extends SceneTree
## Writes down every sentence someone can say to you in person, by voice, for tools-src/voices_people.py. It lets the game make up a few
## thousand people and listens to them, so nothing is missed that a story, a paper or a scene can put into words.
## godot --headless --path walk -s res://say_list.gd -- <out.json>      voices_test.gd checks that nothing is missing.

const MANY := 2600
const WHO := [["family", ["mother", "child"], 2], ["family", ["mother", "child", "worker"], 2], ["asylum", ["elder"], 2], ["asylum", ["youth"], 2], ["worker", ["worker"], 2], ["visitor", ["youth"], 1], ["visitor", ["elder"], 1], ["visitor", ["mother"], 1]]

var out := {}  # voice -> {sentence: reading}


func _init() -> void:
	collect(3, MANY)
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " ", true))
	f.close()
	quit()


func add(voice: String, text: String, reading := "") -> void:
	for s in Voices.split(text):
		var row: Dictionary = out.get_or_add(voice, {})
		if reading or not s in row:
			row[s] = reading


## Everyone of that look says it, in each of their voices.
func look(who: String, text: String, reading := "") -> void:
	for v: String in Voices.CAST[who]:
		add(v, text, reading)


func child(girl: bool, text: String, reading := "") -> void:
	add("girl" if girl else "boy", text, reading)


func adults(text: String, reading := "") -> void:
	for who: String in ["mother", "elder", "youth", "worker"]:
		look(who, text, reading)


func you(text: String) -> void:
	for v: String in Voices.CHIEFS.values():
		add(v, text)


func collect(seed_: int, many: int) -> void:
	var b := Border.new(seed_)
	var lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	for k: String in lines:
		var who: String = lines[k].who
		if who == "seven":
			you(lines[k].text)
		elif who in Voices.CAST:
			look(who, lines[k].text)
	for w: Array in WHO:
		for i in many:
			var g := Border.Group.new()
			b._id += 1
			g.id = b._id + seed_ * 100000
			g.kind = w[0]
			g.looks = w[1].duplicate()
			g.skin = i % 6
			g.tale = i % w[2]
			g.papers = ["good", "forged", "good"][i % 3]
			g.honest = i % 5 != 0
			g.thirst = 0.6 if i % 4 == 0 else 0.0
			_everything(b, g)
			if g.looks == ["mother", "child"]:  # the same from the sea
				var s := Border.Group.new()
				b._id += 1
				s.id = b._id + seed_ * 100000
				s.kind = "family"
				s.looks = [["mother", "elder", "youth", "worker"][i / 6 % 4], "child"]
				s.skin = i % 6
				s.wet = Sea.Wet.new()
				var r := RandomNumberGenerator.new()
				r.seed = s.id
				s.wet.kin = b.sea._kin(r, s)
				_everything(b, s)
	for k: String in Truth.ALL:
		_truth(Truth.ALL[k])
	for q: String in Truth.NOTHING:
		if q == "kid":
			child(true, Truth.NOTHING[q])
			child(false, Truth.NOTHING[q])
		else:
			adults(Truth.NOTHING[q])
	for n: String in Sea.GIRLS + Sea.BOYS:  # the rarest of all, so not left to luck
		adults("The name on it is %s." % n)
	for t: String in ["I don't want to say it.", "I said it already.", "Hi.", "Okay."]:
		child(true, t)
		child(false, t)
	for t: String in ["I told you already.", "Like I said.", "Ask someone else. I am tired.", "I have told you everything. What more do you want?", "Thank you.", "All right. Go on, it's okay.",
			"We came by boat. We would like to stay together.", "They are with me. My wife has the papers.", "We have been walking since yesterday. My sister is waiting for us."]:
		adults(t)
	for t: String in [Stories.BY_CAR.dry, Stories.BY_CAR.walk] + Stories.BY_CAR.trip:
		adults(t)
	you(Stories.BY_CAR.out)
	you(Stories.BY_CAR.all_out)
	for v: String in Voices.OWN:
		for k: String in Voices.GREET:
			add(v, Voices.GREET[k])
		add(v, "I speak a little English.")
	for k: String in Shore.SAYS:
		look(k, Shore.SAYS[k])
	for t: String in Papers.FINE + ["Here, Chief.", "Here, officer."]:
		adults(t)
	for k: String in Kit.CRY:
		for t: String in Kit.CRY[k]:
			adults(t)
			look("reporter", t)
			look("camera", t)
	for k: String in Trouble.KINDS:
		for f: String in ["fine", "bad"]:
			if Trouble.KINDS[k].has(f):
				for who: String in ["worker", "youth"] if Trouble.KINDS[k].men else ["worker", "youth", "mother", "elder"]:
					look(who, Trouble.KINDS[k][f].say)
					look(who, Trouble.MORE[k][f][0])
	# what you say
	for who: String in Stories.WORDS:
		for q: String in Stories.WORDS[who]:
			you(Stories.WORDS[who][q])
	for list: Dictionary in [Papers.QUESTIONS, Sea.QUESTION_NAMES, Kit.SAY]:
		for q: String in list:
			if list[q][-1] in ".?!":
				you(list[q])
	for w: bool in Voices.AGENTS:
		for k: String in Voices.AGENT_SAYS:
			add(Voices.AGENTS[w], Voices.AGENT_SAYS[k])
	for q: String in Scenes.YOU:
		for t: String in Scenes.YOU[q] if Scenes.YOU[q] is Array else [Scenes.YOU[q]]:
			you(t)
	for t: String in Voices.YOURS:
		you(t)
	for k: String in Voices.CHIEFS:
		add(Voices.CHIEFS[k], "Hi there. I'm %s." % Voices.NAMES[k])
	for k: String in Desk.ASKS:
		look("reporter", Desk.ASKS[k])
	for k: String in Scenes.PRESS:
		look("reporter", Scenes.PRESS[k])


func _everything(b: Border, g: Border.Group) -> void:
	var f := b.checks.of(b, g)
	var st := b.stories.of(b, g)
	for i in st.souls.size():
		var s: Stories.Soul = st.souls[i]
		for q: String in s.says:
			if s.role == "child":
				child(s.girl, s.says[q])
			else:
				look(s.look, s.says[q])
	if f:
		for q: String in f.words:
			if q == "child":
				child(st.souls[1].girl, f.words[q])
			else:
				look(g.looks[0], f.words[q])
		for c in f.clues:
			look(g.looks[0], c.excuse)
	if g.wet and g.wet.kin:
		for q: String in g.wet.kin.says:
			look(g.looks[0], g.wet.kin.says[q][0])
			child(g.wet.kin.girl, g.wet.kin.says[q][1])


func _truth(q: Dictionary) -> void:
	var say := func(who: String, text: String, reading: String) -> void:
		match who:
			"kid":
				child(true, text, reading)
				child(false, text, reading)
			"dad":
				look("worker", text, reading)
			"par":
				look("mother", text, reading)
			_:
				for w: String in {"worker": ["worker"], "elder": ["elder"], "visitor": ["youth", "elder", "mother"], "asylum": ["elder", "youth"]}.get(q["for"], ["worker", "youth", "elder", "mother"]):
					look(w, text, reading)
	# first words and frayed nerves are read the same way in both versions; what comes after is calm in both
	say.call(q.who, q.first, "nervous")
	say.call(q.who, q.hot, "upset")
	for t: String in q.again:
		say.call(q.who, t, "calm")
	if q.has("also"):
		say.call(q.also[0], q.also[2], "")
	if q.has("then"):
		say.call(q.then[0], q.then[1], "calm")
		say.call(q.then[0], q.then[2], "calm")
