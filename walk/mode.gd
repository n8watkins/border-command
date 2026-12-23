class_name Mode
extends RefCounted
## How hard the game is: one row for each way to play, and the only place that knows there is more than one.
## Border.new(seed, "hard") picks a row, and the rules read their numbers from it. Nothing asks which row it is.
##
## week: the groups that arrive together, one line a day, for waves.gd:
##   waves: how many, over all three areas; dark: how many of those come at night; together: how many of them start within an hour of
##   one in another area; groups: the fewest and the most in one; around: the share that goes around the gate by day, and at night.
##   To make a mode easier or harder turn "around" first (that is what gets past the fence), then waves and groups.
## slip: what each person who gets past the fence costs with the public and with Washington, on top of the rest.
## budget: thousands of dollars Washington pays a day before its trust in you is added.
## fund: thousands of dollars in the building fund at the start, and again every morning. prices: what everything you build costs, 1 as listed.

const FIRST := "normal"  # what you play when you do not choose
const LEVELS := {
	"normal": {
		"name": "Normal", "say": "Groups grow slowly, and there is time to look after each area.",
		"week": [
			{"waves": 1, "dark": 0, "together": 0, "groups": [6, 7], "around": [0.1, 0.25]},
			{"waves": 2, "dark": 0, "together": 0, "groups": [6, 8], "around": [0.1, 0.25]},
			{"waves": 2, "dark": 1, "together": 0, "groups": [8, 9], "around": [0.15, 0.25]},
			{"waves": 3, "dark": 1, "together": 0, "groups": [8, 10], "around": [0.15, 0.3]},
			{"waves": 3, "dark": 1, "together": 0, "groups": [9, 11], "around": [0.15, 0.3]},
			{"waves": 4, "dark": 1, "together": 0, "groups": [9, 11], "around": [0.15, 0.3]},
			{"waves": 4, "dark": 2, "together": 0, "groups": [10, 12], "around": [0.15, 0.3]},
		],
		"slip": Vector2(0.2, 0.4), "budget": 105.0, "fund": 60, "prices": 1.0,
	},
	"hard": {
		"name": "Hard", "say": "Bigger groups, several areas at once from day 3, and less money.",
		"week": [
			{"waves": 1, "dark": 0, "together": 0, "groups": [7, 9], "around": [0.15, 0.35]},
			{"waves": 2, "dark": 0, "together": 0, "groups": [8, 10], "around": [0.15, 0.35]},
			{"waves": 3, "dark": 1, "together": 1, "groups": [9, 11], "around": [0.2, 0.35]},
			{"waves": 4, "dark": 1, "together": 1, "groups": [9, 11], "around": [0.2, 0.35]},
			{"waves": 4, "dark": 1, "together": 1, "groups": [10, 12], "around": [0.2, 0.35]},
			{"waves": 5, "dark": 2, "together": 2, "groups": [10, 12], "around": [0.2, 0.35]},
			{"waves": 6, "dark": 3, "together": 3, "groups": [11, 13], "around": [0.2, 0.35]},
		],
		"slip": Vector2(0.4, 0.5), "budget": 105.0, "fund": 50, "prices": 1.1,
	},
}


static func of(key: String) -> Dictionary:
	return LEVELS[key]
