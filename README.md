# Border Command

You run the border in three places at once: California, Texas and Florida.
People keep arriving, your agents handle them by your rules, and you can step in anywhere.

- `walk/`: the game, in Godot 4.8.
- `preview/`: an earlier ten-minute browser version of the command game (plain files, no build step).

## Set up

On Linux, `sh tools-src/setup.sh` fetches Godot, the export parts and the Node packages, and imports the project.
Claude Code cloud sessions run it by themselves.
`docs/DEPENDENCIES.md` lists everything the project uses, and what only works on the PC it is made on.

## In the browser

Play it at https://bordercommand.n8builds.dev, on a computer with a keyboard and a mouse.
It is the same project as the PC version.
Build it with `tools-src/web.sh`, start `python3 tools-src/web_serve.py`, and open `http://localhost:8060/`.
It needs WebGL 2 and a desktop graphics card, and has only been tried in Chrome on Windows.

Godot has one renderer for browsers, and it is simpler than the one on the PC.
So the browser version has no lit dust in the air, coarser shadows, smaller pictures and shorter plant distances (`World.simple()` marks each difference).
It opens Texas first and loads the other areas when you go there.
In a browser every call to the graphics card is expensive, so `web_calls.html` drops the ones that change nothing.
A kind of surface that is first drawn during play stops the game while its shader is prepared: show it once in `_warm()` or `_rehearse()` behind the loading screen, and keep one material of its kind.

The start screen is part of the web page (`tools-src/menu/`), so it is there before the game is.
Everything on it works while the game downloads: start, how to play, settings and credits.
Press start early and the first day begins by itself once everything is there.
On a line that proves fast in the first second the film and the music come at once.
Otherwise the music waits until the whole game is downloaded and the film until it stands by, so they never hold it up; until then there is a still.
The game stands by without drawing until then, and once it shows, the whole start screen is taken off the page.
`walk/front.gd` is the game's side of it, and the list at the top of `menu.js` says what the two tell each other.
A phone gets the title and a line saying that the game needs a computer, and downloads nothing big.
A page whose start arguments are not empty is a test and goes straight into the game; add `?menu` to the address to see the start screen anyway.

## The game

All three areas run all the time, whether you look at them or not.
One zoom goes from the national map, to an area from above, to your own eyes on the ground.
The people you see are the same in every view.

You set the rules for families, asylum claims, workers and visitors: let in, process, or turn back.
Agents check papers, patrol the fence, chase whoever goes around it and bring water, without being told.
You can give one agent or a whole area an order, talk to anyone in line, and decide for them yourself.
Whoever you point at lights up, with a line that says who it is and what you can do; that is always the person the next key press is for.
Whoever you talk to stops, turns to you and waits with their group until you are done.
In a family everyone answers for themselves, and you can ask a parent to let the child come a few steps aside.

What people tell you can be odd: a birthday that changes, a job that does not match the hands, two parents who tell the trip differently.
Some of them are not telling the truth, but more of them are nervous, tired or afraid, and both start with the same words.
Ask again, ask the other one, look at the papers, offer water or say that there is no hurry; pressing people makes them more nervous and proves nothing.
Looking away, long pauses and a shaking voice mean stress, never guilt, and nothing about how somebody looks says anything about it.
You hear later how it turned out, and holding an honest family for hours costs you as well.
Everything people say to you is spoken, and so are your own questions, in the voice of the chief you are.

You can also be one of the agents: the others carry on without them, and you can stop someone going around the fence yourself.
When something goes wrong the news shows up and asks you about it, at most four times a day in all.
Promising them a change is binding until seven the next morning: the answer says beforehand what it brings, what it costs and what breaking it costs, and the same promise again that day gives half.
News and reports wait as small flags at the right edge until you open them.
Public trust and Washington's trust move with what happens.

You can ask someone in line for their papers and hold them up next to the person: a card with a photo, and a permit or a letter.
Ask where they are going, who is waiting, how long and what for, and compare; click whatever looks wrong and ask about it.
Some oddities are honest mistakes, and those people have a paper that proves it; others are lies, with an excuse and no proof.
What is wrong is always on the papers or in the answers, never in how somebody looks or where they come from.
You then let them in, send them to processing, turn them back or detain them, and hear at once whether you were right, as far as anyone can know by then.
What you did not ask about stays open until the records office or the police call.
Judge eight people or more in a day and get nine of ten right, and careful work puts $30k more in the building fund; letting an honest person in counts exactly as much as spotting a false paper.
Agents check by the same rules when you are away, and miss some.

