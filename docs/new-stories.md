# New stories and radio lines (draft)

Written 2026-12-24.
This is a draft to read and mark up: nothing here is in the game, and no game code was changed for it.
It holds 15 new odd stories in the shape of `Truth.ALL` in `walk/truth.gd`, and 40 radio lines in the shape of `walk/data/lines.json`.

## The rules they keep

- The first answer, the thing that does not fit, and the words under pressure are written once, so they are the same whether the story is true or not.
- What tells the two apart is what people say when they are calm, what somebody else says alone, and what comes out later.
- Nothing you notice is about nerves, a body, a face, a voice, clothes, a language or a country.
  It is always something they carry or two sentences that do not fit together.
- Clumsy wording is never the clue, because that would punish people for speaking a second language.
- How it turns out never depends on what you decided, because the same words follow "You let them through." and "You turned them back."
- A child is always safe in the end.
- Nobody on the radio is proud of an arrest or of turning people back, and no line says that people from somewhere are the problem.

## The stories at a glance

| Story | Who can have it | What is odd | True | Not true | Child or someone else in danger |
|---|---|---|---|---|---|
| `button` | mother and child | The child has the same name as a cat | Both are called Button | She picked up the wrong name | yes |
| `seat` | mother and child | Three tickets for two people | Grandma got off again | A man is watching them | yes |
| `box` | mother and child | A box nobody may talk about | A birthday cake | Nine sleeping parrots | no |
| `photo` | mother and child | Half of a family picture | The husband was torn off | The real mother was torn off | yes |
| `captain` | mother and child | Somebody called Captain | An invisible pirate | A driver who took the mother's phone | yes |
| `married` | two parents and a child | Married nine years, or since June | Both | Since Thursday | no |
| `nuts` | two parents and a child | A sandwich the child cannot eat | The father forgot | They are not the parents | yes |
| `tin` | anyone alone | A tin that must stay shut | A brother's ashes | Forty bank cards | no |
| `driver` | anyone alone | A passenger who drove the bus | The driver got sick | The passengers were left behind | no |
| `keys` | worker | More than thirty keys | The boss loses them | Thirty stolen trucks | no |
| `tags` | worker | Price tags on his own tools | He can still take them back | Taken from a shop | no |
| `wife` | older man | A dead wife who gives advice | He still talks to her | He still cashes her pension | no |
| `bread` | visitor | Bread that takes for days | A sourdough | A word for a package | no |
| `letters` | visitor | Thirty letters to thirty names | Mail for the whole street | Job offers that do not exist | no |
| `hello` | asking for asylum | Hunted, but home says hello | Hello is a signal | The people looking were cheated | no |

## The stories

The keys mean what they mean in `walk/truth.gd`.
Pairs in brackets are `[true, not true]`, and `then` starts with who tells you.

