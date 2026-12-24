class_name Voices
extends RefCounted
## What people say to you in person, out loud. Every sentence is recorded once per voice (tools-src/voices_people.py) and put together here.
## A voice is one file in data/voices, read when somebody first speaks with it, never at the start.
## In the browser these files lie beside the game and not in it (tools-src/web.sh), so nobody waits for them to begin: they come one after
## the other once you look at an area, the ones you need soonest first. Until one is there its people are read, not heard.
## How someone sounds comes from who they are and what the sentence is, never from whether it is true.

## look -> one or two voices. Which one someone has goes by their body, so it never changes.
const CAST := {"mother": ["ana", "dora"], "elder": ["fenn"], "youth": ["puck"], "worker": ["eko", "marco"], "reporter": ["hart"], "camera": ["liam"]}
const CHIEFS := {"ca": "vega", "tx": "dalton", "fl": "reyes"}
const NAMES := {"ca": "Chief Vega", "tx": "Chief Dalton", "fl": "Chief Reyes"}
## Some begin in their own language, with a voice that speaks it. There is none for Haitian Creole, so nobody pretends to.
const GREET := {"you_morning": "Buenos días.", "you_afternoon": "Buenas tardes.", "you_evening": "Buenas noches."}  # by Chat.hello
const OWN := {"dora": "mother", "marco": "worker"}
const OWN_BODY := {"mother": 2, "worker": 0}  # two bodies that make a pair in Stories.KIN
## Your agents, besides what is in lines.json.
const AGENTS := {false: "onyx", true: "nova"}
const AGENT_SAYS := {"water": "I'm good, Chief.", "why": "What was that for, Chief?", "off": "I'm not taking orders from you today."}
## The rest of what you say, besides the questions.
const YOURS := ["Take your time. Nobody is in a hurry.", "I need a straight answer. Now.", "Is there anything you want to tell me?", "Just between us. Is that how it was?",
	"May I ask your child something, just over there? You can see us the whole time.", "Thank you. That was all. You can go back now.", "This way. Walk ahead of me.",
	"I need someone to take a detainee to the cells.", "All right. The handcuffs come off.", "Let the child stand over there first. Nobody will hurt you.", "Stop! Stay where you are!", "You can go. Come with me.", "Can you explain this?", "Who is waiting for you?", "Show me your papers.",
	"Grab the line! I've got you.", "Here, take this. You are safe now.", "All right. You can go on together.", "Somebody will make a few calls. You can wait where it is warm.",
	"You come with us. The child stays here, with someone who will help.", "Come and stand over here for a moment. You are not in trouble."]
const GAP := 0.10  # between two sentences

var game: Node3D
var banks := {}  # voice -> {"say": {sentence: [from, bytes, seconds, loudness]}, "head": the part every recording shares, "file"}
var wanted := []  # voices still to be fetched, in the browser
var _line: HTTPRequest  # fetches one at a time
var _coming := ""
var _tries := {}
var missing := {}  # sentences nobody recorded, for the tests
var talking := []  # who is in the middle of something: {"player", "clips", "i", "person", "wait"}


func _init(g: Node3D = null) -> void:
	game = g


