class_name Chat
extends RefCounted
## Talking to one person: what you can ask or decide, and what they answer. Everyone answers for themselves.
## What they know is in stories.gd, for those from the sea in sea.gd; this puts it on the screen, for both in the same way.

const HOLDING := ["line", "check", "coming"]  # where you can still decide about them
const CAPTION := {"mother": "WOMAN", "elder": "OLDER MAN", "youth": "YOUNG MAN", "worker": "MAN", "child": "CHILD", "reporter": "REPORTER", "camera": "CAMERA OPERATOR"}

var game: Node3D
var asking := false  # the questions are open
var gave := false


func _init(g: Node3D) -> void:
	game = g


func person(g: Border.Group, i: int) -> Person:
	return game.folk.people.get("g%d_%d" % [g.id, i])


static func child(g: Border.Group, i: int) -> bool:
	return i < g.looks.size() and g.looks[i] == "child"


## her, him, the child: for "Talk to ..."
static func pronoun(look: String) -> String:
	return "the child" if look == "child" else ("her" if look == "mother" else "him")


## Someone says something from where they stand: words on the screen, sound from their mouth. Returns how long it takes.
func say(g: Border.Group, i: int, text: String) -> float:
	var p := person(g, i)
	var sec: float = game.voices.say(p, Voices.of(g, i), text) if p else 2.0
	game.hud.words("%s: %s" % [CAPTION.get(g.looks[i] if i < g.looks.size() else "", "THEY"), text], sec + 0.8)
	return sec


## One of your agents says something.
func agent(p: Person, what: String) -> void:
	var text: String = Voices.AGENT_SAYS[what]
	game.hud.words("%s: %s" % [p.tag.name.to_upper(), text], game.voices.say(p, Voices.AGENTS[p.tag.woman], text) + 0.8)


## How you greet someone at that hour.
static func hello(hour: float) -> String:
	return "you_morning" if hour >= 4.0 and hour < 12.0 else ("you_afternoon" if hour >= 12.0 and hour < 18.0 else "you_evening")


## You say something.
func you(text: String) -> float:
	var sec: float = game.voices.you(text)
	game.hud.words("YOU: " + text, sec + 0.4)
	return sec


# ---------------------------------------------------------------- beginning, ending, turning to someone else
func start(p: Person) -> void:
	var g: Border.Group = p.tag
	asking = false
	gave = false
	game.talk_with = g
	game.talk_who = p.part
	g.talking = true
	game.you.do("right", "palm", 1.6)
	var i := p.part
	if child(g, i):
		game.after(you("Hi there. I'm %s." % game.chief_name(game.here)) + 0.2, func() -> void:
			if game.talk_with == g and game.talk_who == i:
				say(g, i, "Hi."))
	elif g.state == "custody":
		pass
	else:
		game.sheet.prepare(g)
		game.after(game.shout(hello(game.sim.hour())) + 0.15, func() -> void:
			if game.talk_with == g and game.talk_who == i and not game.sheet.answering() and not asking:
				_opening(g, i))
	show()


func _opening(g: Border.Group, i: int) -> void:
	var p := person(g, i)
	var voice := Voices.of(g, i)
	if i == 0 and voice in Voices.OWN and g.id % 3 == 0 and not Papers.by_boat(g):
		say(g, i, Voices.GREET[hello(game.sim.hour())] + " I speak a little English.")
		return
	var key: String = game._tale(g)
	# the recorded lines are for whoever answers for the group, and speak of two people and a son
	var fits: bool = i == 0 and not Papers.by_boat(g) and (g.kind != "family" or g.looks.size() == 2 and not game.sim.stories.of(game.sim, g).souls[1].girl)
	if p and fits and key in game.lines and not (g.car and "walk" in game.lines[key].text):
		game.speak_as(p, key)
	elif Papers.by_boat(g):
		say(g, i, "We came by boat. We would like to stay together.")
	elif g.kind == "family":
		say(g, i, ("We have been driving since yesterday. My sister is waiting for us." if g.car else "We have been walking since yesterday. My sister is waiting for us.") if i == 0 else "They are with me. My wife has the papers.")


## You turn to someone else of the same group.
func turn_to(i: int) -> void:
	var g: Border.Group = game.talk_with
	game.talk_who = i
	game.you.do("right", "palm", 1.2)
	asking = false
	show()


func stop() -> void:
	var g: Border.Group = game.talk_with
	asking = false
	if g:
		game.sim.stories.back(g)