```gdscript
	"button": {"for": "pair", "who": "par", "q": "name", "danger": true,
		"first": "Button. We all say Button.", "also": ["kid", "you", "Button. No, wait, that's my cat."],
		"again": ["Button is what I say at home. The cat got the name second.", "That is the name I heard. Ask the child, if it matters so much."],
		"then": ["kid", "I'm Button and she's Button. When Mama calls, we both come.", "I was calling my cat when she found me. She never asked what I'm called."],
		"hot": "Button! I told you! What is wrong with Button?",
		"was": ["The child and the cat have shared the name for years. The aunt knew all about it.", "The woman was not the mother. She had heard the child calling a cat, and took it for the child's name. The child is back with the family."]},
	"seat": {"for": "pair", "who": "par", "q": "with", "danger": true,
		"first": "Just the two of us. We had a whole bench.", "see": "Three tickets, all for the same bus.",
		"again": ["The third one was my mother's. She got on, and she got off again before the doors closed. She could not leave her house.", "Three? Then they gave me one too many. It happens."],
		"then": ["kid", "Grandma came on the bus and then she went out again. She waved for so long.", "The man sat behind us. We're not allowed to say hi to him."],
		"hot": "Two people! Here we are, count us!",
		"was": ["The grandmother was at home, and only sorry about the money for the ticket.", "The man with the third ticket had their money and their phone, and had told them what to say. The police have him, and mother and child are safe."]},
	"box": {"for": "pair", "who": "kid", "q": "okay", "danger": false,
		"first": "I'm okay. I'm not allowed to talk about the box.", "also": ["par", "okay", "We are fine, thank you. Please do not shake the bag."],
		"again": ["It's a cake. I only licked it one time.", "It has holes in it. That's so they can breathe."],
		"then": ["kid", "It's for my aunt's birthday. It has the wrong number on it, but Mama says don't tell.", "It's birds. A man gave Mama money, and they have to stay asleep."],
		"hot": "I didn't say box! I didn't say anything!",
		"was": ["It was a birthday cake for the aunt, with the wrong age on it and one lick missing.", "There were nine parrots in the box, put to sleep for the trip. A vet is looking after them."]},
	"photo": {"for": "pair", "who": "par", "q": "you", "danger": true,
		"first": "I'm the mother. Here, I even have a picture.", "see": "The picture is torn down the middle. Only the child is left on it.",
		"again": ["My husband was on the other half. I was angry that day. I am still a little angry.", "It tore. Pictures tear. You can see the child on it, no?"],
		"then": ["kid", "Papa's on the other half. Mama keeps that one in her shoe.", "That was on our fridge. My mom's on the other half."],
		"hot": "It is a picture! Are all of yours in one piece?",
		"was": ["The other half was in her shoe, with the father on it.", "The child's real mother is on the other half. She brought the same picture, in one piece, when she came for her child."]},
	"captain": {"for": "pair", "who": "kid", "q": "with", "danger": true,
		"first": "With Mama and Captain.", "also": ["par", "with", "Just the two of us. Nobody came with us."],
		"again": ["Captain's a pirate. You're standing on his foot.", "Captain's the man with the van. We have to call him that."],
		"then": ["kid", "He's scared of buses, so I hold his hand. Mama had to buy him a ticket once.", "He's got Mama's phone. She gets it back if we don't say anything."],
		"hot": "I'm not telling you about Captain.",
		"was": ["Captain is invisible, and has been with the family for three years.", "Captain was a driver who had taken the mother's phone to keep her quiet. The police have him, and mother and child are safe."]},
	"married": {"for": "couple", "who": "dad", "q": "with", "danger": false,
		"first": "My wife. Nine years now.", "also": ["par", "with", "My husband. We got married in June."],
		"again": ["Nine years under one roof. The wedding was in June, because she wanted it on paper.", "Nine years, or since June. Write down the one you like better."],
		"then": ["par", "He counts from the day he moved in with his guitar. I count from the day the guitar moved out.", "I met him on Thursday. They told us that a family gets through faster."],
		"hot": "Nine years, June, what does it matter? She is my wife!",
		"was": ["They had shared a house for nine years and got married in June. The guitar lives with his brother.", "They had met that Thursday. A man on the road makes couples out of strangers, for a fee. The child really is hers."]},
	"nuts": {"for": "couple", "who": "kid", "q": "okay", "danger": true,
		"first": "I'm hungry. I can't eat the sandwich.", "also": ["dad", "okay", "All good. We all had the same sandwiches."],
		"again": ["It's got nuts. I get sick from nuts. Papa ate mine, too.", "It's got nuts. I said that I get sick, and they said they didn't know that."],
		"then": ["dad", "I forgot about the nuts, so I ate it myself. Please do not tell my wife.", "What nuts? Nobody told me anything about nuts."],
		"hot": "I don't want the sandwich!",
		"was": ["The father had forgotten about the nuts and eaten the proof. His wife had known all along.", "The nut allergy was the first line of the missing report. Neither of them was the child's parent. The child is back with the family."]},
	"tin": {"for": "alone", "who": "self", "q": "okay", "danger": false,
		"first": "I am well. Please do not open the tin.", "see": "A coffee tin, taped shut all the way around.",
		"again": ["It is my brother. He always wanted to make this trip, so I am taking him.", "It is coffee. Good coffee loses its taste when you open it."],
		"hot": "Leave the tin alone! I asked you nicely!",
		"was": ["The tin held a brother's ashes, with a paper from the crematorium. He had talked about this trip for years.", "Under a finger of coffee lay forty bank cards, in forty names."]},
	"driver": {"for": "alone", "who": "self", "q": "trip", "danger": false,
		"first": "By bus. I was driving.", "see": "The ticket is a passenger's ticket.",
		"again": ["The driver got sick halfway. I drive a truck at home, so everybody looked at me.", "I had the keys, so I drove. The others got off before. They wanted to walk."],
		"hot": "There was a bus, and it drove! What else do you want to know?",
		"was": ["The bus company confirmed it. The driver is better, and thirty passengers signed a card.", "Thirty people had paid for that ride, and were left at a gas station halfway. All of them were found, thirsty and well."]},
	"keys": {"for": "worker", "who": "self", "q": "why", "danger": false,
		"first": "They need me in the morning. Nobody can start without me.", "see": "A ring with more than thirty keys on it.",
		"again": ["Gates, sheds, trucks, toilets. The boss loses keys, so I carry them all.", "Those are for my house. It is a house with many doors."],
		"hot": "They are keys! Did you never see a key?",
		"was": ["The boss confirmed it, and asked if the key to his own car was on the ring, too.", "The keys belonged to thirty trucks that had gone missing from a yard that week."]},
	"tags": {"for": "worker", "who": "self", "q": "okay", "danger": false,
		"first": "I am fine. I am ready to work. I bring my own tools, always the same ones.", "see": "The price tags are still on the tools.",
		"again": ["The same kind, every year. The tags stay on until the first pay. If there is no work, the shop takes them back.", "They are old. I never got around to taking the tags off."],
		"hot": "My tools are my tools! What is it to you what hangs on them?",
		"was": ["The shop knows him. He buys the same tools every year, and leaves the tags on until the first pay.", "The tools had been taken from a shop the night before, together with the cash box."]},
	"wife": {"for": "elder", "who": "self", "q": "okay", "danger": false,
		"first": "My wife says that I should sit down more.", "also": ["self", "why", "It is our wedding day. She died six years ago."],
		"again": ["She does say it, every morning. I know that she is dead. That never stopped her.", "Did I say six years ago? She is alive. She signs everything herself."],
		"hot": "Leave my wife out of this!",
		"was": ["His wife did die six years ago. He still tells her about his day, and his neighbors say that he knows it very well.", "His wife did die six years ago. Somebody had signed for her pension every month since, in his handwriting."]},
	"bread": {"for": "visitor", "who": "self", "q": "okay", "danger": false,
		"first": "I am fine. I only have to be home before the bread is done.", "see": "Home is many hours away. No loaf takes that long.",
		"again": ["It is a sourdough. My neighbor feeds it while I am gone, and she forgets.", "Did I say bread? I meant something that somebody is picking up."],
		"hot": "It is bread! Is there a law about bread?",
		"was": ["The neighbor confirmed it. The sourdough is called Frida, and is older than her dog.", "The bread was a word for a package. A car was waiting to pick it up that evening."]},
	"letters": {"for": "visitor", "who": "self", "q": "why", "danger": false,
		"first": "It is only a visit. The letters are not mine.", "see": "Thirty letters in one bag, to thirty different names.",
		"again": ["I am the only one on our street who is traveling. Everybody came by with something to mail.", "I hand them over, and I get paid for each one. I do not ask what is in them."],
		"hot": "They are letters! People write letters!",
		"was": ["They were thirty letters from thirty neighbors, and one recipe for plum cake.", "They were job offers from a company that does not exist. Each one had cost somebody a month's pay."]},
	"hello": {"for": "asylum", "who": "self", "q": "why", "danger": false,
		"first": "I cannot go home. They are looking for me.", "also": ["self", "okay", "Better. I called home, and they say hello."],
		"again": ["My sister answers the phone. Hello means that she is alone, and that nobody is listening.", "They want their money back. It was a lot of people, and a lot of money."],
		"hot": "They are looking for me! Is that not enough?",
		"was": ["The sister confirmed it. Men had been at her door twice that week, asking.", "The people looking were families who had paid for a trip and been left on the road."]},
```

