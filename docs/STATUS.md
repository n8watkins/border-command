# Open work

As of 2026-12-23. Update this file when a branch lands or a plan changes.

## Under way

**1. Voices and stories: pull request 28, branch `talk-voices`.**
Built; needs a review and a browser run on its last commit.
Look at: the flashlight on light clothes at night, the wording of the stories in `walk/truth.gd`, and that `walk/force.gd` refuses force on a child in every case (one self-test check about a child's choices failed once and passed twice).

**2. Cars in Texas: pull request 25, branch `cars`.**
Not ready.
- Public trust ends a week at about 69 instead of 85 on main, mostly because people in cars get thirsty more slowly and agents hand out less water (`_assign` in `walk/border.gd`); bringing water sooner wins back half but makes the line longer.
- Still to try with real keys: choosing the passenger beside the driver, handcuffs for a driver, the taser on someone who stepped out.
- Then frame times against main, new pictures, and all checks on the last commit.

**3. Browser speed: branch `speed2`, no pull request yet.**
Far fewer calls to the graphics card, no long stop on a first visit, an automatic picture size.
Its last commit has never run in a browser, and there are no valid times before and after: this needs the owner's PC.

These three all change `walk/main.gd`: merge one at a time and bring main into the others after each.

## Next, in order

1. A credits page in the start screen and the pause menu: some licenses ask for their notice to come with the game, and the car pack requires a visible credit. Before the cars reach the public site.
2. Cars in San Diego, after Texas.
3. Feelings for visitors and agents.
4. Cities that open one by one, while the earlier ones keep running.
5. A tech tree and more buildings.
6. Saving every evening, and jobs on the ground: man a tower, repair, fly a drone.

## Known weak spots

- Normal forgives calling every paper fine, cameras alone do as well as a sensible mix, and spending everything is barely punished.
- Nobody has played seven days by hand.
- The sounds of steps and places were measured, not listened to.
- Tried only in Chrome on Windows, not in Safari or Firefox.
