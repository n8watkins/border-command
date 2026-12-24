# Before above, after below, and how much the pictures differ.
import os
import re
import subprocess
import sys
S = "/tmp/claude-1000/s/765598874429/scratchpad/speed/"
a, b, out = S + sys.argv[1] + "/", S + sys.argv[2] + "/", S + sys.argv[3] + "/"
os.makedirs(out, exist_ok=True)
for f in sorted(os.listdir(a)):
    if not os.path.exists(b + f):
        continue
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", a + f, "-i", b + f, "-filter_complex", "[0]scale=1280:-1,pad=iw:ih+6:0:0:red[x];[1]scale=1280:-1[y];[x][y]vstack", out + f], check=True)
    r = subprocess.run(["ffmpeg", "-i", a + f, "-i", b + f, "-filter_complex", "ssim", "-f", "null", "-"], capture_output=True, text=True).stderr
    def bright(p):
        t = subprocess.run(["ffmpeg", "-i", p, "-vf", "signalstats,metadata=print:key=lavfi.signalstats.YAVG", "-f", "null", "-"], capture_output=True, text=True).stderr
        return re.search(r"YAVG=([\d.]+)", t).group(1)
    print(f"{f:24} likeness {re.search(r'All:([0-9.]+)', r).group(1)}  brightness {bright(a + f)} -> {bright(b + f)}")