# ---------------------------------------------------------------- the choices
## What each has told you, side by side, so you can compare.
func told(g: Border.Group) -> String:
	if not g.story:
		return ""
	var out := ""
	for q: String in ["you", "name", "birthday", "with", "going", "trip", "why", "okay", "then"]:
		for i in g.story.souls.size():
			var s: Stories.Soul = g.story.souls[i]
			if q in s.told or q in s.last:
				var who: String = s.role.capitalize() if s.role else {"mother": "She"}.get(s.look, "He")
				out += "\n%s%s: %s" % [who, " alone" if q == "then" else "", s.last.get(q, s.says.get(q, ""))]
	return out


## What you notice about whoever you talk to. Stress is the same in honest people and in others.
func noticed(g: Border.Group, i: int) -> String:
	if not g.story or i >= g.story.souls.size() or g.story.souls[i].told.is_empty():
		return ""
	var see := Truth.see(g.story, g)
	return "\n" + Truth.sign_(g.story.souls[i]) + ("\n" + see if see else "")


func show() -> void:
	var g: Border.Group = game.talk_with
	if not g:
		return
	if game.shore._odd(g):
		game.shore._choices()
		return
	var b: Border = game.sim
	if g.state == "custody":
		var h: Jail.Held = b.trouble.jail.find(g)
		game.hud.choices("In handcuffs, for %s." % Jail.WHY[h.why] if h else "", [["1", "Walk them to the cells yourself"], ["2", "Hand them to an agent"], ["3", "Take the handcuffs off"], ["E", "Not now"]])
		return
	var i: int = game.talk_who
	var kid := child(g, i)
	var fact: String = {"family": "A family", "asylum": "Asking for asylum", "worker": "Here for work", "visitor": "Visiting"}.get(g.kind, "Someone")
	fact += ". Your rule: %s." % Border.VERDICT_NAMES[b.rules[g.kind]].to_lower() if g.kind in b.rules else "."
	if not g.state in HOLDING:
		fact = game.meet.called(person(g, i)) + "."
	if Papers.by_boat(g):
		fact += "\nThey came by boat."
		if g.wet.kin:
			fact += game.shore.told(g)
	elif g.asked:
		fact += "\n" + game.sheet.seen(g)
	if g.thirst > 0.55:
		fact += "\nLooks dehydrated."
	fact += told(g) + noticed(g, i)
	var list := []
	if kid or asking:
		var qs := b.stories.questions(b, g, i)
		for n in qs.size():
			var again: bool = g.story != null and qs[n] in g.story.souls[i].told
			list.append([str(n + 1), ("Ask again: " if again else "") + b.stories.words(b, g, i, qs[n])])
		list.append(["6", "Take your time. No hurry."])
		if kid:
			fact = "Kneel down and take your time.\n" + fact.get_slice("\n", 0) + told(g) + noticed(g, i)
			if b.stories.can_alone(g, i):
				list.append(["8", "Is there anything you want to tell me?"])
			if g.story.away.has(i):
				list.append(["7", "Walk back to %s" % ("her" if g.looks[0] == "mother" else "him")])
		else:
			list.append(["7", "Press for an answer"])
			if b.stories.can_alone(g, i):
				list.append(["8", "Quietly: is that how it was?"])
			list.append(["9", "Something else"])
	else:
		if g.state in HOLDING:
			list = [["1", "Let them in"], ["2", "Send to processing"], ["3", "Turn them back"]]
			if b.checks.of(b, g):
				list.append(["4", ("Look at the papers again" if g.asked else "Show me your papers") if i == 0 else "Ask for the papers. She has them."])
		if g.thirst > 0.25 and not gave:
			list.append(["5", "Give them water"])
		list.append(["6", "Ask about something"])
		if g.looks.has("child") and not g.story_away() and not g.seated and g.state in HOLDING:
			list.append(["7", "Ask to speak with the child a few steps aside"])
		list.append(["8", "Ask them to step out of the car" if g.seated else "Take hold of " + pronoun(g.looks[i])])
	game.hud.choices(fact, list + [["E", "Leave it to your agents" if g.state in HOLDING else "That is all"]])