## The radio lines

Each line has one speaker with a face on the radio card: Vega in California, Dalton in Texas, Reyes in Florida and Hayes in Washington.

### These play by themselves once they are recorded

`main.gd` already looks for a line called `<chief>_<what happened>`, so these 15 need no new code.
The calls about trouble and cameras go out before anyone knows what it is, so they do not blame anybody.

```json
{
  "vega_boat": {"who": "vega", "text": "Boat coming in at the beach. I'm sending blankets down with the crew."},
  "vega_swim": {"who": "vega", "text": "People in the water off my beach. Everyone who can throw a line is going."},
  "vega_care": {"who": "vega", "text": "The care worker has the child now. Warm, fed, and asking for a dog."},
  "vega_trouble": {"who": "vega", "text": "Something's going on at my line. Could be nothing. I'd still like a look at it."},
  "vega_spotted": {"who": "vega", "text": "Camera has someone on the coast path. It's steep out there. Let's reach them before they fall."},
  "vega_built": {"who": "vega", "text": "The crew just finished up here. It even works. I checked twice."},
  "dalton_trouble": {"who": "dalton", "text": "Voices getting loud in my line. I'd start with words, if you're asking."},
  "dalton_spotted": {"who": "dalton", "text": "Camera's got somebody walking around the gate. That's a long way without water."},
  "dalton_built": {"who": "dalton", "text": "Construction's done in El Paso. They left us a ladder. Nobody knows why."},
  "reyes_boat": {"who": "reyes", "text": "Small boat heading for the landing. Low in the water, so there's a lot of people on it."},
  "reyes_swim": {"who": "reyes", "text": "Boat's adrift and there are people swimming. I need hands at the dock right now."},
  "reyes_care": {"who": "reyes", "text": "The child is with the care worker. Nobody's in a hurry in that room. That's the rule."},
  "reyes_trouble": {"who": "reyes", "text": "There's a crowd forming on my dock. I don't know yet if it's a fight or a birthday."},
  "reyes_spotted": {"who": "reyes", "text": "Someone's between the containers. Those stacks aren't safe on foot. We're going in to get them."},
  "reyes_built": {"who": "reyes", "text": "All finished on the dock. The gulls have already moved in."}
}
```

