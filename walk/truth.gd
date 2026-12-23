class_name Truth
extends RefCounted
## Stories with something odd in them. Each one comes in two versions that start with the same words: honest and nervous, or not true.
## You tell them apart by asking again, asking somebody else, looking at what is in front of you, and giving people a moment. Never by
## how nervous someone is: stress is drawn from the same numbers for both, and pressure only makes it worse. No drawing here.

const ODD := 0.45  # how many of the people you could talk to have an odd story
const LIES := 0.35  # and how many of those are not true. The same for everyone, whoever they are
const CLEAR := 0.55  # calmer than this, and someone can think
## what each thing you do is worth
const KIND := -0.24
const WATER := -0.22
const PRESS := 0.32

## for: who can have it. pair: one parent and a child. couple: two adults and a child. family: either. alone: anyone by themselves, and
## worker, elder, visitor or asylum for some of them. who and q: whose answer to which question is odd. first: that answer.
## also: what somebody else says that does not fit [who, question, words]. see: what you notice instead.
## again, then: the answer when they have calmed down, and what the other one tells you when asked alone: [honest, not true].
## hot: what they say when they are too nervous to think. was: how it turns out: [honest, not true]. danger: a child or someone else is not safe.
const ALL := {
	"birthday": {"for": "family", "who": "par", "q": "birthday", "danger": true,
		"first": "The third of November. No. Yes, November.", "also": ["kid", "birthday", "My birthday is in March. The fourteenth."],
		"again": ["March! The fourteenth of March. November is my other one. I have not slept in two days.", "November. The child gets these things wrong."],
		"then": ["kid", "Mama mixes us up when she's tired. My sister is November.", "She doesn't know. She only knows me since Tuesday."],
		"hot": "I don't know! You ask and ask, I cannot think!",
		"was": ["The mother had mixed up the birthdays of her two children. She had not slept in two days.", "The woman was not the child's mother. The real parents had been looking for days."]},
	"uncle": {"for": "pair", "who": "par", "q": "with", "danger": true,
		"first": "Just the two of us. Nobody else.", "also": ["kid", "with", "We came with my uncle."],
		"again": ["My brother drove us. I was afraid he would get in trouble. He went home again.", "The child means someone on the bus. Children talk."],
		"then": ["kid", "Uncle hugged me and drove home. He has to work.", "He's not really my uncle. He said to call him that. He's waiting for us."],
		"hot": "Two. I said two. Why do you ask me that?",
		"was": ["The uncle had only driven them. He was home by evening.", "The man they called uncle was paid to bring children across. The police were waiting for him."]},
	"coached": {"for": "pair", "who": "kid", "q": "with", "danger": true,
		"first": "I am with my mother. We are going to stay with family.", "see": "The child says it like a line from a school play.",
		"again": ["Mama said to practice. So I don't get scared.", "I have to say that. I'm not supposed to say the other thing."],
		"then": ["kid", "We practiced in the car. I was good at it.", "My mom is at home. This is a lady she doesn't know."],
		"hot": "I forgot the rest.",
		"was": ["The mother had practiced the answers with the child, because she was afraid herself.", "The child had been told what to say. The real mother was on her way within the hour."]},
	"school": {"for": "pair", "who": "kid", "q": "okay", "danger": true,
		"first": "My dad doesn't know where I am.", "also": ["par", "with", "Just the two of us. Everyone at home knows we are here."],
		"again": ["He's far away. On a ship.", "We left when he was asleep."],
		"then": ["kid", "Dad's on a big ship. Mama wrote him a letter.", "He takes care of me. He's going to be sad."],
		"hot": "Can I go to Mama now?",
		"was": ["The father was at sea, and glad to hear that they had arrived.", "The child lives with the father, and he had reported it missing that morning."]},
	"trip": {"for": "couple", "who": "par", "q": "with", "danger": false,
		"first": "My husband. We took the bus, the whole way.", "also": ["dad", "with", "My wife. A friend drove us, in his truck."],
		"again": ["The bus, and then the truck. I slept through half of it. He is right.", "The bus. He is tired, do not listen to him."],
		"then": ["dad", "First the bus. It broke down, and my friend came with his truck.", "Did she say bus? Then it was the bus."],
		"hot": "I told you how! Bus, truck, what does it matter?",
		"was": ["They had taken a bus and then a truck. Each of them had told you one half.", "A paid driver had brought them, with eleven more people in his truck."]},
	"notdad": {"for": "couple", "who": "kid", "q": "with", "danger": true,
		"first": "With Mama and Marco.", "also": ["dad", "you", "I'm the father."],
		"again": ["Marco. He makes pancakes.", "Marco. He came yesterday."],
		"then": ["kid", "Marco married Mama. He's nice. He's not my dad dad.", "I don't know him. He says I have to be quiet until we're inside."],
		"hot": "I want to go to Mama.",
		"was": ["He was the stepfather, and had been for two years. They were afraid you would split them up.", "He had met them on the road the day before, and kept the mother's papers. She and the child are safe now."]},
	"afraid": {"for": "couple", "who": "par", "q": "okay", "danger": true,
		"first": "I am fine. He will tell you.", "also": ["dad", "okay", "She is fine. You can ask me."],
		"again": ["I get like this with uniforms. He only wants to help me.", "Please. Do not ask me that here."],
		"then": ["dad", "The last time with officers was bad for her. So I do the talking.", "She has nothing to say to you. I have her papers."],
		"hot": "I am fine. I said I am fine.",
		"was": ["She was afraid of uniforms, not of him.", "He had taken her papers and her phone. She and the child are safe now."]},
	"address": {"for": "alone", "who": "self", "q": "why", "danger": false,
		"first": "My cousin is waiting for me in Milton Bay.", "also": ["self", "trip", "By bus. My cousin in Redfield sent me the ticket."],
		"again": ["She moved in the spring. First Redfield, now Milton Bay. I have her letter here.", "Milton Bay. Or Stonebridge. Somewhere there."],
		"hot": "I told you where! Why do you keep asking me?",
		"was": ["The cousin had moved in the spring. She was at the station on time.", "There was no cousin at any of the addresses."]},
	"hands": {"for": "worker", "who": "self", "q": "why", "danger": false,
		"first": "I lay bricks. Ten years now. They need me on Monday.", "see": "Soft hands, without a mark on them.",
		"again": ["I was a teacher for ten years. The bricks start on Monday. I was ashamed to say it.", "Ten years. What do you want from my hands?"],
		"hot": "Bricks! I said bricks! You do not believe anyone here.",
		"was": ["He was a teacher with a new job on a building site. The foreman knew all about it.", "The permit was made out for another man, who really does lay bricks."]},
	"boss": {"for": "worker", "who": "self", "q": "why", "danger": false,
		"first": "The job starts tomorrow. I do not know the name of the boss.", "see": "He looks for a name on his papers and does not find one.",
		"again": ["A woman called Ruth hired me on the phone. I only know her first name.", "The boss. The big man. Everybody knows him."],
		"hot": "I don't know his name! Is that a crime?",
		"was": ["Ruth from the office confirmed it. She had been waiting for his call.", "There was no such job, and no such company."]},
	"years": {"for": "elder", "who": "self", "q": "trip", "danger": false,
		"first": "Over the bridge, like in 1987. No. 1978.", "see": "Two different years in one breath.",
		"again": ["1978. My wife was with me. I mix up the numbers now, but not the days.", "What does it say on my card? Then it is that."],
		"hot": "I am an old man. Leave me in peace with your numbers.",
		"was": ["He was right about 1978. His wife's name is in the old book, next to his.", "The card was his brother's. He had learned the years by heart, and not very well."]},
	"date": {"for": "alone", "who": "self", "q": "trip", "danger": false,
		"first": "By bus. I left home on Monday. What day is it now?", "also": ["self", "okay", "I have been on the road for two days. Or four."],
		"again": ["Then it was Saturday. I have not slept since. The ticket is in my shoe, look.", "Monday, Saturday, what is the difference?"],
		"hot": "I don't know what day it is! Do you?",
		"was": ["The ticket was from Saturday. Without sleep, two days had simply gone missing.", "They had been turned back at another gate the day before, under another name."]},
	"name": {"for": "alone", "who": "self", "q": "you", "danger": false,
		"first": "My name? It is... it is on the card.", "see": "A long pause, for a question about a name.",
		"again": ["I have my mother's name and my father's. I never know which one you people want.", "What the card says. I can read it to you."],
		"hot": "Read the card! It is all on the card!",
		"was": ["Two family names, and only one of them fits on the form. Everything else was right.", "The card had been bought two days before."]},
	"money": {"for": "visitor", "who": "self", "q": "why", "danger": false,
		"first": "I am only visiting. A few days.", "see": "A thick envelope of cash, pushed deep into the bag.",
		"again": ["It is for my mother's operation. The hospital wants it before they start. Call them, please.", "It is not mine. I mean, it is. I only carry it."],
		"hot": "It is not against the law to have money!",
		"was": ["The hospital had been waiting for the money. The operation went well.", "The money belonged to a man the sheriff had been after for a year."]},
	"pills": {"for": "alone", "who": "self", "q": "okay", "danger": false,
		"first": "I am healthy. I take nothing.", "see": "The bag rattles. It is full of pill bottles.",
		"again": ["They are for my heart. I thought you send sick people back.", "They are for friends. I have many friends."],
		"hot": "What bottles? Those are... why do you look in my bag?",
		"was": ["Heart medicine, and a doctor's letter for every bottle.", "Two hundred bottles, and none of them in their own name."]},
	"ticket": {"for": "visitor", "who": "self", "q": "why", "danger": false,
		"first": "Two weeks with my sister. Then I go home.", "see": "There is no ticket for the way back.",
		"again": ["My sister drives me home. She does not trust buses. You can call her.", "I will buy one. Later. Maybe."],
		"hot": "I go home! I told you that I go home!",
		"was": ["The sister drove them home after two weeks, just as they had said.", "There was no sister, and nobody went home."]},
	"learned": {"for": "asylum", "who": "self", "q": "why", "danger": false,
		"first": "I fear for my life, and I ask for protection.", "see": "It sounds like a sentence learned by heart.",
		"again": ["Someone on the road wrote it down for me. It is true, but it is longer. They burned my shop in March.", "I fear for my life, and I ask for protection. That is all he told me to say."],
		"hot": "I said it right. I know that I said it right.",
		"was": ["The shop had burned in March. A neighbor sent the pictures.", "The same sentence, word for word, had been sold to thirty people that week."]},
}
## What stress looks like, from a little to a lot. It is the same for everyone, and it proves nothing.
const SIGNS := [["Calm."], ["Shifts from one foot to the other.", "Answers a little too fast."], ["Looks away before answering.", "Hands that cannot keep still.", "Long pauses."], ["A shaking voice.", "Close to tears."]]
## What a child who has nothing to tell says when you ask, and an adult who has nothing to add.
const NOTHING := {"kid": "No. Can we go now?", "dad": "Yes. That is how it was.", "par": "Yes. That is how it was."}


