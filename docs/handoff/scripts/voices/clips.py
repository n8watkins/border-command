"""The listening page: 12 clips as mp3 beside a self-contained index.html. Run with the venv python: clips.py"""
import hashlib, html, json, os, re, subprocess
import numpy as np
S = "/tmp/claude-1000/s/765598874429/scratchpad/talk/"
OUT = S + "voices_page/"
src = open(S + "new/voices_people.py").read()
ns = {}
exec(src[src.index("CAST = {"):src.index("TOP =")], ns)
say = json.load(open(S + "say.json"))
CLIPS = [
    ("You, as Chief Dalton in Texas", "calm", "dalton", "Hi there. I'm Chief Dalton. Take your time. Nobody is in a hurry."),
    ("You, as Chief Vega in California", "calm", "vega", "May I ask your child something, just over there? You can see us the whole time."),
    ("You, as Chief Reyes in Florida", "pressing", "reyes", "I need a straight answer. Now. Can you explain this?"),
    ("Mother", "nervous", "ana", "The third of November. No. Yes, November."),
    ("Mother", "upset", "ana", "I don't know! You ask and ask, I cannot think!"),
    ("Mother who starts in Spanish", "calm", "dora", "Buenos días. I speak a little English."),
    ("Girl", "nervous", "girl", "We came with my uncle. I'm not supposed to say the other thing."),
    ("Boy", "nervous", "boy", "My dad doesn't know where I am. Can I go to Mama now?"),
    ("Old man", "nervous", "fenn", "Over the bridge, like in 1987. No. 1978."),
    ("Father who starts in Spanish", "nervous", "marco", "Buenas tardes. I speak a little English. I lay bricks. Ten years now. They need me on Monday."),
    ("Young man", "upset", "puck", "I go home! I told you that I go home!"),
    ("Your agent", "after you tased them", "nova", "What was that for, Chief? I'm not taking orders from you today."),
]
def split(t):
    return re.split(r"(?<=[.!?]) (?=[A-Z0-9¿¡])", t)
os.makedirs(OUT, exist_ok=True)
rows = ""
for n, (who, mood, voice, text) in enumerate(CLIPS, 1):
    parts = []
    for s in split(text):
        assert s in say[voice], (voice, s)
        k = hashlib.sha1(repr((ns["CAST"][voice], ns["READ"][say[voice][s]], ns["LEVEL"], s)).encode()).hexdigest()[:16]
        parts += [np.load(S + f"spoken/{voice}/{k}.npy"), np.zeros(2400, "f4")]
    x = np.concatenate([np.zeros(1200, "f4")] + parts)
    name = f"{n:02d}-{voice}.mp3"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", "24000", "-ac", "1", "-i", "-", "-b:a", "64k", OUT + name], input=x.astype("<f4").tobytes(), check=True)
    rows += f'<li><div class="who"><b>{html.escape(who)}</b><span>{html.escape(mood)}</span></div><p>{html.escape(text)}</p><audio controls preload="none" src="{name}"></audio></li>\n'
    print(name, round(len(x) / 24000, 1), "s")
open(OUT + "index.html", "w").write(f'''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Border Command: voices</title>
<style>
:root {{ color-scheme: dark; }}
* {{ box-sizing: border-box; }}
body {{ margin: 0; background: #16120f; color: #f3ece1; font: 17px/1.5 system-ui, sans-serif; }}
main {{ max-width: 680px; margin: 0 auto; padding: 32px 20px 56px; }}
h1 {{ font-size: 28px; line-height: 1.2; margin: 0 0 8px; }}
.about {{ margin: 0 0 24px; color: #c9bfb0; }}
ol {{ list-style: none; margin: 0; padding: 0; }}
li {{ border-top: 1px solid #3a322b; padding: 18px 0; }}
.who {{ display: flex; flex-wrap: wrap; justify-content: space-between; gap: 2px 12px; }}
.who b {{ color: #f0b23c; }}
.who span {{ color: #c9bfb0; }}
li p {{ margin: 4px 0 12px; overflow-wrap: anywhere; }}
audio {{ display: block; width: 100%; height: 44px; }}
</style>
</head>
<body>
<main>
<h1>Border Command: 12 voice clips</h1>
<p class="about">People you meet, you as each chief, and one of your agents. How someone sounds never tells you whether it is true. In the game these play a little softer, from where the person stands.</p>
<ol>
{rows}</ol>
</main>
<script>
document.addEventListener("play", (e) => {{ for (const a of document.querySelectorAll("audio")) if (a !== e.target) a.pause(); }}, true);
</script>
</body>
</html>
''')