### These need a place to call them from

| Situation | Lines |
|---|---|
| The weather turns | `vega_fog`, `vega_rain`, `dalton_heat`, `dalton_dust`, `reyes_storm`, `reyes_wind` |
| A group is through, and it went well | `vega_well`, `dalton_well`, `reyes_well` |
| A group is through, and it did not go well | `vega_rough`, `reyes_rough` |
| An odd story turned out to be true | `vega_true`, `dalton_true` |
| An odd story turned out not to be true | `reyes_untrue` |
| A parent in the cells and the child are back together | `vega_together` |
| Someone who collapsed is better | `reyes_better` |
| People in line are thirsty | `reyes_thirst` |
| Agents have worked for long | `dalton_tired` |
| All four cells are taken | `dalton_cells` |
| There is room in the tent again | `reyes_room` |
| Nothing is happening | `dalton_quiet` |
| Washington: a new order, one kept, one broken, money short | `hayes_order`, `hayes_kept`, `hayes_broken`, `hayes_money` |

```json
{
  "vega_fog": {"who": "vega", "text": "Fog's in. I can hear the ocean and I can't see my own gate. The cameras aren't doing any better."},
  "vega_rain": {"who": "vega", "text": "Rain on the bluff. The path is turning to soup, so we're walking people the long way."},
  "dalton_heat": {"who": "dalton", "text": "It's hot enough to cook on the hood out here. Water first, papers second. That's my plan."},
  "dalton_dust": {"who": "dalton", "text": "Dust storm. I've lost sight of the fence, and I've found sand in my coffee."},
  "reyes_storm": {"who": "reyes", "text": "Heavy rain in Miami. The line's moving slowly, and everyone's under the same three umbrellas."},
  "reyes_wind": {"who": "reyes", "text": "Wind's picking up. If you get a report about flying paperwork, that was us."},
  "vega_well": {"who": "vega", "text": "That whole group got water and an answer, and nobody went down. I'll take that."},
  "dalton_well": {"who": "dalton", "text": "Big group, and everyone got heard. A kid gave me a drawing. I'm told I'm the horse."},
  "reyes_well": {"who": "reyes", "text": "The ferry crowd is through. Everyone's safe, and somebody left a cake for the night shift."},
  "vega_rough": {"who": "vega", "text": "That was too many people and too few of us. Some of them waited far too long."},
  "reyes_rough": {"who": "reyes", "text": "We didn't get to everyone in that group. I'm going to be thinking about that tonight."},
  "vega_true": {"who": "vega", "text": "Remember that story nobody could believe? Every word was true. I called and checked."},
  "dalton_true": {"who": "dalton", "text": "That odd story checked out. Strange isn't the same as false. I keep having to learn that."},
  "reyes_untrue": {"who": "reyes", "text": "That story didn't hold up. We found out by asking twice and making one phone call."},
  "vega_together": {"who": "vega", "text": "Parent and child are back together. I had something in my eye for a minute there."},
  "reyes_better": {"who": "reyes", "text": "The hospital called. The person who went down on our dock is sitting up and wants real food."},
  "reyes_thirst": {"who": "reyes", "text": "People in my line need water. I can stamp papers or carry bottles. I'd rather carry bottles."},
  "dalton_tired": {"who": "dalton", "text": "My people have been on their feet since dawn. Tired eyes miss things. Tired mouths say things."},
  "dalton_cells": {"who": "dalton", "text": "All four cells are taken. Can somebody look at who's in there, and if they need to be?"},
  "reyes_room": {"who": "reyes", "text": "There's room in the tent again. People are lying down. It's the best sound I've heard all day."},
  "dalton_quiet": {"who": "dalton", "text": "Nothing to report. A tumbleweed came up to the gate. We let it through."},
  "hayes_order": {"who": "hayes", "text": "There's a new order on your desk. Read all of it. I had to."},
  "hayes_kept": {"who": "hayes", "text": "You kept the order. Nobody here says thank you, so I'm saying it."},
  "hayes_broken": {"who": "hayes", "text": "The order's broken. Maybe you had a good reason. I'd like to hear it before they do."},
  "hayes_money": {"who": "hayes", "text": "I've seen your books. The money's nearly gone, and nobody down here is going to find you more."}
}
```