## Which stories someone can have.
static func fit(g: Border.Group) -> Array:
	var kinds := ["alone", g.kind]
	if g.looks.has("child"):
		kinds = ["family", "couple" if g.looks.size() > 2 else "pair"]
	elif g.looks[0] == "elder":
		kinds.append("elder")
	return ALL.keys().filter(func(k: String) -> bool: return ALL[k]["for"] in kinds)


## Which of the people in a group plays this part. -1 when nobody does.
static func index(g: Border.Group, who: String) -> int:
	if who == "kid":
		return g.looks.find("child")
	if who == "dad":
		return g.looks.find("worker") if g.looks.size() > 2 else -1
	return 0


## Decides once for a group. Drawn from the group's own luck, and never from how anyone looks.
static func give(st: Stories.Story, g: Border.Group, r: RandomNumberGenerator) -> void:
	var odd := r.randf() < ODD
	var lie := r.randf() < LIES
	var pick := r.randi()
	for s in st.souls:
		s.nerve = r.randf_range(0.10, 0.85)
	if not odd or g.wet or g.kind in ["press", "care"]:
		return
	var list := fit(g)
	if list.is_empty():
		return
	st.sit = list[pick % list.size()]
	st.lie = lie
	var q: Dictionary = ALL[st.sit]
	st.souls[index(g, q.who)].says[q.q] = q.first
	if q.has("also"):
		st.souls[index(g, q.also[0])].says[q.also[1]] = q.also[2]
	if st.sit == "notdad":
		st.souls[index(g, "dad")].name = "Marco"
	for s in st.souls:  # an odd story is no easier to tell when it is true
		s.nerve = minf(1.0, s.nerve + 0.12)


