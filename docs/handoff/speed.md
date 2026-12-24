# Speed part 2: report of the lane, 2026-12-23 18:28

The code is finished and pushed on `speed2`, but not proven.

## State

- Commit `5ef1a8d5a4f68e23e671d92a160b4732527cf267`, contains main `5cb4fcd`, clean, no pull request.
- Worktrees: `border-command-speed` (speed2) and `border-command-speedbase` (main, only for the "before" build).
- Builds `b1` (main) and `t11` (speed2) are in `/tmp/claude-1000/s/765598874429/scratchpad/speed/`, which is temporary; `build2.sh` makes them again.
- The scripts in `scripts/speed/` have that scratch path written into them.

## What is in it

- On the owner's card the number of calls is the limit, not the pixels; this corrects PR 24.
- `web_calls.html` keeps one vertex array for each model and list of places; plain materials share one draw; far plants are thinner.
- Panels from above pass on only what changed (effect not measured).
- All three areas load before play, behind the start screen; models are read back one a frame.
- Handcuffs are prepared while loading; the belt is one picture.
- `pace.gd` ("auto") lowers the 3D size, or shortens shadows on foot; tested only on made-up PCs.
- `speed.mjs` fails on a lost context, a page crash, WebGL warnings and `gl.getError`; `run2.py` adds the driver event check and writes `STOP` after trouble. None of this has run in a browser yet.
- Older bug fixed, also on the PC: areas 2 and 3 gave all parts of a bush the first part's material.

## Results that count

- Calls a frame at the Texas fence: `vertexAttribPointer` 2719 to 86, `bindBuffer` 1157 to 89, `uniformMatrix4fv` 1119 to 150; triangles 14.3M to 7.1M.
- Self-test and `border_test` passed at this commit; balance seeds 1-6 identical to main.
- Pictures, one commit older: 14 of 17 looked at, nothing missing.

## Results that do not count

- Every before/after frame time, including "15.5 to 8.3 ms at the fence": the PC was busy, another browser ran beside it, and "before" was never today's main.
  The owner was told that this is not confirmed.
- Indications only: first visit to an area 35-72 ms (was up to 1 s), entering and landing 39-61 ms, no handcuff stop.
- From above it looked worse than before (`tx_near` 99% about 25 ms against 17-20), before the panel fix: check this first.
- Loading was about 2-3 s longer in one comparable pair; only someone who presses start early waits for it.
- Not measured: 1920x1080, `--slow=4`, `--chip=soft`, ten minutes of play, the 60 frames goal itself.

## Left, in order

1. One run at the normal frame limit, alone, calm PC: `sh first.sh`. Any WebGL warning, lost context or driver event: stop and look into it.
2. Before/after, interleaved, three rounds, blocks of at most 8 minutes in one lock, alternating `b1` and `t11`:
   `python3 -I run2.py b1 --capped --sec=3 --scenes=map,tx_near,tx_far,tx_line,tx_crowd,tx_fence,tx_night,tx_dust`, then the `ca_` and `fl_` scenes.
   Compare `work`, `heavy` and `missed`; throw out rounds with other jobs in `gpu-run --report`.
3. The same with `--size=1920x1080`, `--slow=4`, `--chip=soft --args=pace` and `--scenes=long`.
4. Pictures of `t11`, mainly the panels from above, with `run2.py --pics=<folder> --scenes=pics:...` (`pics.sh` still calls an old script).
5. A real-key run through the start screen.
6. Pull request from `pr2.md`: fill in NUMBERS, LOADING and TESTS.
7. Remove the two worktrees after the merge.

## Limits on card runs

- Through `gpu-run`, one token, `/tmp/border-heavy.lock` around a whole block.
- Normal frame limit; at most four uncapped runs of 60 s, a minute apart, and only if the others cannot settle it (none used).
- Another driver event: no more card runs until it has been looked into. Never go around `gpu-run`'s wait.
