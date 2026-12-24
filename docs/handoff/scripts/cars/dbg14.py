"""How long the first real frame takes after many steps without one, on both branches and with parts switched off."""
D = "/tmp/claude-1000/s/765598874429/scratchpad/cars/"
import subprocess
for v, W in (("cars", "/home/natkins/worktrees/border-command-cars/walk/"), ("main", "/home/natkins/worktrees/border-command-carsbase/walk/")):
    p = D + "snap-dbg" + v + "/"
    subprocess.run(["rsync", "-a", "--delete", W, p], check=True)
    s = open(p + "main.gd").read()
    k = '\t\tawait enter("tx")\n\t\trun.call(40)\n\t\tawait meet.selftest(check, run)\n'
    assert k in s
    s = s.replace(k, '''		await enter("tx")
		run.call(40)
		land(Vector2(-7.5, 3))
		for n: int in [300, 600, 1200, 2400]:
			var t0 := Time.get_ticks_msec()
			run.call(n)
			var t1 := Time.get_ticks_msec()
			await get_tree().process_frame
			var t2 := Time.get_ticks_msec()
			await get_tree().process_frame
			print("STEPS %d took %d ms, then a frame of %d ms, objects %d nodes %d" % [n, t1 - t0, t2 - t1, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		get_tree().quit()
		return
		await meet.selftest(check, run)
''')
    s = s.replace("\t\ttraffic.sync(dt)", '\t\tif OS.get_environment("CUT") != "traffic":\n\t\t\ttraffic.sync(dt)')
    s = s.replace("\t\tsteps.tick(dt)", '\t\tif OS.get_environment("CUT") != "steps":\n\t\t\tsteps.tick(dt)')
    open(p + "main.gd", "w").write(s)
open(D + "dbg14.sh", "w").write('''G=/home/natkins/worktrees/border-command-cars/.tools/Godot_v4.8-stable_linux.x86_64
D=/tmp/claude-1000/s/765598874429/scratchpad/cars
for q in main:none cars:none cars:traffic; do
  echo "== $q"
  CUT=${q#*:} timeout 170 stdbuf -oL $G --headless --path $D/snap-dbg${q%%:*} -- --selftest=people 2>&1 | grep "STEPS\\|SCRIPT\\|Parse"
done
''')