## A number key while you talk at the gate or anywhere on land.
func choose(n: int) -> void:
	var g: Border.Group = game.talk_with
	var b: Border = game.sim
	var i: int = game.talk_who
	if g.state == "custody":
		if n > 3:
			return
		game.end_talk()
		match n:
			1:
				b.trouble.jail.lead(b, g)
				you("This way. Walk ahead of me.")
			2:
				b.trouble.jail.hand_over(b, g)
				you("I need someone to take a detainee to the cells.")
			3:
				b.trouble.jail.let_go(b, b.trouble.jail.find(g))
				you("All right. The handcuffs come off.")
		return
	if child(g, i) or asking:
		var qs := b.stories.questions(b, g, i)
		if n >= 1 and n <= qs.size():
			ask(qs[n - 1])
		elif n == 6:
			b.stories.moment(b, g, i)
			game.you.do("right", "palm", 1.4)
			_after(you("Take your time. Nobody is in a hurry."), g, i, func() -> String: return "Okay." if child(g, i) else "Thank you.")
			show()
		elif n == 7 and not child(g, i):
			_after(you("I need a straight answer. Now."), g, i, func() -> String: return b.stories.press(b, g, i))
		elif n == 8 and b.stories.can_alone(g, i):
			_after(you("Is there anything you want to tell me?" if child(g, i) else "Just between us. Is that how it was?"), g, i, func() -> String: return b.stories.alone(b, g, i))
		elif n == 7 and child(g, i) and g.story_away():
			you("Thank you. That was all. You can go back now.")
			b.stories.back(g)
			turn_to(0)
		elif n == 9 and asking:
			asking = false
			show()
		return
	match n:
		1, 2, 3:
			if g.state in HOLDING:
				game._verdict(g, Border.VERDICTS[n - 1])
		4:
			if g.state in HOLDING and b.checks.of(b, g):
				game.talk_who = 0
				if not g.asked:
					game.shout("you_ask")
				game.sheet.open(g)
		5:
			if not gave and water(g):
				gave = true
				show()
		6:
			asking = true
			show()
		8 when g.seated:
			_out_of_car(g)
		8:
			var p := person(g, i)
			game.end_talk()
			game.kit.force("grab", p)
		7:
			if g.looks.has("child") and not g.story_away() and not g.seated and g.state in HOLDING:
				_aside(g)


## Everybody out of the car. They stay beside it while you talk, and get back in when you leave it at that.
func _out_of_car(g: Border.Group) -> void:
	game.after(you("Would you step out of the car, please?") * 0.6, func() -> void:
		if game.talk_with == g:
			game.sim.cars.ask_out(g)
			game.after(Cars.OUT + 0.4, _face.bind(g)))
	game.after(4.0, show)


## You turn to whoever you talk to, once they stand somewhere else.
func _face(g: Border.Group) -> void:
	var p := person(g, game.talk_who)
	if game.talk_with == g and not g.seated and p:
		var d: Vector3 = p.eyes() - game.cam.position
		game.yaw = atan2(-d.x, -d.z)
		game.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.3)


## They answer once you have finished. The answer is made then, so whatever you did just before counts.
func _after(sec: float, g: Border.Group, i: int, what: Callable) -> void:
	game.after(sec + 0.25, func() -> void:
		if game.talk_with == g and i < g.looks.size():
			say(g, i, what.call())
			show())


## A bottle from your belt. False when they are not thirsty.
func water(g: Border.Group) -> bool:
	if g.thirst <= 0.25 or g.state == "custody":
		return false
	g.thirst = 0
	g.helped = true
	game.sim.stories.drank(game.sim, g)
	game.sim.areas[game.here].count.helped += 1
	game.sim._feel(0.8, 0)
	game.you.do("right", "palm", 2.2)
	game.shout("you_water")
	return true


func ask(q: String) -> void:
	var g: Border.Group = game.talk_with
	var b: Border = game.sim
	var i: int = game.talk_who
	var text := b.stories.ask(b, g, i, q)
	# whoever is nervous takes longer to begin, honest or not
	game.after(you(b.stories.words(b, g, i, q)) + 0.25 + b.stories.of(b, g).souls[i].nerve * 0.8, func() -> void:
		if game.talk_with == g:
			say(g, i, text))
	show()


## Kindly, and with the parent's word for it.
func _aside(g: Border.Group) -> void:
	var b: Border = game.sim
	var kid := g.looks.find("child")
	var i: int = game.talk_who
	var home := Border.beside(g, kid)
	game.after(you("May I ask your child something, just over there? You can see us the whole time.") + 0.2, func() -> void:
		if game.talk_with != g:
			return
		say(g, i, "All right. Go on, it's okay.")
		b.stories.aside(b, g, kid, home)
		show())