## The answer when you ask the same thing again. It gets clearer for whoever can think, and for nobody else.
static func again(st: Stories.Story, g: Border.Group, i: int, q: String) -> String:
	var s := st.souls[i]
	if st.sit:
		var o: Dictionary = ALL[st.sit]
		if o.q == q and index(g, o.who) == i:
			if s.nerve > CLEAR:
				return o.hot
			st.cleared["again"] = true
			return o.again[int(st.lie)]
	if s.nerve > 0.85:
		return "I told you already." if s.role != "child" else "I said it already."
	return "Like I said. " + s.says[q] if s.role != "child" else s.says[q]


## What the child tells you a few steps aside, or one parent about what the other said.
static func then(st: Stories.Story, g: Border.Group, i: int) -> String:
	if st.sit and ALL[st.sit].has("then"):
		var t: Array = ALL[st.sit].then
		if index(g, t[0]) == i:
			if st.souls[i].nerve > CLEAR + 0.2:
				return "I don't want to say it." if t[0] == "kid" else "Ask someone else. I am tired."
			st.cleared["then"] = true
			return t[1 + int(st.lie)]
	return NOTHING["kid" if st.souls[i].role == "child" else "par"]


## What you can see of someone's nerves.
static func sign_(s: Stories.Soul) -> String:
	var row: Array = SIGNS[clampi(int(s.nerve * 4.0), 0, 3)]
	return row[s.age % row.size()]