## Before any of this goes into the game

1. Choose what stays.
   The ones to read most carefully are `button`, `photo`, `captain` and `nuts`, because a child is in danger in the untrue version, and `hello`, because it is about asylum.
2. Record everything first.
   `walk/voices_test.gd` fails on any story sentence that has no recording, and the game loads a sound file for every line in `lines.json`.
   A radio line can be shown without a voice until then, with `hud.tell(who, text)`.
3. Paste the stories at the end of `ALL` in `walk/truth.gd`, and list and record them the way `README.md` describes.
4. The 15 calls about boats, trouble, cameras and buildings start by themselves, at most once in 75 seconds each.
   The other 25 each need a call to `hud.say` and a limit of their own on how often they play.
5. `vega_true`, `dalton_true` and `reyes_untrue` belong to the moment the report about that story comes in.
   Any earlier and they give the answer away; and they should stay silent when the player never asked those people anything.

## Choices made

- Seven stories are for families (five for a mother and child, two for couples) and eight for people alone.
- Everything you notice fits in a bag or a pocket, because none of it is drawn.
- In `button` the screen shows the child's real name once you have asked for it, also when the child has only said "Button".
  That is how `Stories.known()` works today; it gives nothing away, but it looks odd.
- Some untrue versions are sad or silly and not evil, so that finding out is not always a win over somebody.
