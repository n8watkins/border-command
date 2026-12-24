f = "/home/natkins/worktrees/border-command-carsbase/walk/main.gd"
s = open(f).read()
for a, b in [
	('	for q in [["tx", "ground"], ', '	for q in [["tx", "queue"], ["tx", "queue above"], ["tx", "ground"], '),
	('		elif q[1] == "beach":', '''		elif q[1] == "queue":  # beside a full queue, all on foot here
			_hold_weather("tx", "clear")
			for g in sim.areas.tx.agents:
				g.order = "fence"
			var n := 0
			while sim.areas.tx.waiting() < 14 and n < 200:
				sim._arrive(sim.areas.tx)
				for i in 30:
					sim.tick(0.1)
				n += 1
			await _stand("tx", 6, 4, -35, -3)
		elif q[1] == "beach":'''),
]:
	assert s.count(a) == 1, a
	s = s.replace(a, b)
open(f, "w").write(s)