In San Diego and Florida some people come by sea, and agents and the Coast Guard bring them in; you can throw a line yourself.
When an adult and a child tell a story that does not quite add up, ask them on the beach, and ask the child alone with an agent beside them.
You then let them go on together, send them to processing, or keep the child with a care worker; the child is safe whatever you choose.
Their story is the one they told on the beach, so nobody asks them for a second set of papers at the gate.

There is trouble at the line now and then: someone cuts in, two men grapple, somebody films the agents, runs for the gate, will not move, or shoves an agent.
Some of it is nothing, and you only find out by looking closer or asking.
Leave it be, talk them down, grab and hold them, or use pepper spray or the taser; each has its own reach, odds and way of going wrong.
You carry seven things on your belt: your hands, handcuffs, pepper spray, a taser, a flashlight, water and a radio.
They work on any adult at any time, also on a reporter or your own agent, and without a reason that costs you: people back away, somebody films it, the news comes and trust falls.
An older person can be badly hurt, and an agent takes no orders from you for a while.
A parent with a child at their side sends the child aside first.
When you go there yourself your agents leave it to you for about twenty seconds, unless someone is getting hurt.
People tell you more than they tell an agent, and what you learn does something for the whole area when it ends well.
There are no guns, and no force can be used on a child, by you or by an agent.
Everything is on camera: too much force costs public trust and brings the news, and calling a real fight fine costs you too.
When you are not there the agents deal with it by the rule you set for them: words only, words first, or force first.

Someone you have stopped can be put in handcuffs, by you or by an agent, and you walk them to the area's jail yourself or hand them to an agent.
It has four cells, each costs $1k an hour while someone is in it, and after six hours people are released or handed over.
After an hour the case has been looked into: holding someone for nothing costs you trust and shows in the day's report.
You can let people out from above or by standing in front of the cells.
Children are never handcuffed, detained or jailed; when a parent is, a care worker stays with the child until the two are back together.

Before the first day, right after the start screen, you choose how hard it should be.
Normal is the default and leaves time to look after each area; Hard brings bigger groups, several areas that need you at once from day 3, and less money.

Some people arrive together: a morning shift, a ferry, a group that traveled through the night.
There is one such group on the first day and four on the last (five in hard mode), they grow through the week, and between them it is quieter.
Each day is planned the evening before, and the evening report says where the next day's groups are expected and about when.
Where a camera tower stands you also learn how many come, mostly who, and which way they take.
A strip along the top shows today's groups, the area's chief calls one hour before, and the ways they will come are lit on the ground.
Most go to the gate and some around it, about 1 in 5 by day and half at night.
Afterwards you hear how many were seen, stayed safe and were answered in time; when nearly all were, public trust goes up a little.
Nobody turned back or detained ever adds to that.

A building fund of its own, $60k at the start and $60k more every morning ($45k in hard mode, where everything also costs two fifths more), builds things and hires people, in each area on its own.
It buys nothing else, so building never takes money from the towns.
Press B over an area to see what there is, what it costs, and what a purchase does to tomorrow's fund.
A camera tower or a light mast goes on a marked spot, and where it stands matters: a tower only sees people going around the gate inside its circle.
Every area has spots of its own, and nothing sees through the containers in Miami or past the edge of the bluff in San Diego.
A tower has three levels: a camera, a long lens that sees farther, and night vision; before that it is nearly blind at night, except in the light of a mast.
Fog and dust shorten what every camera sees, the circle on the ground shrinks with them, and the panel says how far it sees now.
An extra gate lane shortens the line when an agent works it.
People you hire arrive with a name and take orders like the others.
Their pay comes out of your daily money, and they leave when there is none.
Everyone who gets past the fence costs you trust with the public and more with Washington.
Building takes a few hours, and you see the site and then the finished thing from above and on the ground.
What you bought stays until you take it down, for half of the price; a new career starts with nothing.
You are never paid for stopping people or for turning them back.

You can lose.
Each morning Washington pays you, more when it trusts you, and sends one order with a reward for keeping it and a cost for not, which grows with every day in a row you miss.
You hear the moment an order breaks, and what would still bring half the reward before the day is over.
You spend the money on your agents' pay, on shelter and medical help, and on hospitals and towns in each state.
Everyone who comes in adds to a state's rents and hospitals; money and quiet days take that off again, and hard-pressed towns cost you public trust.
Sheriff, police and hospital reports and the President's news come in as things happen, and some need a decision.
Washington, on the map or from the top bar, holds the order, the money and the towns.
The career ends if public trust or Washington's trust reaches zero, or if one state's towns are overwhelmed three evenings in a row.
If you last seven days, your term is over and you get a summary of how it went.

