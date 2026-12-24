extends "res://say_list.gd"
## Everything anyone says in person is recorded: other people than the list was made from, the same sentences.
## And how it sounds says nothing about whether it is true.
## godot --headless --path walk -s res://voices_test.gd      Part of tools-src/border_test.sh.

const MOST := 14.0e6  # bytes, all voices together

var bad := 0


func _init() -> void:
	var v := Voices.new()
	var with := OS.get_cmdline_user_args()  # other people: a seed, and how many of each kind
	collect(int(with[0]) if with else 11, int(with[1]) if with.size() > 1 else 700)
	var n := 0
	for voice: String in out:
		for s: String in out[voice]:
			n += 1
			v.clip(voice, s)
	check(v.missing.is_empty(), "%d sentences in %d voices, all recorded %s" % [n, out.size(), str(v.missing.keys().slice(0, 6)) if v.missing else ""])
	var size := 0
	var odd := []
	for voice: String in out:
		var b := v.bank(voice)
		size += b.file.size()
		for s: String in b.say:
			var c := v.clip(voice, s)
			if not c.stream or absf(c.stream.get_length() - c.sec) > 0.06 or c.sec < 0.15 or c.sec > 14.0 or c.loud.length() < int(c.sec * 20.0) or not ["9", "8", "7", "6", "5", "4", "3"].any(func(d: String) -> bool: return d in c.loud):
				odd.append(voice + ": " + s)
	check(odd.is_empty(), "every recording plays, is as long as it says and can be heard %s" % (str(odd.slice(0, 5)) if odd else ""))
	check(size < MOST, "%.1f MB in all" % (size / 1e6))
	# the same words are the same recording, whoever is right
	var same := true
	for k: String in Truth.ALL:
		var q: Dictionary = Truth.ALL[k]
		for pair: Array in [q.again, q.then.slice(1) if q.has("then") else []]:
			for voice: String in out:
				var how := {}
				for t: String in pair:
					for s in Voices.split(t):
						if out[voice].has(s):
							how[out[voice][s]] = true
				same = same and how.size() <= 1
	check(same, "an honest answer and one that is not are read the same way")
	same = true
	var b := Border.new(3)
	var voices := {}
	for i in 9000:
		var g := Border.Group.new()
		g.id = i + 1
		g.kind = "family"
		g.looks = ["mother", "child", "worker"]
		g.skin = i % 6
		var before := [Voices.of(g, 0), Voices.of(g, 1), Voices.of(g, 2)]
		b.stories.of(b, g)
		if before != [Voices.of(g, 0), Voices.of(g, 1), Voices.of(g, 2)]:
			same = false
		for w: String in before:
			var t: Array = voices.get_or_add(w, [0, 0])
			t[0] += 1
			t[1] += int(g.story.lie)
	check(same, "somebody's voice is there before their story")
	var low := 1.0
	var high := 0.0
	for w: String in voices:
		low = minf(low, float(voices[w][1]) / voices[w][0])
		high = maxf(high, float(voices[w][1]) / voices[w][0])
	check(high - low < 0.06, "and no voice lies more often than another: %.0f to %.0f percent" % [low * 100, high * 100])
	print("BORDER ", "OK" if bad == 0 else "FAILED %d" % bad)
	quit(1 if bad else 0)


func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	bad += 0 if ok else 1