## Cut where one sentence ends and the next begins.
static func split(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var from := 0
	if text.is_empty():
		return out
	for i in range(1, text.length() - 1):
		if text[i] == " " and text[i - 1] in ".!?" and (text[i + 1].to_upper() != text[i + 1].to_lower() and text[i + 1] == text[i + 1].to_upper() or text[i + 1] in "0123456789¿¡"):
			out.append(text.substr(from, i - from))
			from = i + 1
	out.append(text.substr(from))
	return out


## Whose voice someone in a group has.
static func of(g: Border.Group, i: int) -> String:
	var look: String = g.looks[i] if i < g.looks.size() else "worker"
	if look == "child":
		return "girl" if (g.wet.kin.girl if g.wet and g.wet.kin else Stories.body(g, i, 3) == 2) else "boy"
	var two: Array = CAST.get(look, CAST.worker)
	return two[1 if two.size() > 1 and Stories.body(g, i, 3) == OWN_BODY[look] else 0]


func bank(voice: String) -> Dictionary:
	if banks.has(voice):
		return banks[voice]
	var path := "res://data/voices/%s.bin" % voice
	if FileAccess.file_exists(path):
		banks[voice] = open(FileAccess.get_file_as_bytes(path))
	elif OS.has_feature("web") and _tries.get(voice, 0) < 3:
		if voice != _coming:
			wanted.erase(voice)
			wanted.push_front(voice)
			_fetch()
		return {"say": {}, "coming": true}
	else:
		banks[voice] = {"say": {}}
	return banks[voice]


## A voice file: how long the list is, the list, then the recordings.
static func open(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < 8 or bytes.decode_u32(0) > bytes.size() - 4:
		return {"say": {}}
	var from := 4 + bytes.decode_u32(0)
	var b: Variant = JSON.parse_string(bytes.slice(4, from).get_string_from_utf8())
	if not b is Dictionary:
		return {"say": {}}
	b.file = bytes.slice(from)
	return b


## You are in that area now: its chief first, that is you, then everyone else. Does nothing on the PC, where they are all here.
func prepare(area: String) -> void:
	if not OS.has_feature("web"):
		return
	if _line == null:
		_line = HTTPRequest.new()
		_line.accept_gzip = false  # the browser has unpacked it already
		_line.download_chunk_size = 262144
		_line.request_completed.connect(_came)
		game.add_child(_line)
		for look: String in CAST:
			wanted.append_array(CAST[look])
		wanted.append_array(["girl", "boy"] + AGENTS.values() + CHIEFS.values())
	if not banks.has(CHIEFS[area]) and _coming != CHIEFS[area]:
		wanted.erase(CHIEFS[area])
		wanted.push_front(CHIEFS[area])
	_fetch()


func _fetch() -> void:
	if _line == null or _coming or wanted.is_empty():
		return
	_coming = wanted.pop_front()
	var from: String = JavaScriptBridge.eval("new URL('voices/%s.bin', location.href).href" % _coming, true)
	if _line.request(from) != OK:
		_came(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())


func _came(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var voice := _coming
	_coming = ""
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		banks[voice] = open(body)
	else:
		_tries[voice] = _tries.get(voice, 0) + 1
		if _tries[voice] < 3:
			wanted.append(voice)
	_fetch.call_deferred()


## One recorded sentence: {"stream", "sec", "loud"}. Every recording begins with the same bytes, which are kept only once.
func clip(voice: String, sentence: String) -> Dictionary:
	var b := bank(voice)
	var q: Variant = b.say.get(sentence)
	if q == null:
		if not b.has("coming"):
			missing[voice + ": " + sentence] = true
		return {"stream": null, "sec": 0.3 + sentence.length() * 0.055, "loud": ""}
	if q is Array:
		var bytes: PackedByteArray = b.file.slice(0, int(b.head))
		bytes.append_array(b.file.slice(int(q[0]), int(q[0] + q[1])))
		q = {"stream": AudioStreamOggVorbis.load_from_buffer(bytes), "sec": q[2], "loud": q[3]}
		b.say[sentence] = q
	return q


func clips(voice: String, text: String) -> Array:
	return Array(split(text)).map(func(s: String) -> Dictionary: return clip(voice, s))


static func length(list: Array, pitch := 1.0) -> float:
	return list.reduce(func(t: float, c: Dictionary) -> float: return t + c.sec / pitch + GAP, 0.0)


## Someone says it, from their mouth. Returns how long it takes.
func say(p: Person, voice: String, text: String, wait := 0.0) -> float:
	var list := clips(voice, text)
	var id: int = p.tag.id if p.tag is Border.Group else 0
	p.mouth.pitch_scale = 1.0 + (id * 7 % 9 - 4) * 0.014  # nobody sounds quite like the last one
	return _begin(p.mouth, list, p, wait)


## You say it.
func you(text: String) -> float:
	var voice: String = CHIEFS.get(game.here, "dalton")
	game.voice.volume_db = -3.0
	return _begin(game.voice, clips(voice, text), null, 0.0)


func _begin(player: Node, list: Array, p: Person, wait: float) -> float:
	talking = talking.filter(func(t: Dictionary) -> bool: return is_instance_valid(t.player) and t.player != player)
	player.stop()
	var t := {"player": player, "clips": list, "i": -1, "person": p, "left": wait}
	talking.append(t)
	if wait <= 0.0:
		_next(t)
	return wait + length(list, player.pitch_scale)


func _next(t: Dictionary) -> void:
	t.i += 1
	if t.i >= t.clips.size():
		talking.erase(t)
		if t.person:
			t.person.speech = ""
		return
	var c: Dictionary = t.clips[t.i]
	t.left = c.sec / t.player.pitch_scale + GAP
	if t.person:
		t.person.speech = c.loud
	if c.stream:
		t.player.stream = c.stream
		t.player.volume_db = 3.0 if t.person else -3.0
		t.player.play()


## Only while somebody speaks is there anything to do.
func tick(dt: float) -> void:
	for t: Dictionary in talking.duplicate():
		if not is_instance_valid(t.player):
			talking.erase(t)
			continue
		if t.player.stream_paused:
			continue
		t.left -= dt
		if t.left <= 0.0:
			_next(t)


## They stop in the middle of it, and what they still had to say is gone.
func cut(p: Person) -> void:
	talking = talking.filter(func(t: Dictionary) -> bool: return t.person != p)
	p.speech = ""
	p.mouth.stop()


func speaking(p: Person) -> bool:
	return talking.any(func(t: Dictionary) -> bool: return t.person == p and t.i >= 0)