## What you notice without asking, once they have said the odd thing.
static func see(st: Stories.Story, g: Border.Group) -> String:
	if not st.sit or not ALL[st.sit].has("see"):
		return ""
	var q: Dictionary = ALL[st.sit]
	return q.see if q.q in st.souls[index(g, q.who)].told else ""


static func danger(st: Stories.Story) -> bool:
	return st.sit != "" and st.lie and ALL[st.sit].danger


## You decided about them yourself. What it was comes out later. Those who only met your agents are judged as ever.
static func judge(b: Border, area: String, g: Border.Group, verdict: String) -> void:
	var st := g.story
	if not st or not st.sit or st.judged or not g.looks.size() == st.souls.size():
		return
	var q: Dictionary = ALL[st.sit]
	if not st.souls.any(func(s: Stories.Soul) -> bool: return not s.told.is_empty()):
		return  # you never asked them anything
	st.judged = true
	var was: String = q.was[int(st.lie)]
	var from := "Police" if st.lie else "Care worker"
	var e: Array  # words after it, tone, public, washington
	if st.lie:
		match verdict:
			"in":
				e = ["You let them through. " + was, -1, -5.0 if q.danger else -1.0, -4.0 if q.danger else -2.5]
			"back":
				e = ["You turned them back. " + was, -1 if q.danger else 0, -4.0 if q.danger else 0.0, -1.5 if q.danger else 0.6]
			_:
				e = ["It came out in time. " + was, 1, 2.5 if q.danger else 0.6, 2.0 if q.danger else 1.4]
	else:
		match verdict:
			"in":
				e = [was, 1, 1.0 if st.cleared else 0.4, 0.3]
			"back":
				e = ["You turned them back. " + was, -1, -3.0, -0.3]
			"detain":
				return  # the jail finds out, and it costs what that costs
			_:
				e = ["They were held for hours. " + was, -1 if g.looks.has("child") else 0, -1.6 if g.looks.has("child") else -0.5, 0.0]
	if st.lie and q.danger and verdict in ["in", "back"]:
		b.stakes.push(area, "media", 8.0)
	b.checks._later(b, area, from, e[0], e[1], e[2], e[3])
