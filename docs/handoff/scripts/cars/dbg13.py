D = "/tmp/claude-1000/s/765598874429/scratchpad/cars/"
import re, subprocess
W = "/home/natkins/worktrees/border-command-cars/walk/"
subprocess.run(["rsync", "-a", "--delete", W, D + "snap-dbg/"], check=True)
P = D + "snap-dbg/main.gd"
s = open(P).read()
a = s.index("\tbegin(Mode.FIRST)\n\t# orders by wheel and from above")
b = s.index("\tawait sheet.selftest(check, run)\n")
out = []
for i, l in enumerate(s[a:b].split("\n")):
    out.append(l)
    if re.match(r"\t(run\.call|check\.call|rise|land|use|begin|desk\.give)", l):
        out.append('\tprint("BEFORE %d")\n\tframe_t = Time.get_ticks_msec()\n\tawait get_tree().process_frame\n\tprint("FRAME %d ", Time.get_ticks_msec() - frame_t, " ms")' % (i, i))
s = s[:a] + "\tvar frame_t := 0\n" + "\n".join(out) + s[b:]
open(P, "w").write(s)
open(D + "dbg13.txt", "w").write("")
open(D + "dbg13.src", "w").write("\n".join("%d %s" % (i, l) for i, l in enumerate("\n".join(out).split("\n"))))
open(D + "dbg13.sh", "w").write('''G=/home/natkins/worktrees/border-command-cars/.tools/Godot_v4.8-stable_linux.x86_64
D=/tmp/claude-1000/s/765598874429/scratchpad/cars
stdbuf -oL $G --headless --path $D/snap-dbg -- --selftest > $D/dbg13.txt 2>&1 &
P=$!
n=0
until grep -q "4 shows you" $D/dbg13.txt || [ $n -gt 150 ]; do sleep 1; n=$((n + 1)); done
kill $P
grep "BEFORE\\|FRAME\\|SCRIPT\\|Parse" $D/dbg13.txt | tail -70 | paste -sd' '
tail -2 $D/dbg13.txt
''')
