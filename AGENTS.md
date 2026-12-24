# Border Command: for coding agents

`README.md` describes the game, every source file, every script and every check; read it first.
`docs/DESIGN.md` is what the game is becoming since 2026-12-23: one agent's life and work in one place at a time. Start there; it goes before older documents.
`docs/HANDOFF.md` says where things stood before that change.
`docs/PLAN.md` splits the work into lanes that several chats can do at once, and says which one may change the shared files.
`docs/DEPENDENCIES.md` lists everything the project uses, and what only works on the owner's Windows PC.

## Set up

Run `sh tools-src/setup.sh`.
Claude Code cloud sessions run it by themselves at the start (`.claude/settings.json`).
It fetches Godot 4.8, the export parts and the Node packages, and imports the project.
Run `.tools/Godot_v4.8-stable_linux.x86_64 --headless --path walk --import` again after adding a class or an asset, or the self-test shows parse errors.

## Check

| What | Command |
|---|---|
| Rules | `sh tools-src/border_test.sh` (four parts at a time; `BORDER_JOBS=2` for fewer) |
| One part of the rules | `sh tools-src/border_test.sh part <name> <script> [argument]` |
| Every view and control | `.tools/Godot_v4.8-stable_linux.x86_64 --headless --path walk -- --selftest` |
| Browser build | `sh tools-src/web.sh` |
| Real keys in a browser | `node tools-src/keys.mjs`, after the build |

These take minutes: run them in the background or with a long time limit.
While working, run the part you touched; run everything once before a pull request.
Speed cannot be measured without a real graphics card: say so instead of reporting frame rates from a cloud session.

## Rules of the project

- Tier: personal. Work on a branch, open a pull request, and squash-merge once its checks pass.
- Updating the public site (`wrangler deploy`) happens from the owner's PC, never from a cloud session.
- Browser first, in Godot, with free assets only. Every new asset gets its author, source and license in the README's credits.
- Nobody is ever paid for arrests or for turning people back.
- No force on children, by the player or by an agent. A taser can be pointed at a child, never fires at one, and pointing it has consequences: see `docs/DESIGN.md`.
- What gives a lie away is what people say and carry, never how they look or sound or where they come from.
- Files of lifelike faces made with MetaHuman (`mother4*`, `child4*`, `worker4*`, `ortiz4*`, `cole4*`, `bell4*`) are never committed: their license is not settled.
- Write "-" instead of an em dash, American spelling, and one sentence per line in Markdown.
- No agent name as co-author in commits.
