"""Changes to try out, by name: what each is for, and which text in which file of walk/ it replaces.

Nothing here is in the game. run.py puts them into its throwaway copy only.
"""

CHANGES = {
    "water": {
        "why": "A cup of water from an agent earns less public trust; one from your own hand (chat.gd, shore.gd) keeps its 0.8.",
        "edits": [("border.gd", "\t\t\t\t\t\t_feel(0.8, 0)", "\t\t\t\t\t\t_feel(0.5, 0)")],
    },
    "broke": {
        "why": "Running out of money costs Washington's trust, each time it happens.",
        "edits": [("stakes.gd", '\t\t_say(b, "", "Washington", "The money is gone.', '\t\tb._mood(0.0, -5.0); _say(b, "", "Washington", "The money is gone.')],
    },
    "wave": {
        "why": "Trouble you looked at and left alone counts more when it was real.",
        "edits": [("trouble.gd", "_feel(b, s, -2.0 if rough or s.fine else -0.6, 0.0 if s.fine else (-1.6 if rough else -0.8), saw)",
                   "_feel(b, s, -4.0 if rough or s.fine else -1.2, 0.0 if s.fine else (-3.2 if rough else -1.6), saw)")],
    },
    "forged": {
        "why": "A false paper you held in your hands and let through costs more.",
        "edits": [("papers.gd", "% [at, why], -1, -0.4, -1.2, \"forged\")", "% [at, why], -1, -0.8, -2.4, \"forged\")")],
    },
}