A day lasts twelve minutes at normal speed and starts at seven in the morning.
Around noon the heat makes people in line thirsty faster.
At night fewer people come to the gate, more of them try the fence, and agents see less far.

The weather changes over the day, in each place its own way, and comes and goes slowly.
Texas has clear days, heat and dust storms; California has morning sea fog and light rain; Florida has wind, and heavy rain with thunder.
You see it on the ground, from above and as small clouds, rain and dust on the national map, and you hear it.
It matters a little: heat makes people thirstier, dust and fog make runners harder to spot, and heavy rain slows the line.
One short line says so where you are, and the day starts with a forecast.
Lightning is only a soft glow in the clouds, at least seven seconds apart.
Each day ends with a report on what happened in every area and what your decisions led to.

| Where | Controls |
|---|---|
| First | 1 or Enter for Normal, 2 for Hard |
| Map | A and D choose an area and W goes in, or click an area or scroll in on it, click Washington DC for orders and money, click a card of Arrivals along the top to go where that group comes |
| Area | Tab puts you in the boots of the area's chief (Vega, Dalton or Reyes), scroll zooms (all the way in to stand there), WASD or the arrow keys move, middle-drag or right-drag looks around, click an agent to pick them, E to be them, 1-5 give orders, G opens or closes the gate, B builds and hires (then click a marked spot), T goes to the trouble, N opens the first flag or puts it away (on the map too), J shows the jail, Space pauses |
| On the ground | WASD or the arrow keys walk, Shift jogs, mouse looks, 1-7 or the wheel choose a tool from your belt and a click uses it, E talks, steps in, throws a line or hands over a blanket, while you talk 1-9 choose what to say or do, with papers in your hands or a family on the beach 1-3 decide and 4-8 ask, with papers 9 detains, click or Tab and Space mark, E asks about a mark and Esc gives them back, hold Q for the order wheel (or, looking at trouble, for what you can do about it, and looking at anyone else, for your belt), G gate, F flashlight (at night), Tab or, past the last tool, three more scrolls out while standing still to go back up |
| Driving (Texas) | E at the door of the patrol SUV gets in, W and S drive and back up, A and D steer, Space brakes, mouse looks, V switches between the driver's seat and the view from behind, F lights, E gets out once it stands still |
| Anywhere | M map, Esc menu (how to play, settings, credits, a new shift), F11 full screen, F3 frames per second and which graphics chip draws them |

`border.gd` is the simulation of the border, `sea.gd` the arrivals by sea, and `stakes.gd` holds the orders, money, towns, reports and endings; none of them knows anything about the screen.
`cars.gd` holds the rules for people who come by car (lanes, booths, secondary inspection, who waits for whom), and `traffic.gd` draws the cars.
`patrol.gd` holds the rules for the agency's own car, whoever drives it, and `drive.gd` puts you at the wheel.
`Cars.AT` lists the places that have car lanes; so far that is only Texas.
`shore.gd` shows the sea arrivals: boats, lines, how people swim, and the questions you can ask.
`mode.gd` is the one table for how hard the game is: a row for Normal and one for Hard, with every day's groups, what people who get past cost, and the money.
`waves.gd` plans the groups that arrive together, and `known()` is the one place to ask what is known about a group.
`strip.gd` shows them along the top and `routes.gd` lights the ways they come.
`newsroom.gd` decides when the news comes and keeps your promises, and `flags.gd` shows what waits for you.
`trouble.gd` holds the rules for trouble at the line, and `scenes.gd` its looks and controls.
`papers.gd` makes up papers and stories and knows what is wrong with them, and `papers_ui.gd` shows them.
`jail.gd` and `cells.gd` do the same for the jail; `Trouble.arrest()` is the one way to detain someone.
`meet.gd` knows who you point at, `stories.gd` what each person in a group knows and says, and `chat.gd` is the one way of talking to them, on the beach too.
`truth.gd` holds the odd stories, each in an honest and an untrue version, and what someone's nerves do to an answer.
`voices.gd` says out loud what people say in person: it knows who has which voice and puts the recorded sentences together.
`Stories.KIN` says which bodies look like one family; one family in ten does not, as often with real parents as with others.
`force.gd` holds what happens when you lay hands on someone, and `kit.gd` is the belt, the handcuffs and your hands.
`Group.seat` says where someone sits: `cars.gd` fills it for people in a car, so you can point at each of them, talk, ask them out and handcuff them.
Spray, the taser and a grab need them out of the car first.
`works.gd` holds everything money can build or hire: one table with levels, prices, ranges and what needs what, and one function for every price.
`Works.fund_add()` is the one way to pay extra into the building fund, and `sight.gd` knows what hides the ground from a camera.
`yard.gd` draws what was built and the circles around it, and `shop.gd` is the panel.
`weather.gd` decides the weather and what it does, with dice of its own, and `skies.gd` draws it and plays its sounds.
`pause.gd` is the menu under Esc, and `options.gd` keeps the settings: in the browser where the start screen keeps them too, on the PC in a file.
`quality.gd` sets how good the picture is.
`data/howto.json` holds the keys that the start screen and the pause menu show, so a new key goes there.
`data/credits.json` holds the credits that both show, so a new asset goes there and in the list below; `credits.gd` puts the licenses in full behind them.
`steps.gd` sounds your boots, clothes and breath and the feet of those near you, by the ground under them and what they are doing; `BOOTS`, `AGENT_BOOTS` and `SHOES` there pick who wears what.
`ambience.gd` plays each place's own sounds under everything: wind, insects, surf, the harbor, the people waiting, rain on a roof; the numbers at its top are the mix.
`folk.gd` puts bodies on it, `desk.gd` is the map and the view from above, `hud.gd` is what you see on the ground, `world.gd` builds one area, and `main.gd` moves between the views.

