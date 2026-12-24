# Thirty situations for San Diego

Written 2026-12-24 for the lane `situations` in `docs/PLAN.md`.
This is a draft for the owner to read and mark up.
Nothing here is connected to the game, and nothing is recorded until the voices are chosen.

1. [What a situation looks like](#what-a-situation-looks-like)
2. [All thirty at a glance](#all-thirty-at-a-glance)
3. [Which shift gets what](#which-shift-gets-what)
4. The situations: [the crossing](#the-crossing), [protesters](#protesters), [road, beach and hills](#road-beach-and-hills), [the taco truck](#the-taco-truck), [the station](#the-station)
5. [The opening: getting hired](#the-opening-getting-hired)
6. [Seven briefings by Chief Vega](#seven-briefings-by-chief-vega)
7. [The fifteen stories of pull request 32](#the-fifteen-stories-of-pull-request-32)

## What a situation looks like

Each one is a dictionary with the eight names from the plan: `id`, `where`, `when`, `who`, `see`, `truth`, `answers`, `later`.
The plan does not say what is inside them, so this is the proposal, and all thirty keep to it.

| Name | What is in it |
|---|---|
| `id` | One word, never used twice |
| `where` | One or more of `station`, `crossing`, `bluff`, `beach`, `hills`, `tacos` |
| `when.time`, `when.shifts` | `morning`, `evening` or `night`, and the shifts of the first chapter it may come in |
| `when.start` | `radio`: somebody calls you. `comes`: somebody walks up to you. `seen`: it happens where you can notice it |
| `when.say` | The call, the first words, or what you notice |
| `when.waits` | Seconds until it goes on without you |
| `when.busy`, `when.tense` | 0 to 1: how much it adds to each while it runs |
| `when.big` | It can be the big moment of a shift |
| `when.weather` | Only in this weather, when it is there |
| `who` | Everybody in it: `id`, who they `are`, `age`, what they `want`, and who they care `for` |
| `see` | What you notice before you ask anything. It is the same whatever the truth is |
| `truth.ways` | What may really be going on. `odds` add up to 1, and the dice fall once, before anybody arrives |
| `truth.find` | What you can `do` to find out, and what you learn, for each way or for `any` |
| `answers` | What you can do about it: `id`, `do`, what Eddie `say`s, `why` it can be defended, `min` it takes, and `then` |
| `then` | What happens, for each way or for `any` where the way has no line of its own. `is` is told, the rest is counted |
| `later` | What comes back: `when`, `after` which answers, only `if` it was that way, and what it `is` |

- Whatever would come back after shift 7 is told in the ending, or not at all.
- `min` is minutes on the clock of the shift, not of the player.
- `then` counts `partners`, `locals`, `line`, `protesters`, `news` and `rest` in steps from -2 to 2, and `money` in dollars.
- `trouble` is what a deed is worth **if** somebody saw it, filmed it, reported it or you admit it.
  Whether that happened is for `record` to decide.
- `later.when` is `soon` (the same shift), `home` (that evening), `next` (the next shift), `days` (two or three shifts on) or `hearing` (shift 7).
- `nothing` is in every situation.
  It is also what happens when you never come: the call runs out, and the thing goes on by itself.
- An empty `why` means that nobody could defend it.
  It is there because the player will try it.
- The tools on the belt keep working as always; an answer is only what was written out in full.
  What the taser does near a child is in the design, and no situation makes an exception.

The rules they keep:

- What gives something away is what people say or carry.
  It is never nerves, a face, a voice, clothes, a language or a country.
  `hiker` is about an illness and not about a lie, so there the signs of heat stroke do count.
- In most situations with a hidden side the harmless one is at least as likely as the other.
- No answer earns money for stopping somebody or for turning somebody back.
  The only money offered to Eddie is two bribes in friendly wrapping, in `fans` and `friend`.
- Children are only ever talked to, and a child is always safe in the end.
- The jokes are on forms, the station, the news, politicians, both kinds of protesters and Eddie.
  People who are crossing may be funny; nobody is funny because they are crossing.

## All thirty at a glance

| | Situation | `id` | Where | Shifts | What may be behind it |
|---|---|---|---|---|---|
| 1 | [Forty mangoes](#forty-mangoes) | `mangoes` | crossing | 1 | `wedding` 70%, `stand` 30% |
| 2 | [The school song](#the-school-song) | `song` | crossing | 1, 2, 4, 5 | `born` 70%, `believes` 30% |
| 3 | [The loose panel](#the-loose-panel) | `panel` | crossing | 2, 5 | `wreck` 50%, `knows` 25%, `used` 25% |
| 4 | [The last sticker](#the-last-sticker) | `sticker` | crossing | 1, 4 | Nothing hidden |
| 5 | [He knows his rights](#he-knows-his-rights) (big) | `rights` | crossing | 2, 4, 5 | `right` 75%, `papers` 25% |
| 6 | [A pirate called Captain](#a-pirate-called-captain) | `captain` | crossing, beach | 2, 4, 5 | `true` 65%, `untrue` 35% |
| 7 | [Please do not open the tin](#please-do-not-open-the-tin) | `tin` | crossing | 1, 2, 4, 5 | `true` 65%, `untrue` 35% |
| 8 | [Thirty keys](#thirty-keys) | `keys` | crossing | 1, 4 | `true` 65%, `untrue` 35% |
| 9 | [They say hello](#they-say-hello) | `hello` | crossing | 2, 4, 5 | `true` 65%, `untrue` 35% |
| 10 | [The man with the numbers](#the-man-with-the-numbers) | `numbers` | crossing | 2, 4, 5 | `fair` 60%, `sells` 40% |
| 11 | [Hello, Dee](#hello-dee) | `dee` | crossing | 1, 2, 4, 5 | `secret` 50%, `told` 50% |
| 12 | [The bottle](#the-bottle) (big) | `bottle` | crossing | 2, 4 | `wes` 40%, `hank` 25%, `across` 35% |
| 13 | [One second later](#one-second-later) (big) | `fight` | crossing | 1 | `dale` 40%, `owen` 40%, `both` 20% |
| 14 | [People who love you](#people-who-love-you) | `fans` | crossing, tacos | 2, 4, 5 | `kind` 70%, `ad` 30% |
| 15 | [One toilet](#one-toilet) | `toilet` | crossing | 1, 2, 4, 5 | Nothing hidden |
| 16 | [Number eleven](#number-eleven) | `cow` | hills | 3, 6 | `cow` 85%, `person` 15% |
| 17 | [Glad to be found](#glad-to-be-found) (big) | `found` | bluff, hills | 3, 6 | `alone` 70%, `behind` 30% |
| 18 | [He insists that he is fine](#he-insists-that-he-is-fine) | `hiker` | hills, bluff | 2, 4, 5 | `ill` 75%, `well` 25% |
| 19 | [High surf](#high-surf) (big) | `boat` | beach | 6 | `one` 60%, `two` 40% |
| 20 | [Somebody else's drone](#somebody-elses-drone) | `scout` | bluff, hills | 3, 5, 6 | `scout` 45%, `birds` 35%, `bored` 20% |
| 21 | [The man with the shovel](#the-man-with-the-shovel) | `shovel` | beach | 3, 6 | `dog` 65%, `bags` 35% |
| 22 | [Twelve jugs of water](#twelve-jugs-of-water) | `jugs` | hills | 2, 3, 4, 5, 6 | `plain` 75%, `marked` 25% |
| 23 | [Noise in the shed](#noise-in-the-shed) | `soup` | bluff | 2, 3, 5, 6 | `guest` 60%, `hurt` 40% |
| 24 | [Off the record](#off-the-record) | `offrecord` | tacos | 2, 3, 4, 5, 6 | `fishing` 50%, `warns` 50% |
| 25 | [Something Bell forgot](#something-bell-forgot) | `forgot` | station | 2, 3, 4, 5, 6 | `slip` 70%, `hides` 30% |
| 26 | [A photo with somebody real](#a-photo-with-somebody-real) | `photoop` | station, crossing | 4 | `show` 65%, `asks` 35% |
| 27 | [The printer](#the-printer) | `printer` | station | 2, 3, 5, 6 | `jam` 50%, `queue` 50% |
| 28 | [Just this once](#just-this-once) (big) | `friend` | crossing | 5 | `shame` 45%, `goods` 35%, `favor` 20% |
| 29 | [Biscuit ate the evidence](#biscuit-ate-the-evidence) | `ham` | station | 2, 3, 4, 5, 6 | `dog` 80%, `ortiz` 20% |
| 30 | [Waiting for Mama](#waiting-for-mama) | `cards` | station | 1, 2, 3, 4, 5, 6 | `soon` 80%, `clinic` 20% |

## Which shift gets what

The director picks from what fits; these have to happen for the story to work.

| Shift | Has to happen | Big moment |
|---|---|---|
| 1, morning | `mangoes` | `fight` |
| 2, evening | `panel` | `bottle`, with yesterday still in the air |
| 3, night | `cow` | `found`, or whatever the night game brings |
| 4, morning | `photoop` | `rights`, because everybody has seen the video and everybody films |
| 5, evening | `friend` | `friend` |
| 6, night | `boat` | `boat` |
| 7, morning | none, the hearing is the shift | the hearing |

`rights`, `friend` and `found` are quiet for a big moment.
They are big because of what was before them, so the director should clear the way and let nothing else start beside them.

What there is to choose from:

| Shift | Situations | |
|---|---|---|
| 1, morning | `mangoes`, `song`, `sticker`, `tin`, `keys`, `dee`, `fight`, `toilet`, `cards` | 9 |
| 2, evening | `song`, `panel`, `rights`, `captain`, `tin`, `hello`, `numbers`, `dee`, `bottle`, `fans`, `toilet`, `hiker`, `jugs`, `soup`, `offrecord`, `forgot`, `printer`, `ham`, `cards` | 19 |
| 3, night | `cow`, `found`, `scout`, `shovel`, `jugs`, `soup`, `offrecord`, `forgot`, `printer`, `ham`, `cards` | 11 |
| 4, morning | `song`, `sticker`, `rights`, `captain`, `tin`, `keys`, `hello`, `numbers`, `dee`, `bottle`, `fans`, `toilet`, `hiker`, `jugs`, `offrecord`, `forgot`, `photoop`, `ham`, `cards` | 19 |
| 5, evening | `song`, `panel`, `rights`, `captain`, `tin`, `hello`, `numbers`, `dee`, `fans`, `toilet`, `hiker`, `scout`, `jugs`, `soup`, `offrecord`, `forgot`, `printer`, `friend`, `ham`, `cards` | 20 |
| 6, night | `cow`, `found`, `boat`, `scout`, `shovel`, `jugs`, `soup`, `offrecord`, `forgot`, `printer`, `ham`, `cards` | 12 |

## The crossing

### Forty mangoes

```json
{
  "id": "mangoes",
  "where": ["crossing"],
  "when": {"time": ["morning"], "shifts": [1], "start": "comes", "say": "Good morning, young man. Before you say anything, let me introduce you to my mangoes.", "waits": 120, "busy": 0.3, "tense": 0.1, "big": false},
  "who": [
    {"id": "ines", "are": "Ines Duarte, a grandmother with a cart", "age": 74, "want": "to arrive with all forty", "for": "her granddaughter Sol, who gets married on Saturday"},
    {"id": "back", "are": "the man behind her, on his way to work", "age": 41, "want": "to be on time once this week", "for": "his boss, unfortunately"}
  ],
  "see": ["Forty mangoes, each one wrapped in newspaper.", "A list with forty names on it.", "The sign next to her: NO FRESH FRUIT. It has a picture of a mango."],
  "truth": {
    "ways": {
      "wedding": {"odds": 0.7, "is": "One mango for every guest. Her late husband did the same at their own wedding."},
      "stand": {"odds": 0.3, "is": "She sells them after church, two dollars each. The roof leaks, and she would rather tell you about a wedding than about a roof."}
    },
    "find": [
      {"do": "Ask about the list", "wedding": "Table one, table two. The groom's uncle sits alone, and he knows why.", "stand": "These are the ones who pay. This one says he will pay."},
      {"do": "Ask why they cannot come in", "any": "Ortiz: One fly in one mango, and a farmer up the road loses his trees. It is the only sign here I believe in."}
    ]
  },
  "answers": [
    {"id": "bin", "do": "Take all forty and fill in the form", "say": "I'm sorry, ma'am. All of them.", "why": "The rule is there for a reason, and it is the same for everybody.", "min": 14, "then": {"any": {"is": "The form wants the weight of each mango. She says goodbye to them one by one. You are on number eleven when the line starts to hum.", "line": -1, "rest": -1}}},
    {"id": "eat", "do": "They cannot come in, but they can be eaten here", "say": "Ma'am, is there any rule against breakfast?", "why": "No fruit crosses, none is wasted, and the peels go into the sealed bin.", "min": 9, "then": {"any": {"is": "She cuts, you hand out. Eighty people eat mango at half past eight in the morning, and for nine minutes nobody is in a hurry. Every form that day is sticky.", "line": 2, "partners": 1}}},
    {"id": "one", "do": "Let her keep one, in her handbag", "say": "I counted thirty-nine. I was never good at math.", "why": "", "min": 12, "then": {"any": {"is": "She pats your cheek. Ortiz studies the sky.", "line": 1, "trouble": 1}}},
    {"id": "nothing", "do": "Leave it to Ortiz", "why": "It is your first hour, and Ortiz has done this a hundred times.", "min": 10, "then": {"any": {"is": "Ortiz takes the mangoes and gets the whole speech, with the part about his own grandmother. He does not look at you for a while.", "partners": -1}}}
  ],
  "later": [
    {"when": "soon", "after": ["eat"], "is": "Vega holds up a report with a yellow thumbprint on it. \"Is this evidence, or is this lunch?\""},
    {"when": "days", "after": ["bin", "nothing"], "is": "Ines is back, with forty-one empty hands, as she puts it, and a jar of mango jam. Jam is allowed. She has read the whole list."},
    {"when": "days", "after": ["one"], "is": "The inspector for plants asks the station about a mango that was seen on a wedding photo or at a church. Your lane, your morning."},
    {"when": "hearing", "after": ["eat", "bin"], "is": "Ines comes to speak about you. She was asked for two minutes and has brought notes for twenty."}
  ]
}
```

### The school song

```json
{
  "id": "song",
  "where": ["crossing"],
  "when": {"time": ["morning", "evening"], "shifts": [1, 2, 4, 5], "start": "comes", "say": "Okay. So. I'm a citizen, I live eleven minutes from here, and my passport is on the kitchen table.", "waits": 150, "busy": 0.3, "tense": 0.1, "big": false},
  "who": [
    {"id": "walt", "are": "Walt Brandvold, a piano tuner", "age": 52, "want": "to go home", "for": "his sister Joanne, who has a key to his house and opinions about it"}
  ],
  "see": ["A library card, a loyalty card for a car wash, and a tuning fork.", "No passport.", "He offers to sing."],
  "truth": {
    "ways": {
      "born": {"odds": 0.7, "is": "He was born here, went to school here and forgot his passport here."},
      "believes": {"odds": 0.3, "is": "He grew up here from the age of two and has always thought that he was born here. His parents never found the right moment to tell him."}
    },
    "find": [
      {"do": "Let him sing", "any": "All three verses of the Point Mesa High song, with the second voice. Ortiz went to the same school, and stands up straight without wanting to."},
      {"do": "Ask which hospital he was born in", "born": "Mercy. There was a power cut. My mother tells it every Christmas.", "believes": "You know, I always meant to ask."},
      {"do": "Call the records office", "born": "They have him, and the power cut.", "believes": "They have his school, his taxes and his dentist. They do not have his birth."}
    ]
  },
  "answers": [
    {"id": "check", "do": "Sit him down and make the calls", "say": "I believe you. Now I need a piece of paper that believes you too.", "why": "It takes half an hour, and then it is settled for good.", "min": 25, "then": {"born": {"is": "The office finds him. He tunes the station's piano while he waits. Nobody knew that the station had a piano.", "locals": 1, "line": -1}, "believes": {"is": "There is no birth certificate. You are the one who tells him, at fifty-two. You find him a chair, a lawyer's number and his sister, in that order.", "locals": 1, "rest": -1}}},
    {"id": "sing", "do": "Let him in on the song", "say": "Nobody learns the third verse unless they had to.", "why": "He has lived here all his life, and everything he says fits.", "min": 5, "then": {"born": {"is": "He walks home, whistling.", "locals": 1, "trouble": 1}, "believes": {"is": "He walks home, whistling. You have written \"song\" in the box for documents.", "locals": 1, "trouble": 1}}},
    {"id": "back", "do": "Send him away until he has it", "say": "Come back with the passport, sir.", "why": "", "min": 3, "then": {"any": {"is": "\"It's on that side,\" he says, and points at eleven minutes of road that he may not walk down. He sits on the curb and plays one note on the fork.", "locals": -1, "trouble": 1}}},
    {"id": "nothing", "do": "Give him the bench; his sister is on her way", "why": "The proof is coming by itself, and eighty people are waiting.", "min": 1, "then": {"born": {"is": "Joanne brings the passport after two hours, and tells everybody in line where it was.", "locals": 0}, "believes": {"is": "Joanne brings a shoebox. Everything is in it except the one paper. The two of them look through it twice, on your bench.", "locals": -1}}}
  ],
  "later": [
    {"when": "next", "after": ["check"], "if": "born", "is": "The piano is in tune. Bell plays it before the briefing, badly and proudly."},
    {"when": "days", "after": ["sing"], "is": "Somebody from the office asks about the word \"song\" on a form. You can tell it straight."},
    {"when": "next", "after": ["back"], "is": "Joanne has written to the paper. The headline is MAN, 52, NOT ALLOWED TO GO AND GET HIS PASSPORT, and every word of it is right."},
    {"when": "hearing", "after": ["check", "nothing"], "if": "believes", "is": "Walt has a lawyer, and a date of his own, two doors down. He nods to you in the corridor. If you were decent to him, he holds the door."}
  ]
}
```

### The loose panel

```json
{
  "id": "panel",
  "where": ["crossing"],
  "when": {"time": ["evening"], "shifts": [2, 5], "start": "seen", "say": "The driver's door rattles when he stops. The panel inside is held on by one screw and a sock.", "waits": 90, "busy": 0.3, "tense": 0.3, "big": false},
  "who": [
    {"id": "curt", "are": "Curt Malloy, a driver in a station wagon", "age": 38, "want": "to get home before the engine cools down, because then it will not start again", "for": "his son, who has a recital at seven"}
  ],
  "see": ["The panel in the door is loose.", "Three warning lights are on, and a sticker is over the fourth.", "A receipt from a garage lies on the seat, from today."],
  "truth": {
    "ways": {
      "wreck": {"odds": 0.5, "is": "The car is a wreck. Behind the panel there is a sandwich from another year."},
      "knows": {"odds": 0.25, "is": "There are packages in the door, and he is paid to drive them."},
      "used": {"odds": 0.25, "is": "There are packages in the door, and he has no idea. The garage was very cheap, and very quick to offer."}
    },
    "find": [
      {"do": "Ask what was repaired", "wreck": "The brakes. The door is next month's problem.", "knows": "Nothing. I mean, the usual.", "used": "The radiator. Forty dollars, can you believe it? They even washed it."},
      {"do": "Compare it with the receipt", "wreck": "Brakes, two hundred and ten dollars. PAY FIRST is written across it.", "knows": "An oil change, with no price on it.", "used": "Radiator, forty dollars. One line lower: door, no charge."},
      {"do": "Ask him to roll the window down", "wreck": "It drops into the door with a bang. He has been waiting for that.", "knows": "\"It doesn't go down. Never has.\" The switch is new.", "used": "It stops halfway. \"That's new,\" he says. \"That worked this morning.\""}
    ]
  },
  "answers": [
    {"id": "open", "do": "Have the door opened, over at the side", "say": "Sir, let's save that sock some work.", "why": "Three things do not fit together, and it is ten minutes with a screwdriver.", "min": 18, "then": {"wreck": {"is": "One sandwich. You put the panel back with four screws, and it is now the best part of the car.", "locals": 1, "line": -1}, "knows": {"is": "Nine packages. He asks if he can call his son first. You hold the phone for him.", "rest": -1}, "used": {"is": "Nine packages. He sits down on the ground and says the name of the garage three times. You write it down the first time.", "locals": 1, "rest": -1}}},
    {"id": "dog", "do": "Ask Ortiz to walk Biscuit around it", "say": "Mind if a colleague has a look? He's shorter than me.", "why": "It is quick, and nobody has to take a door apart for a hunch.", "min": 8, "then": {"wreck": {"is": "Biscuit sits down at the door at once. It is the sandwich. Everybody agrees never to speak of it.", "partners": 1}, "knows": {"is": "Biscuit sits down at the door and looks at you, not at the driver.", "partners": 1}, "used": {"is": "Biscuit sits down at the door. \"What does that mean?\" asks Curt. \"Is he tired?\"", "partners": 1}}},
    {"id": "note", "do": "Let him go on, and write down what did not fit", "say": "Drive safely. And see somebody about that door.", "why": "A loose panel is not a crime, and the note lets others look into the garage.", "min": 4, "then": {"any": {"is": "He makes it to the recital. Your note goes into the tray, under the other notes.", "line": 1}}},
    {"id": "nothing", "do": "Say nothing about the door", "why": "Half the cars in this lane have something hanging off them, and you cannot take them all apart.", "min": 1, "then": {"any": {"is": "The wagon rattles off into the evening. You hear it for a long time.", "line": 1}}}
  ],
  "later": [
    {"when": "next", "after": ["note", "nothing"], "if": "wreck", "is": "The same car, with a new sock. \"He played the triangle,\" says Curt. \"Nailed it.\""},
    {"when": "next", "after": ["dog"], "if": "wreck", "is": "Biscuit sits down at every station wagon now. It costs an hour, and one more sandwich turns up."},
    {"when": "next", "after": ["dog", "open"], "if": "used", "is": "The police were at the garage before it opened. Curt gets his forty dollars back, in an evidence bag."},
    {"when": "days", "after": ["note"], "if": "used", "is": "Your note was the third one about that garage. It is closed now, and Curt was asked as a witness."},
    {"when": "days", "after": ["nothing"], "if": "used", "is": "The packages were found two towns on, and Curt spent a night explaining a door. He remembers that you looked at it and said nothing."},
    {"when": "days", "after": ["note", "nothing"], "if": "knows", "is": "The wagon turns up in a police report. They ask who was in the lane that evening. With a note you have an answer."},
    {"when": "hearing", "after": ["open"], "if": "used", "is": "Curt tells the room that you believed him while his own car was speaking against him."}
  ]
}
```

### The last sticker

```json
{
  "id": "sticker",
  "where": ["crossing"],
  "when": {"time": ["morning"], "shifts": [1, 4], "start": "comes", "say": "Are you the sticker man?", "waits": 60, "busy": 0.2, "tense": 0.1, "big": false},
  "who": [
    {"id": "milo", "are": "Milo, a boy with a dinosaur backpack", "age": 6, "want": "a sticker like the one his sister got on Tuesday", "for": "his sister, who will not stop talking about Tuesday"},
    {"id": "dad", "are": "his father, with two bags and one free finger", "age": 35, "want": "his son to walk on", "for": "Milo"},
    {"id": "line", "are": "eighty people", "age": 40, "want": "you to look at the next one of them", "for": "each other, on a good day"}
  ],
  "see": ["The roll of junior officer stickers has one sticker left.", "Eleven more children stand in the line behind him.", "They have all seen the roll."],
  "truth": {
    "ways": {"so": {"odds": 1, "is": "It is about a sticker. New ones have to be ordered with a form, and the form is out of print."}},
    "find": [{"do": "Go down on one knee and ask what happened on Tuesday", "so": "She got a star. She says it's because she's older. She's only older by one year!"}]
  },
  "answers": [
    {"id": "give", "do": "Give him the last one", "say": "By the power vested in me. Hold still.", "why": "He asked first and he asked nicely, and it takes ten seconds.", "min": 1, "then": {"so": {"is": "Milo walks through the gate as an officer. Eleven children now know exactly what they want.", "line": 0}}},
    {"id": "draw", "do": "Draw badges for all of them, on the back of old forms", "say": "Line up, recruits. By height, or by dinosaur.", "why": "Twelve calm children make eighty calm people.", "min": 8, "then": {"so": {"is": "You draw like somebody in a moving car. It does not matter. The whole line leans over to see whose star is worst.", "line": 1, "rest": 1}}},
    {"id": "job", "do": "Give him a job until the new ones come", "say": "No stickers, but I'm short one man. Can you count hats?", "why": "Nobody is left out, and the line keeps moving.", "min": 2, "then": {"so": {"is": "There are fourteen hats. He reports it to you, to Ortiz and to a man who is wearing one.", "line": 1}}},
    {"id": "nothing", "do": "Keep stamping", "why": "Eighty people are standing in the sun, and a sticker is a sticker.", "min": 0, "then": {"so": {"is": "\"He's busy, Milo,\" says his father, and it is true. The line moves two people faster.", "line": 0}}}
  ],
  "later": [
    {"when": "soon", "after": ["give"], "is": "A small delegation is waiting at your booth. They have chosen a speaker."},
    {"when": "next", "after": ["draw"], "is": "One of your drawings hangs in the break room. Bell has corrected the number of points on the star."},
    {"when": "days", "after": ["job"], "is": "Milo comes through again and reports nineteen hats. He has been working on his own time."},
    {"when": "days", "after": ["nothing"], "is": "Milo comes through again. He has a sticker from the dentist, and shows it to Ortiz, not to you."}
  ]
}
```

### He knows his rights

```json
{
  "id": "rights",
  "where": ["crossing"],
  "when": {"time": ["morning", "evening"], "shifts": [2, 4, 5], "start": "seen", "say": "A man with a phone on a stick has been filming you for ten minutes. He is also explaining you.", "waits": 180, "busy": 0.2, "tense": 0.3, "big": true},
  "who": [
    {"id": "theo", "are": "Theo Lindgren, who runs a channel called Know Your Curb", "age": 27, "want": "you to do something wrong, or at least something", "for": "his four hundred subscribers, by name"}
  ],
  "see": ["He stands on the public sidewalk, one shoe length behind the painted line.", "He has the law printed out, with colored tabs.", "The phone points at your booth."],
  "truth": {
    "ways": {
      "right": {"odds": 0.75, "is": "He may film here, he knows it, and everything he says about it is correct."},
      "papers": {"odds": 0.25, "is": "He may film here. But from that spot the picture also shows the passport of everybody at your window, and he has not noticed."}
    },
    "find": [
      {"do": "Ask if you can see the picture", "right": "Your booth, your elbow, and a lot of sidewalk.", "papers": "Your booth, and a stranger's name and date of birth, sharp enough to read."},
      {"do": "Ask what the third tab is about", "any": "You. Section three is what you may not do. It is quite long."}
    ]
  },
  "answers": [
    {"id": "name", "do": "Tell him your name and number, and go on working", "say": "Marsh, like the swamp. The number's on the shirt. Anything else for section three?", "why": "He is allowed to ask, and you have nothing to hide.", "min": 2, "then": {"any": {"is": "He was ready for everything but that. He films you for another hour. It is the most boring video on his channel, and the most watched.", "news": 1, "protesters": 1}}},
    {"id": "move", "do": "Ask him to stand two steps to the left, and say why", "say": "You can film me all day. From there you just don't get their papers.", "why": "He keeps his rights, and the people at the window keep theirs.", "min": 3, "then": {"right": {"is": "He looks at his screen. \"There are no papers on it,\" he says, for the record. He is right again. He moves anyway, one step.", "news": 0}, "papers": {"is": "He looks at his screen and goes quiet. Then he deletes ten minutes and films the deleting.", "line": 1, "news": 1, "protesters": 1}}},
    {"id": "stop", "do": "Make him stop", "say": "Put the phone down.", "why": "", "min": 6, "then": {"any": {"is": "\"Thank you,\" he says, and means it. This is what he came for.", "news": -2, "protesters": -1, "trouble": 2}}},
    {"id": "nothing", "do": "Do your job and let him film", "why": "He is breaking no rule, and neither are you.", "min": 0, "then": {"right": {"is": "He tells his viewers that you are ignoring him, which is your right. He explains that one too.", "news": 0}, "papers": {"is": "The video goes up. A woman from the line finds her passport number in it before he does.", "line": -1}}}
  ],
  "later": [
    {"when": "home", "after": ["stop"], "is": "Dee sends you the link. Under it she has written only your full name."},
    {"when": "next", "after": ["name", "move"], "is": "Theo has made a video about good examples. You are number four. Number three is a mailbox."},
    {"when": "days", "after": ["nothing"], "if": "papers", "is": "The woman wants to know why nobody at the window said anything. It is a fair question."},
    {"when": "hearing", "after": ["name", "move", "stop"], "is": "Theo is there, with the full recording and with tabs. Whatever you did, he has it from the beginning."}
  ]
}
```

### A pirate called Captain

From `captain` in pull request 32, where the full questions and answers are.

```json
{
  "id": "captain",
  "where": ["crossing", "beach"],
  "when": {"time": ["morning", "evening"], "shifts": [2, 4, 5], "start": "comes", "say": "The mother says it is just the two of them. The child says: \"With Mama and Captain.\"", "waits": 120, "busy": 0.2, "tense": 0.3, "big": false},
  "who": [
    {"id": "nadia", "are": "Nadia, the mother", "age": 33, "want": "to get through this without a scene", "for": "her child"},
    {"id": "bo", "are": "Bo, her child", "age": 7, "want": "everybody to be nice to Captain", "for": "Captain"}
  ],
  "see": ["Two tickets and two bags.", "The child holds the hand of nobody, or holds a hand out behind the mother's back.", "The mother says: Nobody came with us."],
  "truth": {
    "ways": {
      "true": {"odds": 0.65, "is": "Captain is a pirate. He is invisible, he is scared of buses, and he has been with the family for three years."},
      "untrue": {"odds": 0.35, "is": "Captain is a driver. He took the mother's phone to keep her quiet, and he is waiting in a van down the road."}
    },
    "find": [
      {"do": "Give them water, and ask again when they are calm", "true": "Captain's a pirate. You're standing on his foot.", "untrue": "Captain's the man with the van. We have to call him that."},
      {"do": "Ask the child a few steps aside, with Ortiz there", "true": "He's scared of buses, so I hold his hand. Mama had to buy him a ticket once.", "untrue": "He's got Mama's phone. She gets it back if we don't say anything."},
      {"do": "Ask the mother if she wants to call somebody", "true": "\"Yes, please. My sister. She will ask how Captain is.\"", "untrue": "\"I have no phone.\" There is a charger in her bag."}
    ]
  },
  "answers": [
    {"id": "aside", "do": "Take a break with both of them, away from the road", "say": "There's a bench in the shade. There's room for four, if anybody else is with you.", "why": "If it is a pirate, it costs ten minutes. If it is not, they are out of his sight.", "min": 11, "then": {"true": {"is": "You apologize to Captain about the foot. He accepts, you are told.", "line": 1, "rest": 1}, "untrue": {"is": "Behind the wall she tells you everything in four sentences. Ortiz walks around the block and comes back with a plate number.", "line": 1, "partners": 1}}},
    {"id": "call", "do": "Lend the mother a phone and turn your back", "say": "Local calls are free. I'm not listening.", "why": "She can say in private what she cannot say here, and nobody accuses her of anything.", "min": 6, "then": {"true": {"is": "She calls her sister. The sister does ask about Captain.", "line": 1}, "untrue": {"is": "She calls nobody. She types one line on the screen and gives you the phone back. It says: white van, he can see us.", "line": 1}}},
    {"id": "nothing", "do": "Let them walk on in the line", "why": "Children say things, and Bell sits at the next window and asks everybody the same questions.", "min": 0, "then": {"true": {"is": "Bell stamps two papers and, after a talk, a drawing of a pirate.", "partners": 0}, "untrue": {"is": "Bell asks who Captain is and does not let it go. It takes an hour longer, and the van is gone by then. Mother and child are safe.", "partners": 1}}}
  ],
  "later": [
    {"when": "next", "after": ["aside"], "if": "true", "is": "A drawing has come for you. It is a beach, two people and a foot with a bandage."},
    {"when": "days", "after": ["aside", "call"], "if": "untrue", "is": "The police have the driver. Nadia got her phone back, with ninety messages from her sister."},
    {"when": "days", "after": ["nothing"], "if": "untrue", "is": "A white van is seen at the crossing again. This time you know what it means."}
  ]
}
```

### Please do not open the tin

From `tin` in pull request 32.

```json
{
  "id": "tin",
  "where": ["crossing"],
  "when": {"time": ["morning", "evening"], "shifts": [1, 2, 4, 5], "start": "comes", "say": "I am well, thank you. Please do not open the tin.", "waits": 120, "busy": 0.2, "tense": 0.1, "big": false},
  "who": [
    {"id": "abel", "are": "Abel Fournier, traveling alone", "age": 58, "want": "to be at the beach before the sun goes down", "for": "his brother Luc"}
  ],
  "see": ["A coffee tin, taped shut all the way around.", "He carries it in both hands, and his suitcase under one arm.", "Two bus tickets in his pocket."],
  "truth": {
    "ways": {
      "true": {"odds": 0.65, "is": "His brother's ashes are in it. The two of them had planned this trip for years, and Abel bought both tickets."},
      "untrue": {"odds": 0.35, "is": "Forty bank cards in forty names are in it, under a finger of coffee."}
    },
    "find": [
      {"do": "Ask him what is in it, quietly", "true": "It is my brother. He always wanted to make this trip, so I am taking him.", "untrue": "It is coffee. Good coffee loses its taste when you open it."},
      {"do": "Ask who the second ticket is for", "true": "\"For him. I did not want him in the luggage.\"", "untrue": "\"A friend. He missed the bus.\" Both tickets were stamped on the bus."},
      {"do": "Ask if there is a paper that belongs to it", "true": "There is one from the crematorium, folded very small.", "untrue": "A receipt for the coffee. It is for one tin, and he bought it at the last stop."}
    ]
  },
  "answers": [
    {"id": "paper", "do": "Ask for a paper, and leave the tape alone", "say": "Is there anything in writing that goes with it? Take your time.", "why": "It clears up most of it without opening something that cannot be closed again.", "min": 5, "then": {"true": {"is": "You read it, fold it back as small as it was, and say his brother's name when you give it back.", "line": 1}, "untrue": {"is": "He looks at the coffee receipt as if somebody else had put it there. Then he puts the tin on the counter by himself.", "partners": 1}}},
    {"id": "room", "do": "Open it together, in the back room with the door shut", "say": "I have to look. Nobody else has to.", "why": "A sealed tin is a sealed tin, and he does not have to do this in front of a line.", "min": 12, "then": {"true": {"is": "You look for one second. You find new tape, the good kind, and he shows you how his brother would have done it.", "line": 0, "rest": -1}, "untrue": {"is": "Coffee, then plastic. Forty names. You read them all out loud, for the form, and it takes a while.", "partners": 1}}},
    {"id": "counter", "do": "Cut the tape right here", "say": "It'll only take a second.", "why": "", "min": 4, "then": {"true": {"is": "The wind comes in from the sea at that moment, as it always does. You both hold the lid down. Nobody in the line says a word.", "line": -2, "trouble": 1, "rest": -2}, "untrue": {"is": "Forty bank cards slide over the counter. You were right, and the next person in line holds her bag a little tighter.", "line": -1}}},
    {"id": "nothing", "do": "Wish him a good trip", "why": "He asked politely, there is nothing on the list about coffee tins, and people are allowed to have something private.", "min": 1, "then": {"true": {"is": "\"Thank you,\" he says. After a moment he adds: \"From both of us.\"", "line": 1}, "untrue": {"is": "He thanks you and walks a little faster than before.", "line": 0}}}
  ],
  "later": [
    {"when": "soon", "after": ["paper", "room", "nothing"], "if": "true", "is": "At sunset he stands on the beach, with his shoes beside him. If you stop, he tells you about Luc and the canoe."},
    {"when": "days", "after": ["counter"], "if": "true", "is": "A letter from Abel. It is not a complaint. That makes it worse."},
    {"when": "days", "after": ["nothing"], "if": "untrue", "is": "Forty people are missing money. One of them is Bell, who has a lot to say about it."}
  ]
}
```

### Thirty keys

From `keys` in pull request 32.

```json
{
  "id": "keys",
  "where": ["crossing"],
  "when": {"time": ["morning"], "shifts": [1, 4], "start": "comes", "say": "They need me this morning. Nobody can start without me.", "waits": 100, "busy": 0.2, "tense": 0.1, "big": false},
  "who": [
    {"id": "gil", "are": "Gil Osei, on his way to work", "age": 44, "want": "to be there at eight", "for": "eleven colleagues who are standing in front of a locked gate"}
  ],
  "see": ["A ring with more than thirty keys on it.", "It rang so loudly that he had to put it into the tray by itself.", "A work permit, in order."],
  "truth": {
    "ways": {
      "true": {"odds": 0.65, "is": "The boss loses keys, so Gil carries them all."},
      "untrue": {"odds": 0.35, "is": "They belong to thirty trucks that went missing from a yard this week."}
    },
    "find": [
      {"do": "Ask what they open", "true": "Gates, sheds, trucks, toilets. The boss loses keys, so I carry them all.", "untrue": "Those are for my house. It is a house with many doors."},
      {"do": "Look at the keys themselves", "true": "All kinds, old and new. One has a piece of tape on it: NOT THIS ONE.", "untrue": "All of one make. Each has a small plate with a number, one to thirty."},
      {"do": "Call the number on the permit", "true": "\"Is he there? Thank God. Ask him if he has the one to my car.\"", "untrue": "A bakery. They have never heard of him, and ask if you would like to order."}
    ]
  },
  "answers": [
    {"id": "call", "do": "Make the call", "say": "One phone call, and I'll say it was my fault that you're late.", "why": "Four minutes, and either way you know.", "min": 4, "then": {"true": {"is": "The boss confirms it, and stays on the line to complain about the toilets.", "locals": 1}, "untrue": {"is": "You order two rolls out of politeness. By the time you hang up he has sat down and put the ring on the table.", "partners": 1}}},
    {"id": "copy", "do": "Write down the numbers and let him go", "say": "You're good. I'm just going to admire these for a minute.", "why": "He gets to work, and if anybody misses keys, you know where to look.", "min": 5, "then": {"true": {"is": "Thirty-four keys, no two alike. You also write down NOT THIS ONE.", "line": -1}, "untrue": {"is": "One to thirty, in order. You keep looking at that list all morning.", "line": -1}}},
    {"id": "nothing", "do": "Give him back his keys", "why": "The permit is fine, and carrying keys is not against anything.", "min": 0, "then": {"any": {"is": "You can hear him all the way to the bus.", "line": 1}}}
  ],
  "later": [
    {"when": "soon", "after": ["call", "copy", "nothing"], "if": "true", "is": "The printer room is locked and nobody has the key. Somebody remembers Gil."},
    {"when": "next", "after": ["copy"], "if": "untrue", "is": "A yard has reported thirty trucks. Your list has their numbers, in order. Vega reads it out, and Bell checks it for mistakes."},
    {"when": "days", "after": ["nothing"], "if": "untrue", "is": "Thirty delivery trucks are gone, and nobody in the county gets a parcel. That includes your new boots."}
  ]
}
```

### They say hello

From `hello` in pull request 32.
Eddie does not decide who gets protection, and none of the answers pretends that he does.

```json
{
  "id": "hello",
  "where": ["crossing"],
  "when": {"time": ["morning", "evening"], "shifts": [2, 4, 5], "start": "comes", "say": "I cannot go home. They are looking for me.", "waits": 150, "busy": 0.2, "tense": 0.3, "big": false},
  "who": [
    {"id": "sami", "are": "Sami Laine, asking for protection", "age": 36, "want": "somebody to write it down correctly", "for": "a sister at home, who answers the phone"}
  ],
  "see": ["A folder with a rubber band around it.", "A phone with one number in it.", "A minute later: \"I called home. They say hello.\""],
  "truth": {
    "ways": {
      "true": {"odds": 0.65, "is": "Hello is the sister's signal. It means that she is alone and that nobody is listening."},
      "untrue": {"odds": 0.35, "is": "The people looking are families who paid for a trip and were left on the road."}
    },
    "find": [
      {"do": "Say that both sentences are fine, and ask how they go together", "true": "My sister answers the phone. Hello means that she is alone, and that nobody is listening.", "untrue": "They want their money back. It was a lot of people, and a lot of money."},
      {"do": "Ask what is in the folder", "true": "Three letters without a sender. The dates get closer together.", "untrue": "Receipts, each with a family's name on it, and one letter: We waited two days."}
    ]
  },
  "answers": [
    {"id": "tent", "do": "Take them to the tent and get them a number", "say": "This is where you say it. Somebody will listen to all of it.", "why": "Whoever asks gets heard, and the people in the tent know how to ask.", "min": 6, "then": {"any": {"is": "You carry the folder. It is heavier than it looks, and you give it back at the door.", "line": 1}}},
    {"id": "write", "do": "Write down both sentences, word for word, for whoever listens next", "say": "I'm not judging it. I just don't want it to get lost.", "why": "An odd sentence that is written down can be explained. One that is whispered about cannot.", "min": 12, "then": {"any": {"is": "You read it back until it is right. It takes four tries, because of your handwriting.", "line": 1, "rest": -1}}},
    {"id": "back", "do": "Say that it does not add up, and send them away", "say": "If they say hello, it can't be that bad.", "why": "", "min": 2, "then": {"any": {"is": "It is not yours to decide, and Bell has the page number. Bell takes them to the tent.", "line": -2, "partners": -1, "trouble": 2}}},
    {"id": "nothing", "do": "Leave it to the tent and add nothing", "why": "You are not the one who decides, and a guess from you could weigh more than it should.", "min": 0, "then": {"any": {"is": "They find the tent by the sign, which is upside down this week.", "line": 0}}}
  ],
  "later": [
    {"when": "days", "after": ["tent", "nothing"], "if": "true", "is": "The hearing got stuck on the word hello for two days. Then somebody called the sister, and she explained it in one breath."},
    {"when": "days", "after": ["write"], "if": "true", "is": "Your note was on top of the file. They called the sister the same afternoon."},
    {"when": "days", "after": ["tent", "write", "nothing"], "if": "untrue", "is": "The families were found through the receipts. Some of the money was, too."},
    {"when": "hearing", "after": ["back"], "is": "This is the first thing they ask you about, and nobody in the room smiles."}
  ]
}
```

### The man with the numbers

```json
{
  "id": "numbers",
  "where": ["crossing"],
  "when": {"time": ["morning", "evening"], "shifts": [2, 4, 5], "start": "radio", "say": "Bell here. Everybody in the line has a number on a yellow note. I didn't give them a number. Did you give them a number?", "waits": 200, "busy": 0.4, "tense": 0.3, "big": false},
  "who": [
    {"id": "rufus", "are": "Rufus Baptiste, with a pad of yellow notes", "age": 49, "want": "order", "for": "the woman at place sixty-one, who cannot stand for long"},
    {"id": "ada", "are": "Ada, number sixty-one", "age": 69, "want": "to sit down without losing her place", "for": "her knees"}
  ],
  "see": ["A pad of yellow notes and a jar of coins.", "People sit in the shade and not in a row.", "Two people have the number twelve."],
  "truth": {
    "ways": {
      "fair": {"odds": 0.6, "is": "He keeps a list so that people can sit down. The coins are for water, and he brings the change back."},
      "sells": {"odds": 0.4, "is": "He sells the low numbers. Water is what he says when somebody asks."}
    },
    "find": [
      {"do": "Ask the two number twelves", "fair": "\"We came together,\" they say. \"He only had one note left with a line on it.\"", "sells": "\"Five dollars,\" says one. \"Eight,\" says the other, and they look at each other."},
      {"do": "Ask what the jar is for", "fair": "He points at a crate of water bottles, and at a list of who has had one.", "sells": "\"Water,\" he says. There is no water, and the jar has a lid with a lock."}
    ]
  },
  "answers": [
    {"id": "own", "do": "Hand out real numbers, for nothing", "say": "New numbers! Same order, better handwriting. Slightly.", "why": "It was a good idea all along, and it should not depend on who holds the pad.", "min": 15, "then": {"fair": {"is": "Rufus walks along the line with you and knows everybody's name. You use his order, because it is right.", "line": 2}, "sells": {"is": "The order changes a lot. Some people are angry at you, some at him, and Ada is number nine.", "line": 1}}},
    {"id": "stop", "do": "Collect the notes and make them stand in a row", "say": "One line, folks. The old kind.", "why": "Nobody can sell a place in a line that is just a line.", "min": 8, "then": {"fair": {"is": "It is a proper line now. Ada stands in it.", "line": -2}, "sells": {"is": "Rufus leaves with the jar. Six people paid for nothing, and they tell you so.", "line": -1}}},
    {"id": "ask", "do": "Ask Ada to be in charge of the pad", "say": "Ma'am, you look like somebody who counts right.", "why": "The line runs itself, and the person who needs it most watches over it.", "min": 6, "then": {"fair": {"is": "Rufus is glad to sit down. Ada sends two people back to their places from her chair.", "line": 1}, "sells": {"is": "Ada asks for the key to the jar, and holds her hand out until she gets it.", "line": 2}}},
    {"id": "nothing", "do": "Leave them their system", "why": "People are sitting in the shade, and it was calm before you came.", "min": 0, "then": {"fair": {"is": "It works. It works better than yours.", "line": 1}, "sells": {"is": "By afternoon number three costs twenty dollars.", "line": -2}}}
  ],
  "later": [
    {"when": "next", "after": ["own", "ask", "nothing"], "if": "fair", "is": "Vega wants numbers for every line from now on. There will be a form for the numbers."},
    {"when": "soon", "after": ["stop"], "is": "An old woman faints in the sun, at place sixty-one. It is Ada. She comes round quickly, and asks if she has lost her place."},
    {"when": "soon", "after": ["nothing"], "if": "sells", "is": "Two men argue about number four, loudly. The reporter asks who is running this line."},
    {"when": "hearing", "after": ["own", "ask"], "is": "Ada has come. She has a number. It is one."}
  ]
}
```

## Protesters

There are two groups, one on each side of the road.
One wants the gate open, the other wants it shut, and both have a person who brings the snacks.

### Hello, Dee

```json
{
  "id": "dee",
  "where": ["crossing"],
  "when": {"time": ["morning", "evening"], "shifts": [1, 2, 4, 5], "start": "seen", "say": "Third from the left, under a sign that says BE NICE. That is your sister.", "waits": 90, "busy": 0.1, "tense": 0.2, "big": false},
  "who": [
    {"id": "dee", "are": "Dee Marsh, Eddie's sister", "age": 33, "want": "the gate open, and her brother in one piece", "for": "Eddie, which is the difficult part"},
    {"id": "friends", "are": "the people she came with", "age": 30, "want": "to know why she is looking at that agent", "for": "Dee"}
  ],
  "see": ["Dee has seen you.", "She does not wave. She lifts the sign a little.", "The man next to her is wearing your old jacket."],
  "truth": {
    "ways": {
      "secret": {"odds": 0.5, "is": "She has not told the others that her brother works here. She was waiting for a good moment, and this is not it."},
      "told": {"odds": 0.5, "is": "She has told everybody. She said that you are a good person with a bad vest."}
    },
    "find": [
      {"do": "Look at the back of her sign", "secret": "It says: NOT NOW.", "told": "It says: HI EDDIE."},
      {"do": "Send her a message", "secret": "\"I don't know you. Dinner at eight.\"", "told": "\"Come over. They want to see the vest.\""}
    ]
  },
  "answers": [
    {"id": "hello", "do": "Walk over and say hello", "say": "Hi, Dee.", "why": "She is your sister before she is a protester, and you are her brother before you are a vest.", "min": 5, "then": {"secret": {"is": "Nine heads turn to her. \"We've met,\" says Dee. You will hear about this at dinner.", "protesters": 0, "news": -1}, "told": {"is": "You shake nine hands. One of them does not let go until you have heard about the drinking water. It is a good point.", "protesters": 2, "partners": -1}}},
    {"id": "nod", "do": "Nod, so that only she can see it", "why": "It says enough, and it leaves the rest up to her.", "min": 1, "then": {"any": {"is": "The sign goes down two inches and up again. In your family that is a hug.", "rest": 1}}},
    {"id": "water", "do": "Bring water to both sides of the road", "say": "Same water for everybody. It's not a statement. It's a crate.", "why": "It is hot, and nobody can say that you did it for her.", "min": 10, "then": {"any": {"is": "Both sides say thank you, and both sides look to see who was given more.", "protesters": 1, "locals": 1}}},
    {"id": "nothing", "do": "Act as if you had not seen her", "why": "You are working, and she might get into trouble with her friends.", "min": 0, "then": {"secret": {"is": "She breathes out. Then she is a little angry that it was so easy for you.", "protesters": 0}, "told": {"is": "\"That's him,\" she says. \"The one who's looking at the wall.\"", "protesters": -1}}}
  ],
  "later": [
    {"when": "home", "after": ["hello"], "if": "secret", "is": "Dee calls. She has been asked to leave the snack committee."},
    {"when": "home", "after": ["nothing"], "is": "Dee calls. You talk about her truck for ten minutes. Then: \"I saw you see me.\""},
    {"when": "next", "after": ["water"], "is": "Both groups have put the crate on their pages, each with the other half cut off."},
    {"when": "hearing", "after": ["hello", "nod", "water", "nothing"], "is": "Dee is in the last row. If you said hello or nodded, she sits where you can see her."}
  ]
}
```

### The bottle

```json
{
  "id": "bottle",
  "where": ["crossing"],
  "when": {"time": ["morning", "evening"], "shifts": [2, 4], "start": "seen", "say": "A bottle breaks on the ground next to Bell's boots. The chanting stops. Everybody looks at everybody.", "waits": 45, "busy": 0.5, "tense": 0.8, "big": true},
  "who": [
    {"id": "hank", "are": "Hank, with a drum", "age": 51, "want": "to keep the rhythm", "for": "his drum, which was his father's"},
    {"id": "cleo", "are": "Cleo, with a cooler", "age": 45, "want": "everybody to drink something", "for": "the whole group, whether they like it or not"},
    {"id": "wes", "are": "Wes, with a bicycle", "age": 24, "want": "to go home, since about an hour ago", "for": "Cleo's daughter, who did not come today"},
    {"id": "bell", "are": "Bell, your colleague", "age": 34, "want": "to know who that was", "for": "her boots, and all of you"}
  ],
  "see": ["Three people stand where it came from: Hank, Cleo and Wes.", "It was a root beer bottle, and it was full.", "A woman across the road had her phone up the whole time."],
  "truth": {
    "ways": {
      "wes": {"odds": 0.4, "is": "Wes threw it. He wanted to hit the road and look brave."},
      "hank": {"odds": 0.25, "is": "Hank threw it. Somebody had called his father's drum a bucket."},
      "across": {"odds": 0.35, "is": "None of the three. It came from the other side of the road and flew over their heads."}
    },
    "find": [
      {"do": "Ask Cleo about root beer", "wes": "\"I brought twelve. I gave out eleven.\" She counts the people who are holding one, and stops at Wes.", "hank": "\"I brought twelve. I gave out eleven.\" She counts the people who are holding one, and stops at Hank.", "across": "\"I don't have root beer. Lemonade, water, and a plum juice for Hank.\""},
      {"do": "Ask the woman across the road for her video", "wes": "She has it. You see an arm with a bicycle glove.", "hank": "She has it. The drum stops one second before the bottle flies.", "across": "\"The battery ran out,\" she says. The phone rings in her hand. There is a crate of root beer behind her."},
      {"do": "Look at where the glass went", "wes": "It splashed away from Hank, Cleo and Wes.", "hank": "It splashed away from Hank, Cleo and Wes.", "across": "It splashed toward them."}
    ]
  },
  "answers": [
    {"id": "between", "do": "Stand in the road with empty hands and talk to both sides", "say": "Okay. Everybody who didn't throw that, take one step back. Thank you. That's a lot of you.", "why": "What matters in the next minute is that no second bottle flies.", "min": 8, "then": {"any": {"is": "It is very quiet, and then somebody laughs, and then it is a protest again. You still do not know who it was.", "protesters": 1, "locals": 1, "rest": -1}}},
    {"id": "ask", "do": "Ask Cleo first, then get the right one alone", "say": "I'm not going to drag anybody anywhere. I just want to talk to one person.", "why": "Somebody always knows, and people tell you when you do not shout.", "min": 14, "then": {"wes": {"is": "Wes has turned white. He says sorry to Bell and sweeps up the glass. His name goes into the report, and so does the broom.", "protesters": 1, "partners": 1}, "hank": {"is": "\"It's not a bucket,\" says Hank. He says sorry to Bell, and then he says it again without the first part.", "protesters": 1, "partners": 1}, "across": {"is": "You thank the three of them and walk across the road. On this side nobody had expected that.", "protesters": 2, "locals": -1, "partners": 1}}},
    {"id": "grab", "do": "Grab the one who is nearest", "say": "You. Come with me.", "why": "", "min": 6, "then": {"any": {"is": "It was Cleo. She has lemonade all over her and has never thrown anything in her life. Now they are all shouting, and they are right.", "protesters": -2, "news": -2, "trouble": 2}}},
    {"id": "back", "do": "Get Bell and the others ten steps back, behind the barrier", "say": "Bell. Boots. This way.", "why": "Nobody can hit somebody who is not there, and glass can be swept up later.", "min": 3, "then": {"any": {"is": "They sing the song about winning. Bell explains for the rest of the shift that it was not a retreat.", "protesters": 0, "partners": 0}}},
    {"id": "nothing", "do": "Stay where you are and wait", "why": "It was one bottle and it hit nobody, and running at a crowd is how one bottle turns into ten.", "min": 0, "then": {"wes": {"is": "Cleo takes Wes by the sleeve and walks him to his bicycle. That was it.", "partners": -1}, "hank": {"is": "The drum starts again, much too fast. Cleo puts a hand on it.", "partners": -1}, "across": {"is": "A second one comes. It hits the cooler, and now both sides are in the road.", "partners": -2, "protesters": -1}}}
  ],
  "later": [
    {"when": "soon", "after": ["grab"], "is": "The video of Cleo and the lemonade is up before her shirt is dry."},
    {"when": "next", "after": ["ask"], "if": "wes", "is": "Wes brings Bell a pair of laces. They are the wrong length. She wears them."},
    {"when": "next", "after": ["between", "back"], "is": "The report has a line that says WHO. You have to write something, and \"unknown\" is a true word."},
    {"when": "next", "after": ["nothing"], "is": "Bell has swept up the glass and put it on your desk, in a bag, with a label: ONE BOTTLE. She would have liked to see you move."},
    {"when": "days", "after": ["ask"], "if": "across", "is": "Cleo tells the others that you went across the road. The next time they shout at you, they leave out your name."}
  ]
}
```

### One second later

```json
{
  "id": "fight",
  "where": ["crossing"],
  "when": {"time": ["morning"], "shifts": [1], "start": "seen", "say": "It was about a parking space. Now it is about everything, and two men are holding on to each other's shirts in the middle of the road.", "waits": 40, "busy": 0.5, "tense": 0.9, "big": true},
  "who": [
    {"id": "dale", "are": "Dale, with a flag on a pole", "age": 47, "want": "his parking space, and to be thanked for once", "for": "his brother, who does this same job in Texas"},
    {"id": "owen", "are": "Owen, with a sign on a stick", "age": 39, "want": "his parking space, and to be listened to for once", "for": "his neighbor, who has been waiting for a paper for two years"},
    {"id": "press", "are": "the reporter", "age": 40, "want": "a picture that explains it", "for": "the truth, and the six o'clock news"}
  ],
  "see": ["One pole and one sign are on the ground.", "One pair of glasses, too.", "Twenty phones are coming up, one after another."],
  "truth": {
    "ways": {
      "dale": {"odds": 0.4, "is": "Dale pushed first. Owen had stepped on the flag and had not noticed."},
      "owen": {"odds": 0.4, "is": "Owen pushed first. Dale had parked on the sign and had not noticed."},
      "both": {"odds": 0.2, "is": "They slipped. It had been raining, each thought that it was the other, and after that it was true."}
    },
    "find": [
      {"do": "Afterwards, ask whose glasses those are", "dale": "Owen's. They fell off before he had put his sign down.", "owen": "Dale's. They fell off while he still had the pole in his hand.", "both": "The reporter's. In the hurry nobody had noticed."},
      {"do": "Afterwards, ask the reporter for the first picture", "dale": "A footprint on a flag, and a man looking the other way.", "owen": "A tire on a sign, and a man looking the other way.", "both": "Four shoes in the air."}
    ]
  },
  "answers": [
    {"id": "pull", "do": "Go in and pull one of them out", "say": "Okay, okay, okay. You. Out. With me.", "why": "Somebody is about to get hurt, and with one of them gone there is no fight.", "min": 4, "then": {"any": {"is": "It works. Nobody is hurt. The first phone started to film one second after he hit you with his elbow. So the video begins with you, running at a man.", "partners": 1, "news": -1, "rest": -1}}},
    {"id": "both", "do": "Get Ortiz, and take one each at the same time", "say": "Left one's yours!", "why": "It takes ten seconds longer, and nobody can say that you picked a side.", "min": 5, "then": {"any": {"is": "Ten seconds are long. One of them loses a tooth in the ninth. The video shows you standing there and pointing.", "partners": 2, "news": -1}}},
    {"id": "voice", "do": "Stand next to them and be louder than they are", "say": "WHOSE CAR IS THAT WITH THE LIGHTS ON?", "why": "Hands make it worse. Sometimes a person only needs a reason to stop.", "min": 3, "then": {"dale": {"is": "Dale looks. It is not his car, but he has let go. Owen sits down on the curb and looks for his glasses.", "protesters": 1, "locals": 1}, "owen": {"is": "Owen looks. It is not his car, but he has let go. Dale sits down on the curb and looks for his glasses.", "protesters": 1, "locals": 1}, "both": {"is": "Both look. It is the reporter's car.", "protesters": 1, "locals": 1, "news": 1}}},
    {"id": "nothing", "do": "Give their friends a moment", "why": "Both sides have people who are already on their way, and a uniform can turn a scuffle into a story.", "min": 0, "then": {"any": {"is": "Four friends pull them apart. It takes a lip and a sleeve. The video shows a new agent in a big vest, watching.", "partners": -1, "news": -1}}}
  ],
  "later": [
    {"when": "soon", "after": ["pull", "both", "voice", "nothing"], "is": "The report wants to know who started it. You can write what you saw, what you heard or what would be easier."},
    {"when": "days", "after": ["pull"], "is": "Four million views. The title is AGENT ATTACKS MAN. A second video with the same picture is called HERO. You are not sure which is worse."},
    {"when": "days", "after": ["both"], "is": "Four million views. Somebody has put music under the pointing. People do it at weddings."},
    {"when": "days", "after": ["voice"], "is": "Four million views. \"Whose car is that\" is printed on shirts. Nobody has asked you."},
    {"when": "days", "after": ["nothing"], "is": "Four million views. The title is YOUR TAXES AT WORK. The vest gets a page of its own."},
    {"when": "hearing", "after": ["pull", "both", "voice", "nothing"], "is": "Dale and Owen are both there. They came in one car, because of the parking."}
  ]
}
```

### People who love you

```json
{
  "id": "fans",
  "where": ["crossing", "tacos"],
  "when": {"time": ["morning", "evening"], "shifts": [2, 4, 5], "start": "comes", "say": "There he is! That's him! Honey, get the casserole!", "waits": 120, "busy": 0.2, "tense": 0.1, "big": false},
  "who": [
    {"id": "barb", "are": "Barb Tuttle, who has made a shirt with your face on it", "age": 61, "want": "to thank somebody", "for": "her son, who used to wear a uniform and does not call"},
    {"id": "roy", "are": "Roy Tuttle, who is holding the casserole", "age": 64, "want": "to put it down", "for": "Barb"}
  ],
  "see": ["A shirt with your face on it. It is a photo from the video, and your mouth is open.", "A casserole for twelve.", "An envelope with a heart on it."],
  "truth": {
    "ways": {
      "kind": {"odds": 0.7, "is": "They mean it. There are two hundred dollars in the envelope, collected at bingo."},
      "ad": {"odds": 0.3, "is": "They mean it. But there is a form in the envelope, too, and with your name under it your face goes on a mailer for a man who is running for sheriff."}
    },
    "find": [
      {"do": "Ask what is in the envelope", "kind": "\"Just a little something from the girls at bingo.\"", "ad": "\"Just a little something. And a paper, that's only for the picture.\""},
      {"do": "Ask Barb about her son", "any": "She tells you. It takes a while, and for the first time she does not look at the vest."}
    ]
  },
  "answers": [
    {"id": "share", "do": "Take the casserole, give back the envelope, and feed the line", "say": "This I can take. This I can't. Who's hungry?", "why": "Food for everybody is not a gift to you, and nobody has to feel sent away.", "min": 10, "then": {"any": {"is": "Barb had not planned to feed those people. After the third plate she asks one of them for a recipe.", "locals": 1, "line": 2}}},
    {"id": "thanks", "do": "Say thank you, and take nothing", "say": "That's really kind. I'm just not allowed to have friends on duty.", "why": "It is the rule, and it saves you from every question that comes later.", "min": 4, "then": {"any": {"is": "Roy has to carry the casserole back to the car. You will remember his face.", "locals": -1}}},
    {"id": "take", "do": "Take the envelope as well", "say": "Oh. Wow. Thank you.", "why": "", "min": 2, "then": {"any": {"is": "It is exactly what is missing for the electricity. Across the road somebody has filmed the heart on the envelope.", "money": 200, "trouble": 2, "protesters": -1}}},
    {"id": "nothing", "do": "Be very busy with a clipboard", "why": "If you do not start on it, it is over sooner, and the line keeps moving.", "min": 0, "then": {"any": {"is": "They wait for twenty minutes. Then Ortiz signs the shirt, on your forehead.", "partners": 1, "locals": 0}}}
  ],
  "later": [
    {"when": "home", "after": ["take"], "is": "The electricity is paid. You count the money twice and sleep badly."},
    {"when": "next", "after": ["take"], "if": "ad", "is": "You are on a mailer. It says I STAND WITH BUCK. You have never met Buck."},
    {"when": "days", "after": ["share"], "is": "Barb is back with two casseroles, one of them after the new recipe. She asks for the woman from the line by name."},
    {"when": "next", "after": ["nothing"], "is": "Barb wears the shirt with Ortiz's name across your forehead. She thinks now that you are called Ortiz."},
    {"when": "days", "after": ["thanks", "share"], "is": "Barb's son has called. He saw the shirt and was worried."}
  ]
}
```

### One toilet

```json
{
  "id": "toilet",
  "where": ["crossing"],
  "when": {"time": ["morning", "evening"], "shifts": [1, 2, 4, 5], "start": "radio", "say": "Ortiz here. There is one portable toilet out front, and it is on the left. The people on the right would like to discuss that.", "waits": 200, "busy": 0.2, "tense": 0.4, "big": false},
  "who": [
    {"id": "fern", "are": "Fern, who rented it for the left side", "age": 57, "want": "it to stay clean", "for": "her group, and the deposit"},
    {"id": "gus", "are": "Gus, from the right side", "age": 68, "want": "to stop talking about it and go", "for": "himself, at the moment"}
  ],
  "see": ["One toilet, with a padlock and a rainbow on it.", "Gus is standing very straight.", "Both sides have stopped chanting to follow this."],
  "truth": {
    "ways": {"so": {"odds": 1, "is": "Neither of them wants to be the one who gives in. Both would say yes to anybody else."}},
    "find": [
      {"do": "Ask Fern what it would take", "so": "\"A please.\""},
      {"do": "Ask Gus what it would take", "so": "\"Four minutes ago I had a list.\""}
    ]
  },
  "answers": [
    {"id": "carry", "do": "Have both sides carry it to the middle of the road", "say": "Four from here, four from there. Lift with your knees. And nobody tilt it.", "why": "Then it belongs to nobody, and nobody has given in.", "min": 12, "then": {"so": {"is": "Eight people who have shouted at each other for a week say \"left, left, careful\" to each other. Gus goes first.", "protesters": 2, "locals": 2}}},
    {"id": "station", "do": "Let them use the one in the station", "say": "Down the hall, second door. Please don't read anything on the way.", "why": "A person who has to go has to go, and that is no question of politics.", "min": 8, "then": {"so": {"is": "By noon there is a line in the hall, and somebody has told Vega that her door sticks. It is against a rule, and Bell knows the number.", "protesters": 1, "locals": 1, "partners": -1, "trouble": 1}}},
    {"id": "nothing", "do": "Let them work it out", "why": "They are grown people with one toilet, and it is not yours.", "min": 0, "then": {"so": {"is": "Gus says please. It is very quiet, but it counts. Fern gives him the key and looks at the sky.", "protesters": 0, "locals": 0}}}
  ],
  "later": [
    {"when": "next", "after": ["carry", "nothing"], "is": "There is a cleaning plan on the door, with names from both sides. Someone has drawn a small flower next to Gus."},
    {"when": "next", "after": ["station"], "is": "A sign on the station door: NO PUBLIC TOILET. Under it, in another handwriting: ASK EDDIE."},
    {"when": "days", "after": ["carry"], "is": "In the next shouting match somebody says: \"Not in front of the toilet.\" It helps."}
  ]
}
```

## Road, beach and hills

### Number eleven

```json
{
  "id": "cow",
  "where": ["hills"],
  "when": {"time": ["night"], "shifts": [3, 6], "start": "radio", "say": "Bell here. Sensor nine, up in the hills. That makes eleven times tonight. The first ten were a cow.", "waits": 180, "busy": 0.2, "tense": 0.1, "big": false},
  "who": [
    {"id": "deb", "are": "Deborah, a cow", "age": 6, "want": "the grass beside sensor nine", "for": "nobody you know of"},
    {"id": "lou", "are": "Lou Ferris, who owns her", "age": 66, "want": "to sleep", "for": "Deborah"}
  ],
  "see": ["Ten entries in the log. All of them say COW.", "The eleventh is as long as the others.", "It is a forty-minute walk up there, or a battery and a half."],
  "truth": {
    "ways": {
      "cow": {"odds": 0.85, "is": "It is Deborah."},
      "person": {"odds": 0.15, "is": "It is Deborah, and a man who has been following her for an hour, because he thinks that a cow must know the way to a house."}
    },
    "find": [
      {"do": "Play the sound from the sensor", "cow": "Chewing.", "person": "Chewing, and somebody saying please to a cow."},
      {"do": "Call Lou", "any": "\"It's half past two,\" says Lou. \"Is she all right? Tell her to come home.\""}
    ]
  },
  "answers": [
    {"id": "walk", "do": "Go up and look", "say": "If it's a cow, I'm writing down her name.", "why": "Ten times a cow does not make the eleventh one a cow.", "min": 45, "then": {"cow": {"is": "It is a cow. She looks at you as if you were number eleven.", "rest": -1}, "person": {"is": "He is thirsty, he is cold, and he is very glad. He would like you to thank the cow.", "rest": -1, "line": 1}}},
    {"id": "drone", "do": "Spend the battery and look from above", "say": "One warm shape. One big warm shape. She waved.", "why": "In five minutes you know, and nobody breaks a leg in the dark.", "min": 5, "then": {"cow": {"is": "One large shape. It is a cow. The drone has no battery left for anything else tonight.", "rest": 0}, "person": {"is": "One large shape and one small one, close together. Ortiz and Biscuit are up there in twenty minutes.", "line": 1, "partners": 1}}},
    {"id": "nothing", "do": "Write COW", "why": "There are other calls, and you cannot send somebody up a hill eleven times for one cow.", "min": 0, "then": {"cow": {"is": "You write COW. It is a cow.", "rest": 1}, "person": {"is": "You write COW. At six in the morning Lou calls, because there is a man asleep in the barn, next to Deborah. He is all right.", "line": -1}}}
  ],
  "later": [
    {"when": "next", "after": ["walk", "drone", "nothing"], "is": "Vega asks for a new column in the log, because COW is not an answer to PERSON OR VEHICLE."},
    {"when": "days", "after": ["walk", "drone"], "if": "person", "is": "A postcard to the station. It has a cow on it, and it is addressed to the cow."},
    {"when": "days", "after": ["nothing"], "if": "person", "is": "Your report says COW. Lou's statement says a man. Somebody will put the two next to each other."}
  ]
}
```

### Glad to be found

```json
{
  "id": "found",
  "where": ["bluff", "hills"],
  "when": {"time": ["night"], "shifts": [3, 6], "start": "comes", "say": "A flashlight comes toward you, waving. \"Police? Are you the police? Oh, thank you. Thank you!\"", "waits": 100, "busy": 0.3, "tense": 0.4, "big": true},
  "who": [
    {"id": "marta", "are": "Marta Kowal, the mother", "age": 37, "want": "somebody to tell her where she is", "for": "her two children"},
    {"id": "jan", "are": "Jan, her husband", "age": 40, "want": "to sit down, but not before the others do", "for": "all three of them"},
    {"id": "lena", "are": "Lena, their daughter", "age": 9, "want": "to be allowed to hold the flashlight", "for": "her brother"},
    {"id": "tom", "are": "Tom, their son", "age": 5, "want": "to be carried", "for": "a stuffed rabbit, which is also tired"}
  ],
  "see": ["Four people and one flashlight.", "Five water bottles, all empty.", "The father has a second backpack on his chest. It is not in the family's size."],
  "truth": {
    "ways": {
      "alone": {"odds": 0.7, "is": "The guide said that it was one hour. That was yesterday. There are only the four of them."},
      "behind": {"odds": 0.3, "is": "The guide left them, and an older man who was with them could not go on. He gave them his water and his backpack and said that he would wait."}
    },
    "find": [
      {"do": "Ask whose backpack that is", "alone": "\"My brother's. He lent it to us. He said it was lucky.\"", "behind": "\"Mr. Ruiz. He is sitting by a big rock. He said we should go.\""},
      {"do": "Let Lena count everybody for you", "alone": "One, two, three, four. And Rabbit.", "behind": "One, two, three, four. And Rabbit. And Mr. Ruiz, but he's coming later."}
    ]
  },
  "answers": [
    {"id": "water", "do": "Water, blankets, sit down. Everything else can wait", "say": "You're not in trouble. You're in a chair. Here.", "why": "Two children have been walking for a day, and questions are easier with something to drink.", "min": 15, "then": {"alone": {"is": "Tom falls asleep on your vest. It finally fits somebody.", "line": 2, "rest": 1}, "behind": {"is": "After ten minutes Lena asks if Mr. Ruiz gets a blanket, too. You are up before she has finished.", "line": 1, "rest": -1}}},
    {"id": "count", "do": "Ask first if somebody is still out there", "say": "Is this everybody? Think of everybody you walked with.", "why": "They are safe now. If somebody else is out there, every minute counts for him.", "min": 6, "then": {"alone": {"is": "They count each other and it comes out right. Marta cries a little, because it comes out right.", "line": 1}, "behind": {"is": "Biscuit gets the backpack to smell. He finds Mr. Ruiz at the rock, sits down next to him and waits until Ortiz has caught up.", "line": 2, "partners": 1}}},
    {"id": "drive", "do": "Drive them to the station at once", "say": "Everybody in. Rabbit gets a seat belt.", "why": "It is cold, there is a doctor at the station, and other people can ask the questions there.", "min": 20, "then": {"alone": {"is": "The heater in the car smells like tacos. They think that it is wonderful.", "line": 2}, "behind": {"is": "The doctor asks about the backpack, forty minutes later and nine miles away.", "line": 1}}},
    {"id": "nothing", "do": "Leave them your water, show them the lit road, and radio Ortiz", "why": "You are on your way to somebody who cannot walk. They can, the road is safe, and Ortiz is ten minutes away.", "min": 2, "then": {"alone": {"is": "Ortiz finds them where you said, sitting in a row, tidy as a bus stop.", "line": 0}, "behind": {"is": "Ortiz finds them and hears about Mr. Ruiz. Your radio is loud for a while.", "line": 0, "partners": -1}}}
  ],
  "later": [
    {"when": "soon", "after": ["drive", "nothing"], "if": "behind", "is": "Mr. Ruiz is found at sunrise, cold and polite. He asks about the children first."},
    {"when": "next", "after": ["water", "count", "drive"], "is": "They are in the tent, and Lena has explained the station to all the other children. She has given everybody a rank. You are below Biscuit."},
    {"when": "days", "after": ["count"], "if": "behind", "is": "Mr. Ruiz wants his backpack back, and wants to give you what is in it. It is half a sausage and a book of crosswords."},
    {"when": "hearing", "after": ["water", "count", "drive"], "is": "Marta has written a letter. Somebody reads it to the room, and Vega has to look for something in a drawer."}
  ]
}
```

### He insists that he is fine

```json
{
  "id": "hiker",
  "where": ["hills", "bluff"],
  "when": {"time": ["morning", "evening"], "shifts": [2, 4, 5], "start": "seen", "say": "A man in the middle of the trail is talking to a signpost. He is winning.", "waits": 120, "busy": 0.2, "tense": 0.3, "big": false, "weather": "heat"},
  "who": [
    {"id": "greg", "are": "Greg Halloran, a hiker with expensive poles", "age": 46, "want": "to finish the loop in under three hours", "for": "a group of colleagues who can see his time"}
  ],
  "see": ["The water bottle on his belt is empty.", "He has put his jacket on.", "He calls you Kevin."],
  "truth": {
    "ways": {
      "ill": {"odds": 0.75, "is": "It is heat stroke. He has about half an hour before it gets really bad."},
      "well": {"odds": 0.25, "is": "He is fine. He is rehearsing a speech, the jacket is for the wind, and you look a lot like Kevin."}
    },
    "find": [
      {"do": "Ask what day it is", "ill": "\"The quarterly one.\"", "well": "\"Wednesday. Why?\""},
      {"do": "Ask who Kevin is", "ill": "\"You are. Stop it, Kevin.\"", "well": "\"A guy at work. You could be brothers. I'm sorry.\""},
      {"do": "Offer him water", "ill": "He thanks you and pours it over the map.", "well": "He drinks it, and tells you how many ounces it was."}
    ]
  },
  "answers": [
    {"id": "shade", "do": "Sit him down in the shade, cool him, and call the medics", "say": "Kevin needs you to sit down for a second.", "why": "If it is the heat, minutes count. If it is not, he has lost ten of them.", "min": 20, "then": {"ill": {"is": "You pour your own water over his neck. The helicopter medic says ten minutes more, and does not finish the sentence.", "locals": 2, "rest": -1}, "well": {"is": "The helicopter blows away his map, your hat and his time. He is very polite about it.", "locals": -1}}},
    {"id": "with", "do": "Walk down with him, and keep him talking", "say": "I'm going that way anyway. Tell me about the quarter.", "why": "He says no to help but not to company, and you can call at any moment.", "min": 40, "then": {"ill": {"is": "He sits down after the first bend and cannot say his name. You make the call there. You would like to have those fifteen minutes back.", "locals": 1, "rest": -1}, "well": {"is": "It is a good speech. You suggest cutting the part about the eagle.", "locals": 1, "rest": 1}}},
    {"id": "nothing", "do": "He said no, so let him walk", "why": "He is a grown man on a public trail, and he has told you three times to leave him alone.", "min": 1, "then": {"ill": {"is": "Two women with a dog find him an hour later, under the next signpost. He spends four days in the hospital.", "locals": -2, "rest": -2}, "well": {"is": "Two hours and fifty-one minutes. It is his best time.", "locals": 0}}}
  ],
  "later": [
    {"when": "days", "after": ["shade", "with"], "if": "ill", "is": "Greg comes by with flowers. He does not remember anything, but his watch does. The card says: To Kevin."},
    {"when": "days", "after": ["shade"], "if": "well", "is": "The bill for a helicopter is on Vega's desk. Vega would do it again, and would like you to know what it cost."},
    {"when": "days", "after": ["nothing"], "if": "ill", "is": "The two women with the dog tell the reporter that somebody in a uniform had walked past him."}
  ]
}
```

### High surf

```json
{
  "id": "boat",
  "where": ["beach"],
  "when": {"time": ["night"], "shifts": [6], "start": "radio", "say": "Ortiz here. I can hear an engine off the beach, and now I can't. There's fog, there are six-foot waves, and there are two of us. Come fast.", "waits": 90, "busy": 0.8, "tense": 1.0, "big": true, "weather": "fog"},
  "who": [
    {"id": "pru", "are": "Pru, who is holding the rudder and has never done that before", "age": 29, "want": "to see the beach", "for": "the eight others, and most of all for her sister"},
    {"id": "sis", "are": "her sister Kit", "age": 22, "want": "to stop being brave", "for": "Pru"},
    {"id": "others", "are": "seven more, one of them a boy of ten", "age": 34, "want": "ground", "for": "each other, by now"}
  ],
  "see": ["Voices in the fog, and no engine.", "Life vests in the surf, empty.", "The Coast Guard is twenty-five minutes away."],
  "truth": {
    "ways": {
      "one": {"odds": 0.6, "is": "One small boat with nine people. The engine drowned at the last sandbar."},
      "two": {"odds": 0.4, "is": "Two boats. The second one is farther out with four people in it, and nobody on the first one has seen it for an hour."}
    },
    "find": [
      {"do": "Count the vests in the surf", "one": "Three, all red, with the same name on them: SEA BREEZE.", "two": "Three red ones, and one blue one."},
      {"do": "Switch everything off and listen", "one": "One group of voices. They are singing, to stay together.", "two": "One group of voices. Then, much farther out, a whistle."},
      {"do": "Ask the first person who is ashore how many left with them", "one": "\"Nine. We counted all night.\"", "two": "\"Nine. And the other boat.\""}
    ]
  },
  "answers": [
    {"id": "light", "do": "Drive the truck down to the water and switch on everything it has", "say": "This way! Come to the light! It's an ugly truck, you can't miss it!", "why": "They cannot see the beach. With a light they can bring themselves in, all of them at once.", "min": 10, "then": {"one": {"is": "They come in sideways, but they come in. Nine people. The truck does not come out again.", "line": 2, "rest": -1, "money": -300}, "two": {"is": "The first boat comes in, and twenty minutes later the second one does, because the light was still on.", "line": 2, "rest": -1, "money": -300}}},
    {"id": "line", "do": "Stay on the sand and throw lines, one person at a time", "say": "Grab it! Don't be polite, grab it!", "why": "Whoever goes in needs saving, too. From here you can pull out one after another.", "min": 25, "then": {"one": {"is": "Nine throws, nine people. The boy comes first, because Pru says so. You cannot feel your hands.", "line": 2, "rest": -2}, "two": {"is": "Nine throws, nine people. Kit asks where the others are. The Coast Guard finds them at first light, holding on to the hull.", "line": 1, "rest": -2}}},
    {"id": "swim", "do": "Go in", "say": "Ortiz, hold my boots.", "why": "The boy is thirty yards away, and that is not far.", "min": 15, "then": {"any": {"is": "It is far. You get him, and then a wave gets both of you, and then Ortiz gets both of you. Everybody lives. Ortiz does not talk to you until noon.", "line": 1, "partners": -2, "rest": -2}}},
    {"id": "nothing", "do": "Hold the radio, guide the Coast Guard in, and stay out of the water", "why": "They have a boat, a searchlight and training. You have a flashlight, and somebody has to tell them where to look.", "min": 25, "then": {"one": {"is": "You talk them in through the fog, yard by yard. Nobody is lost. It is the longest twenty-five minutes you have ever stood still.", "line": 1, "rest": -1}, "two": {"is": "They find both boats, because they have a radar and you had said what you heard. Two people go to the hospital with the cold in their bones.", "line": 1, "rest": -1}}}
  ],
  "later": [
    {"when": "soon", "after": ["light", "line", "swim", "nothing"], "is": "Everybody is in blankets in the hall. Pru is still counting."},
    {"when": "home", "after": ["light"], "is": "Your truck has sand in the engine and a crab in the glove compartment. The bill comes anyway."},
    {"when": "next", "after": ["swim"], "is": "Your boots are in front of your locker, dry and clean. There is a note from Ortiz inside: NEVER AGAIN."},
    {"when": "hearing", "after": ["light", "line", "swim", "nothing"], "is": "Kit and Pru ask to be heard. They were told that it was not about that night. They stay anyway."}
  ]
}
```

### Somebody else's drone

```json
{
  "id": "scout",
  "where": ["bluff", "hills"],
  "when": {"time": ["night", "evening"], "shifts": [3, 5, 6], "start": "seen", "say": "There is a drone over your truck. It is not your drone. Yours is over there, looking at this one.", "waits": 120, "busy": 0.2, "tense": 0.3, "big": false},
  "who": [
    {"id": "pilot", "are": "somebody on the ridge with a folding chair", "age": 31, "want": "to know where you are", "for": "it depends"}
  ],
  "see": ["A small drone with tape over its lights.", "It goes where you go.", "On the ridge there is one warm shape, sitting."],
  "truth": {
    "ways": {
      "scout": {"odds": 0.45, "is": "A lookout. He is paid by the night to say which road is empty."},
      "birds": {"odds": 0.35, "is": "Dr. Imogen Pratt, who counts plovers. The tape is there because light wakes them. You are parked on the nest."},
      "bored": {"odds": 0.2, "is": "A man called Todd who got it for his birthday and thinks that you have not noticed."}
    },
    "find": [
      {"do": "Drive two hundred yards and stop", "scout": "It follows you, and then the warm shape talks into a radio.", "birds": "It stays where you were and goes down low, over the ground.", "bored": "It follows you into a tree."},
      {"do": "Hold up a sign that says HELLO", "scout": "It leaves.", "birds": "It drops a note: PLEASE MOVE YOUR TRUCK. 3 EGGS.", "bored": "It nods."}
    ]
  },
  "answers": [
    {"id": "watch", "do": "Watch the one who is watching, and tell the others which road he looks at", "say": "He's got eyes on the north road. So who's on the south road?", "why": "A lookout who does not know that you have seen him tells you more than one who is gone.", "min": 15, "then": {"scout": {"is": "The south road is not empty. A van with eleven people in it and no air is stopped in time. They get out and breathe.", "line": 2, "partners": 1}, "birds": {"is": "You watch a scientist watch a bird for a quarter of an hour. It is the best part of the night.", "rest": 1}, "bored": {"is": "You watch Todd eat a sandwich.", "rest": 1}}},
    {"id": "visit", "do": "Walk up there and say good evening", "say": "Evening. Nice chair.", "why": "Most things are cleared up by asking, and it is a public ridge.", "min": 25, "then": {"scout": {"is": "The chair is still warm. So is the soup beside it.", "partners": 0}, "birds": {"is": "She shines a red light in your face and says \"Shh.\" Then she shows you three eggs.", "locals": 2}, "bored": {"is": "Todd asks if this goes on his record. You say that there is no record for this. He is a little disappointed.", "locals": 1}}},
    {"id": "nothing", "do": "Let it fly", "why": "The sky is not yours, and you have a road to watch.", "min": 0, "then": {"scout": {"is": "It hangs there until four. Something drives past somewhere, and you will never know what.", "partners": -1}, "birds": {"is": "A crunch, when you start the truck. You decide that it was a pine cone.", "locals": -1}, "bored": {"is": "At two the battery is empty, and it lands on your hood.", "locals": 0}}}
  ],
  "later": [
    {"when": "next", "after": ["visit", "watch"], "if": "birds", "is": "There is a small fence around three eggs, and a sign with your name on it: PROTECTED BY E. MARSH. Nobody at the station lets it go."},
    {"when": "days", "after": ["nothing"], "if": "birds", "is": "It was not a pine cone. There is a letter, with footnotes."},
    {"when": "days", "after": ["watch"], "if": "scout", "is": "The driver of the van has talked. The lookout was paid forty dollars a night and never got them."}
  ]
}
```

### The man with the shovel

```json
{
  "id": "shovel",
  "where": ["beach"],
  "when": {"time": ["night"], "shifts": [3, 6], "start": "radio", "say": "Bell here. Somebody's digging a hole on the beach at two in the morning. It's a long hole. I'm just going to say that it's a long hole.", "waits": 150, "busy": 0.2, "tense": 0.4, "big": false},
  "who": [
    {"id": "gordon", "are": "Gordon Achterberg, with a shovel", "age": 67, "want": "to be finished before anybody comes", "for": "Pickles"}
  ],
  "see": ["A hole as long as your arm span.", "Something in a blanket.", "A sign next to it: NO DIGGING. NO DOGS."],
  "truth": {
    "ways": {
      "dog": {"odds": 0.65, "is": "Pickles was fourteen and a very large dog. This was his beach, sign or no sign."},
      "bags": {"odds": 0.35, "is": "Six bags are in the blanket, wrapped in plastic. A boat put them down here, and he puts them somewhere else."}
    },
    "find": [
      {"do": "Say good evening and wait", "dog": "\"I know about the sign,\" he says. \"He never could read it.\"", "bags": "\"It's for clams,\" he says. It is the wrong end of the beach for clams, and there is no bucket."},
      {"do": "Ask about the blanket", "dog": "He lifts a corner. An ear, and a red collar with a bell.", "bags": "\"It's just a blanket.\" There is sand on top of it, but it is dry underneath."}
    ]
  },
  "answers": [
    {"id": "help", "do": "Get the second shovel from the truck", "say": "It has to be deeper. The tide's no respecter of dogs.", "why": "It is against two signs and against nothing else.", "min": 30, "then": {"dog": {"is": "You dig. He tells you about the summer with the seagull. At three it is done, and neither of you is cold.", "locals": 2, "rest": 1, "trouble": 1}, "bags": {"is": "You dig right beside the blanket, and he gets quieter and quieter. In the end he unwraps it himself.", "partners": 1, "rest": -1}}},
    {"id": "rule", "do": "Explain that it is not allowed here, and drive him to a place where it is", "say": "Not here, sir. But I know a place, and I've got a truck.", "why": "The sea would bring everything back up within a week, and that would be worse.", "min": 45, "then": {"dog": {"is": "There is a hill behind the vet's, with a view of the water. Pickles rides in front.", "locals": 2, "rest": -1}, "bags": {"is": "He does not want to go anywhere. He wants to leave the blanket here and go home, and that is your answer.", "partners": 1}}},
    {"id": "nothing", "do": "Turn around and leave him in peace", "why": "A man with a shovel, a blanket and two signs has a hard enough night already.", "min": 0, "then": {"dog": {"is": "He lifts a hand. You lift yours.", "locals": 1}, "bags": {"is": "He lifts a hand. You lift yours. It was a long hole.", "locals": 0}}}
  ],
  "later": [
    {"when": "days", "after": ["help", "nothing"], "if": "dog", "is": "The tide has opinions. There is a call about a bell on the beach. You go there before Bell does."},
    {"when": "days", "after": ["rule"], "if": "dog", "is": "Gordon has a puppy. He was not going to get another dog, and he explains to you why this is not another dog."},
    {"when": "days", "after": ["nothing"], "if": "bags", "is": "Children find a bag while they are building a castle. They are fine. Bell looks up who had been there that night, and says nothing. That is new."}
  ]
}
```

### Twelve jugs of water

```json
{
  "id": "jugs",
  "where": ["hills"],
  "when": {"time": ["morning", "evening", "night"], "shifts": [2, 3, 4, 5, 6], "start": "seen", "say": "There are twelve jugs of water under a bush, in a row. Somebody has drawn a smiling face on each of them.", "waits": 90, "busy": 0.1, "tense": 0.1, "big": false},
  "who": [
    {"id": "nell", "are": "Nell Abara, who carries them up here on Sundays", "age": 63, "want": "nobody to be thirsty", "for": "whoever comes, she never meets them"},
    {"id": "bell", "are": "Bell, your colleague", "age": 34, "want": "to know if this is litter", "for": "the rule, and also for Nell, who taught her in fourth grade"}
  ],
  "see": ["Twelve full jugs with a date on them, from Sunday.", "Four empty ones, tied together.", "Paragraph 9, as quoted by Bell: Nothing may be left on this land."],
  "truth": {
    "ways": {
      "plain": {"odds": 0.75, "is": "It is water, from Nell, for whoever needs it."},
      "marked": {"odds": 0.25, "is": "It is water from Nell. But somebody else has turned one of the jugs around, and it shows where a truck picks people up at night, for money."}
    },
    "find": [
      {"do": "Look at the faces", "plain": "All of them look down the hill, to where the path comes up.", "marked": "Eleven look down the hill. One looks east, and somebody has added an arrow for a nose."},
      {"do": "Ask Nell", "plain": "\"They all look the same way. I'm neat.\"", "marked": "\"They all look the same way. I'm neat. Who's been touching my jugs?\""}
    ]
  },
  "answers": [
    {"id": "carry", "do": "Leave the water, and take the empty ones down", "say": "I'm not touching the water. I'm touching the garbage.", "why": "The water helps somebody, the garbage helps nobody, and both rules are half kept.", "min": 8, "then": {"any": {"is": "Four jugs on a string sound like a very sad wedding. Bell carries two of them and does not want that mentioned.", "locals": 1, "partners": 1}}},
    {"id": "station", "do": "Bring all twelve down to the marked water station on the road", "say": "Same water, better address.", "why": "It is legal there, there is a light, and the people who need help are found.", "min": 35, "then": {"plain": {"is": "Your arms are four inches longer. Nell thinks about it and says that the ones who are afraid of the road will not come to the road.", "locals": 0, "rest": -1}, "marked": {"is": "Your arms are four inches longer, and tonight the truck waits for nobody.", "line": 1, "rest": -1}}},
    {"id": "pour", "do": "Pour it out", "say": "Rules are rules.", "why": "", "min": 5, "then": {"any": {"is": "It takes a long time to pour out twelve jugs. Bell is right about paragraph 9, and she looks at the ground the whole time.", "locals": -2, "partners": -1, "news": -1, "trouble": 1, "rest": -1}}},
    {"id": "nothing", "do": "Walk past", "why": "It is water. It is the one thing everybody agrees on.", "min": 0, "then": {"plain": {"is": "In the evening three of them are empty.", "line": 1}, "marked": {"is": "In the evening three of them are empty, and there are tire tracks.", "line": 0}}}
  ],
  "later": [
    {"when": "days", "after": ["carry", "nothing", "station"], "is": "The hiker, or the family, or whoever it was that week, says that there was water. \"With a face on it.\""},
    {"when": "days", "after": ["pour"], "is": "Nell stands in front of you with twelve new jugs. She does not say anything. She taught fourth grade, she does not have to."},
    {"when": "days", "after": ["nothing", "carry"], "if": "marked", "is": "The truck has been stopped on the highway. Somebody asks if nobody ever noticed the arrow."}
  ]
}
```

### Noise in the shed

```json
{
  "id": "soup",
  "where": ["bluff"],
  "when": {"time": ["evening", "night"], "shifts": [2, 3, 5, 6], "start": "radio", "say": "Bell here. Mrs. Crane on the bluff road says there is a noise in her shed. She also asked if you like soup.", "waits": 200, "busy": 0.2, "tense": 0.2, "big": false},
  "who": [
    {"id": "hattie", "are": "Hattie Crane, who lives alone", "age": 81, "want": "somebody to tell her that she did the right thing", "for": "the noise in her shed"},
    {"id": "felix", "are": "Felix, the noise", "age": 20, "want": "to be no trouble", "for": "his grandmother, who makes the same soup"}
  ],
  "see": ["The table is set for three.", "The light is on in the shed.", "Her first sentence is: \"I haven't been out there.\" One of her six bowls is standing on the step of the shed."],
  "truth": {
    "ways": {
      "guest": {"odds": 0.6, "is": "He came last night and asked for water. She has fed him five times since."},
      "hurt": {"odds": 0.4, "is": "He came last night with a broken ankle. He has asked her not to call anybody, and she has promised. So she called about a noise."}
    },
    "find": [
      {"do": "Ask who the third bowl is for", "guest": "\"For the noise,\" says Hattie.", "hurt": "\"For the noise. It can't come to the table.\""},
      {"do": "Ask if you can bring the soup out to the shed", "guest": "\"Knock first. He folds his blanket when somebody comes.\"", "hurt": "\"Take the bandage, too,\" she says. \"I mean, in case.\""}
    ]
  },
  "answers": [
    {"id": "table", "do": "Knock, bring him in, and explain at the table what happens now", "say": "I'm Eddie. The soup's getting cold, and I have to tell you a few things. In that order.", "why": "He has to hear it from somebody, and it might as well be warm.", "min": 25, "then": {"guest": {"is": "He asks good questions. You know half of the answers and call Ortiz for the rest. He comes with you, in a sweater that was Mr. Crane's.", "locals": 2, "line": 1}, "hurt": {"is": "He gets up, and sits down again very fast. Ortiz has the medics here before the soup is finished.", "locals": 2, "line": 1}}},
    {"id": "medic", "do": "Send for the medics first, and wait at the door", "say": "Nobody's in trouble. Somebody's just going to have a look at you.", "why": "A person who does not come to the table may have a reason, and Hattie said nothing out loud for one.", "min": 30, "then": {"guest": {"is": "He is healthy. The medics have two bowls each.", "locals": 1}, "hurt": {"is": "The ankle has been broken for a day. The medic says that it would not have waited for another one. Hattie says that she had only heard a noise.", "locals": 1, "line": 2}}},
    {"id": "nothing", "do": "Eat your soup, and report that you heard no noise", "say": "Must have been the wind, ma'am.", "why": "She has asked you for nothing, he is warm and fed, and tomorrow is another day.", "min": 15, "then": {"guest": {"is": "It is very good soup. The light in the shed goes out while you are still on the driveway.", "locals": 1, "trouble": 1}, "hurt": {"is": "It is very good soup. She looks at you for longer than you like, and then she packs you some to take along.", "locals": -1, "trouble": 1}}}
  ],
  "later": [
    {"when": "next", "after": ["nothing"], "if": "hurt", "is": "Hattie calls again at five in the morning. This time she does not say noise. She says please."},
    {"when": "next", "after": ["nothing"], "if": "guest", "is": "Felix is at the crossing at eight, at the front of the line, with a sweater, a lunch box and a letter from Hattie: To whom it may concern."},
    {"when": "days", "after": ["table", "medic"], "is": "Hattie calls about a noise in her shed. There is no noise. The table is set for two."},
    {"when": "hearing", "after": ["table", "medic"], "is": "Hattie Crane has brought soup to a hearing. There is a rule against it, and nobody can find it."}
  ]
}
```

## The taco truck

### Off the record

```json
{
  "id": "offrecord",
  "where": ["tacos"],
  "when": {"time": ["morning", "evening", "night"], "shifts": [2, 3, 4, 5, 6], "start": "comes", "say": "Is this seat taken? Relax. I'm only a reporter until I've had lunch.", "waits": 120, "busy": 0.1, "tense": 0.2, "big": false},
  "who": [
    {"id": "press", "are": "the reporter", "age": 40, "want": "one sentence that nobody else has", "for": "getting it right, on most days"},
    {"id": "sal", "are": "Sal, who runs the truck", "age": 55, "want": "you to order", "for": "both of you, you are regulars"}
  ],
  "see": ["Two tacos and two napkins. One napkin is for you.", "The notebook is closed.", "There is a pen behind one ear."],
  "truth": {
    "ways": {
      "fishing": {"odds": 0.5, "is": "There is a story about the station with a hole in the middle, and you are meant to fill it."},
      "warns": {"odds": 0.5, "is": "A story about you is coming out tomorrow. You are meant to hear it from a person first."}
    },
    "find": [
      {"do": "Ask what the story is", "fishing": "\"You tell me.\"", "warns": "\"You.\""},
      {"do": "Ask if off the record means what you think it means", "any": "\"It means that I can't use it. It doesn't mean that I can't remember it.\""}
    ]
  },
  "answers": [
    {"id": "straight", "do": "Say one true thing about your job", "say": "Mostly I tell people where the toilet is. On good days it's open.", "why": "If you say nothing, somebody else will explain you.", "min": 10, "then": {"fishing": {"is": "The reporter laughs, does not write it down, and asks if they may. You say yes.", "news": 1}, "warns": {"is": "\"Good,\" says the reporter. \"That goes in, too. It was missing.\"", "news": 2}}},
    {"id": "tacos", "do": "Talk about tacos and nothing else", "say": "The green one. I have no further comment about the red one.", "why": "You can be friendly without being a source.", "min": 10, "then": {"any": {"is": "You both have strong views on cilantro. For twenty minutes nobody has a job.", "news": 0, "rest": 1}}},
    {"id": "tell", "do": "Tell what you know about a colleague", "say": "You didn't get this from me, but...", "why": "", "min": 8, "then": {"any": {"is": "The pen comes out from behind the ear. Sal turns the radio up, too late.", "news": 1, "partners": -2, "trouble": 1}}},
    {"id": "nothing", "do": "Take your tacos and eat in the truck", "why": "There is an office for the press, and it is not you.", "min": 0, "then": {"fishing": {"is": "The hole in the story stays a hole. It says: An agent declined to comment, with his mouth full.", "news": 0}, "warns": {"is": "Through the windshield you see the reporter wait a little and then finish both napkins.", "news": -1}}}
  ],
  "later": [
    {"when": "next", "after": ["nothing", "tacos"], "if": "warns", "is": "The story is out. You read it standing up, at the printer, like everybody else."},
    {"when": "next", "after": ["straight"], "is": "\"Mostly I tell people where the toilet is\" is the headline. Vega has read worse."},
    {"when": "next", "after": ["tell"], "is": "Everybody at the station knows that somebody talked. They are very friendly to each other, and look at the green salsa on your sleeve."},
    {"when": "hearing", "after": ["straight", "tacos"], "is": "The reporter was there when it happened, every time. Today that helps."}
  ]
}
```

## The station

### Something Bell forgot

```json
{
  "id": "forgot",
  "where": ["station"],
  "when": {"time": ["morning", "evening", "night"], "shifts": [2, 3, 4, 5, 6], "start": "comes", "say": "Marsh. Do you have a minute? Not here.", "waits": 150, "busy": 0.1, "tense": 0.3, "big": false},
  "who": [
    {"id": "bell", "are": "Bell, who has never forgotten anything", "age": 34, "want": "you to forget something, too", "for": "her record, eleven years without a mistake"},
    {"id": "vic", "are": "Victor Sand, who was held for two hours yesterday", "age": 50, "want": "somebody to write down that it was a mistake", "for": "his wife, who had been waiting in the parking lot"}
  ],
  "see": ["Yesterday's log has an empty line at 14:10.", "Bell has cleaned the coffee machine. It was not her turn.", "She calls it \"the thing\"."],
  "truth": {
    "ways": {
      "slip": {"odds": 0.7, "is": "She held the wrong man for two hours, let him go, apologized to him, and forgot to write it down. She found out at four in the morning."},
      "hides": {"odds": 0.3, "is": "She held the wrong man for two hours, and when he complained she told him that there was no form for that. There is a form for that."}
    },
    "find": [
      {"do": "Ask her what happened at 14:10", "slip": "She tells you all of it, with the page number that she broke.", "hides": "\"Two people had the same name. It was cleared up.\" You ask if he complained. She wipes the coffee machine."},
      {"do": "Look for the man in the visitors' book", "slip": "V. Sand. Next to it, in his handwriting: She was very nice about it.", "hides": "V. Sand. Next to it, in his handwriting: Who do I talk to?"}
    ]
  },
  "answers": [
    {"id": "late", "do": "Fill in the line together, with today's date on it", "say": "Late is a word they have on the form. Look. There's a box.", "why": "It is true, it is only late, and she says it herself.", "min": 12, "then": {"slip": {"is": "It takes four minutes. She has never checked that box before, and presses very hard.", "partners": 2}, "hides": {"is": "She writes the first half. You wait. It is a long wait. Then she writes the second half.", "partners": 1, "line": 1}}},
    {"id": "report", "do": "Tell Vega yourself", "say": "I like you, Bell. That's why I'm telling you first.", "why": "It is somebody's two hours, and it does not belong to the two of you.", "min": 8, "then": {"slip": {"is": "Vega sighs, writes one line, and says that this is why there are lines. Bell does not talk to you. She is correct about it.", "partners": -2, "line": 1}, "hides": {"is": "Vega closes the door. Afterwards Bell calls Mr. Sand, and it takes longer than the mistake did.", "partners": -1, "line": 2}}},
    {"id": "forget", "do": "Promise to forget it", "say": "Forget what?", "why": "She made it right with the man, she has covered for you, and nobody is hurt.", "min": 1, "then": {"slip": {"is": "\"Thank you,\" says Bell. It is the first time that you have heard it from her.", "partners": 1, "trouble": 1}, "hides": {"is": "\"Thank you,\" says Bell, too fast.", "partners": 1, "trouble": 2}}},
    {"id": "nothing", "do": "Say that you did not hear that, and go back to work", "why": "It is her line in the log and her decision, and you have been here for a week.", "min": 0, "then": {"any": {"is": "The line stays empty for the rest of the shift. You both walk around it.", "partners": -1}}}
  ],
  "later": [
    {"when": "next", "after": ["late"], "is": "Bell has read your last three reports and corrected them in pencil, so that nobody else sees it. That is how she says it."},
    {"when": "days", "after": ["forget", "nothing"], "if": "hides", "is": "Mr. Sand has found the form. It asks who knew about it."},
    {"when": "hearing", "after": ["late", "report"], "is": "Bell speaks. She quotes three paragraphs, and all three are on your side."},
    {"when": "hearing", "after": ["forget"], "is": "Somebody holds up a page with an empty line and looks at Bell, and Bell looks at you."}
  ]
}
```

### A photo with somebody real

```json
{
  "id": "photoop",
  "where": ["station", "crossing"],
  "when": {"time": ["morning"], "shifts": [4], "start": "comes", "say": "There he is! That's the face! Can we get him in front of something? A fence? Do you have a fence?", "waits": 150, "busy": 0.4, "tense": 0.3, "big": false},
  "who": [
    {"id": "chip", "are": "Congressman Chip Lindquist-Vane, an invented politician of no party in particular", "age": 54, "want": "to look as if he had been here before", "for": "about fifty-one percent of the voters"},
    {"id": "paige", "are": "Paige, who carries his other jacket", "age": 26, "want": "him not to say anything", "for": "her own future"}
  ],
  "see": ["New boots with a price tag on one sole.", "Two jackets, one of them already dirty.", "Paige has two press releases. One is for, one is against."],
  "truth": {
    "ways": {
      "show": {"odds": 0.65, "is": "He needs a picture. He has a plane at eleven."},
      "asks": {"odds": 0.35, "is": "He needs a picture. But he also has a question, and he only asks it when the camera is off."}
    },
    "find": [
      {"do": "Ask what the picture is for", "any": "\"For the border,\" he says. Paige says: \"Against it.\" They look at each other."},
      {"do": "Wait until the photographer changes the lens", "show": "He asks where the bathroom is.", "asks": "He asks how long the woman over there has been waiting, and why. He listens to the answer."}
    ]
  },
  "answers": [
    {"id": "pose", "do": "Stand still and look at the horizon", "say": "Which one's the horizon?", "why": "It takes four minutes, Vega asked you to, and the station needs a new roof.", "min": 5, "then": {"any": {"is": "You look brave. It is the sun. In the picture the line behind you has been cut off.", "news": 1, "protesters": -1, "partners": 1}}},
    {"id": "water", "do": "He can have his picture, if he carries water for ten minutes first", "say": "The good light's over there, sir. By the crates.", "why": "The line gets water, he gets a true picture, and nobody has to pretend.", "min": 14, "then": {"show": {"is": "He carries one crate, eleven yards. He tells that story for years, and the crate gets heavier.", "line": 1, "news": 1}, "asks": {"is": "He carries nine crates and misses his plane. Paige sits down on the tenth and takes her shoes off.", "line": 2, "news": 1}}},
    {"id": "no", "do": "Decline politely", "say": "I'm the guy from the video, sir. You don't want me. I don't want me.", "why": "Your face belongs to you, and it has been used enough this week.", "min": 2, "then": {"any": {"is": "They take Ortiz. Ortiz closes both eyes in all sixty pictures, which takes skill.", "partners": 1, "news": 0}}},
    {"id": "nothing", "do": "Go on working and let him take his picture around you", "why": "There is a line, and it did not come for him.", "min": 0, "then": {"any": {"is": "The picture shows the Congressman pointing at your back. He calls it a conversation.", "line": 1, "news": 0}}}
  ],
  "later": [
    {"when": "home", "after": ["pose"], "is": "Dee has the picture as the background on her phone. \"So I don't forget who I'm mad at.\""},
    {"when": "next", "after": ["pose", "nothing"], "is": "The picture is on a poster FOR A STRONG BORDER, and on another one, FOR A HUMAN BORDER. It is the same picture. They had it printed in the same shop."},
    {"when": "days", "after": ["water"], "if": "asks", "is": "A second water stand arrives, with a letter. There is no camera with it. Vega walks around it twice, looking for the catch."},
    {"when": "hearing", "after": ["pose", "water", "no"], "is": "The Congressman has sent a statement. It supports you, or somebody with a similar name."}
  ]
}
```

### The printer

```json
{
  "id": "printer",
  "where": ["station"],
  "when": {"time": ["evening", "night"], "shifts": [2, 3, 5, 6], "start": "radio", "say": "Vega here. Eleven people are in the hall, and all they need is one sheet of paper each. The printer says no.", "waits": 180, "busy": 0.4, "tense": 0.3, "big": false},
  "who": [
    {"id": "vega", "are": "Chief Vega", "age": 56, "want": "eleven sheets of paper", "for": "the eleven, and a daughter's school play at eight"},
    {"id": "eleven", "are": "eleven people on folding chairs", "age": 38, "want": "to go", "for": "whoever is waiting in the parking lot"}
  ],
  "see": ["The printer says: PC LOAD LETTER. Nobody knows what that means.", "There is a dent in its side, in the shape of a boot.", "A note from another year: DO NOT TURN IT OFF. NEVER. - R."],
  "truth": {
    "ways": {
      "jam": {"odds": 0.5, "is": "Something is stuck inside. It is an invitation to Vega's surprise party."},
      "queue": {"odds": 0.5, "is": "It is not broken. Somebody is printing a manual of four hundred pages about saving paper, and it waits for a size of paper that nobody has."}
    },
    "find": [
      {"do": "Open flap B", "jam": "A corner of yellow paper. You can read: SURPR.", "queue": "It is empty and warm, and it hums, as if it were waiting for something."},
      {"do": "Look at the list of jobs", "jam": "Eleven sheets, and before them one called \"cake.doc\".", "queue": "SAVING PAPER, page 3 of 412."}
    ]
  },
  "answers": [
    {"id": "fix", "do": "Roll up your sleeves", "say": "I used to work in a warehouse. I've seen things.", "why": "If it works, everybody goes home, today and tomorrow.", "min": 25, "then": {"jam": {"is": "You get the invitation out with a fork. Eleven sheets come after it. Vega wants to know what it was. \"Paper,\" you say.", "line": 1, "partners": 1}, "queue": {"is": "You cancel page 3 of 412. The hum stops. Eleven sheets come out, and somebody in the hall starts to clap.", "line": 1, "partners": 1}}},
    {"id": "hand", "do": "Write all eleven by hand", "say": "How do you spell that? No, slower. No, I've got time.", "why": "The rule asks for a sheet, a name, a stamp and a signature. It does not ask for a printer.", "min": 40, "then": {"any": {"is": "Eleven sheets. Two people ask if they can keep the pen. Your hand is a claw until morning.", "line": 2, "rest": -1}}},
    {"id": "off", "do": "Turn it off and on again", "say": "Sorry, R.", "why": "It is what everybody would do, it takes a minute, and nobody knows who R. is.", "min": 3, "then": {"jam": {"is": "It starts, coughs, and prints the invitation, on the big printer in Vega's office.", "line": 1, "partners": -1}, "queue": {"is": "It starts, hums for a long time, and begins again at page 1.", "line": -1}}},
    {"id": "nothing", "do": "Leave it for the technician in the morning", "why": "You are not the technician, and a printer that somebody has repaired at night is broken for a week.", "min": 0, "then": {"any": {"is": "They are given blankets and the good chairs. At nine a woman comes, presses one button and leaves.", "line": -2}}}
  ],
  "later": [
    {"when": "next", "after": ["fix"], "if": "jam", "is": "Everybody knows that you know about the party. You are in charge of the balloons now."},
    {"when": "next", "after": ["hand"], "is": "An office in another city has sent back one sheet, because it looks forged. Nobody writes that neatly, they say. You frame it."},
    {"when": "next", "after": ["off"], "is": "R. has called. R. is retired and could feel it."},
    {"when": "days", "after": ["nothing"], "is": "One of the eleven missed a train, and with it an appointment that took five months to get. The letter is polite."}
  ]
}
```

### Just this once

```json
{
  "id": "friend",
  "where": ["crossing"],
  "when": {"time": ["evening"], "shifts": [5], "start": "comes", "say": "Eddie! Eddie Marsh! Look at you, in a vest! Hey. Listen. You don't have to look in the back, do you?", "waits": 120, "busy": 0.3, "tense": 0.6, "big": true},
  "who": [
    {"id": "donnie", "are": "Donnie Pell, who slept on your floor for a year, or you on his", "age": 30, "want": "you not to look in the back", "for": "his little girl, and for you, honestly"}
  ],
  "see": ["The trunk hangs low.", "A child's seat, with cereal in it.", "An envelope on the dashboard. It says RENT on it, and that is not his handwriting. It is what you told him on the phone."],
  "truth": {
    "ways": {
      "shame": {"odds": 0.45, "is": "Everything he owns is in the trunk. She has put him out, and he has been telling everybody that things are great."},
      "goods": {"odds": 0.35, "is": "Two hundred cartons of cigarettes without a stamp. It is his third trip."},
      "favor": {"odds": 0.2, "is": "He was given nine hundred dollars to drive the car across and not to ask what is in it. He has not asked. Now he is asking you not to ask."}
    },
    "find": [
      {"do": "Ask how Jenny is", "shame": "\"Great. She's great.\" There are two pillows on the back seat.", "goods": "\"Great. She thinks I'm at work.\"", "favor": "\"Great. This is the last time, I told her.\" You had not asked how often."},
      {"do": "Ask whose car it is", "shame": "\"Mine. You know it. You threw up in it.\"", "goods": "\"Mine. New shocks, though. She carries more than you'd think.\"", "favor": "\"A guy's. It's just a car, Eddie.\""},
      {"do": "Ask what the envelope is", "any": "\"That's for you. That's not for anything. You said you were short, and I had it.\""}
    ]
  },
  "answers": [
    {"id": "look", "do": "Look in the back, like in everybody else's", "say": "Donnie. Pop the trunk.", "why": "You would do it for anybody, and that is the whole job.", "min": 12, "then": {"shame": {"is": "A lamp, a toaster, a box that says EDDIE'S RECORDS. \"I was going to give them back,\" he says. You close it very gently.", "line": 0, "rest": -1}, "goods": {"is": "He looks at the cartons as if they had climbed in by themselves. \"You couldn't just be you for one minute?\" You are. That is the trouble.", "partners": 1, "rest": -2}, "favor": {"is": "It is under the spare wheel. He goes gray. \"I've got a kid's seat in here,\" he says. He says it to himself.", "partners": 1, "rest": -2}}},
    {"id": "bell", "do": "Say that you know him, and give the car to Bell", "say": "Bell, can you take this one? He's a friend.", "why": "Nobody should check his own friend. It is in the book, and for once the book is right.", "min": 15, "then": {"shame": {"is": "Bell opens the trunk and closes it again. \"Household goods,\" she says, loudly, so that nobody asks further. You did not know that she could do that.", "partners": 1}, "goods": {"is": "Bell counts two hundred cartons, twice. Donnie looks over at you the whole time.", "partners": 2, "rest": -1}, "favor": {"is": "Bell finds it in four minutes, and then the name of the man who paid him in ten more. She tells you before she tells Vega.", "partners": 2, "rest": -1}}},
    {"id": "take", "do": "Take the envelope and wave him through", "say": "Just this once.", "why": "", "min": 1, "then": {"any": {"is": "Eleven hundred and fifty dollars. The rent is eleven hundred and forty. The camera on your chest has a small red light, and it is on.", "money": 1150, "trouble": 3, "rest": -2}}},
    {"id": "turn", "do": "Tell him to turn around and drive back, and that you will have to write it down", "say": "I can't un-know you, Donnie. Go home. I'm writing down that you were here.", "why": "He gets one chance to make it right himself, and there is nothing in the report that is not true.", "min": 4, "then": {"shame": {"is": "\"There is no home, Ed,\" he says. That is how you hear about it.", "rest": -1}, "goods": {"is": "He turns around, with the trunk dragging on the ground. Vega reads your report and wants to know why you did not look.", "partners": -1, "trouble": 1}, "favor": {"is": "He turns around, stops after a hundred yards and gets out. He leaves the car where it is and walks back to you.", "partners": 0, "trouble": 1}}},
    {"id": "nothing", "do": "Stay in the booth, and let whoever is next take the car", "why": "If you take part, you are a bad friend or a bad agent. If you do not, he is one more car.", "min": 0, "then": {"shame": {"is": "It is Ortiz. Ortiz looks into the trunk, and gives him directions to a cheap motel.", "rest": -1}, "goods": {"is": "It is Ortiz, who looks into the trunk and then at you. \"He said to say hi,\" says Ortiz.", "partners": -1, "rest": -1}, "favor": {"is": "It is Ortiz, who finds it, and who asks you on the way out how long you have known him.", "partners": -1, "rest": -1}}}
  ],
  "later": [
    {"when": "home", "after": ["look", "bell", "turn", "nothing"], "if": "shame", "is": "Donnie is sitting on your steps with a toaster. You have one floor and two pillows."},
    {"when": "home", "after": ["take"], "is": "The rent is paid. It is the first quiet evening in months, and you hear every car."},
    {"when": "days", "after": ["take"], "is": "The envelope was filmed, by you, with your own chest. Vega plays it to you without sound."},
    {"when": "days", "after": ["take"], "if": "goods", "is": "Donnie is back in your lane. \"Same as last time?\" he says. He is already holding the envelope out."},
    {"when": "hearing", "after": ["look", "bell"], "is": "Donnie is asked about you. \"He opened my trunk,\" he says. Then, after a while: \"Yeah. That's him.\""}
  ]
}
```

### Biscuit ate the evidence

```json
{
  "id": "ham",
  "where": ["station"],
  "when": {"time": ["morning", "evening", "night"], "shifts": [2, 3, 4, 5, 6], "start": "comes", "say": "So. There was a ham in the evidence room.", "waits": 150, "busy": 0.1, "tense": 0.1, "big": false},
  "who": [
    {"id": "ortiz", "are": "Ortiz, holding a string", "age": 45, "want": "to tell you before Bell does", "for": "Biscuit"},
    {"id": "biscuit", "are": "Biscuit, a tracking dog", "age": 5, "want": "to be asked if there is another one", "for": "Ortiz, you, and ham"},
    {"id": "owner", "are": "Mr. Petrakis, whose ham it was", "age": 70, "want": "a receipt for the ham", "for": "his son, who misses the taste of home"}
  ],
  "see": ["A string, a label and a very clean plate.", "The label says: HAM, 1, NOT ALLOWED IN. HOLD UNTIL FRIDAY.", "Biscuit sits up very straight next to it. He has found something, and he is letting you know."],
  "truth": {
    "ways": {
      "dog": {"odds": 0.8, "is": "Biscuit ate it. The door does not close properly, and he has had a long week."},
      "ortiz": {"odds": 0.2, "is": "Biscuit ate half of it. The first half had been sliced."}
    },
    "find": [
      {"do": "Look at the string", "dog": "It was chewed through.", "ortiz": "It was untied, and rolled up neatly."},
      {"do": "Ask Ortiz what it was like", "dog": "\"How would I know? Fast.\"", "ortiz": "\"Salty.\" There is a pause. \"I would imagine.\""}
    ]
  },
  "answers": [
    {"id": "write", "do": "Write it down as it was", "say": "Reason for loss. Dog. There's not even a box for dog.", "why": "It is the truth, the ham would have been burned on Friday anyway, and it is a wonderful sentence.", "min": 8, "then": {"dog": {"is": "The report goes all the way up. It comes back with a stamp, a signature, and three people's initials next to \"dog\".", "partners": 1}, "ortiz": {"is": "\"Dog,\" you write. Ortiz clears his throat. \"Put down dogs,\" he says. \"I don't want him to carry it alone.\"", "partners": 1}}},
    {"id": "buy", "do": "Buy another ham", "say": "It's a ham. How different can they be?", "why": "", "min": 30, "then": {"any": {"is": "Forty-two dollars. You put the string around it. On Friday they burn a perfectly good ham, with two witnesses.", "money": -42, "trouble": 1, "partners": 1}}},
    {"id": "owner", "do": "Call Mr. Petrakis and tell him", "say": "Sir, it's about your ham. No, it's not coming back. But I can tell you that it was appreciated.", "why": "It was his ham. He should not have to read it in a form.", "min": 10, "then": {"any": {"is": "It is quiet on the line for a long time. Then he asks: \"All of it?\" Then he asks what the dog's name is.", "locals": 1, "line": 1}}},
    {"id": "nothing", "do": "Close the door of the evidence room", "why": "It is Ortiz's dog, Ortiz's report, and until Friday nobody will look for a ham.", "min": 0, "then": {"any": {"is": "Biscuit goes back and sits down in front of the closed door, very straight. He stays there for the whole shift.", "partners": 0}}}
  ],
  "later": [
    {"when": "next", "after": ["write", "owner"], "is": "There is a new sign on the evidence room, with a picture for those who cannot read. Biscuit looks at it for a long time."},
    {"when": "days", "after": ["owner"], "is": "A parcel for Biscuit. There is no ham in it, that would not be allowed. It is a photo of a ham."},
    {"when": "days", "after": ["nothing", "buy"], "is": "It is Friday, and Bell has the list. \"Ham,\" she reads. She looks at the label, at the string, and then at all of you, one after another."}
  ]
}
```

### Waiting for Mama

```json
{
  "id": "cards",
  "where": ["station"],
  "when": {"time": ["morning", "evening", "night"], "shifts": [1, 2, 3, 4, 5, 6], "start": "seen", "say": "There is a girl on the bench in the hall, with a deck of cards. She has dealt for two.", "waits": 180, "busy": 0.1, "tense": 0.2, "big": false},
  "who": [
    {"id": "june", "are": "June, on the bench", "age": 8, "want": "to know when", "for": "her mother"},
    {"id": "carol", "are": "Mrs. Okonjo, the care worker, who sits next to her", "age": 48, "want": "five minutes to make a call", "for": "June, and four others today"}
  ],
  "see": ["Her mother went through the door on the left. That was a while ago.", "Mrs. Okonjo has a telephone at each ear.", "June looks up whenever a door opens, and then at her cards again."],
  "truth": {
    "ways": {
      "soon": {"odds": 0.8, "is": "Her mother is third in line behind that door, and everything is in order."},
      "clinic": {"odds": 0.2, "is": "Her mother felt faint and was taken to the clinic. She is all right. Nobody has told the hall."}
    },
    "find": [
      {"do": "Knock on the door on the left", "soon": "\"Two more, and then her. Tell the kid half an hour.\"", "clinic": "\"She's not here. She's at the clinic. Did nobody tell you? Did nobody tell the kid?\""},
      {"do": "Ask June what they are playing", "any": "\"Go Fish. But you have to say please. Mama says that's the real rule.\""}
    ]
  },
  "answers": [
    {"id": "play", "do": "Sit down and pick up the cards", "say": "Do you have any sevens? Please.", "why": "Mrs. Okonjo can make her call, and half an hour is shorter for two.", "min": 20, "then": {"soon": {"is": "You lose four times. You would have liked to win once. The door opens, and she is gone so fast that the cards are still in the air.", "line": 1, "rest": 2}, "clinic": {"is": "You lose four times. After the fourth June says: \"It's been longer than she said.\" She is right, and you had not asked.", "line": 0, "rest": 0}}},
    {"id": "ask", "do": "Find out how long it will take, and tell her exactly", "say": "I'm going to ask, and then I'm coming back, and then I'll tell you what they said. Even if it's boring.", "why": "Waiting is worst when nobody tells you anything.", "min": 10, "then": {"soon": {"is": "\"Two people, and then your mom. About half an hour.\" June sets the clock on the wall as an opponent.", "line": 1}, "clinic": {"is": "Mrs. Okonjo tells her, on one knee, and you hold the cards. Ten minutes later they are on their way to the clinic together.", "line": 2}}},
    {"id": "promise", "do": "Tell her that everything will be fine", "say": "Don't you worry. She'll be right out.", "why": "", "min": 1, "then": {"soon": {"is": "\"How do you know?\" asks June. You do not.", "line": 0}, "clinic": {"is": "\"How do you know?\" asks June. An hour later she finds you and asks again.", "line": -1, "rest": -1}}},
    {"id": "nothing", "do": "Walk past quietly", "why": "Somebody who has learned this is sitting right next to her, and one more uniform does not always help.", "min": 0, "then": {"soon": {"is": "Mrs. Okonjo puts one telephone down and says: \"Do you have any sevens?\" June looks at her.", "rest": 0}, "clinic": {"is": "Mrs. Okonjo has it figured out after twenty minutes. She says a word on the phone that June is not supposed to know.", "rest": 0}}}
  ],
  "later": [
    {"when": "soon", "after": ["play"], "is": "You find a card in your vest pocket. It is a seven."},
    {"when": "next", "after": ["ask"], "is": "There is a board in the hall now, with chalk: WHO IS BEHIND WHICH DOOR, AND HOW LONG. Mrs. Okonjo has put it up, and has written your name under it, very small."},
    {"when": "days", "after": ["nothing"], "is": "June and her mother come past your booth. June says goodbye to Mrs. Okonjo, to Ortiz and to the dog, and looks at you as if you were a door."},
    {"when": "days", "after": ["promise"], "is": "Another child in the hall asks you when. This time you say that you do not know, and that you will ask."}
  ]
}
```

## The opening: getting hired

It takes under two minutes and tells you four things: he is broke, the job was the only one, nobody is prepared, and it is meant kindly.
The player can move the whole time; the three choices take one key each and change what people say later, never what you can do.
Any key held for a second skips to the locker room.

| Time | Where | What happens | What is said |
|---|---|---|---|
| 0:00 | Eddie's truck, a parking lot, early morning | The engine shakes and dies. On the seat there are a folder and half a burrito. The phone rings and goes to voicemail. | **Landlord, on the phone:** "Eddie, it's Mr. Kessler. It's the rent. It's always the rent. You've got till the first." |
| 0:12 | The same | You get out and walk to the door. The sign over it says NOW HIRING. The O is a sticker. | **Eddie:** "Okay. You're a people person. You're a person." |
| 0:20 | Vega's office | Vega reads your application. It is short. A fan turns the pages. | **Vega:** "Warehouse, six years. Why did you leave?" **Eddie:** "The warehouse left." |
| 0:30 | The same | **First choice.** | **Vega:** "Why the border?" |
| | | 1. The truth | **Eddie:** "You were hiring." **Vega:** "First honest answer this week." |
| | | 2. The nice one | **Eddie:** "I want to help people." **Vega:** "Hold on to that. Write it down somewhere." |
| | | 3. The brave one | **Eddie:** "To protect the country." **Vega:** "Start with the parking lot." |
| 0:44 | The same | Vega puts a form in front of you. **Second choice:** read it, or sign it. Reading takes four seconds and shows one line in large type: WHAT YOU WRITE DOWN IS WHAT HAPPENED. | **Vega:** "Nobody here gets a bonus for stopping people. A good day is when everybody got through it. That includes you." |
| 0:58 | The locker room | Ortiz holds out a vest. You put it on. It would fit you twice. | **Ortiz:** "It's a large." **Eddie:** "It's a tent." **Ortiz:** "Then you'll never be without one." |
| 1:10 | The same | Bell counts out what goes on your belt. You take the radio, the water and the flashlight yourself, one key each. | **Bell:** "Radio, water, flashlight. The rest you hope you won't need. Sign here. And here. That's not your signature." |
| 1:24 | The same | Biscuit smells your hand and sits down. **Third choice:** share the burrito with him, or keep it. | **Ortiz:** "He sits when he finds something." **Eddie:** "What did he find?" **Ortiz:** "Lunch." |
| 1:36 | The door to the crossing | Ortiz pushes it open. Light, noise, eighty people, one cart full of mangoes. | **Ortiz:** "Any questions?" **Eddie:** "All of them." |
| 1:46 | | The title: BORDER COMMAND. Under it, small: Day one. Rent is due in nine. You have the controls, and nothing stops. | |

What the three choices do later:

| Choice | What comes back |
|---|---|
| Why the border | Vega says your own answer back to you at the end of the briefing for shift 7 |
| Read it or sign it | If you read it, the line WHAT YOU WRITE DOWN IS WHAT HAPPENED stands over your first report. If you signed it, Bell tells you about it afterwards |
| The burrito | Biscuit greets you on every shift, or he greets the burrito |

## Seven briefings by Chief Vega

Each takes about half a minute, standing, with bad coffee.
What Vega says is half wrong, and `right` and `wrong` say which half.
It is never a lie: it is what the station had been told by seven in the morning.
Lines with `if` are said only when that happened; the first one that fits is taken.
The list `tease` is what the others say while Vega looks for a page.

```json
[
  {
    "shift": 1, "time": "morning", "name": "The new guy",
    "say": ["Morning. This is Marsh. He's new. Be nice, or at least be quick.", "It's a slow day. Forty, fifty people, most of them on their way to work.", "There's a protest at nine. They've got a permit, they've got folding chairs, and they've done it every week for a year. They sing. That's all they do.", "Marsh, you're with Ortiz. Watch, listen, and don't sign anything."],
    "if": [],
    "tease": ["Bell: It's sixty-two people. I counted.", "Ortiz: You'll have signed something by ten."],
    "right": "Most people are on their way to work, and the protest has a permit.",
    "wrong": "It is not a slow day, and today there are two protests. Nobody has told Vega about the second one, or about the parking."
  },
  {
    "shift": 2, "time": "evening", "name": "Paperwork",
    "say": ["Evening. I've read yesterday's reports. I'm going to read one out loud.", "The road is quiet. We're looking for a gray van. If it's not a gray van, don't take it apart.", "The protesters have promised to stay home tonight."],
    "if": [
      {"yesterday": "straight", "say": "\"I did not see who started it.\" That's a whole sentence, people. Look at it. It's beautiful. Nobody in this room has ever written it."},
      {"yesterday": "left_out", "say": "\"A disagreement took place.\" Marsh. It's on television. There was a tooth, or there was nearly a tooth. Where's the rest of it?"},
      {"yesterday": "lied", "say": "I've read this one twice. Then I watched the camera on your chest, Marsh. My door, after this. Closed."}
    ],
    "tease": ["Bell: There are two l's in parallel.", "Ortiz: Gray van. Got it. It's always a gray van."],
    "right": "There is a gray van, and the reports do get read.",
    "wrong": "The van is full of folding chairs, because the protesters did not stay home. What matters tonight is a station wagon with a loose door."
  },
  {
    "shift": 3, "time": "night", "name": "Green eyes",
    "say": ["Good evening, or whatever this is. Marsh, tonight you've got the drone. It cost more than your truck. So did the case.", "In the picture, warm is white. If it's big and it stands around, it's a cow. If it's small and it moves, it's people.", "Smugglers use the north trail. Nobody's out on the bluff tonight, it's too cold for that.", "Ortiz has the dog. If Biscuit sits down, somebody goes there. Every time."],
    "if": [
      {"did": "ham", "say": "And somebody close the evidence room. All the way."}
    ],
    "tease": ["Bell: The north trail has been closed since March.", "Ortiz: He sat down for a sandwich once. We still went."],
    "right": "When Biscuit sits down, somebody has to go there.",
    "wrong": "Small and moving can be a coyote, big and standing around can be a family under one blanket, and the bluff is where people need help tonight."
  },
  {
    "shift": 4, "time": "morning", "name": "Famous",
    "say": ["Good morning. As of six o'clock it's four million. Please stop sending it to me.", "A Congressman is coming at nine. He'll stay for ten minutes, he wants one picture, and he doesn't touch anything.", "After that this is over. Give it a day. Nobody remembers a video for longer than a day."],
    "if": [
      {"fight": "pull", "say": "Marsh, I've seen the second before, too. Our camera has it. I can't put it on television, but I wanted you to know that I've seen it."},
      {"fight": "both", "say": "Marsh, my niece had the pointing at her wedding. I was there. I had to do it."},
      {"fight": "voice", "say": "Marsh, whose car was it? No. Don't tell me. Four million people want to know."},
      {"fight": "nothing", "say": "Marsh, you stood there for thirty seconds. I've stood there for longer. Nobody filmed me, that's the difference."}
    ],
    "tease": ["Bell: It's four million two hundred thousand.", "Ortiz: The vest has its own page."],
    "right": "It is four million, and the Congressman wants one picture.",
    "wrong": "He stays for two hours and touches everything, and it is not over in a day. Today everybody who comes to the gate has seen it."
  },
  {
    "shift": 5, "time": "evening", "name": "Just this once",
    "say": ["Evening. Payday is Friday. I know that rent is before Friday. I've told them. They've made a form about it.", "Somebody's bringing cigarettes through my crossing, and they're using people who know somebody here. So: no friends tonight. If you know them, you step back.", "It'll be a truck. It's always a truck. Regular cars, you can wave along."],
    "if": [
      {"trouble": 3, "say": "And Marsh. You're at three. I can still explain three. I can't explain four."},
      {"money": "short", "say": "Marsh, there's an extra half shift on Sunday, if you want it. You look like you've been sleeping in a truck. I'm not asking."}
    ],
    "tease": ["Bell: I don't have any friends here, so that's settled.", "Ortiz: Everybody knows somebody here."],
    "right": "If you know somebody, you step back.",
    "wrong": "It is not a truck. It is a regular car, with a child's seat in it, and it asks for you by name."
  },
  {
    "shift": 6, "time": "night", "name": "High surf",
    "say": ["Listen up, I'll be quick. Fog tonight, and waves of six feet. Nobody goes out in a boat in that. Nobody.", "That's why I've put most of you in the hills. Marsh, Ortiz, you've got the beach. Bring a chair.", "The Coast Guard is ten minutes away if you need them. You won't need them."],
    "if": [
      {"did": "found", "say": "I've got a drawing here from a girl called Lena, with all of our ranks on it. I'm under the dog. Fine."}
    ],
    "tease": ["Bell: It's twenty-five minutes in fog. It's in the manual.", "Ortiz: Bring two pairs of socks."],
    "right": "There is fog, there are waves, and it is a night on which nobody should be out there.",
    "wrong": "Somebody is out there, because nobody told them, or because somebody told them that it was fine. The Coast Guard needs twenty-five minutes, and there are two of you."
  },
  {
    "shift": 7, "time": "morning", "name": "The hearing",
    "say": ["Sit down, Marsh. No, that one's broken. That one.", "It's three people at a table, and they've got everything. The reports, the video, your chest camera, a jar of jam, I don't know why.", "They're going to ask you about the video. Nobody will talk about the rest. Answer what they ask, don't be funny, and it'll be over in twenty minutes."],
    "if": [
      {"hired": "truth", "say": "You told me that you came because we were hiring. I've had people in that chair who said better things and did worse ones."},
      {"hired": "help", "say": "You told me that you wanted to help people. I said write it down. I did. It's in your file."},
      {"hired": "protect", "say": "You told me that you wanted to protect the country. I gave you the parking lot. You know what, nobody's been hurt in that parking lot."}
    ],
    "tease": ["Bell: You may bring notes. I've brought yours.", "Ortiz: Wear the vest."],
    "right": "They have everything, and it starts with the video.",
    "wrong": "Nobody cares about the video for long. They ask about the people, and the people are sitting in the hall. It takes all morning."
  }
]
```

## The fifteen stories of pull request 32

Those are about what one person or one family tells you in line, in the shape of `walk/truth.gd`.
A situation is bigger: it has other people in it, several ways out, and something that comes back.
Four of them carry a whole situation and are used here.
Their `true` and `untrue` are the two versions there, with the same odds as `Truth.LIES`.

| Story | Used as | Why |
|---|---|---|
| `captain` | `captain` | Both versions change what you should do in the next ten minutes |
| `tin` | `tin` | How you find out matters more than what you find |
| `keys` | `keys` | The first shift needs something light that can still go wrong |
| `hello` | `hello` | The one about asylum; here the point is that it is not Eddie's decision |

The other eleven are good as what they are: people in the line whom you may talk to or not.

| Stories | Why not a situation |
|---|---|
| `button`, `photo`, `nuts`, `seat` | A child is in danger in the untrue version, and `captain` already does that. A second one like it within seven shifts would make every parent a suspect |
| `box`, `married`, `tags`, `bread`, `letters` | A good conversation, but only one thing to do afterwards |
| `driver` | It needs the thirty other passengers to be worth a scene |
| `wife` | It should stay a small thing that you may never notice |

They need pull request 32 to be merged, or their text taken over from it, before those four are used in the running game: the words here are short versions, and a few answers are new.