In Texas about eight in ten groups come by car.
They line up in two lanes, stop at a booth, hand their papers out of the window and drive on, park in secondary inspection or turn around.
Beside the lanes is a small line for people on foot, and some still walk through the desert, away from the gate.

California is the San Diego coast: the patrol road follows the fence down over the bluff to a beach, and the fence ends in the surf.
There is a second way down farther along the bluff.
You can wade in up to your thighs, and no deeper.
`shore` in `walk/data/ca/world.json` lists points on the waterline as `[u, v, up the beach u, up the beach v]`, and `open` says between which of them nothing stands in the way of a landing.
`World.LIMITS` holds how far you can walk, land and look in each area.

The scene is generated.
The scripts in `tools-src/` write everything under `walk/data`, `walk/models`, `walk/tex` and `walk/audio`:

| Script | Makes |
|---|---|
| `world.py` | Ground heights, plant positions and fence line, once per area (`ca`, `tx`, `fl`) |
| `build_site.py` (Blender) | Gatehouse, gate, tent, water stand, palms, ferry, harbor and the two extra skies |
| `surfaces.py` | Boot print, tire tread and cactus textures, and the sounds that are neither weather nor boots |
| `steps.py` | The boot and shoe sounds, their echo indoors, scuffs and gear: cut and leveled from public domain field recordings |
| `ambience.py` | The sounds of each place and hard breathing, from public domain recordings; the ferry's hum and the radio chatter from nothing |
| `weather_sounds.py` | Rain, wind and thunder |
| `get_people.py`, `people_tex.py`, `people.sh` | The people in `cast.json`: download, textures, bodies and movements |
| `card_shot.sh` | Pictures and tests on the Windows graphics card |
| `speed.mjs` | Times for every scene of the browser version, with `walk/measure.gd`: frames over 16.7 ms, long stops, draws, and shaders prepared too late |
| `voices.py` | What comes over the radio and from your agents, from `walk/data/lines.json`, with Kokoro |
| `voices_people.py` | Everything people say in person, one file per voice in `walk/data/voices`, with Kokoro; `voices_check.py` measures it |
| `pack_textures.py` | Game-size copies of the scanned textures |
| `plants.py` (Blender) | Near and far versions of the scanned plants and rocks |
| `build_props.py` (Blender) | Fence, watchtower, SUV, cacti, backpack, jugs, helicopter |
| `build_cars.py` (Blender) | The cars, near, middle and far, with their cabins, doors, license plates and reflection |
| `get_template.py` | The Windows and browser parts of Godot's export kit |
| `setup.sh` | A clean computer ready to build and test |
| `keys.mjs` | A test of the browser version with real keys and a mouse, with or without a graphics card |
| `keys_cars.mjs` | The same for people in cars and the patrol car, in four parts: `family`, `cuffs`, `taser`, `drive` |
| `web.sh` | The browser version: `web_slim.py` makes the pictures and voices smaller, `web_head.html` shortens the first load, `web_serve.py` serves it on this computer |
| `menu/build.py` | The start screen as one page, from the files beside it; `menu/preview.py` makes one with a pretend game, to look at anywhere |
| `film.sh`, `film_cut.sh` | The film behind the start screen: the moves in `film.txt`, recorded in the living game on the Windows graphics card, then cut together |
| `music.py` | The music, and its loop |
| `online.py` | The public site from the browser version: big files compressed and in pieces, for `wrangler deploy` (see `wrangler.jsonc`) |
| `shots.sh` | Screenshots without a graphics card or a window |

Godot and Blender live in `.tools/` and the downloaded scans in `assets-src/`; neither is in git.

After changing something people say in person, record what is new; sentences that are already in the work folder are kept:

1. Get `kokoro-v1.0.onnx` and `voices-v1.0.bin` from the [kokoro-onnx releases](https://github.com/thewh1teagle/kokoro-onnx/releases) into a folder.
2. Write the list: `godot --headless --path walk -s res://say_list.gd -- say.json`.
3. Speak it: `python tools-src/voices_people.py <that folder> walk say.json <work folder>`.
4. Measure it: `python tools-src/voices_check.py walk`.

Without the work folder of the earlier recordings, for example on another computer, put `--add` at the end of step 3.
It keeps every recording that is there and puts the new ones behind them.

The browser version gets the voices in the background while you play, so they never delay the start.

Checks:

- `tools-src/border_test.sh` tests the rules of the border.
- `godot --headless --path walk -s res://balance.gd -- <style> <first seed> <last seed>` plays whole careers in one style (`let_all_in`, `turn_all_back`, `orders`, `balanced`, `nothing`) to check the balance.
  `judge`, `rough` and `wave` are `balanced` with trouble in Texas handled in person: with care, with the taser, or by calling everything fine.
  `papers` and `hunch` are `balanced` with papers in Texas checked in person: asking about what is odd, or detaining for it at once.
  `change` only ever promises the news a change, and `press` does the same but stands by its rule when the tent is full.
  `builder`, `cameras` and `spender` are `balanced` and buy things: a sensible mix, only towers, or everyone there is to hire and then whatever the fund pays for; `careless` is `nothing` with the purchases of `builder`.
- `godot --headless --path walk -- --selftest` goes through every view and control.
- `BorderCommandWalk.exe -- --bench` prints the frame rate of every area, from above and on the ground; `--bench=ca` does one area.
  `--built=towerD3+mastC1` starts with things standing in Texas, by item, spot and level.
- `-- --smooth=fl,storm:1+wind:1` prints the middle and slowest frame times while walking and rising in one area, with its weather held still (`clear` for none).

## License

The code is under the MIT License (see `LICENSE`).
The concept art is not: `preview/map.jpg`, the portraits `preview/vega.jpg`, `preview/dalton.jpg`, `preview/reyes.jpg` and `preview/hayes.jpg`, and the copies of all five in `walk/tex/` are all rights reserved.
The font and the scans keep their own licenses, listed below.

## Credits

Ground, rust, rock and plant scans and the skies are from [Poly Haven](https://polyhaven.com) (CC0, public domain).
The B612 Mono font is under the SIL Open Font License (`walk/fonts/OFL.txt`), and so is Big Shoulders Display (`walk/fonts/OFL-BigShoulders.txt`).
The people and their movements are from the [Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox) library (MIT, `walk/models/people/LICENSE.md`), with the uniforms repainted.
The cars are based on "[Generic passenger car pack](https://sketchfab.com/3d-models/generic-passenger-car-pack-20f9af9b8a404d5cb022ac6fe87f21f5)" by [Comrade1280](https://sketchfab.com/comrade1280), licensed under [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/) (license checked 2026-12-23, file from the public Objaverse dataset).
Changes made: paint of any color with new materials and reflections, a driver's door that opens, a new cabin with seats, dashboard and steering wheel, new lamps, made-up license plates, cargo, dust and wear, and simpler versions for farther away.
The voices are generated with [Kokoro](https://huggingface.co/hexgrad/Kokoro-82M) (Apache 2.0).
The boots, scuffs and gear, and the sounds of the places, are public domain (CC0) field recordings from [Freesound](https://freesound.org), each listed with its author in `walk/audio/steps/CREDITS.md` and `walk/audio/beds/CREDITS.md`.
Everything else was made for this project, the music and the sounds of rain, wind and thunder too: they are made with code.
